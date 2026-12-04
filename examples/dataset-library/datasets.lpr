program Datasets;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, ComCtrls, DBGrids,
  DB, BufDataset, CSVDataset, FPJSONDataset, FPJSON, JSONParser;

type
  TLibrary = class(TForm)
  private
    Pages: TPageControl;
    procedure AddPage(const CaptionText: string; Data: TDataSet);
  public
    constructor Create(AOwner: TComponent); override;
  end;

procedure TLibrary.AddPage(const CaptionText: string; Data: TDataSet);
var Page: TTabSheet; Source: TDataSource; Grid: TDBGrid;
begin
  Page := TTabSheet.Create(Self);
  Page.PageControl := Pages;
  Page.Caption := CaptionText;
  Source := TDataSource.Create(Page);
  Source.DataSet := Data;
  Grid := TDBGrid.Create(Page);
  Grid.Parent := Page;
  Grid.Align := alClient;
  Grid.DataSource := Source;
  Grid.ReadOnly := True;
  if FindCmdLineSwitch('self-test') then begin
    Pages.ActivePage := Page;
    Data.First;
    if Data.FieldByName('title').AsString <> 'Frankenstein' then
      raise Exception.Create(CaptionText + ': first title mismatch');
    Data.Next;
    if (Data.FieldByName('id').AsInteger <> 2) or
       (Data.FieldByName('title').AsString <> 'The Odyssey, a translation') or
       (Data.FieldByName('author').AsString <> 'Homer') then
      raise Exception.Create(CaptionText + ': second record mismatch');
    Data.Next;
    if not Data.EOF then raise Exception.Create(CaptionText + ': unexpected record');
    Data.First;
  end;
end;

constructor TLibrary.Create(AOwner: TComponent);
var
  Memory: TBufDataset;
  CSV: TCSVDataset;
  JSON: TJSONDataSet;
  Input: TFileStream;
  Folder: string;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Library datasets';
  SetBounds(100, 100, 700, 360);
  Pages := TPageControl.Create(Self);
  Pages.Parent := Self;
  Pages.Align := alClient;
  Folder := ExtractFileDir(ExpandFileName(ParamStr(0)));
  while (Folder <> '/') and not FileExists(Folder + '/books.csv') do
    Folder := ExtractFileDir(Folder);
  CSV := TCSVDataset.Create(Self);
  CSV.CSVOptions.FirstLineAsFieldNames := True;
  CSV.LoadFromCSVFile(Folder + '/books.csv');
  AddPage('CSV file', CSV);

  JSON := TJSONDataSet.Create(Self);
  JSON.FieldDefs.Add('id', ftInteger);
  JSON.FieldDefs.Add('title', ftString, 96);
  JSON.FieldDefs.Add('author', ftString, 64);
  JSON.RowType := rtJSONObject;
  JSON.OwnsData := True;
  Input := TFileStream.Create(Folder + '/books.json', fmOpenRead);
  try
    JSON.Rows := GetJSON(Input) as TJSONArray;
  finally
    Input.Free;
  end;
  JSON.Open;
  AddPage('JSON objects', JSON);

  Memory := TBufDataset.Create(Self);
  Memory.FieldDefs.Assign(JSON.FieldDefs);
  Memory.CreateDataset;
  JSON.First;
  while not JSON.EOF do begin
    Memory.AppendRecord([JSON.FieldByName('id').AsInteger, JSON.FieldByName('title').AsString,
      JSON.FieldByName('author').AsString]);
    JSON.Next;
  end;
  JSON.First;
  Memory.First;
  AddPage('In-memory copy', Memory);
  Pages.ActivePageIndex := 0;
end;

var Window: TLibrary;
begin
  Application.Initialize;
  try
    Application.CreateForm(TLibrary, Window);
    if not FindCmdLineSwitch('self-test') then Application.Run;
  except
    on E: Exception do begin
      WriteLn(StdErr, E.Message);
      ExitCode := 1;
    end;
  end;
end.
