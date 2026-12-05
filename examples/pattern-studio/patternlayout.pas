unit patternlayout;
{$mode objfpc}{$H+}
interface
uses Forms;
type
  TPatternLayout = class(TForm)
    LayoutScroller: TScrollBox;
  end;
var PatternWindow: TPatternLayout;
implementation
{$R *.lfm}
end.
