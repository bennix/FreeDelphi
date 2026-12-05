unit aipreviewlayout;
{$mode objfpc}{$H+}
interface
uses Forms, FDMedia, FDMarkdown;
type
  TAipreviewLayout = class(TForm)
    LayoutMarkdown: TFDMarkdownView;
    LayoutImage: TFDImageViewer;
    LayoutPlayer: TFDMediaPlayer;
  end;
var AipreviewWindow: TAipreviewLayout;
implementation
{$R *.lfm}
end.
