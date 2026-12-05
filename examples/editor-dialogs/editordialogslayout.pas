unit editordialogslayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, ExtCtrls;
type
  TEditordialogsLayout = class(TForm)
    LayoutBar: TPanel;
    LayoutMemo: TMemo;
  end;
var EditordialogsWindow: TEditordialogsLayout;
implementation
{$R *.lfm}
end.
