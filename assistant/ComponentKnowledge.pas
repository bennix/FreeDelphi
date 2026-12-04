unit ComponentKnowledge;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, ExtCtrls, FPJSON, ComponentReg;

type
  TComponentKnowledge = class
  private
    Timer: TTimer;
    ClassesToIndex, Watched, SourceFiles: TStringList;
    Data: TJSONObject;
    Position, PaletteStamp: Integer;
    Working, Pending: Boolean;
    procedure Tick(Sender: TObject);
    procedure BeginIndex;
    procedure IndexClass(C: TClass);
    procedure Watch(const Filename: string);
    function FilesChanged: Boolean;
    procedure Publish;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Refresh;
    function Status: string;
  end;
function KnowledgeFile: string;
var AIKnowledgeIndex: TComponentKnowledge;
implementation
uses LazConf, LazIDEIntf, Controls, TypInfo, CodeToolManager, CodeCache,
  CodeTree, PascalParserTool, Forms, EnvironmentOpts;

function KnowledgeFile: string;
begin Result:=IncludeTrailingPathDelimiter(GetPrimaryConfigPath)+'component-knowledge.json' end;
function ClassID(C: TClass): string;
begin if C=nil then Exit(''); Result:=C.UnitName+'/'+C.ClassName end;

constructor TComponentKnowledge.Create;
begin
  inherited Create;
  ClassesToIndex:=TStringList.Create; Watched:=TStringList.Create; SourceFiles:=TStringList.Create;
  Watched.Sorted:=True; ClassesToIndex.Sorted:=True;
  Timer:=TTimer.Create(nil); Timer.Enabled:=False; Timer.Interval:=1000;
  Timer.OnTimer:=@Tick; Pending:=True; Timer.Enabled:=True;
end;
destructor TComponentKnowledge.Destroy;
begin Timer.Free; Data.Free; ClassesToIndex.Free; Watched.Free; SourceFiles.Free; inherited end;

procedure TComponentKnowledge.Refresh;
begin Pending:=True; Timer.Interval:=100 end;

procedure TComponentKnowledge.Watch(const Filename: string);
begin
  if (Filename<>'') and (Watched.IndexOf(Filename)<0) then
    Watched.AddObject(Filename,TObject(PtrInt(FileAge(Filename))));
end;
function TComponentKnowledge.FilesChanged: Boolean;
var I: Integer;
begin
  for I:=0 to Watched.Count-1 do
    if FileAge(Watched[I])<>PtrInt(Watched.Objects[I]) then Exit(True);
  Result:=False;
end;
procedure TComponentKnowledge.BeginIndex;
var I: Integer; C: TClass;
  procedure AddClass(K: TClass);
  begin
    while (K<>nil) and (ClassesToIndex.IndexOf(ClassID(K))<0) do begin
      ClassesToIndex.AddObject(ClassID(K),TObject(K)); K:=K.ClassParent;
    end;
  end;
begin
  ClassesToIndex.Clear; Watched.Clear; SourceFiles.Clear; FreeAndNil(Data); Data:=TJSONObject.Create;
  PaletteStamp:=IDEComponentPalette.ChangeStamp;
  for I:=0 to IDEComponentPalette.Comps.Count-1 do begin
    C:=IDEComponentPalette.Comps[I].ComponentClass; AddClass(C);
  end;
  AddClass(TForm); Position:=0; Pending:=False; Working:=True; Timer.Interval:=35;
end;

procedure TComponentKnowledge.IndexClass(C: TClass);
var Info: TJSONObject; P: PPropList; I,N: Integer; Reg: TRegisteredComponent;
    Props,PublicMembers: TJSONArray; F,S: string; Code: TCodeBuffer; Tool: TCodeTool;
    Node,Section,Member: TCodeTreeNode;
const Attr=[phpWithStart,phpWithParameterNames,phpWithVarModifiers,phpWithDefaultValues,phpWithResultType];
begin
  Info:=TJSONObject.Create; Data.Add(ClassID(C),Info);
  Info.Add('parent',ClassID(C.ClassParent));
  Reg:=IDEComponentPalette.FindRegComponent(C);
  Info.Add('installed',Reg<>nil);
  Info.Add('visual',Assigned(Reg) and C.InheritsFrom(TControl) and Reg.CanBeCreatedInDesigner);
  if Assigned(Reg) then Info.Add('page',Reg.OrigPageName);
  Props:=TJSONArray.Create; Info.Add('published',Props);
  P:=nil; N:=GetPropList(C,P);
  try for I:=0 to N-1 do begin
    S:=P^[I]^.Name+': '+P^[I]^.PropType^.Name;
    if P^[I]^.SetProc=nil then S:=S+' (read only)';
    Props.Add(S);
  end finally if P<>nil then FreeMem(P) end;
  PublicMembers:=TJSONArray.Create; Info.Add('api',PublicMembers);
  if C.UnitName='' then Exit;
  I:=SourceFiles.IndexOfName(C.UnitName);
  if I<0 then begin
    F:=LazarusIDE.FindUnitFile(C.UnitName+'.pas',LazarusIDE);
    SourceFiles.Add(C.UnitName+'='+F);
  end else F:=SourceFiles.ValueFromIndex[I];
  if (F='') or not FileExists(F) then Exit;
  Watch(F);
  Code:=CodeToolBoss.LoadFile(F,True,False);
  if not CodeToolBoss.Explore(Code,Tool,False,True) then Exit;
  for I:=0 to Tool.Scanner.LinkCount-1 do
    if Tool.Scanner.Links[I].Code is TCodeBuffer then Watch(TCodeBuffer(Tool.Scanner.Links[I].Code).Filename);
  Node:=Tool.FindClassNodeInInterface(C.ClassName,True,False,False);
  if Node=nil then Exit;
  Section:=Node.FirstChild;
  while Section<>nil do begin
    if Section.Desc in [ctnClassPublic,ctnClassPublished] then begin
      Member:=Section.FirstChild;
      while Member<>nil do begin
        case Member.Desc of
          ctnProcedure: PublicMembers.Add(Tool.ExtractProcHead(Member,Attr));
          ctnProperty: PublicMembers.Add(Tool.ExtractProperty(Member,Attr));
        end;
        Member:=Member.NextBrother;
      end;
    end;
    Section:=Section.NextBrother;
  end;
end;
procedure TComponentKnowledge.Publish;
var Temp: string; Stream: TFileStream; S: string;
begin
  Temp:=KnowledgeFile+'.'+IntToStr(GetProcessID)+'.tmp';
  S:=Data.AsJSON; Stream:=TFileStream.Create(Temp,fmCreate);
  try Stream.WriteBuffer(S[1],Length(S)) finally Stream.Free end;
  if not RenameFile(Temp,KnowledgeFile) then RaiseLastOSError;
  FreeAndNil(Data); Working:=False; Timer.Interval:=3000;
end;
procedure TComponentKnowledge.Tick(Sender: TObject);
var StopAt: QWord;
begin
  if (IDEComponentPalette=nil) or (LazarusIDE=nil) or not LazarusIDE.IDEStarted then Exit;
  Timer.Enabled:=False;
  try
    if not Working then begin
      if not (Pending or (PaletteStamp<>IDEComponentPalette.ChangeStamp) or FilesChanged) then Exit;
      BeginIndex;
    end;
    StopAt:=GetTickCount64+12;
    while Position<ClassesToIndex.Count do begin
      try IndexClass(TClass(ClassesToIndex.Objects[Position]))
      except on E: Exception do WriteLn(StdErr,'FreeDelphi component index: ',ClassesToIndex[Position],': ',E.Message) end;
      Inc(Position); if GetTickCount64>=StopAt then Break;
    end;
    if Position=ClassesToIndex.Count then Publish;
  finally Timer.Enabled:=True end;
end;
function TComponentKnowledge.Status: string;
var Zh: Boolean;
begin
  Zh:=Pos('zh',EnvironmentOptions.LanguageID)=1;
  if Working then begin
    if Zh then Result:='正在更新 ' else Result:='Updating ';
    Exit(Result+IntToStr(Position)+' / '+IntToStr(ClassesToIndex.Count));
  end;
  if Zh then Result:='最近更新   ' else Result:='Last updated   ';
  if FileExists(KnowledgeFile) then Result:=Result+DateTimeToStr(FileDateToDateTime(FileAge(KnowledgeFile)))
  else if Zh then Result:='等待首次更新' else Result:='Waiting for initial update';
end;
end.
