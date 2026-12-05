unit columnpickerlayout;
{$mode objfpc}{$H+}
interface
uses Forms, laz.VirtualTrees;
type
  TColumnpickerLayout = class(TForm)
    LayoutTree: TLazVirtualStringTree;
  end;
var ColumnpickerWindow: TColumnpickerLayout;
implementation
{$R *.lfm}
end.
