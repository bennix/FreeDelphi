unit demochatlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, ExtCtrls, FDMedia, FDMarkdown, FDAI;
type
  TDemoChatLayout = class(TForm)
    Environment: TFDAIEnvironment;
    Request: TFDAIRequest;
    LayoutBaseEdit: TEdit;
    LayoutKeyEdit: TEdit;
    LayoutBar: TPanel;
    LayoutActions: TButton;
    LayoutPrompt: TEdit;
    LayoutStatus: TLabel;
    LayoutPreview: TFDImageViewer;
    LayoutView: TFDStreamingMarkdownView;
  end;
var DemoChatWindow: TDemoChatLayout;
implementation
{$R *.lfm}
end.
