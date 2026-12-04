unit PatternFrame;
{$mode objfpc}{$H+}
interface
uses Classes, Forms, Controls, Graphics, ExtCtrls, Grids, Buttons, StdCtrls;

type
  TPatternEditor = class(TFrame)
    Preview: TPaintBox;
    Cells: TDrawGrid;
    Tools: TControlBar;
    Swatches: TFlowPanel;
    procedure PaintPreview(Sender: TObject);
    procedure DrawCell(Sender: TObject; Col, Row: Integer; Bounds: TRect; State: TGridDrawState);
    procedure ChooseCell(Sender: TObject; Col, Row: Integer; var Allow: Boolean);
  private
    Pixels: array[0..7, 0..7] of TColor;
    Ink: TColor;
    procedure SelectInk(Sender: TObject);
  public
    procedure Prepare;
    procedure Check;
  end;

implementation
uses SysUtils;
{$R *.lfm}

procedure TPatternEditor.Prepare;
const Colors: array[0..3] of TColor = (clNavy, clRed, clGreen, clWhite);
      Names: array[0..3] of string = ('Navy', 'Red', 'Green', 'Erase');
var I, X, Y: Integer; B: TSpeedButton;
begin
  for X := 0 to 7 do
    for Y := 0 to 7 do Pixels[X,Y] := clWhite;
  Ink := clNavy;
  for I := 0 to High(Colors) do begin
    B := TSpeedButton.Create(Self);
    B.Parent := Swatches;
    B.Width := 64;
    B.Caption := Names[I];
    B.Tag := Colors[I];
    B.GroupIndex := 1;
    B.Down := I = 0;
    B.OnClick := @SelectInk;
  end;
end;

procedure TPatternEditor.SelectInk(Sender: TObject);
begin
  Ink := TSpeedButton(Sender).Tag;
end;

procedure TPatternEditor.ChooseCell(Sender: TObject; Col, Row: Integer; var Allow: Boolean);
begin
  if (Col < 0) or (Col > 7) or (Row < 0) or (Row > 7) then Exit;
  Pixels[Col, Row] := Ink;
  Cells.Invalidate;
  Preview.Invalidate;
end;

procedure TPatternEditor.DrawCell(Sender: TObject; Col, Row: Integer; Bounds: TRect; State: TGridDrawState);
begin
  Cells.Canvas.Brush.Color := Pixels[Col, Row];
  Cells.Canvas.FillRect(Bounds);
end;

procedure TPatternEditor.PaintPreview(Sender: TObject);
var X, Y, Step: Integer;
begin
  Step := Preview.Width div 8;
  if Step > Preview.Height div 8 then Step := Preview.Height div 8;
  for X := 0 to 7 do
    for Y := 0 to 7 do begin
      Preview.Canvas.Brush.Color := Pixels[X,Y];
      Preview.Canvas.FillRect(Rect(X*Step,Y*Step,(X+1)*Step,(Y+1)*Step));
    end;
end;

procedure TPatternEditor.Check;
begin
  TSpeedButton(Swatches.Controls[1]).Click;
  Cells.Col := 3;
  Cells.Row := 2;
  if Pixels[3,2] <> clRed then raise Exception.Create('Grid edit missing from pattern');
end;
end.
