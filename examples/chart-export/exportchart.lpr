program ExportChart;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, Graphics, ExtCtrls, StdCtrls,
  LazNumEdit, SpinEx, CheckBoxThemed, DividerBevel, ShortPathEdit;
type
  TChart = class(TForm)
  private
    SizeEdit: TLazIntegerEdit;
    Bars: TSpinEditEx;
    Scale: TFloatSpinEditEx;
    Guides: TCheckBoxThemed;
    Folder: TShortPathEdit;
    Preview: TImage;
    Status: TLabel;
    procedure Draw(Sender: TObject);
    procedure Save(Sender: TObject);
    procedure AcceptFolder(Sender: TObject; var Path: string);
    function ExportPNG: string;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Check;
  end;

constructor TChart.Create(AOwner: TComponent);
var Divider: TDividerBevel; B: TButton;
  procedure LabelAt(const Value: string; X: Integer);
  var L: TLabel;
  begin
    L := TLabel.Create(Self);
    L.Parent := Self;
    L.SetBounds(X, 12, 130, 18);
    L.Caption := Value;
  end;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Chart export';
  SetBounds(100,100,620,490);
  LabelAt('Width in pixels', 12);
  LabelAt('Number of bars', 160);
  LabelAt('Height scale', 308);
  SizeEdit := TLazIntegerEdit.Create(Self);
  SizeEdit.Parent := Self;
  SizeEdit.SetBounds(12,34,134,28);
  SizeEdit.MaxValue := 1024;
  SizeEdit.MinValue := 64;
  SizeEdit.Value := 480;
  Bars := TSpinEditEx.Create(Self);
  Bars.Parent := Self;
  Bars.SetBounds(160,34,134,28);
  Bars.MaxValue := 20;
  Bars.MinValue := 1;
  Bars.Value := 8;
  Scale := TFloatSpinEditEx.Create(Self);
  Scale.Parent := Self;
  Scale.SetBounds(308,34,134,28);
  Scale.MaxValue := 1;
  Scale.MinValue := 0.1;
  Scale.Increment := 0.1;
  Scale.Value := 0.8;
  Guides := TCheckBoxThemed.Create(Self);
  Guides.Parent := Self;
  Guides.SetBounds(454,34,148,28);
  Guides.Caption := 'Grid lines';
  Divider := TDividerBevel.Create(Self);
  Divider.Parent := Self;
  Divider.SetBounds(12,85,590,22);
  Divider.Caption := 'Chart preview';
  Preview := TImage.Create(Self);
  Preview.Parent := Self;
  Preview.SetBounds(12,118,585,230);
  Preview.Proportional := True;
  Preview.Stretch := True;
  Folder := TShortPathEdit.Create(Self);
  Folder.Parent := Self;
  Folder.SetBounds(12,365,420,30);
  Folder.Directory := GetTempDir;
  Folder.Text := Folder.Directory;
  Folder.OnAcceptDirectory := @AcceptFolder;
  B := TButton.Create(Self);
  B.Parent := Self;
  B.SetBounds(450,365,142,30);
  B.Caption := 'Export PNG';
  B.OnClick := @Save;
  Status := TLabel.Create(Self);
  Status.Parent := Self;
  Status.SetBounds(12,422,580,36);
  SizeEdit.OnChange := @Draw;
  Bars.OnChange := @Draw;
  Scale.OnChange := @Draw;
  Guides.OnChange := @Draw;
  Draw(Self);
end;

procedure TChart.AcceptFolder(Sender: TObject; var Path: string);
begin
  Folder.Text := Path;
end;

procedure TChart.Draw(Sender: TObject);
var Bitmap: TBitmap; I, W, H, Count, TopY: Integer;
begin
  Bitmap := Preview.Picture.Bitmap;
  W := SizeEdit.Value;
  Count := Bars.Value;
  if (W < 64) or (W > 1024) or (Count < 1) then Exit;
  H := W div 2;
  Bitmap.SetSize(W,H);
  with Bitmap.Canvas do begin
    Brush.Color := clWhite;
    FillRect(Rect(0,0,W,H));
    if Guides.Checked then begin
      Pen.Color := clSilver;
      for I := 1 to 3 do Line(0,H*I div 4,W,H*I div 4);
    end;
    Brush.Color := clNavy;
    for I := 1 to Count do begin
      TopY := H - Round((H-2) * Scale.Value * I / Count);
      FillRect(Rect((I-1)*W div Count + 1, TopY,I*W div Count - 1,H));
    end;
  end;
  Preview.Invalidate;
end;

function TChart.ExportPNG: string;
var Png: TPortableNetworkGraphic; Id: TGUID;
begin
  if not DirectoryExists(Folder.Text) then raise EInOutError.Create('Select an existing folder');
  CreateGUID(Id);
  Result := IncludeTrailingPathDelimiter(Folder.Text) + 'chart-' + Copy(GUIDToString(Id),2,36) + '.png';
  Png := TPortableNetworkGraphic.Create;
  try
    Png.Assign(Preview.Picture.Bitmap);
    Png.SaveToFile(Result);
  finally
    Png.Free;
  end;
end;

procedure TChart.Save(Sender: TObject);
begin
  try
    Status.Caption := ExportPNG;
  except
    on E: Exception do Status.Caption := E.Message;
  end;
end;

procedure TChart.Check;
var Path: string; Image: TPortableNetworkGraphic;
begin
  SizeEdit.Value := 200;
  Bars.Value := 4;
  Scale.Value := 0.5;
  Guides.Checked := True;
  Draw(Self);
  Path := ExportPNG;
  Image := TPortableNetworkGraphic.Create;
  try
    Image.LoadFromFile(Path);
    if (Image.Width <> 200) or (Image.Height <> 100) or
       (ColorToRGB(Image.Canvas.Pixels[190,80]) <> ColorToRGB(clNavy)) or
       (ColorToRGB(Image.Canvas.Pixels[2,10]) <> ColorToRGB(clWhite)) then
      raise Exception.Create('Exported chart pixels differ from preview');
  finally
    Image.Free;
    DeleteFile(Path);
  end;
end;

var Window: TChart;
begin
  Application.Initialize;
  try
    Application.CreateForm(TChart, Window);
    if FindCmdLineSwitch('self-test') then begin
      Window.Show;
      Window.Check;
    end else Application.Run;
  except
    on E: Exception do begin WriteLn(StdErr,E.Message); Halt(1) end;
  end;
end.
