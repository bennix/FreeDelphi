program MediaStudio;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, SysUtils, FDMedia, mediastudiolayout;
var
  Window: TMediastudioLayout;
  Still: TFDImageViewer;
  Movie: TFDMediaPlayer;
  Assets: string;
begin
  Application.Initialize;
  Window := TMediastudioLayout.Create(nil);
  try
    Still := Window.LayoutStill;
    Movie := Window.LayoutMovie;
    Assets := ExtractFileDir(ExpandFileName(ParamStr(0)));
    while (Assets <> '/') and not FileExists(Assets + '/assets/motion.mp4') do
      Assets := ExtractFileDir(Assets);
    Assets := IncludeTrailingPathDelimiter(Assets) + 'assets/';
    Still.LoadImage(Assets + 'frame.png');
    Window.Show;
    Movie.OpenURL(Assets + 'motion.mp4');
    Movie.Play;
    if not FindCmdLineSwitch('self-test') then
      while Window.Visible and not Application.Terminated do Application.HandleMessage;
  finally
    Window.Free;
  end;
end.
