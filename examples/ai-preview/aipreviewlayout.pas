unit aipreviewlayout;
{$mode objfpc}{$H+}
interface
uses Forms, FDMedia, FDMarkdown, FDAI;
type
  TAipreviewLayout = class(TForm)
    Environment: TFDAIEnvironment;
    Request: TFDAIRequest;
    LayoutMarkdown: TFDMarkdownView;
    LayoutImage: TFDImageViewer;
    LayoutPlayer: TFDMediaPlayer;
  end;
var AipreviewWindow: TAipreviewLayout;
implementation
{$R *.lfm}
end.
