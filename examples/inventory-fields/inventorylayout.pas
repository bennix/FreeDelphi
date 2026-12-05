unit inventorylayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls;
type
  TInventoryLayout = class(TForm)
    LayoutReport: TMemo;
  end;
var InventoryWindow: TInventoryLayout;
implementation
{$R *.lfm}
end.
