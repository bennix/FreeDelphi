program FileBrowser;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, Controls, SysUtils, StdCtrls, EditBtn, FileCtrl,
  ShellCtrls, ComCtrls, ExtCtrls, PairSplitter;

type
  TBrowser = class(TForm)
  private
    Folder: TDirectoryEdit;
    ChosenFile: TFileNameEdit;
    Filter: TFilterComboBox;
    Tree: TShellTreeView;
    Files: TShellListView;
    procedure ChangeRoot(Sender: TObject);
    procedure PickItem(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure LocateFile(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Check;
  end;

constructor TBrowser.Create(AOwner: TComponent);
var Split: TPairSplitter; Base: string;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | File browser';
  SetBounds(120, 120, 760, 460);
  Folder := TDirectoryEdit.Create(Self);
  Folder.Parent := Self;
  Folder.Align := alTop;
  Folder.DialogTitle := 'Choose the root folder';
  ChosenFile := TFileNameEdit.Create(Self);
  ChosenFile.Parent := Self;
  ChosenFile.Align := alBottom;
  ChosenFile.DialogTitle := 'Locate a file';
  Filter := TFilterComboBox.Create(Self);
  Filter.Parent := Self;
  Filter.Align := alTop;
  Filter.Filter := 'All files|*|Text documents|*.txt|JSON documents|*.json';
  Split := TPairSplitter.Create(Self);
  Split.Parent := Self;
  Split.Align := alClient;
  Tree := TShellTreeView.Create(Self);
  Tree.Parent := Split.Sides[0];
  Tree.Align := alClient;
  Files := TShellListView.Create(Self);
  Files.Parent := Split.Sides[1];
  Files.Align := alClient;
  Split.Position := 230;
  Tree.ShellListView := Files;
  Filter.ShellListView := Files;
  Files.OnSelectItem := @PickItem;
  Base := ExtractFileDir(ExpandFileName(ParamStr(0)));
  while (Base <> '/') and not DirectoryExists(Base + '/fixtures/notes') do
    Base := ExtractFileDir(Base);
  Folder.Directory := Base + '/fixtures';
  ChangeRoot(Self);
  Folder.OnEditingDone := @ChangeRoot;
  Folder.OnChange := @ChangeRoot;
  ChosenFile.OnEditingDone := @LocateFile;
end;

procedure TBrowser.ChangeRoot(Sender: TObject);
begin
  if not DirectoryExists(Folder.Directory) then Exit;
  Tree.Root := Folder.Directory;
  Files.Root := Folder.Directory;
end;

procedure TBrowser.PickItem(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if Selected and Assigned(Item) then ChosenFile.FileName := Files.GetPathFromItem(Item);
end;

procedure TBrowser.LocateFile(Sender: TObject);
begin
  if FileExists(ChosenFile.FileName) then Folder.Directory := ExtractFileDir(ChosenFile.FileName);
end;

procedure TBrowser.Check;
var Root: string;
begin
  Root := Folder.Directory;
  Filter.ItemIndex := 2;
  Files.Mask := Filter.Mask;
  if (Files.Items.Count <> 1) or (Files.Items[0].Caption <> 'catalog.json') then
    raise Exception.Create('JSON filter did not select catalog.json');
  Folder.Directory := Root + '/notes';
  ChangeRoot(Self);
  Filter.ItemIndex := 1;
  Files.Mask := Filter.Mask;
  if (Files.Items.Count <> 1) or (Files.Items[0].Caption <> 'example.txt') then
    raise Exception.Create('Text filter did not select example.txt');
  PickItem(Self, Files.Items[0], True);
  if not FileExists(ChosenFile.FileName) then raise Exception.Create('Invalid file selection');
end;

var Window: TBrowser;
begin
  Application.Initialize;
  try
    Application.CreateForm(TBrowser, Window);
    if FindCmdLineSwitch('self-test') then begin
      Window.Show;
      Window.Check;
    end else Application.Run;
  except
    on E: Exception do begin
      WriteLn(StdErr, E.Message);
      DumpExceptionBackTrace(StdErr);
      Halt(1);
    end;
  end;
end.
