unit filterbrowserlayout;
{$mode objfpc}{$H+}
interface
uses Forms, ExtendedNotebook;
type
  TFilterbrowserLayout = class(TForm)
    LayoutTabs: TExtendedNotebook;
  end;
var FilterbrowserWindow: TFilterbrowserLayout;
implementation
{$R *.lfm}
end.
