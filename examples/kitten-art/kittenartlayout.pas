unit kittenartlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, FDMedia;
type
  TKittenartLayout = class(TForm)
    LayoutPromptEdit, LayoutKeyEdit, LayoutBaseEdit: TEdit;
    LayoutGenerateButton: TButton;
    LayoutSaveButton: TButton;
    LayoutStatus: TLabel;
    LayoutPreview: TFDImageViewer;
  end;
var KittenartWindow: TKittenartLayout;
implementation
{$R *.lfm}
end.
