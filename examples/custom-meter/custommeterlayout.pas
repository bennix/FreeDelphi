unit custommeterlayout;
{$mode objfpc}{$H+}
interface
uses Forms, ExtCtrls;
type
  TCustommeterLayout = class(TForm)
    LayoutTile: TPanel;
    LayoutPicker: TPanel;
  end;
var CustommeterWindow: TCustommeterLayout;
implementation
{$R *.lfm}
end.
