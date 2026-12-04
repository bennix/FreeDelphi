program EditorTools;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, Menus, Dialogs, SynEdit,
  SynGutterBase, SynGutter, SynGutterLineNumber, SynGutterMarks, SynGutterChanges,
  SynGutterCodeFolding, SynHighlighterPas, SynExportHTML, SynMacroRecorder,
  SynEditKeyCmds, SynPluginSyncroEdit, SynPopupMenu;

type
  TWorkshop = class(TForm)
  private
    Editor: TSynEdit;
    Recorder: TSynMacroRecorder;
    Exporter: TSynExporterHTML;
    Parts: TSynGutterPartList;
    GutterMenu: TMenuItem;
    procedure Command(Sender: TObject);
    procedure TogglePart(Sender: TObject);
    procedure AddPart(Kind: TSynGutterPartBaseClass; const Title: string);
    procedure ExportHTML(const Filename: string);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Check;
  end;

procedure TWorkshop.AddPart(Kind: TSynGutterPartBaseClass; const Title: string);
var Item: TMenuItem; Part: TSynGutterPartBase;
begin
  Part := Parts.ByClass[Kind,0];
  Item := TMenuItem.Create(Self);
  Item.Caption := Title;
  Item.Checked := Part.Visible;
  Item.Tag := Parts.IndexOf(Part);
  Item.OnClick := @TogglePart;
  GutterMenu.Add(Item);
end;

procedure TWorkshop.TogglePart(Sender: TObject);
var Item: TMenuItem;
begin
  Item := Sender as TMenuItem;
  Item.Checked := not Item.Checked;
  Parts[Item.Tag].Visible := Item.Checked;
end;

procedure TWorkshop.ExportHTML(const Filename: string);
begin
  Exporter.Highlighter := Editor.Highlighter;
  Exporter.ExportAll(Editor.Lines);
  Exporter.SaveToFile(Filename);
end;

procedure TWorkshop.Command(Sender: TObject);
var Save: TSaveDialog;
begin
  case TMenuItem(Sender).Tag of
    0: Recorder.RecordMacro(Editor);
    1: Recorder.Stop;
    2: Recorder.PlaybackMacro(Editor);
    3: Editor.CommandProcessor(ecSynPSyncroEdStart,'',nil);
    4: begin
      Save := TSaveDialog.Create(Self);
      try
        Save.DefaultExt := 'html'; Save.Filter := 'HTML|*.html';
        if Save.Execute then ExportHTML(Save.FileName);
      finally Save.Free end;
    end;
  end;
end;

constructor TWorkshop.Create(AOwner: TComponent);
const Titles: array[0..4] of string = ('Record macro','Stop recording','Replay macro',
  'Edit matching words in selection','Export highlighted HTML');
var Bar: TMainMenu; Tools, Item: TMenuItem; I: Integer;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Editor tools';
  SetBounds(100,100,700,420);
  Editor := TSynEdit.Create(Self); Editor.Parent := Self; Editor.Align := alClient;
  Editor.Highlighter := TSynPasSyn.Create(Self);
  Editor.Text := 'begin'+LineEnding+'  value := value + 1;'+LineEnding+'end.';
  Editor.PopupMenu := TSynPopupMenu.Create(Self);
  Recorder := TSynMacroRecorder.Create(Self); Recorder.Editor := Editor;
  TSynPluginSyncroEdit.Create(Self).Editor := Editor;
  Exporter := TSynExporterHTML.Create(Self);
  Bar := TMainMenu.Create(Self); Menu := Bar;
  Tools := TMenuItem.Create(Self); Tools.Caption := 'Editor'; Bar.Items.Add(Tools);
  for I := Low(Titles) to High(Titles) do begin
    Item := TMenuItem.Create(Self); Item.Caption := Titles[I];
    Item.Tag := I; Item.OnClick := @Command; Tools.Add(Item);
  end;
  GutterMenu := TMenuItem.Create(Self); GutterMenu.Caption := 'Gutter'; Bar.Items.Add(GutterMenu);
  Parts := Editor.Gutter.Parts as TSynGutterPartList;
  AddPart(TSynGutterLineNumber,'Line numbers');
  AddPart(TSynGutterMarks,'Bookmarks');
  AddPart(TSynGutterChanges,'Changed lines');
  AddPart(TSynGutterSeparator,'Separator');
  AddPart(TSynGutterCodeFolding,'Code folding');
end;

procedure TWorkshop.Check;
var I: Integer; Prior: Boolean; Item: TMenuItem; Filename: string; HTML: TStringList;
begin
  for I := 0 to GutterMenu.Count-1 do begin
    Item := GutterMenu.Items[I]; Prior := Parts[Item.Tag].Visible;
    Item.Click;
    if Parts[Item.Tag].Visible = Prior then raise Exception.Create(Item.Caption);
    Item.Click;
  end;
  Editor.Text := '';
  Recorder.RecordMacro(Editor); Editor.CommandProcessor(ecChar,'x',nil); Recorder.Stop;
  Recorder.PlaybackMacro(Editor);
  if Editor.Lines[0] <> 'xx' then raise Exception.Create('Macro playback failed');
  Filename := GetTempFileName; HTML := TStringList.Create;
  try
    ExportHTML(Filename); HTML.LoadFromFile(Filename);
    if Pos('xx',HTML.Text)=0 then raise Exception.Create('HTML export lost text');
  finally HTML.Free; DeleteFile(Filename) end;
end;

var Window: TWorkshop;
begin
  Application.Initialize;
  Application.CreateForm(TWorkshop,Window);
  if FindCmdLineSwitch('self-test') then begin Window.Show; Window.Check end else Application.Run;
end.
