unit streamchatlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, ExtCtrls, FDMarkdown, FDAI;
type
  TStreamchatLayout = class(TForm)
    Environment: TFDAIEnvironment;
    Request: TFDAIRequest;
    LayoutBaseEdit: TEdit;
    LayoutKeyEdit: TEdit;
    LayoutActions: TButton;
    LayoutPrompt: TEdit;
    LayoutStatus: TLabel;
    LayoutView: TFDStreamingMarkdownView;
  end;
var StreamchatWindow: TStreamchatLayout;
implementation
{$R *.lfm}
end.
