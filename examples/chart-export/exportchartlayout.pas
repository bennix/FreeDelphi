unit exportchartlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, ExtCtrls, SpinEx, LazNumEdit, ShortPathEdit, DividerBevel, CheckBoxThemed;
type
  TExportchartLayout = class(TForm)
    LayoutSizeEdit: TLazIntegerEdit;
    LayoutBars: TSpinEditEx;
    LayoutScale: TFloatSpinEditEx;
    LayoutGuides: TCheckBoxThemed;
    LayoutDivider: TDividerBevel;
    LayoutPreview: TImage;
    LayoutFolder: TShortPathEdit;
    LayoutB: TButton;
    LayoutStatus: TLabel;
  end;
var ExportchartWindow: TExportchartLayout;
implementation
{$R *.lfm}
end.
