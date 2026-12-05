unit helpbrowserlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls;
type
  THelpbrowserLayout = class(TForm)
    LayoutQuery: TEdit;
    LayoutBody: TMemo;
  end;
var HelpbrowserWindow: THelpbrowserLayout;
implementation
{$R *.lfm}
end.
