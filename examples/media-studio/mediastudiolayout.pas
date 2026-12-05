unit mediastudiolayout;
{$mode objfpc}{$H+}
interface
uses Forms, FDMedia;
type
  TMediastudioLayout = class(TForm)
    LayoutStill: TFDImageViewer;
    LayoutMovie: TFDMediaPlayer;
  end;
var MediastudioWindow: TMediastudioLayout;
implementation
{$R *.lfm}
end.
