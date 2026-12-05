program LibraryDemo;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, DB, SQLDB, SQLite3Conn,
  Controls, DBCtrls, DBGrids, DBExtCtrls, StdCtrls, ExtCtrls, ComCtrls, Menus, DBActns;

type
  TLibraryWindow = class(TForm)
    procedure ReadCover(Sender: TObject; Stream: TStream; var Extension: string);
    procedure RunRecordAction(Sender: TObject);
    procedure UpdateRecordActions(Sender: TObject);
    constructor Create(AOwner: TComponent); override;
  end;

procedure TLibraryWindow.ReadCover(Sender: TObject; Stream: TStream; var Extension: string);
begin
  { Covers are raw image files. Let TPicture detect their format from byte zero. }
  Extension := '';
end;

procedure TLibraryWindow.RunRecordAction(Sender: TObject);
var Command: TDataSetAction;
begin
  Command := TDataSetAction(TMenuItem(Sender).Action);
  Command.UpdateTarget(Command.DataSource);
  if Command.Enabled then Command.ExecuteTarget(Command.DataSource);
end;

procedure TLibraryWindow.UpdateRecordActions(Sender: TObject);
var Item: TMenuItem; I: Integer; Command: TDataSetAction;
begin
  Item := TMenuItem(Sender);
  for I := 0 to Item.Count-1 do begin
    Command := TDataSetAction(Item.Items[I].Action);
    Command.UpdateTarget(Command.DataSource);
  end;
end;

constructor TLibraryWindow.Create(AOwner: TComponent);
var
  Connection: TSQLite3Connection;
  Transaction: TSQLTransaction;
  Books, Categories, CheckQuery: TSQLQuery;
  Source, CategorySource: TDataSource;
  Grid: TDBGrid;
  Navigator: TDBNavigator;
  TitleEdit: TDBEdit;
  Details: TPanel;
  Category: TDBLookupComboBox;
  InPrint: TDBCheckBox;
  Notes: TDBMemo;
  Reviewed: TDBDateEdit;
  Pages: TPageControl;
  Browse, Card: TTabSheet;
  RecordBox: TDBGroupBox;
  Author: TDBText;
  FormatBox: TDBComboBox;
  ConditionList: TDBListBox;
  Availability: TDBRadioGroup;
  CategoryList: TDBLookupListBox;
  ReviewCalendar: TDBCalendar;
  Cover: TDBImage;
  Folder: string;
  RecordsMenu: TMainMenu;
  RecordsItem: TMenuItem;
  procedure AddCommand(Command: TDataSetAction; const Title: string);
  var Item: TMenuItem;
  begin
    Command.DataSource := Source;
    Command.Caption := Title;
    Item := TMenuItem.Create(RecordsMenu);
    Item.Action := Command;
    Item.OnClick := @RunRecordAction;
    RecordsItem.Add(Item);
  end;
  procedure FieldLabel(const Title: string; X, Y: Integer);
  var L: TLabel;
  begin
    L := TLabel.Create(Self);
    L.Parent := Details;
    L.Caption := Title;
    L.SetBounds(X, Y, 130, 20);
  end;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | SQLite Library';
  SetBounds(100, 100, 820, 540);
  Connection := TSQLite3Connection.Create(Self);
  Connection.DatabaseName := ':memory:';
  Transaction := TSQLTransaction.Create(Self);
  Connection.Transaction := Transaction;
  Connection.Open;
  Connection.ExecuteDirect('CREATE TABLE categories (id INTEGER PRIMARY KEY, name VARCHAR(40) UNIQUE NOT NULL)');
  Connection.ExecuteDirect('INSERT INTO categories VALUES (1,''Fiction''),(2,''Poetry'')');
  Connection.ExecuteDirect('CREATE TABLE books (id INTEGER PRIMARY KEY, title VARCHAR(160) NOT NULL, author VARCHAR(100) NOT NULL, ' +
    'category_id INTEGER REFERENCES categories(id), in_print VARCHAR(1), reviewed DATE, notes TEXT, cover BLOB, format VARCHAR(20) DEFAULT Hardcover, condition VARCHAR(20) DEFAULT Good)');
  Connection.ExecuteDirect('INSERT INTO books(title, author, category_id, in_print, reviewed, notes) VALUES ' +
    '(''Frankenstein'', ''Mary Shelley'', 1, ''Y'', ''2025-04-01'', ''First edition 1818''), ' +
    '(''The Odyssey'', ''Homer'', 2, ''Y'', ''2025-04-02'', ''Epic poem'')');
  Transaction.Commit;
  Books := TSQLQuery.Create(Self);
  Books.Database := Connection;
  Categories := TSQLQuery.Create(Self);
  Categories.Database := Connection;
  Categories.SQL.Text := 'SELECT id, name FROM categories ORDER BY id';
  Categories.Open;
  CategorySource := TDataSource.Create(Self);
  CategorySource.DataSet := Categories;
  Books.Options := [sqoAutoApplyUpdates];
  Books.SQL.Text := 'SELECT * FROM books ORDER BY id';
  Books.Open;
  Folder := ExtractFileDir(ExpandFileName(ParamStr(0)));
  while (Folder <> '/') and not FileExists(Folder + '/../media-studio/assets/frame.png') do
    Folder := ExtractFileDir(Folder);
  while not Books.EOF do begin
    Books.Edit;
    TBlobField(Books.FieldByName('cover')).LoadFromFile(Folder + '/../media-studio/assets/frame.png');
    Books.Post;
    Books.Next;
  end;
  Books.First;
  Source := TDataSource.Create(Self);
  Source.DataSet := Books;
  RecordsMenu := TMainMenu.Create(Self);
  Menu := RecordsMenu;
  RecordsItem := TMenuItem.Create(RecordsMenu);
  RecordsItem.Caption := 'Records';
  RecordsItem.OnClick := @UpdateRecordActions;
  RecordsMenu.Items.Add(RecordsItem);
  AddCommand(TDataSetFirst.Create(Self), 'First');
  AddCommand(TDataSetNext.Create(Self), 'Next');
  AddCommand(TDataSetPrior.Create(Self), 'Previous');
  AddCommand(TDataSetLast.Create(Self), 'Last');
  AddCommand(TDataSetEdit.Create(Self), 'Edit');
  AddCommand(TDataSetCancel.Create(Self), 'Cancel');
  AddCommand(TDataSetInsert.Create(Self), 'Insert');
  AddCommand(TDataSetPost.Create(Self), 'Post');
  AddCommand(TDataSetDelete.Create(Self), 'Delete');
  AddCommand(TDataSetRefresh.Create(Self), 'Refresh');
  Navigator := TDBNavigator.Create(Self);
  Navigator.Parent := Self;
  Navigator.Align := alTop;
  Navigator.VisibleButtons := [nbFirst, nbPrior, nbNext, nbLast, nbEdit, nbPost, nbCancel];
  Navigator.DataSource := Source;
  Details := TPanel.Create(Self);
  Details.Parent := Self;
  Details.Align := alBottom;
  Details.Height := 160;
  FieldLabel('Book title', 12, 8);
  FieldLabel('Category', 272, 8);
  FieldLabel('Last reviewed', 460, 8);
  TitleEdit := TDBEdit.Create(Self);
  TitleEdit.Parent := Details;
  TitleEdit.SetBounds(12, 30, 244, 28);
  TitleEdit.DataSource := Source;
  TitleEdit.DataField := 'title';
  Category := TDBLookupComboBox.Create(Self);
  Category.Parent := Details;
  Category.SetBounds(272, 30, 172, 28);
  Category.DataSource := Source;
  Category.DataField := 'category_id';
  Category.ListSource := CategorySource;
  Category.KeyField := 'id';
  Category.ListField := 'name';
  Reviewed := TDBDateEdit.Create(Self);
  Reviewed.Parent := Details;
  Reviewed.SetBounds(460, 30, 160, 28);
  Reviewed.DataSource := Source;
  Reviewed.DataField := 'reviewed';
  InPrint := TDBCheckBox.Create(Self);
  InPrint.Parent := Details;
  InPrint.SetBounds(12, 85, 180, 26);
  InPrint.Caption := 'In print';
  InPrint.DataSource := Source;
  InPrint.ValueChecked := 'Y';
  InPrint.ValueUnchecked := 'N';
  InPrint.DataField := 'in_print';
  FieldLabel('Reader notes', 272, 65);
  Notes := TDBMemo.Create(Self);
  Notes.Parent := Details;
  Notes.SetBounds(272, 85, 348, 62);
  Notes.DataSource := Source;
  Notes.DataField := 'notes';
  Pages := TPageControl.Create(Self);
  Pages.Parent := Self;
  Pages.Align := alClient;
  Browse := TTabSheet.Create(Self);
  Browse.PageControl := Pages;
  Browse.Caption := 'Catalog';
  Card := TTabSheet.Create(Self);
  Card.PageControl := Pages;
  Card.Caption := 'Book details';
  RecordBox := TDBGroupBox.Create(Self);
  RecordBox.Parent := Card;
  RecordBox.Align := alClient;
  RecordBox.DataSource := Source;
  RecordBox.DataField := 'title';
  Author := TDBText.Create(Self);
  Author.Parent := RecordBox;
  Author.SetBounds(12, 12, 180, 22);
  Author.DataSource := Source;
  Author.DataField := 'author';
  Cover := TDBImage.Create(Self);
  Cover.Parent := RecordBox;
  Cover.SetBounds(12, 44, 180, 102);
  Cover.Stretch := True;
  Cover.WriteHeader := False;
  Cover.OnDBImageRead := @ReadCover;
  Cover.DataSource := Source;
  Cover.DataField := 'cover';
  FormatBox := TDBComboBox.Create(Self);
  FormatBox.Parent := RecordBox;
  FormatBox.SetBounds(208, 8, 140, 28);
  FormatBox.Items.Add('Hardcover');
  FormatBox.Items.Add('Paperback');
  FormatBox.DataSource := Source;
  FormatBox.DataField := 'format';
  ConditionList := TDBListBox.Create(Self);
  ConditionList.Parent := RecordBox;
  ConditionList.SetBounds(208, 48, 140, 70);
  ConditionList.Items.Add('Good');
  ConditionList.Items.Add('Worn');
  ConditionList.DataSource := Source;
  ConditionList.DataField := 'condition';
  Availability := TDBRadioGroup.Create(Self);
  Availability.Parent := RecordBox;
  Availability.SetBounds(12, 155, 180, 78);
  Availability.Caption := 'Availability';
  Availability.Items.Add('In print');
  Availability.Items.Add('Out of print');
  Availability.Values.Add('Y');
  Availability.Values.Add('N');
  Availability.DataSource := Source;
  Availability.DataField := 'in_print';
  CategoryList := TDBLookupListBox.Create(Self);
  CategoryList.Parent := RecordBox;
  CategoryList.SetBounds(208, 136, 140, 96);
  CategoryList.DataSource := Source;
  CategoryList.DataField := 'category_id';
  CategoryList.ListSource := CategorySource;
  CategoryList.KeyField := 'id';
  CategoryList.ListField := 'name';
  ReviewCalendar := TDBCalendar.Create(Self);
  ReviewCalendar.Parent := RecordBox;
  ReviewCalendar.SetBounds(370, 8, 260, 200);
  ReviewCalendar.DataSource := Source;
  ReviewCalendar.DataField := 'reviewed';
  Pages.ActivePage := Browse;
  Grid := TDBGrid.Create(Self);
  Grid.Parent := Browse;
  Grid.Align := alClient;
  Grid.ReadOnly := False;
  Grid.DataSource := Source;
  if FindCmdLineSwitch('self-test') then
  begin
    Show;
    Application.ProcessMessages;
    Pages.ActivePage := Card;
    Books.Last;
    Application.ProcessMessages;
    if (RecordBox.Caption <> 'The Odyssey') or (Author.Caption <> 'Homer') or
       (FormatBox.Text <> 'Hardcover') or (ConditionList.ItemIndex <> 0) or
       (Availability.ItemIndex <> 0) or (CategoryList.KeyValue <> 2) or
       (Trunc(ReviewCalendar.DateTime) <> Trunc(EncodeDate(2025, 4, 2))) or
       (Cover.Picture.Width <> 320) then raise Exception.Create('Book detail controls mismatch');
    if (Books.RecordCount <> 2) or (TitleEdit.Text <> 'The Odyssey') then
      raise Exception.CreateFmt('Rows=%d field=%s control=%s', [Books.RecordCount, Books.FieldByName('title').AsString, TitleEdit.Text]);
    if (Category.Text <> 'Poetry') or not InPrint.Checked or
       (Trunc(Reviewed.Date) <> Trunc(EncodeDate(2025, 4, 2))) or
       (Trim(Notes.Text) <> 'Epic poem') then raise Exception.Create('Bound details mismatch');
    Books.Edit;
    Books.FieldByName('title').AsString := 'Odyssey revisited';
    Books.Post;
    CheckQuery := TSQLQuery.Create(Self);
    CheckQuery.Database := Connection;
    CheckQuery.SQL.Text := 'SELECT title FROM books WHERE id=2';
    CheckQuery.Open;
    if (CheckQuery.Fields[0].AsString <> 'Odyssey revisited') or
       (TitleEdit.Text <> 'Odyssey revisited') then
      raise Exception.Create('Posted title missing from SQLite');
    RecordsItem.Items[0].Click;
    if Books.FieldByName('id').AsInteger <> 1 then raise Exception.Create('First failed');
    RecordsItem.Items[1].Click;
    if Books.FieldByName('id').AsInteger <> 2 then raise Exception.Create('Next failed');
    RecordsItem.Items[2].Click;
    if Books.FieldByName('id').AsInteger <> 1 then raise Exception.Create('Prior failed');
    RecordsItem.Items[3].Click;
    RecordsItem.Items[4].Click;
    Books.FieldByName('title').AsString := 'Discard me';
    RecordsItem.Items[5].Click;
    if Books.FieldByName('title').AsString <> 'Odyssey revisited' then raise Exception.Create('Cancel failed');
    RecordsItem.Items[6].Click;
    Books.FieldByName('id').AsInteger := 3;
    Books.FieldByName('title').AsString := 'Test book';
    Books.FieldByName('author').AsString := 'Test author';
    RecordsItem.Items[7].Click;
    RecordsItem.Items[9].Click;
    if not Books.Locate('id',3,[]) then raise Exception.Create('Insert or refresh failed');
    RecordsItem.Items[8].Click;
    RecordsItem.Items[9].Click;
    if Books.Locate('id',3,[]) then raise Exception.Create('Delete failed');
  end;
end;

var Window: TLibraryWindow;
begin
  Application.Initialize;
  try
    Application.CreateForm(TLibraryWindow, Window);
  except
    on E: Exception do begin
      WriteLn(StdErr, E.Message);
      Halt(1);
    end;
  end;
  if not FindCmdLineSwitch('self-test') then Application.Run;
end.
