program CustomMeter;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, Controls, Graphics, LCLType, SysUtils, Math;

type
  TSwatch = class(TGraphicControl)
  public
    Level: Integer;
    procedure Paint; override;
  end;
  TLevelPicker = class(TCustomControl)
  public
    Swatch: TSwatch;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure Paint; override;
  end;

procedure TSwatch.Paint;
begin
  Canvas.Brush.Color := RGBToColor(0, Level, 100);
  Canvas.FillRect(ClientRect);
end;

procedure TLevelPicker.Paint;
begin
  Canvas.TextOut(8, 8, 'Use Left / Right to adjust green');
end;

procedure TLevelPicker.KeyDown(var Key: Word; Shift: TShiftState);
begin
  case Key of
    VK_LEFT: Swatch.Level := Max(0, Swatch.Level - 15);
    VK_RIGHT: Swatch.Level := Min(255, Swatch.Level + 15);
  else inherited KeyDown(Key, Shift); Exit end;
  Swatch.Invalidate;
  Key := 0;
end;

var Window: TForm; Picker: TLevelPicker; Tile: TSwatch; Key: Word;
begin
  Application.Initialize;
  Application.CreateForm(TForm, Window);
  Window.Caption := 'FreeDelphi | Custom color meter';
  Window.SetBounds(100, 100, 360, 180);
  Tile := TSwatch.Create(Window);
  Tile.Parent := Window;
  Tile.Align := alClient;
  Tile.Level := 120;
  Picker := TLevelPicker.Create(Window);
  Picker.Parent := Window;
  Picker.Align := alTop;
  Picker.Height := 42;
  Picker.TabStop := True;
  Picker.Swatch := Tile;
  Window.ActiveControl := Picker;
  if FindCmdLineSwitch('self-test') then begin
    Window.Show;
    Key := VK_RIGHT;
    Picker.KeyDown(Key, []);
    Window.Repaint;
    if (Tile.Level <> 135) or (Key <> 0) then Halt(1);
  end else Application.Run;
end.
