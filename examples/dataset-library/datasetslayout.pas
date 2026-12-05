unit datasetslayout;
{$mode objfpc}{$H+}
interface
uses Forms, ComCtrls;
type
  TDatasetsLayout = class(TForm)
    LayoutPages: TPageControl;
  end;
var DatasetsWindow: TDatasetsLayout;
implementation
{$R *.lfm}
end.
