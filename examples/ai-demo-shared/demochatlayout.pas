unit demochatlayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, ExtCtrls, FDMedia, FDMarkdown;
type
  TDemoChatLayout = class(TForm)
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
