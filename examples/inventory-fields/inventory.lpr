program Inventory;
{$mode objfpc}{$H+}{$codepage utf8}
uses Interfaces, Forms, Controls, Classes, SysUtils, DB, BufDataset, StdCtrls, FmtBCD,
  Graphics, Variants;

type
  { FPC 3.2.2's TVariantField inherits a zero DataSize. TBufDataset uses
    this width to copy the numeric variant to and from the record buffer. }
  TRevisionField = class(TVariantField)
  protected
    function GetDataSize: Integer; override;
  end;

  TInventory = class(TForm)
  private
    Items: TBufDataset;
    Report: TMemo;
    procedure Bind(Field: TField; const Column: string; FieldSize: Integer = 0);
    procedure Populate;
    procedure Inspect;
  public
    constructor Create(AOwner: TComponent); override;
  end;

function TRevisionField.GetDataSize: Integer;
begin
  Result := SizeOf(Variant);
end;

procedure TInventory.Bind(Field: TField; const Column: string; FieldSize: Integer);
begin
  Field.FieldName := Column;
  if FieldSize > 0 then Field.Size := FieldSize;
  Field.DataSet := Items;
end;

constructor TInventory.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Inventory field types';
  SetBounds(100,100,820,580);
  Report := TMemo.Create(Self);
  Report.Parent := Self;
  Report.Align := alClient;
  Report.ReadOnly := True;
  Report.ScrollBars := ssAutoBoth;
  Items := TBufDataset.Create(Self);
  Bind(TAutoIncField.Create(Items), 'id');
  Bind(TGuidField.Create(Items), 'uuid', 38);
  Bind(TStringField.Create(Items), 'sku', 32);
  Bind(TWideStringField.Create(Items), 'label', 80);
  Bind(TLongintField.Create(Items), 'serial_no');
  Bind(TIntegerField.Create(Items), 'quantity');
  Bind(TSmallintField.Create(Items), 'aisle');
  Bind(TWordField.Create(Items), 'bin_no');
  Bind(TLargeintField.Create(Items), 'barcode');
  Bind(TFloatField.Create(Items), 'mass');
  Bind(TCurrencyField.Create(Items), 'price');
  Bind(TBCDField.Create(Items), 'discount');
  Bind(TFMTBCDField.Create(Items), 'rate');
  Bind(TBooleanField.Create(Items), 'active');
  Bind(TDateField.Create(Items), 'arrival');
  Bind(TTimeField.Create(Items), 'cutoff');
  Bind(TDateTimeField.Create(Items), 'updated');
  Bind(TBytesField.Create(Items), 'signature', 4);
  Bind(TVarBytesField.Create(Items), 'tag', 12);
  Bind(TMemoField.Create(Items), 'instructions');
  Bind(TWideMemoField.Create(Items), 'remarks');
  Bind(TBlobField.Create(Items), 'manual');
  Bind(TGraphicField.Create(Items), 'thumbnail');
  Bind(TRevisionField.Create(Items), 'revision');
  Items.CreateDataset;
  Populate;
  Inspect;
end;

procedure TInventory.Populate;
var Root: string; Bytes: TBytes; Manual: TStringStream;
begin
  Root := ExtractFileDir(ExpandFileName(ParamStr(0)));
  while (Root <> '/') and not FileExists(Root+'/../media-studio/assets/frame.png') do
    Root := ExtractFileDir(Root);
  Items.Append;
  Items.FieldByName('uuid').AsString := '{B0818101-92D2-42A1-9881-C54CB9162781}';
  Items.FieldByName('sku').AsString := 'FD-42';
  Items.FieldByName('label').AsWideString := '测量仪';
  Items.FieldByName('serial_no').AsInteger := 230045;
  Items.FieldByName('quantity').AsInteger := 12;
  Items.FieldByName('aisle').AsInteger := -2;
  Items.FieldByName('bin_no').AsInteger := 60000;
  Items.FieldByName('barcode').AsLargeInt := 6900000000001;
  Items.FieldByName('mass').AsFloat := 1.25;
  Items.FieldByName('price').AsCurrency := 19.95;
  Items.FieldByName('discount').AsCurrency := 0.05;
  Items.FieldByName('rate').AsBCD := StrToBCD('1.2345');
  Items.FieldByName('active').AsBoolean := True;
  Items.FieldByName('arrival').AsDateTime := EncodeDate(2026,12,5);
  Items.FieldByName('cutoff').AsDateTime := EncodeTime(17,30,0,0);
  Items.FieldByName('updated').AsDateTime := EncodeDate(2026,12,5)+EncodeTime(9,45,0,0);
  Bytes := TBytes.Create(0,1,127,255);
  Items.FieldByName('signature').AsBytes := Bytes;
  SetLength(Bytes,2);
  Items.FieldByName('tag').AsBytes := Bytes;
  Items.FieldByName('instructions').AsString := 'Keep dry.';
  Items.FieldByName('remarks').AsWideString := '请小心轻放。';
  Manual := TStringStream.Create('Inventory guide');
  try
    TBlobField(Items.FieldByName('manual')).LoadFromStream(Manual);
  finally
    Manual.Free;
  end;
  TGraphicField(Items.FieldByName('thumbnail')).LoadFromFile(Root+'/../media-studio/assets/frame.png');
  Items.FieldByName('revision').Value := 3;
  Items.Post;
  Items.First;
end;

procedure TInventory.Inspect;
var Field: TField; Value: string; Stream: TMemoryStream; Image: TPicture;
begin
  for Field in Items.Fields do begin
    if Field.IsNull then raise Exception.Create('Missing value: '+Field.FieldName);
    case Field.DataType of
      ftBytes,ftVarBytes: Value := IntToStr(Length(Field.AsBytes))+' bytes';
      ftMemo,ftWideMemo: Value := Field.AsString;
      ftBlob,ftGraphic: Value := IntToStr(TBlobField(Field).BlobSize)+' bytes';
    else Value := Field.DisplayText;
    end;
    Report.Lines.Add(Field.FieldName+'  ['+Field.ClassName+']  '+Value);
  end;
  Stream := TMemoryStream.Create;
  Image := TPicture.Create;
  try
    TBlobField(Items.FieldByName('thumbnail')).SaveToStream(Stream);
    Stream.Position := 0;
    Image.LoadFromStream(Stream);
    if (Items.FieldByName('id').AsInteger <> 1) or
       (Items.FieldByName('uuid').AsString <> '{B0818101-92D2-42A1-9881-C54CB9162781}') or
       (Items.FieldByName('label').AsWideString <> '测量仪') or
       (Items.FieldByName('sku').AsString <> 'FD-42') or
       (Items.FieldByName('aisle').AsInteger <> -2) or
       (Items.FieldByName('bin_no').AsInteger <> 60000) or
       (Items.FieldByName('quantity').AsInteger <> 12) or
       (Items.FieldByName('serial_no').AsInteger <> 230045) or
       (Items.FieldByName('mass').AsFloat <> 1.25) or
       (Items.FieldByName('discount').AsCurrency <> Currency(0.05)) or
       (BCDCompare(Items.FieldByName('rate').AsBCD, StrToBCD('1.2345')) <> 0) or
       not Items.FieldByName('active').AsBoolean then raise Exception.Create('Numeric or identity field mismatch');
    if (Items.FieldByName('arrival').AsDateTime <> EncodeDate(2026,12,5)) or
       (Items.FieldByName('cutoff').AsDateTime <> EncodeTime(17,30,0,0)) or
       (Items.FieldByName('updated').AsDateTime <> EncodeDate(2026,12,5)+EncodeTime(9,45,0,0)) or
       (Items.FieldByName('instructions').AsString <> 'Keep dry.') or
       (Items.FieldByName('manual').AsString <> 'Inventory guide') or
       (Length(Items.FieldByName('signature').AsBytes) <> 4) or
       (Items.FieldByName('signature').AsBytes[3] <> 255) or
       (Length(Items.FieldByName('tag').AsBytes) <> 2) or
       (Items.FieldByName('tag').AsBytes[1] <> 1) then raise Exception.Create('Date or binary field mismatch');
    if (Image.Width <> 320) or (Items.FieldByName('price').AsCurrency <> Currency(19.95)) or
       (Items.FieldByName('remarks').AsWideString <> '请小心轻放。') or
       (Items.FieldByName('barcode').AsLargeInt <> 6900000000001) or
       (Items.FieldByName('revision').Value <> 3) then raise Exception.Create('Inventory round trip failed');
  finally
    Image.Free;
    Stream.Free;
  end;
end;

var Window: TInventory;
begin
  Application.Initialize;
  try
    Application.CreateForm(TInventory,Window);
    if not FindCmdLineSwitch('self-test') then Application.Run;
  except
    on E: Exception do begin WriteLn(StdErr,E.ClassName,': ',E.Message); Halt(1) end;
  end;
end.
