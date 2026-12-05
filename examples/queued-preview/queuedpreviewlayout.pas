unit queuedpreviewlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, ExtCtrls, Arrow;
type
  TQueuedpreviewLayout = class(TForm)
    LayoutEntry: TEdit;
    LayoutDirection: TArrow;
    LayoutResultPanel: TPanel;
    LayoutApply: TButton;
  end;
var QueuedpreviewWindow: TQueuedpreviewLayout;
implementation
{$R *.lfm}
end.
