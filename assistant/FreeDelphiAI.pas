unit FreeDelphiAI;
{$mode objfpc}{$H+}{$modeswitch objectivec1}
interface
procedure InstallAIMenu;
implementation
uses SourceFileManager, Project, CompilerOptions, ExceptionDlg, LazFileUtils, CheckLst, Classes, SysUtils, Forms, Dialogs, Process, FPJSON, JSONParser, Controls,
  StdCtrls, ExtCtrls, Graphics, LCLType, LCLIntf, MenuIntf, SrcEditorIntf, EnvironmentOpts,
  IDEOptionsIntf, IDEOptEditorIntf, MainBar, Math, CocoaAll, CocoaWSStdCtrls, Base64, Buttons, TypInfo,
  PropEdits, FormEditingIntf, LazIDEIntf, ProjectIntf, ComponentKnowledge, ComponentReg;

type
  TAIOptions = class(TAbstractIDEOptionsEditor)
  private
    Token: TEdit;
    Model: TComboBox;
    OriginalModel: string;
    DBStatus: TLabel;
    procedure UpdateIndex(Sender: TObject);
    procedure DisplayStatus(Sender: TObject);
    procedure Invite(Sender: TObject);
  public
    function GetTitle: string; override;
    procedure Setup(ADialog: TAbstractOptionsEditorDialog); override;
    procedure ReadSettings(AOptions: TAbstractIDEOptions); override;
    procedure WriteSettings(AOptions: TAbstractIDEOptions); override;
    function Check: Boolean; override;
    class function SupportedOptionsClass: TAbstractIDEOptionsClass; override;
  end;
  TAIJob = class
    Child: TProcess;
    Output: TStringStream;
    ProgressFile, LastSnapshot, Phase: string;
    Started: QWord;
    Preview: TForm;
    PreviewText: TMemo;
    PreviewCount: Integer;
    Targets: TJSONArray;
    WholeProject, IsRepair: Boolean;
    Mode, Source, Filename, ProjectFile, TargetForm: string;
    Editor: TSourceEditorInterface;
    StartPos, EndPos: Integer;
    destructor Destroy; override;
  end;
  TAssistant = class
    Panel: TPanel;
    Prompt: TMemo;
    InputRow: TPanel;
    Measuring: Boolean;
    Tiles: TPanel;
    Jobs: TList;
    Poller: TTimer;
    RepairDiagnostic, RepairProject: string;
    StopButton: TButton;
    Status: TLabel;
    Temporary: TStringList;
    Paths: TStringList;
    procedure ResizeInput(Sender: TObject);
    procedure RefreshTiles;
    procedure Modify(Sender: TObject);
    procedure Design(Sender: TObject);
    procedure Build;
    procedure Stop(Sender: TObject);
    procedure UpdateProgress(Job: TAIJob);
    procedure Poll(Sender: TObject);
    procedure Finish(Job: TAIJob; Reply: TJSONObject);
    destructor Destroy; override;
    procedure Choose(Sender: TObject);
    procedure Paste(Sender: TObject);
    procedure Remove(Sender: TObject);
    procedure Key(Sender: TObject; var K: Word; Shift: TShiftState);
    function PasteFiles: Boolean;
    procedure AddPath(const Path: string);
    procedure Generate(Sender: TObject);
    procedure Explain(Sender: TObject);
    procedure QueueRepair(const Diagnostic: string);
    procedure StartRepair(Data: PtrInt);
    procedure Open(const Mode: string; const Diagnostic: string = '');
  end;
{$R aioptions.lfm}
var Assistant: TAssistant;

function LocalText(const Chinese, English: string): string;
begin
  if Pos('zh', EnvironmentOptions.LanguageID) = 1 then Result := Chinese
  else Result := English;
end;

function CallHelper(Request: TJSONObject): TJSONObject;
var Child: TProcess; Payload: string; Output: TStringStream;
    Buffer: array[0..8191] of Byte; Count: LongInt;
begin
  Child := TProcess.Create(nil);
  Output := TStringStream.Create('');
  try
    Payload := Request.AsJSON;
    Child.Executable := ExtractFilePath(ParamStr(0)) + 'FreeDelphiAssistant';
    Child.Options := [poUsePipes];
    Child.Execute;
    Child.Input.WriteBuffer(Payload[1],Length(Payload));
    Child.CloseInput;
    repeat
      Count := Child.Output.Read(Buffer,SizeOf(Buffer));
      if Count > 0 then Output.WriteBuffer(Buffer,Count);
    until Count <= 0;
    Child.WaitOnExit;
    if Child.ExitStatus <> 0 then raise Exception.Create(LocalText('AI 助手运行失败。','AI helper failed.'));
    Result := GetJSON(Output.DataString) as TJSONObject;
    if Result.Find('error') <> nil then begin
      Payload := Result.Get('error',''); Result.Free; raise Exception.Create(Payload);
    end;
  finally Output.Free; Child.Free; Request.Free end;
end;

function TAIOptions.GetTitle: string;
begin Result := 'AI · ZenMux' end;
class function TAIOptions.SupportedOptionsClass: TAbstractIDEOptionsClass;
begin Result := TEnvironmentOptions end;
procedure TAIOptions.UpdateIndex(Sender: TObject);
begin AIKnowledgeIndex.Refresh; DisplayStatus(nil) end;
procedure TAIOptions.DisplayStatus(Sender: TObject);
begin if Assigned(AIKnowledgeIndex) then DBStatus.Caption:=AIKnowledgeIndex.Status end;
procedure TAIOptions.Invite(Sender: TObject);
begin OpenURL('https://zenmux.ai/invite/GBQMC5') end;
procedure TAIOptions.Setup(ADialog: TAbstractOptionsEditorDialog);
var Link: TButton; T: TTimer;
  procedure AddLabel(const S: string; Y: Integer);
  var L: TLabel;
  begin L := TLabel.Create(Self); L.Parent := Self; L.Caption := S; L.SetBounds(12,Y,300,22) end;
begin
  AddLabel('ZenMux API Key',16);
  Token := TEdit.Create(Self); Token.Parent := Self;
  Token.PasswordChar := '*'; Token.SetBounds(12,44,400,28);
  Token.TextHint := LocalText('输入新密钥，留空保留当前密钥','Leave blank to keep the stored key');
  Link := TButton.Create(Self); Link.Parent := Self; Link.AutoSize := true;
  Link.Caption := LocalText('没有 API Key？注册 ZenMux','Need an API key? Join ZenMux');
  Link.Left := 12; Link.Top := 82; Link.OnClick := @Invite;
  AddLabel(LocalText('模型（可选择或输入名称）','Model (select or enter a name)'),132);
  Model := TComboBox.Create(Self); Model.Parent := Self; Model.SetBounds(12,160,400,28);
  AddLabel(LocalText('AI 组件知识库','AI Component Knowledge Base'),220);
  DBStatus:=TLabel.Create(Self); DBStatus.Parent:=Self; DBStatus.SetBounds(12,250,360,24);
  Link:=TButton.Create(Self); Link.Parent:=Self; Link.SetBounds(12,284,140,32);
  Link.Caption:=LocalText('立即更新','Update now'); Link.OnClick:=@UpdateIndex;
  T:=TTimer.Create(Self); T.Interval:=700; T.OnTimer:=@DisplayStatus; DisplayStatus(nil);
end;
procedure TAIOptions.ReadSettings(AOptions: TAbstractIDEOptions);
var R: TJSONObject; I: Integer;
begin
  R := CallHelper(TJSONObject.Create(['mode','read']));
  try
    Model.Clear;
    for I := 0 to R.Arrays['models'].Count-1 do Model.Items.Add(R.Arrays['models'].Strings[I]);
    OriginalModel := R.Get('model',''); Model.Text := OriginalModel; Token.Clear;
  finally R.Free end;
end;
function TAIOptions.Check: Boolean;
begin Result := Trim(Model.Text) <> ''; if not Result then Model.SetFocus end;
procedure TAIOptions.WriteSettings(AOptions: TAbstractIDEOptions);
begin
  if (Token.Text = '') and (OriginalModel = Model.Text) then Exit;
  CallHelper(TJSONObject.Create(['mode','write','key',Trim(Token.Text),'model',Trim(Model.Text)])).Free;
  Token.Clear; OriginalModel := Model.Text;
end;

procedure TAssistant.Build;
var Row, Actions: TPanel; L: TLabel;
  function NewRow(WidthForButtons: Integer): TPanel;
  begin
    Result := TPanel.Create(Panel); Result.Parent := Panel; Result.BevelOuter := bvNone;
    Result.Align := alTop; Result.Height := 38; Result.Top := 999;
    Actions := TPanel.Create(Result); Actions.Parent := Result; Actions.BevelOuter := bvNone;
    Actions.Align := alRight; Actions.Width := WidthForButtons;
    Actions.BorderSpacing.Left := 10;
  end;
  procedure Button(const Caption: string; Handler: TNotifyEvent; X, W: Integer);
  var B: TButton;
  begin
    B := TButton.Create(Actions); B.Parent := Actions; B.Caption := Caption;
    B.SetBounds(X,3,W,30); B.OnClick := Handler;
  end;
begin
  Jobs:=TList.Create;
  Poller:=TTimer.Create(nil); Poller.Enabled:=False; Poller.Interval:=75; Poller.OnTimer:=@Poll;
  Paths := TStringList.Create; Temporary := TStringList.Create;
  Panel := TPanel.Create(MainIDEBar); Panel.Name := 'FreeDelphiAIBar'; Panel.Caption := '';
  Panel.Parent := MainIDEBar; Panel.Align := alBottom; Panel.Height := 114;
  Panel.BorderWidth := 8; Panel.BevelOuter := bvNone;
  Row := NewRow(288); Row.Height := 60;
  Button(LocalText('添加附件','Attach Files'),@Choose,0,100);
  Button(LocalText('粘贴','Paste'),@Paste,110,100);
  StopButton:=TButton.Create(Actions); StopButton.Parent:=Actions; StopButton.SetBounds(218,3,70,30);
  StopButton.Caption:=LocalText('停止','Stop'); StopButton.OnClick:=@Stop; StopButton.Enabled:=False;
  Status:=TLabel.Create(Row); Status.Parent:=Row; Status.Align:=alRight;
  Status.Layout:=tlCenter; Status.Caption:='';
  Tiles := TPanel.Create(Row); Tiles.Parent := Row; Tiles.Align := alClient;
  Tiles.BevelOuter := bvNone;
  RefreshTiles;
  InputRow := NewRow(376);
  L := TLabel.Create(InputRow); L.Parent := InputRow; L.Align := alLeft; L.Layout := tlCenter;
  L.Caption := 'AI'; L.BorderSpacing.Right := 10;
  Button(LocalText('生成','Generate'),@Generate,0,85);
  Button(LocalText('解释','Explain'),@Explain,95,85);
  Button(LocalText('窗体设计','Design Form'),@Design,190,96);
  Button(LocalText('AI 修改','AI Edit'),@Modify,296,80);
  Prompt := TMemo.Create(InputRow); Prompt.Parent := InputRow; Prompt.Align := alClient;
  Prompt.WordWrap := True; Prompt.WantReturns := True; Prompt.ScrollBars := ssAutoVertical;
  Prompt.Hint := LocalText('输入要求，⌘ + 回车生成','Enter instructions, ⌘ + Return to generate');
  Prompt.ShowHint := True; Prompt.OnKeyDown := @Key;
  Prompt.OnChange := @ResizeInput; Prompt.OnResize := @ResizeInput;
end;

procedure TAssistant.ResizeInput(Sender: TObject);
var V: NSTextView; Layout: NSLayoutManager; R, Extra: NSRect; H: Integer;
begin
  if Measuring or not Prompt.HandleAllocated then Exit;
  Measuring := True;
  try
    V := TCocoaWSCustomMemo.GetTextView(Prompt);
    if V=nil then Exit;
    Layout := V.layoutManager;
    Layout.ensureLayoutForTextContainer(V.textContainer);
    R := Layout.usedRectForTextContainer(V.textContainer);
    Extra := Layout.extraLineFragmentRect;
    H := EnsureRange(Ceil(Max(R.origin.y + R.size.height, Extra.origin.y + Extra.size.height)
                     + 2 * V.textContainerInset.height) + 6, 38, 180);
    if H=InputRow.Height then Exit;
    InputRow.Height := H;
    Panel.Height := H + 60 + 2 * Panel.BorderWidth;
    MainIDEBar.SetMainIDEHeight;
  finally Measuring := False end;
end;
procedure TAssistant.AddPath(const Path: string);
begin
  if not FileExists(Path) or (Paths.IndexOf(Path)>=0) or (Paths.Count>=5) then Exit;
  Paths.Add(Path); RefreshTiles;
end;
procedure TAssistant.RefreshTiles;
var I: Integer; Card: TPanel; Pic: TImage; Del: TSpeedButton; L: TLabel;
    R: TJSONObject; Stream: TStringStream;
begin
  while Tiles.ControlCount>0 do Tiles.Controls[0].Free;
  if Paths.Count=0 then begin
    L:=TLabel.Create(Tiles); L.Parent:=Tiles; L.Caption:=LocalText('附件 0 / 5','Attachments 0 / 5');
    L.Top:=14; Exit
  end;
  for I:=0 to Paths.Count-1 do begin
    Card:=TPanel.Create(Tiles); Card.Parent:=Tiles; Card.BevelOuter:=bvNone;
    Card.SetBounds(I*82,0,78,60); Card.Hint:=ExtractFileName(Paths[I]); Card.ShowHint:=True;
    Pic:=TImage.Create(Card); Pic.Parent:=Card; Pic.SetBounds(4,2,54,38);
    Pic.Stretch:=True; Pic.Proportional:=True; Pic.Center:=True;
    R:=CallHelper(TJSONObject.Create(['mode','thumbnail','path',Paths[I]]));
    try
      Stream:=TStringStream.Create(DecodeStringBase64(R.Get('png','')));
      try if Stream.Size>0 then Pic.Picture.LoadFromStreamWithFileExt(Stream,'png')
      finally Stream.Free end;
    finally R.Free end;
    L:=TLabel.Create(Card); L.Parent:=Card; L.AutoSize:=False; L.SetBounds(2,40,72,18);
    L.Caption:=ExtractFileName(Paths[I]);
    Del:=TSpeedButton.Create(Card); Del.Parent:=Card; Del.SetBounds(55,0,22,22);
    Del.Caption:='×'; Del.Hint:=LocalText('删除附件','Remove attachment'); Del.ShowHint:=True;
    Del.Tag:=I; Del.OnClick:=@Remove;
  end;
end;
procedure TAssistant.Choose(Sender: TObject);
var D: TOpenDialog; I: Integer;
begin
  D := TOpenDialog.Create(Panel);
  try
    D.Options := [ofAllowMultiSelect,ofFileMustExist];
    if D.Execute then begin
      for I := 0 to D.Files.Count-1 do AddPath(D.Files[I]);
      for I := 0 to D.Files.Count-1 do if Paths.IndexOf(D.Files[I])<0 then begin
        ShowMessage(LocalText('最多添加五个文件。','Attach up to five files.')); Break end;
    end;
  finally D.Free end;
end;
function TAssistant.PasteFiles: Boolean;
var R: TJSONObject; A: TJSONArray; I: Integer;
begin
  R := CallHelper(TJSONObject.Create(['mode','paste']));
  try
    A := R.Arrays['files']; Result := A.Count>0;
    if R.Find('temporary')<>nil then Temporary.Add(R.Get('temporary',''));
    for I := 0 to A.Count-1 do AddPath(A.Strings[I]);
    for I := 0 to A.Count-1 do if FileExists(A.Strings[I]) and (Paths.IndexOf(A.Strings[I])<0) then begin
      ShowMessage(LocalText('最多添加五个文件。','Attach up to five files.')); Break end;
  finally R.Free end;
end;
procedure TAssistant.Paste(Sender: TObject);
begin if not PasteFiles then ShowMessage(LocalText('请先在 Finder 中复制文件。','Copy files in Finder first.')) end;
procedure TAssistant.Key(Sender: TObject; var K: Word; Shift: TShiftState);
begin
  if (K=VK_V) and (ssMeta in Shift) then begin if PasteFiles then K:=0 end
  else if (K=VK_RETURN) and (ssMeta in Shift) then begin K:=0; Generate(Sender) end;
end;
procedure TAssistant.Remove(Sender: TObject);
var I: Integer;
begin
  I:=(Sender as TSpeedButton).Tag;
  if (I<0) or (I>=Paths.Count) then Exit;
  if (Jobs.Count=0) and (Temporary.IndexOf(Paths[I])>=0) then begin DeleteFile(Paths[I]); Temporary.Delete(Temporary.IndexOf(Paths[I])) end;
  Paths.Delete(I); RefreshTiles;
end;

function ComponentType(const Name: string): TControlClass;
var Reg: TRegisteredComponent;
begin
  Result:=nil; Reg:=IDEComponentPalette.FindRegComponent(Name);
  if Assigned(Reg) and Reg.CanBeCreatedInDesigner and Reg.ComponentClass.InheritsFrom(TControl)
     and (not Reg.HasAmbiguousClassName or (Pos('/',Name)>0)) then Result:=TControlClass(Reg.ComponentClass);
end;
function DesignerContext: string;
var Root: TCustomForm; I: Integer; C: TComponent;
begin
  if not (GlobalDesignHook.LookupRoot is TCustomForm) then Exit('No current form');
  Root:=TCustomForm(GlobalDesignHook.LookupRoot);
  Result:=Format('%s: %s (%dx%d)',[Root.Name,Root.ClassName,Root.ClientWidth,Root.ClientHeight]);
  for I:=0 to Root.ComponentCount-1 do begin
    C:=Root.Components[I];
    if C is TControl then with TControl(C) do
      Result:=Result+LineEnding+Format('%s: %s [%d,%d,%d,%d]',[Name,ClassName,Left,Top,Width,Height]);
  end;
end;
type TDesignControls = array of TComponent;

procedure BindEvents(Root: TCustomForm; const Created: TDesignControls; Index: Integer; Events: TJSONObject);
var I,J,Line,K: Integer; Control: TComponent; Prop: PPropInfo; Handler,Body,Header: string;
    E: TSourceEditorInterface; M: TMethod;
begin
  Control:=Created[Index];
  for I:=0 to Events.Count-1 do begin
    Prop:=GetPropInfo(Control,Events.Names[I]);
    Handler:=Control.Name+'AI'+Copy(Events.Names[I],3,MaxInt);
    M:=GlobalDesignHook.CreateMethod(Handler,Prop^.PropType,Control,Control.ClassName+'.'+Events.Names[I]);
    if (M.Code=nil) and (M.Data=nil) then raise Exception.Create('Could not create '+Handler);
    SetMethodProp(Control,Prop,M);
    GlobalDesignHook.ShowMethod(Handler);
    E:=SourceEditorManagerIntf.ActiveEditor;
    if E=nil then raise Exception.Create('Missing form source: '+Handler);
    Header:='procedure '+LowerCase(Root.ClassName+'.'+Handler)+'(';
    Line:=0;
    while (Line<E.Lines.Count) and (Pos(Header,LowerCase(Trim(E.Lines[Line])))<>1) do Inc(Line);
    if Line=E.Lines.Count then raise Exception.Create('Missing event implementation: '+Handler);
    Inc(Line);
    while (Line<E.Lines.Count) and (Trim(E.Lines[Line])='') do Inc(Line);
    if (Line>=E.Lines.Count) or not SameText(Trim(E.Lines[Line]),'begin') then
      raise Exception.Create('Unexpected event declaration: '+Handler);
    Inc(Line); K:=Line;
    while (K<E.Lines.Count) and (Trim(E.Lines[K])='') do Inc(K);
    if (K>=E.Lines.Count) or not SameText(Trim(E.Lines[K]),'end;') then
      raise Exception.Create('Event already contains code: '+Handler);
    Body:=Events.Strings[Events.Names[I]];
    for J:=0 to High(Created) do
      Body:=StringReplace(Body,'{{'+IntToStr(J+1)+'}}',Created[J].Name,[rfReplaceAll]);
    E.CursorTextXY:=Point(1,Line+1);
    E.BlockBegin:=Point(1,Line+1); E.BlockEnd:=Point(1,K+1);
    E.Selection:='  '+Body+LineEnding;
  end;
end;
procedure ApplyDesign(const Text: string);
var Plan,O: TJSONObject; Items: TJSONArray; I: Integer; Root: TCustomForm;
    C: TComponent; NewForm: Boolean; Caption: string; Data: TJSONData; Created: TDesignControls; Events: TJSONObject; J: Integer; Prop: PPropInfo;
begin
  Data:=GetJSON(Text);
  try
    if not (Data is TJSONObject) then raise Exception.Create('Invalid form plan');
    Plan:=TJSONObject(Data); Items:=Plan.Arrays['controls'];
    NewForm:=Plan.Booleans['newForm']; Caption:=Plan.Get('caption','');
    for I:=0 to Items.Count-1 do begin
      O:=Items.Objects[I];
      if (ComponentType(O.Strings['type'])=nil) or (O.Integers['width']<=0) or
         (O.Integers['height']<=0) or (O.Integers['x']<0) or (O.Integers['y']<0) then
        raise Exception.Create(LocalText('无效的控件类型或尺寸','Invalid control type or bounds'));
      if O.Find('events')<>nil then begin
        Events:=O.Objects['events'];
        for J:=0 to Events.Count-1 do begin
          Prop:=GetPropInfo(ComponentType(O.Strings['type']), Events.Names[J]);
          if (Prop=nil) or (Prop^.PropType^.Kind<>tkMethod) or (Prop^.PropType^.Name<>'TNotifyEvent') or
             (Trim(Events.Strings[Events.Names[J]])='') then raise Exception.Create('Invalid event: '+Events.Names[J]);
        end;
      end;
    end;
    if NewForm then
      if LazarusIDE.DoNewEditorFile(FileDescriptorForm,'','',[nfIsPartOfProject,nfOpenInEditor,nfCreateDefaultSrc])<>mrOK then Exit;
    if not (GlobalDesignHook.LookupRoot is TCustomForm) then
      raise Exception.Create(LocalText('请先打开目标窗体设计器。','Open the target form designer first.'));
    Root:=TCustomForm(GlobalDesignHook.LookupRoot);
    SetLength(Created,Items.Count);
    if Caption<>'' then Root.Caption:=Caption;
    for I:=0 to Items.Count-1 do begin
      O:=Items.Objects[I];
      C:=FormEditingHook.CreateComponent(Root,ComponentType(O.Strings['type']),'',
        O.Integers['x'],O.Integers['y'],O.Integers['width'],O.Integers['height'],False);
      if C=nil then raise Exception.Create(LocalText('设计器未能创建控件。','Designer could not create control.'));
      if IsPublishedProp(C,'Caption') then SetStrProp(C,'Caption',O.Get('caption',''))
      else if IsPublishedProp(C,'Text') then SetStrProp(C,'Text',O.Get('caption',''));
      Created[I]:=C;
      GlobalDesignHook.PersistentAdded(C,True);
    end;
    for I:=0 to Items.Count-1 do
      if Items.Objects[I].Find('events')<>nil then BindEvents(Root,Created,I,Items.Objects[I].Objects['events']);
    GlobalDesignHook.Modified(Root);
  finally Data.Free end;
end;
destructor TAIJob.Destroy;
begin
  if Assigned(Child) and Child.Running then Child.Terminate(0);
  Targets.Free; Preview.Free;
  if ProgressFile<>'' then DeleteFile(ProgressFile);
  Child.Free; Output.Free; inherited;
end;

destructor TAssistant.Destroy;
var I: Integer;
begin
  Application.RemoveAsyncCalls(Self);
  Poller.Free;
  if Assigned(Jobs) then for I:=0 to Jobs.Count-1 do TAIJob(Jobs[I]).Free;
  Jobs.Free;
  if Assigned(Temporary) then for I:=0 to Temporary.Count-1 do DeleteFile(Temporary[I]);
  Temporary.Free; Paths.Free; inherited;
end;

function ProjectOutputDir(P: TLazProject): string;
begin
  Result:='';
  if P=nil then Exit;
  Result:=ExcludeTrailingPathDelimiter(P.LazCompilerOptions.GetUnitOutputDirectory(False));
  if CompareFilenames(Result,ExtractFileDir(P.ProjectInfoFile))=0 then Result:='';
end;

function SelectEditTargets(Job: TAIJob; Current: TSourceEditorInterface; Repair: Boolean): Boolean;
var F: TForm; List: TCheckListBox; Bar: TPanel; Files: TStringList;
    P: TLazProject; E: TSourceEditorInterface; I,Choice: Integer; Path,Base,OutputDir: string; ProjectFiles: TStringList;
  procedure AddButton(const Title: string; Value: Integer);
  var B: TButton;
  begin
    B:=TButton.Create(F); B.Parent:=Bar; B.Align:=alRight;
    B.Width:=100; B.Caption:=Title; B.ModalResult:=Value;
    B.Default:=Value=mrOK; B.Cancel:=Value=mrCancel;
  end;
  procedure AddFile(const Name: string; Active: Boolean);
  var N: Integer;
  begin
    if (Name='') or (Files.IndexOf(Name)>=0) or ((OutputDir<>'') and FileIsInPath(Name,OutputDir)) then Exit;
    N:=Files.Add(Name);
    if Base='' then List.Items.Add(Name) else List.Items.Add(ExtractRelativePath(Base,Name));
    List.Checked[N]:=Active;
  end;
  procedure AddProjectFile(const Name: string);
  begin
    if (Name='') or (ProjectFiles.IndexOf(Name)>=0) then Exit;
    if FileExists(Name) and not FileIsText(Name) then Exit;
    ProjectFiles.Add(Name); AddFile(Name,False);
  end;
  procedure CollectSourceFiles(const Dir: string);
  var R: TSearchRec; Name,Ext: string;
  begin
    if (OutputDir<>'') and (CompareFilenames(ExcludeTrailingPathDelimiter(Dir),OutputDir)=0) then Exit;
    if FindFirst(Dir+'*',faAnyFile,R)<>0 then Exit;
    try
      repeat
        if (R.Name='') or (R.Name[1]='.') or ((R.Attr and faSymLink)<>0) then Continue;
        Name:=Dir+R.Name;
        if (R.Attr and faDirectory)<>0 then begin
          if (Pos('|'+LowerCase(R.Name)+'|','|backup|node_modules|build|dist|')=0)
             and not SameText(ExtractFileExt(Name),'.app') then CollectSourceFiles(Name+PathDelim);
        end else begin
          Ext:=LowerCase(ExtractFileExt(Name));
          if (Ext<>'') and (Pos('|'+Ext+'|','|.pas|.pp|.inc|.lpr|.dpr|.lfm|.dfm|.rc|')>0) then AddProjectFile(Name);
        end;
      until FindNext(R)<>0;
    finally FindClose(R) end;
  end;
begin
  Result:=False; P:=LazarusIDE.ActiveProject; Base:='';
  OutputDir:=ProjectOutputDir(P);
  if P<>nil then Base:=ExtractFilePath(P.ProjectInfoFile);
  F:=TForm.CreateNew(nil); Files:=TStringList.Create; ProjectFiles:=TStringList.Create;
  try
    F.Caption:=LocalText('AI 修改 · 选择文件','AI Edit · Select files');
    F.SetBounds(0,0,520,360); F.Position:=poScreenCenter;
    Bar:=TPanel.Create(F); Bar.Parent:=F; Bar.Align:=alBottom; Bar.Height:=38;
    AddButton(LocalText('开始修改','Start edit'),mrOK); AddButton(LocalText('取消','Cancel'),mrCancel);
    if P<>nil then AddButton(LocalText('整个项目','Edit project'),mrAll);
    List:=TCheckListBox.Create(F); List.Parent:=F; List.Align:=alClient;
    if Assigned(Current) and not Current.ReadOnly then AddFile(Current.FileName,True);
    if Assigned(P) then for I:=0 to P.FileCount-1 do
      if P.Files[I].IsPartOfProject then AddProjectFile(P.Files[I].Filename);
    if (Base<>'') and DirectoryExists(Base) then CollectSourceFiles(Base);
    if Repair then Choice:=mrAll else Choice:=F.ShowModal;
    if not (Choice in [mrOK,mrAll]) then Exit;
    Job.WholeProject:=Choice=mrAll;
    if Job.WholeProject then for I:=0 to Files.Count-1 do List.Checked[I]:=ProjectFiles.IndexOf(Files[I])>=0;
    Job.Targets:=TJSONArray.Create;
    for I:=0 to Files.Count-1 do if List.Checked[I] then begin
      Path:=Files[I]; E:=SourceEditorManagerIntf.SourceEditorIntfWithFilename(Path);
      if E=nil then begin
        if LazarusIDE.DoOpenEditorFile(Path,-1,-1,OpnFlagsPlainFile)<>mrOK then Exit;
        E:=SourceEditorManagerIntf.SourceEditorIntfWithFilename(Path);
      end;
      if (E=nil) or E.ReadOnly then begin ShowMessage(LocalText('无法编辑文件：','Cannot edit file: ')+Path); Exit end;
      Job.Targets.Add(TJSONObject.Create(['path',Path]));
    end;
    for I:=0 to Job.Targets.Count-1 do begin
      Path:=Job.Targets.Objects[I].Strings['path'];
      E:=SourceEditorManagerIntf.SourceEditorIntfWithFilename(Path);
      if E=nil then raise Exception.Create(LocalText('文件未打开：','File is not open: ')+Path);
      Job.Targets.Objects[I].Add('source',E.SourceText);
    end;
    Result:=Job.Targets.Count>0;
    if not Result then ShowMessage(LocalText('请选择要修改的文件。','Select at least one file.'));
  finally ProjectFiles.Free; Files.Free; F.Free end;
end;

procedure CloseEditedDesigners(P: TLazProject; Targets, Edits: TJSONArray;
  const Editors: array of TSourceEditorInterface);
var I,N: Integer; U: TUnitInfo; E: TSourceEditorInterface; Path: string;
begin
  if not (P is TProject) then Exit;
  for I:=0 to Edits.Count-1 do begin
    N:=Edits.Objects[I].Integers['id']; E:=Editors[N]; Path:=E.FileName;
    if not SameText(ExtractFileExt(Path),'.lfm') or
      (Targets.Objects[N].Strings['source']=Edits.Objects[I].Strings['source']) then Continue;
    U:=TProject(P).UnitInfoWithFilename(ChangeFileExt(Path,'.pas'));
    if U=nil then U:=TProject(P).UnitInfoWithFilename(ChangeFileExt(Path,'.pp'));
    if (U=nil) or (U.Component=nil) then Continue;
    if U.Modified or UnitComponentIsUsed(U,False) then
      raise Exception.Create(LocalText('请先保存并关闭此窗体设计器，再应用修改：','Save and close this form designer before editing: ')+Path);
    if CloseUnitComponent(U,[])<>mrOK then
      raise Exception.Create(LocalText('无法关闭旧窗体设计器：','Could not close old form designer: ')+Path);
  end;
end;

procedure ApplyFileEdits(Job: TAIJob; Edits: TJSONArray);
var Changed: array of Boolean; Editors: array of TSourceEditorInterface;
    I,J,N: Integer; Original,CopyEditor: TSourceEditorInterface; OutputDir: string; O,Target: TJSONObject; E: TSourceEditorInterface; P: TLazProject; Replacement: string;
begin
  P:=LazarusIDE.ActiveProject;
  if ((P=nil) and (Job.ProjectFile<>'')) or ((P<>nil) and (P.ProjectInfoFile<>Job.ProjectFile)) then
    raise Exception.Create(LocalText('目标工程已改变。','The target project changed.'));
  SetLength(Changed,Job.Targets.Count); SetLength(Editors,Job.Targets.Count);
  for I:=0 to Edits.Count-1 do begin
    O:=Edits.Objects[I]; N:=O.Integers['id'];
    if (N<0) or (N>=Job.Targets.Count) or Changed[N] or
       (O.Find('source',jtString)=nil) then raise Exception.Create(LocalText('文件修改格式无效。','Invalid file edit.'));
    Changed[N]:=True; Target:=Job.Targets.Objects[N];
    E:=SourceEditorManagerIntf.SourceEditorIntfWithFilename(Target.Strings['path']);
    if (E=nil) or E.ReadOnly or (E.SourceText<>Target.Strings['source']) then
      raise Exception.Create(LocalText('目标文件已改变或关闭：','Target file changed or closed: ')+Target.Strings['path']);
    Editors[N]:=E;
  end;
  CloseEditedDesigners(P,Job.Targets,Edits,Editors);
  for I:=0 to Edits.Count-1 do begin
    O:=Edits.Objects[I]; E:=Editors[O.Integers['id']];
    if E.SourceText<>O.Strings['source'] then begin
      Replacement:=O.Strings['source'];
      // SynEdit supplies the terminal line ending when serializing its lines.
      if (Replacement<>'') and (Replacement[Length(Replacement)]=#10) then
        SetLength(Replacement,Length(Replacement)-1);
      if (Replacement<>'') and (Replacement[Length(Replacement)]=#13) then
        SetLength(Replacement,Length(Replacement)-1);
      N:=E.Lines.Count;
      if N=0 then E.ReplaceText(Point(1,1),Point(1,1),Replacement)
      else E.ReplaceText(Point(1,1),Point(Length(E.Lines[N-1])+1,N),Replacement);
    end;
  end;
  if Edits.Count=0 then Exit;

  OutputDir:=ProjectOutputDir(P);
  if OutputDir<>'' then
    for I:=SourceEditorManagerIntf.SourceEditorCount-1 downto 0 do begin
      CopyEditor:=SourceEditorManagerIntf.SourceEditors[I];
      if not FileIsInPath(CopyEditor.FileName,OutputDir) then Continue;
      for J:=0 to Job.Targets.Count-1 do begin
        Target:=Job.Targets.Objects[J];
        if CompareFilenames(CopyEditor.FileName,IncludeTrailingPathDelimiter(OutputDir)+
          ExtractFileName(Target.Strings['path']))<>0 then Continue;
        Original:=SourceEditorManagerIntf.SourceEditorIntfWithFilename(Target.Strings['path']);
        if (Original=nil) or (Original=CopyEditor) then Continue;
        if CopyEditor.Modified and (CopyEditor.SourceText<>Original.SourceText) then
          LazarusIDE.DoCloseEditorFile(CopyEditor,[cfSaveFirst])
        else LazarusIDE.DoCloseEditorFile(CopyEditor,[]);
        Break;
      end;
    end;
  E:=Editors[Edits.Objects[0].Integers['id']];
  SourceEditorManagerIntf.ActiveEditor:=E;
  if E.EditorControl.CanFocus then E.EditorControl.SetFocus;
end;

procedure TAssistant.QueueRepair(const Diagnostic: string);
begin
  if (LazarusIDE.ActiveProject=nil) or (RepairDiagnostic<>'') then Exit;
  RepairProject:=LazarusIDE.ActiveProject.ProjectInfoFile;
  RepairDiagnostic:=Diagnostic;
  Application.QueueAsyncCall(@StartRepair,0);
end;

procedure TAssistant.StartRepair(Data: PtrInt);
var Diagnostic: string;
begin
  Diagnostic:=RepairDiagnostic; RepairDiagnostic:='';
  if (LazarusIDE.ActiveProject<>nil) and (RepairProject=LazarusIDE.ActiveProject.ProjectInfoFile) then
    Open('modify',Diagnostic);
end;

procedure TAssistant.Open(const Mode: string; const Diagnostic: string);
var E: TSourceEditorInterface; Request: TJSONObject; A: TJSONArray;
    Path,Payload: string; Job: TAIJob; I: Integer; RequestID: TGUID; Params: TStrings;
begin
  E:=SourceEditorManagerIntf.ActiveEditor;
  if (Mode='explain') and ((E=nil) or (Trim(E.Selection)='')) then begin
    ShowMessage(LocalText('请先在源码编辑器中选中要解释的代码。','Select the code to explain in the source editor first.')); Exit
  end;
  if (Mode='generate') and ((E=nil) or E.ReadOnly) then begin
    ShowMessage(LocalText('请打开可编辑的源码文件。','Open a writable source file first.')); Exit
  end;
  if (Mode<>'explain') and (Diagnostic='') and (Trim(Prompt.Text)='') then begin Prompt.SetFocus; Exit end;
  if Mode<>'explain' then for I:=0 to Jobs.Count-1 do if TAIJob(Jobs[I]).Mode<>'explain' then begin
    ShowMessage(LocalText('上一项生成请求仍在进行中。','The previous generation request is still running.')); Exit
  end;
  Job:=TAIJob.Create;
  Request:=TJSONObject.Create(['mode',Mode,'language',EnvironmentOptions.LanguageID,'prompt',Prompt.Text]);
  try
    Job.IsRepair:=Diagnostic<>'';
    if Job.IsRepair then begin
      Request.Add('intent','repair');
      Request.Add('projectRoot',ExtractFileDir(LazarusIDE.ActiveProject.ProjectInfoFile));
      Request.Add('entry',TProject(LazarusIDE.ActiveProject).MainUnitInfo.Filename);
      Params:=TProject(LazarusIDE.ActiveProject).CompilerOptions.MakeCompilerParams([ccloAbsolutePaths]);
      A:=TJSONArray.Create;
      try
        for I:=0 to Params.Count-1 do A.Add(Params[I]);
        Request.Add('compilerArgs',A.AsJSON);
      finally A.Free; Params.Free end;
    end;
    if Diagnostic<>'' then Request.Strings['prompt']:=LocalText(
      '修复导致以下调试异常的工程根因，核对启动单元、窗体资源、组件声明与事件绑定。保留已有功能。','Repair the project root cause of this debugger exception. Check startup, form resources, component declarations and event bindings. Preserve existing behavior.')+LineEnding+Diagnostic;
    if Mode<>'explain' then begin
      CreateGUID(RequestID); Job.ProgressFile:=GetTempDir(False)+'freedelphi-'+GUIDToString(RequestID)+'.json'; Request.Add('progress',Job.ProgressFile);
      Job.Started:=GetTickCount64; Job.Phase:=LocalText('正在准备','Preparing');
    end;
    Job.Mode:=Mode; Job.Editor:=E; Job.TargetForm:=DesignerContext;
    if Assigned(LazarusIDE.ActiveProject) then Job.ProjectFile:=LazarusIDE.ActiveProject.ProjectInfoFile;
    Request.Add('designer',Job.TargetForm); Request.Add('knowledge',KnowledgeFile);
    if Mode='modify' then begin
      if not SelectEditTargets(Job,E,Diagnostic<>'') then Exit;
      if Job.WholeProject then Request.Add('scope','project');
      A:=TJSONArray.Create;
      try
        for I:=0 to Job.Targets.Count-1 do A.Add(TJSONObject.Create(['id',I,
          'file',ExtractRelativePath(ExtractFilePath(Job.ProjectFile),Job.Targets.Objects[I].Strings['path']),
          'source',Job.Targets.Objects[I].Strings['source']]));
        Request.Add('source',A.AsJSON);
      finally A.Free end;
    end else if Assigned(E) then begin
      Job.Filename:=E.FileName; Job.StartPos:=E.SelStart; Job.EndPos:=E.SelEnd;
      Request.Add('file',ExtractFileName(E.FileName)); Request.Add('selection',E.Selection);
      if Mode='generate' then Job.Source:=E.SourceText;
      if (Mode<>'explain') and (E.Selection='') then Request.Add('source',E.SourceText);
    end;
    A:=TJSONArray.Create;
    try for Path in Paths do A.Add(Path); Request.Add('attachments',A.AsJSON) finally A.Free end;
    Payload:=Request.AsJSON;
    Job.Child:=TProcess.Create(nil); Job.Output:=TStringStream.Create('');
    Job.Child.Executable:=ExtractFilePath(ParamStr(0))+'FreeDelphiAssistant';
    Job.Child.Options:=[poUsePipes]; Job.Child.Execute;
    Job.Child.Input.WriteBuffer(Payload[1],Length(Payload)); Job.Child.CloseInput;
    Jobs.Add(Job); Job:=nil; Poller.Enabled:=True;
    if Mode<>'explain' then StopButton.Enabled:=True;
  finally Request.Free; Job.Free end;
end;

procedure TAssistant.Finish(Job: TAIJob; Reply: TJSONObject);
var I: Integer; Found: Boolean; Code: string; E: TSourceEditorInterface;
begin
  if Reply.Find('error')<>nil then raise Exception.Create(Reply.Get('error',''));
  if Job.Mode='explain' then Exit;
  if Job.Mode='modify' then begin
    ApplyFileEdits(Job,Reply.Arrays['edits']);
    if Job.IsRepair then begin
      if Reply.Arrays['edits'].Count=0 then Status.Caption:=LocalText('源码无改动，请重新构建验证','No edits returned. Rebuild to verify.')
      else Status.Caption:=LocalText('修改已应用，待运行验证','Edits applied. Run to verify.');
    end;
    Exit
  end;
  if Job.Mode='design' then begin
    if (LazarusIDE.ActiveProject=nil) or (LazarusIDE.ActiveProject.ProjectInfoFile<>Job.ProjectFile)
       or (DesignerContext<>Job.TargetForm) then
      raise Exception.Create(LocalText('目标工程或窗体已改变，请重新生成。','The target project or form changed. Generate again.'));
    ApplyDesign(Reply.Strings['design']);
    E:=SourceEditorManagerIntf.ActiveEditor;
    if Assigned(E) then LazarusIDE.DoShowDesignerFormOfSrc(E);
    Exit
  end;
  Code:=Reply.Strings['insert']; Found:=False;
  for I:=0 to SourceEditorManagerIntf.SourceEditorCount-1 do
    if SourceEditorManagerIntf.SourceEditors[I]=Job.Editor then begin Found:=True; Break end;
  E:=Job.Editor;
  if Found and (E.FileName=Job.Filename) and not E.ReadOnly and (E.SourceText=Job.Source) then begin
    SourceEditorManagerIntf.ActiveEditor:=E;
    E.SelStart:=Job.StartPos; E.SelEnd:=Job.EndPos; E.Selection:=Code;
    if E.EditorControl.CanFocus then E.EditorControl.SetFocus;
  end else begin
    LazarusIDE.DoNewEditorFile(FileDescriptorText,'',Code,[nfOpenInEditor,nfIsNotPartOfProject]);
    ShowMessage(LocalText('目标源码已更改，生成结果已放入新的编辑器标签。','The source changed. Generated code is in a new editor tab.'));
  end;
end;

procedure TAssistant.Stop(Sender: TObject);
var I: Integer; Job: TAIJob;
begin
  for I:=Jobs.Count-1 downto 0 do begin
    Job:=TAIJob(Jobs[I]);
    if Job.Mode='explain' then Continue;
    Jobs.Delete(I); Job.Free;
    StopButton.Enabled:=False; Status.Caption:=LocalText('已停止','Stopped'); Break;
  end;
end;

procedure TAssistant.UpdateProgress(Job: TAIJob);
var S: TStringList; D,O: TJSONObject; Snapshot,Content: string;
    Items: TJSONArray; Box: TPanel;
begin
  S:=TStringList.Create;
  try
    if FileExists(Job.ProgressFile) then S.LoadFromFile(Job.ProgressFile);
    Snapshot:=S.Text;
    if (Trim(Snapshot)<>'') and (Snapshot<>Job.LastSnapshot) then begin
      D:=GetJSON(Snapshot) as TJSONObject;
      try
        Job.LastSnapshot:=Snapshot; Job.Phase:=D.Get('status',''); Content:=D.Get('preview','');
        if (Content<>'') and not Job.WholeProject then begin
          if Job.Preview=nil then begin
            Job.Preview:=TForm.CreateNew(nil); Job.Preview.Caption:=LocalText('AI 生成预览','AI generation preview');
            Job.Preview.SetBounds(MainIDEBar.Left+40,MainIDEBar.Top+MainIDEBar.Height+12,540,300);
            if Job.Mode='design' then Job.Preview.AutoScroll:=True
            else begin
              Job.PreviewText:=TMemo.Create(Job.Preview); Job.PreviewText.Parent:=Job.Preview;
              Job.PreviewText.Align:=alClient; Job.PreviewText.ReadOnly:=True; Job.PreviewText.ScrollBars:=ssAutoBoth;
            end;
            Job.Preview.Show;
          end;
          if Job.Mode='design' then begin
            Items:=GetJSON(Content) as TJSONArray;
            try
              while Job.PreviewCount<Items.Count do begin
                O:=Items.Objects[Job.PreviewCount]; Inc(Job.PreviewCount);
                Box:=TPanel.Create(Job.Preview); Box.Parent:=Job.Preview;
                Box.SetBounds(EnsureRange(O.Get('x',0),0,32000),EnsureRange(O.Get('y',0),0,32000),
                  EnsureRange(O.Get('width',80),1,32000),EnsureRange(O.Get('height',24),1,32000));
                Box.Caption:=O.Get('caption',''); Box.Hint:=O.Get('type',''); Box.ShowHint:=True;
                if Box.Caption='' then Box.Caption:=Box.Hint;
              end;
            finally Items.Free end;
          end else if Job.PreviewText.Text<>Content then Job.PreviewText.Text:=Content;
        end;
      finally D.Free end;
    end;
  finally S.Free end;
  Status.Caption:=Job.Phase+' · '+IntToStr((GetTickCount64-Job.Started) div 1000)+' s  ';
end;

procedure TAssistant.Poll(Sender: TObject);
var I,N,Available: Integer; Job: TAIJob; Buffer: array[0..8191] of Byte; Reply: TJSONObject;
    Running: Boolean;
begin
  Poller.Enabled:=False;
  try
    for I:=Jobs.Count-1 downto 0 do begin
      Job:=TAIJob(Jobs[I]); Running:=Job.Child.Running;
      repeat
        Available:=Job.Child.Output.NumBytesAvailable;
        if Available<=0 then Break;
        N:=Job.Child.Output.Read(Buffer,Min(Available,SizeOf(Buffer)));
        if N<=0 then Break;
        Job.Output.WriteBuffer(Buffer,N);
      until False;
      if Running then begin
        if Job.Mode<>'explain' then UpdateProgress(Job);
        Continue;
      end;
      Jobs.Delete(I);
      if Job.Mode<>'explain' then begin StopButton.Enabled:=False; FreeAndNil(Job.Preview); Status.Caption:=LocalText('已完成','Completed') end;
      try
        if Job.Child.ExitStatus<>0 then raise Exception.Create(LocalText('AI 助手异常退出。','AI helper exited unexpectedly.'));
        Reply:=GetJSON(Job.Output.DataString) as TJSONObject;
        try Finish(Job,Reply) finally Reply.Free end;
      except on Err:Exception do begin Status.Caption:=LocalText('请求失败','Request failed'); ShowMessage(Err.Message) end end;
      Job.Free;
    end;
  finally Poller.Enabled:=Jobs.Count>0 end;
end;
procedure TAssistant.Modify(Sender: TObject); begin Open('modify') end;
procedure TAssistant.Design(Sender: TObject); begin Open('design') end;
procedure TAssistant.Generate(Sender: TObject); begin Open('generate') end;
procedure TAssistant.Explain(Sender: TObject); begin Open('explain') end;
procedure InstallAIMenu;
begin
  AIKnowledgeIndex:=TComponentKnowledge.Create;
  Assistant := TAssistant.Create; Assistant.Build;
  ProjectRepairCaption:=LocalText('AI 修复整个项目','AI Repair Project');
  OnProjectRepair:=@Assistant.QueueRepair;
  RegisterIDEMenuCommand(itmOptionsDialogs,'FreeDelphiDesign',LocalText('AI · 窗体设计','AI · Design Form'),@Assistant.Design);
  RegisterIDEMenuCommand(itmOptionsDialogs,'FreeDelphiGenerate',LocalText('AI · 生成代码','AI · Generate Code'),@Assistant.Generate);
  RegisterIDEMenuCommand(itmOptionsDialogs,'FreeDelphiExplain',LocalText('AI · 解释代码','AI · Explain Code'),@Assistant.Explain);
end;
initialization
  RegisterIDEOptionsEditor(GroupEnvironment,TAIOptions,GetFreeIDEOptionsIndex(GroupEnvironment,900));
finalization
  OnProjectRepair:=nil; Assistant.Free; AIKnowledgeIndex.Free;
end.
