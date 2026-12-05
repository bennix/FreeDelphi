unit editortoolslayout;
{$mode objfpc}{$H+}
interface
uses Forms, SynEdit;
type
  TEditortoolsLayout = class(TForm)
    LayoutEditor: TSynEdit;
  end;
var EditortoolsWindow: TEditortoolsLayout;
implementation
{$R *.lfm}
end.
