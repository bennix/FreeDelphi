unit filebrowserlayout;
{$mode objfpc}{$H+}
interface
uses Forms, EditBtn, PairSplitter, FileCtrl;
type
  TFilebrowserLayout = class(TForm)
    LayoutFolder: TDirectoryEdit;
    LayoutChosenFile: TFileNameEdit;
    LayoutFilter: TFilterComboBox;
    LayoutSplit: TPairSplitter;
  end;
var FilebrowserWindow: TFilebrowserLayout;
implementation
{$R *.lfm}
end.
