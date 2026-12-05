unit imagemodelslayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, FDMedia;
type
  TImagemodelsLayout = class(TForm)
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
