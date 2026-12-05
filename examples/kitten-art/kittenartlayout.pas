unit kittenartlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, FDMedia, FDAI;
type
  TKittenartLayout = class(TForm)
    Environment: TFDAIEnvironment;
    Request: TFDAIRequest;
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
