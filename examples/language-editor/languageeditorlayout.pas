unit languageeditorlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, SynEdit;
type
  TLanguageeditorLayout = class(TForm)
    LayoutEditor: TSynEdit;
    LayoutChoice: TComboBox;
  end;
var LanguageeditorWindow: TLanguageeditorLayout;
implementation
{$R *.lfm}
end.
