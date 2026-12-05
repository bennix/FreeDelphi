unit streamchatlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, ExtCtrls, FDMarkdown;
type
  TStreamchatLayout = class(TForm)
    LayoutBaseEdit: TEdit;
    LayoutKeyEdit: TEdit;
    LayoutBar: TPanel;
    LayoutActions: TButton;
    LayoutPrompt: TEdit;
    LayoutStatus: TLabel;
    LayoutView: TFDStreamingMarkdownView;
  end;
var StreamchatWindow: TStreamchatLayout;
implementation
{$R *.lfm}
end.
