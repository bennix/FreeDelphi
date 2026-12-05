unit tabnoteslayout;
{$mode objfpc}{$H+}
interface
uses Forms, ExtendedTabControls;
type
  TTabnotesLayout = class(TForm)
    LayoutTabs: TExtendedTabControl;
  end;
var TabnotesWindow: TTabnotesLayout;
implementation
{$R *.lfm}
end.
