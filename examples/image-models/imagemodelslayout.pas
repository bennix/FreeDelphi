unit imagemodelslayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, FDMedia, FDAI;
type
  TImagemodelsLayout = class(TForm)
    Environment: TFDAIEnvironment;
    Request: TFDAIRequest;
    LayoutPromptEdit, LayoutKeyEdit, LayoutBaseEdit: TEdit;
    LayoutGenerateButton: TButton;
    LayoutModels: TComboBox;
    LayoutStatus: TLabel;
    LayoutPreview: TFDImageViewer;
  end;
var ImagemodelsWindow: TImagemodelsLayout;
implementation
{$R *.lfm}
end.
