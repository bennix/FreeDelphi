"""Apply FreeDelphi branding to the pinned upstream IDE before compilation."""
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
# Change the product name in UI prose while retaining links, paths, macros,
# Pascal identifiers and the proper names of upstream libraries and authors.
name = re.compile(r"(?<![\w./$(&])Lazarus(?![\w./]| (?:Component Library|Team|Project Homepage|Project Team))")
def branded(text):
    return name.sub("FreeDelphi", text)

def update(path, transform):
    old = path.read_text()
    new = transform(old)
    if new != old:
        path.write_text(new)

for file in ("ide/lazarusidestrconsts.pas", "ide/lazarus.pp", "ide/aboutfrm.pas",
             "ide/splash.lfm", "ide/aboutfrm.lfm"):
    update(root / file, lambda text: re.sub(r"'[^'\n]*'", lambda m: branded(m[0]), text))
for path in (root / "languages").glob("lazaruside*.po"):
    update(path, lambda text: re.sub(r'^(?:msgid |msgstr )?".*"$',
                                      lambda m: branded(m[0]), text, flags=re.M))

def install_assistant(text):
    if "uses FreeDelphiAI;" in text:
        return text
    return text.replace("\nimplementation\n", "\nimplementation\nuses FreeDelphiAI;\n", 1).replace(
        "  SetupToolsMenu;\n  SetupWindowsMenu;", "  SetupToolsMenu;\n  InstallAIMenu;\n  SetupWindowsMenu;", 1)
update(root / "ide/main.pp", install_assistant)

# MainIDEBar fixes its own window height to the palette. Include the AI rows.
def reserve_ai_height(text):
    if "FindComponent('FreeDelphiAIBar')" in text:
        return text
    marker = "        Inc(ANewHeight, CalcNonClientHeight);"
    return text.replace(marker, """        if FindComponent('FreeDelphiAIBar') is TControl then
          Inc(ANewHeight, TControl(FindComponent('FreeDelphiAIBar')).Height);
""" + marker)
update(root / "ide/mainbar.pas", reserve_ai_height)

def close_build_messages_on_run(text):
    for marker in ("  Result := DoCallRunWithoutDebugInit(Handled);",
                   "  Result := DebugBoss.StartDebugging;"):
        before = "  if Assigned(MessagesView) then MessagesView.Hide;\n"
        if before + marker not in text:
            text = text.replace(marker, before + marker, 1)
    return text
update(root / "ide/main.pp", close_build_messages_on_run)

# macOS native keymaps share the Apple scheme. Keep the original shortcut as an alternate.
def completion_shortcut(text):
    text = text.replace("ecIdentCompletion:     SetSingle(VK_SPACE,[ssCtrl]);",
                        "ecIdentCompletion:     SetSingle(VK_I,[ssMeta],VK_SPACE,[ssCtrl]);")
    text = text.replace("ecIdentCompletion:     SetSingle(VK_SPACE,[XCtrl]);",
                        "ecIdentCompletion:     SetSingle(VK_I,[ssMeta],VK_SPACE,[XCtrl]);")
    return text.replace("ecBlockIndent:         SetCombo(VK_I,[XCtrl],VK_UNKNOWN,[], VK_K,[XCtrl],VK_I,[]);",
                        "ecBlockIndent:         SetCombo(VK_K,[XCtrl],VK_I,[]);")
update(root / "ide/keymapping.pp", completion_shortcut)

def language_picker(text):
    if "界面语言 / Language" in text:
        return text
    text = text.replace("lblLanguage.Caption := dlgEnvLanguage;", "lblLanguage.Caption := '界面语言 / Language';")
    text = text.replace("if LangID<>'' then", "if (LangID<>'') and not SameText(LangID,'en') and not SameText(LangID,'zh_CN') then")
    text = text.replace("  LanguageComboBox.Items.Assign(sl);",
                        "  sl.Insert(0,'English');\n  sl.Insert(0,'简体中文');\n  LanguageComboBox.Items.Assign(sl);")
    text = text.replace("  if LangID <> '' then", "  if SameText(LangID,'en') then Exit('English');\n"
                        "  if SameText(LangID,'zh_CN') then Exit('简体中文');\n  if LangID <> '' then")
    text = text.replace("  for i := 0 to LazarusTranslations.Count-1 do",
                        "  if ACaption='English' then Exit('en');\n  if ACaption='简体中文' then Exit('zh_CN');\n"
                        "  for i := 0 to LazarusTranslations.Count-1 do")
    return text
update(root / "ide/frames/desktop_options.pas", language_picker)

# Cocoa schedules this resize after the control may have been destroyed.
def cancel_stale_resize(text):
    if "class(TComponent)" in text:
        return text
    text = text.replace("TASyncLCLControlAdjustSizer = class\n", "TASyncLCLControlAdjustSizer = class(TComponent)\n")
    text = text.replace("    procedure adjustSize(control:", """    destructor Destroy; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure adjustSize(control:""", 1)
    text = text.replace("  _control.AdjustSize;", "  if Assigned(_control) then _control.AdjustSize;")
    text = text.replace("  _control:= control;", """  if _control <> control then begin
    if Assigned(_control) then _control.RemoveFreeNotification(Self);
    _control := control;
    control.FreeNotification(Self);
  end;""")
    text = text.replace("initialization\n", """procedure TASyncLCLControlAdjustSizer.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent,Operation);
  if (Operation=opRemove) and (AComponent=_control) then _control:=nil;
end;

destructor TASyncLCLControlAdjustSizer.Destroy;
begin
  if Assigned(Application) then Application.RemoveAsyncCalls(Self);
  inherited Destroy;
end;

initialization
""")
    return text.replace("TASyncLCLControlAdjustSizer.Create;", "TASyncLCLControlAdjustSizer.Create(nil);")
update(root / "lcl/interfaces/cocoa/cocoawsscrollers.pas", cancel_stale_resize)

def project_startup(text):
    if 'ProjInspMenuStartup' in text:
        return text
    text = text.replace('  // items popupmenu: files','  ProjInspMenuStartup: TIDEMenuCommand;\n  // items popupmenu: files',1)
    text = text.replace('    procedure ItemsPopupMenuPopup(', '    procedure SetStartupClick(Sender: TObject);\n    procedure ItemsPopupMenuPopup(',1)
    text = text.replace('  ProjInspMenuOpen:=Register',"""  ProjInspMenuStartup:=RegisterIDEMenuCommand(AParent,'FreeDelphiStartup','Set as Startup Program');
  ProjInspMenuOpen:=Register""",1)
    text = text.replace('procedure TProjectInspectorForm.ItemsPopupMenuPopup(', """function IsStartupCandidate(Item: TObject): Boolean;
var U: TUnitInfo; Code: TCodeBuffer;
begin
  Result:=False;
  if not (Item is TUnitInfo) then Exit;
  U:=TUnitInfo(Item);
  if not U.IsPartOfProject or not FilenameIsPascalSource(U.Filename) then Exit;
  Code:=U.Source;
  if Code=nil then Code:=CodeToolBoss.LoadFile(U.Filename,False,False);
  Result:=CodeToolBoss.GetSourceType(Code,False)='PROGRAM';
end;

procedure TProjectInspectorForm.SetStartupClick(Sender: TObject);
var Data: TPENodeData; Item: TObject;
begin
  if not GetNodeDataItem(ItemsTreeView.Selected,Data,Item) then Exit;
  if Data.Removed or not IsStartupCandidate(Item) then Exit;
  LazProject.MainUnitID:=LazProject.IndexOf(TUnitInfo(Item));
  LazProject.Modified:=True;
  ItemsTreeView.Invalidate;
end;

procedure TProjectInspectorForm.ItemsPopupMenuPopup(""",1)
    text = text.replace('  OnlyFilesNodeSelected:=',"""  if Pos('zh',EnvironmentOptions.LanguageID)=1 then ProjInspMenuStartup.Caption:='设为主启动程序'
  else ProjInspMenuStartup.Caption:='Set as Startup Program';
  SetItem(ProjInspMenuStartup,@SetStartupClick,(ItemsTreeView.SelectionCount=1)
    and GetNodeDataItem(ItemsTreeView.Selected,NodeData,Item) and not NodeData.Removed
    and IsStartupCandidate(Item),Item<>LazProject.MainUnitInfo);
  OnlyFilesNodeSelected:=""",1)
    return text.replace('  if Stage=cdPostPaint then begin',"""  if Stage=cdPrePaint then begin
    NodeData:=GetNodeData(Node);
    if Assigned(LazProject) and Assigned(LazProject.MainUnitInfo) and
      (GetNodeItem(NodeData)=LazProject.MainUnitInfo) then
      Sender.Canvas.Font.Style:=Sender.Canvas.Font.Style+[fsBold]
    else Sender.Canvas.Font.Style:=Sender.Canvas.Font.Style-[fsBold];
  end;
  if Stage=cdPostPaint then begin""",1)
update(root / "ide/projectinspector.pas", project_startup)

# The saved unit list can omit external files that precede the selected entry.
def persist_startup_index(text):
    old = "  FXMLConfig.SetDeleteValue(Path+'General/MainUnit/Value', MainUnitID ,0);"
    if old not in text:
        return text
    return text.replace(old, "").replace(
        "      Units[i].SaveToXMLConfig(FXMLConfig,",
        """      if (Path=ProjOptionsPath) and (i=MainUnitID) then
        FXMLConfig.SetDeleteValue(Path+'General/MainUnit/Value',SaveUnitCount,0);
      Units[i].SaveToXMLConfig(FXMLConfig,""",1)
update(root / "ide/packages/ideproject/project.pp", persist_startup_index)

def exception_repair(text):
    text = text.replace("Classes, math, Forms,", "Classes, math, Controls, Forms,")
    if "OnProjectRepair" in text:
        return text
    text = text.replace("    btnBreak: TBitBtn;", "    btnRepair: TBitBtn;\n    btnBreak: TBitBtn;")
    text = text.replace("function ExecuteExceptionDialog", """var
  OnProjectRepair: procedure(const Diagnostic: string) of object;
  ProjectRepairCaption: string;

function ExecuteExceptionDialog""", 1)
    text = text.replace("  btnBreak.Caption :=", """  btnRepair.Caption := ProjectRepairCaption;
  btnRepair.Visible := Assigned(OnProjectRepair);
  btnBreak.Caption :=""")
    return text.replace("  IgnoreException := cbIgnoreExceptionType.Checked;", """  if (Result=mrRetry) and Assigned(OnProjectRepair) then begin
    IgnoreException:=False;
    Result:=mrOK;
    OnProjectRepair(AMessage);
  end else IgnoreException := cbIgnoreExceptionType.Checked;""")
update(root / "ide/packages/idedebugger/exceptiondlg.pas", exception_repair)

def repair_button(text):
    if "object btnRepair:" in text:
        return text
    return text.replace("  object btnBreak:", """  object btnRepair: TBitBtn
    AnchorSideTop.Control = btnBreak
    AnchorSideRight.Control = btnBreak
    Anchors = [akTop, akRight]
    AutoSize = True
    BorderSpacing.Around = 6
    Caption = 'AI Repair Project'
    ModalResult = 4
  end
  object btnBreak:""")
update(root / "ide/packages/idedebugger/exceptiondlg.lfm", repair_button)

def recompile_stale_form(text):
    if 'function StaleCompiledForm' in text:
        return text
    marker = '  function EditorUnitInfoModified(AnUnitInfo: TUnitInfo): boolean;'
    check = """  function StaleCompiledForm: string;
  var U: TUnitInfo; OutDir, Source, Cached: string; A,B: TMemoryStream;
  begin
    Result:='';
    OutDir:=AProject.CompilerOptions.GetUnitOutputDirectory(False);
    if OutDir='' then Exit;
    U:=AProject.FirstPartOfProject;
    while U<>nil do begin
      if not U.IsVirtual and FilenameIsPascalUnit(U.Filename) then begin
        Source:=ChangeFileExt(U.Filename,'.lfm');
        Cached:=AppendPathDelim(OutDir)+ExtractFileName(Source);
        if (CompareFilenames(Source,Cached)<>0) and FileExistsUTF8(Source)
          and FileExistsUTF8(Cached) then begin
          A:=TMemoryStream.Create; B:=TMemoryStream.Create;
          try
            A.LoadFromFile(Source); B.LoadFromFile(Cached);
            if (A.Size<>B.Size) or ((A.Size>0) and not CompareMem(A.Memory,B.Memory,A.Size)) then Exit(Source);
          finally B.Free; A.Free end;
        end;
      end;
      U:=U.NextPartOfProject;
    end;
  end;

"""
    text = text.replace(marker, check + marker, 1)
    marker = "  // get main source filename\n  if not AProject.IsVirtual"
    return text.replace(marker, """  LFMFilename:=StaleCompiledForm;
  if LFMFilename<>'' then begin
    NeedBuildAllFlag:=True;
    Note+='Rebuild changed form resource: '+LFMFilename+LineEnding;
    Exit(mrYes);
  end;

""" + marker, 1)
update(root / "ide/buildmanager.pas", recompile_stale_form)

# A resource opened as text cannot itself own a designer resource.
def prevent_resource_self_reference(text):
    marker = "procedure TUnitInfo.SetHasResources(AValue: boolean);\nbegin\n  if AValue then"
    return text.replace(marker, marker.replace("  if AValue then", """  if SameText(ExtractFileExt(Filename),'.lfm') or SameText(ExtractFileExt(Filename),'.dfm') then
    AValue:=False;
  if AValue then"""))
update(root / "ide/packages/ideproject/project.pp", prevent_resource_self_reference)

# Runtime sources in Application Support have a space in their absolute path.
update(root / "ide/buildmanager.pas", lambda text: text.replace(
    "'-Fr'+CodeToolBoss.DefinePool.EnglishErrorMsgFilename;",
    "'-Fr\"'+CodeToolBoss.DefinePool.EnglishErrorMsgFilename+'\"';"))

# Component frames encode the type tag in one byte. FPC on arm64 uses a
# four-byte TValueType, so initialize its upper bytes before peeking the tag.
update(root / "lcl/lresources.pp", lambda text: text.replace(
    "  FQueue.Top(vt,1);\n  case vt of",
    "  vt:=vaNull;\n  FQueue.Top(vt,SizeOf(Byte));\n  case vt of"))

# The stream overload has no destination pointer; write the queued source bytes.
update(root / "components/lazutils/dynqueue.pas", lambda text: text.replace(
    "TransferredCount:=AStream.Write(Dest^,CurCount);",
    "TransferredCount:=AStream.Write(Source^,CurCount);"))

# Extended tab sheets live in a TTabControl container; only the internal
# notebook's native pages have an NSTabView parent.
def cocoa_page_parent(text):
    text = text.replace("    tabview := TCocoaTabControl(AWinControl.Parent.Handle);\n    tabview.setAllowsTruncatedLabels(false);",
        """    if NSObject(AWinControl.Parent.Handle).isKindOfClass(TCocoaTabControl.classClass) then
      tabview := TCocoaTabControl(AWinControl.Parent.Handle)
    else
      tabview := nil;
    if tabview <> nil then tabview.setAllowsTruncatedLabels(false);""")
    text = text.replace("    UpdateTabAndArrowVisibility( TCocoaTabControl(AWinControl.Parent.Handle) );",
                        "    if TCocoaTabPageView(AWinControl.Handle).tabView <> nil then\n"
                        "      UpdateTabAndArrowVisibility(TCocoaTabPageView(AWinControl.Handle).tabView);")
    text = text.replace("  i := TCocoaTabControl(ATabControl.Handle).exttabIndexOfTabViewItem(tb.tabPage);",
                        "  if tb.tabView = nil then Exit;\n  i := tb.tabView.exttabIndexOfTabViewItem(tb.tabPage);")
    text = text.replace("  TCocoaTabControl(ATabControl.Handle).extselectTabViewItemAtIndex(i);",
                        "  tb.tabView.extselectTabViewItemAtIndex(i);")
    return text.replace("  ndx := tv.tabView.exttabIndexOfTabViewItem(tv.tabPage);",
                        "  if tv.tabView <> nil then\n    ndx := tv.tabView.exttabIndexOfTabViewItem(tv.tabPage)\n  else ndx := -1;")
update(root / "lcl/interfaces/cocoa/cocoawscomctrls.pas", cocoa_page_parent)

# A raw PNG starts with bytes that look like a very large Pascal string length.
# Probe the optional DBImage extension header before allocating or reading it.
def safe_dbimage_header(text):
    old = """    procedure ReadImageHeader;
    begin
      CurPos := s.Position;
      try
        GraphExt := s.ReadAnsiString;
      except
        s.Position := CurPos;
        GraphExt := '';
      end;
      GraphExtToClass;"""
    new = """    procedure ReadImageHeader;
    var
      ExtLen: LongInt;
    begin
      CurPos := s.Position;
      GraphExt := '';
      if s.Read(ExtLen, SizeOf(ExtLen)) = SizeOf(ExtLen) then
        if (ExtLen > 0) and (ExtLen <= s.Size - s.Position) then
        begin
          SetLength(GraphExt, ExtLen);
          if s.Read(GraphExt[1], ExtLen) <> ExtLen then GraphExt := '';
        end;
      GraphExtToClass;"""
    return text.replace(old, new)
update(root / "lcl/include/dbimage.inc", safe_dbimage_header)
