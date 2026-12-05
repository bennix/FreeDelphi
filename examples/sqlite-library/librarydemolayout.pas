unit librarydemolayout;
{$mode objfpc}{$H+}
interface
uses Forms, ExtCtrls, ComCtrls, DBCtrls, DBExtCtrls;
type
  TLibrarydemoLayout = class(TForm)
    LayoutNavigator: TDBNavigator;
    LayoutDetails: TPanel;
    LayoutTitleEdit: TDBEdit;
    LayoutCategory: TDBLookupComboBox;
    LayoutReviewed: TDBDateEdit;
    LayoutInPrint: TDBCheckBox;
    LayoutNotes: TDBMemo;
    LayoutPages: TPageControl;
  end;
var LibrarydemoWindow: TLibrarydemoLayout;
implementation
{$R *.lfm}
end.
