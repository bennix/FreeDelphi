program MediaStudio;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, SysUtils, FDMedia;
var
  Window: TForm;
  Still: TFDImageViewer;
  Movie: TFDMediaPlayer;
  Assets: string;
begin
  Application.Initialize;
  Window := TForm.CreateNew(nil);
  try
    Window.Caption := 'FreeDelphi | Media Studio';
    Window.SetBounds(100, 100, 720, 360);
    Still := TFDImageViewer.Create(Window);
    Still.Parent := Window;
    Still.Align := alLeft;
    Still.Width := 240;
    Movie := TFDMediaPlayer.Create(Window);
    Movie.Parent := Window;
    Movie.Align := alClient;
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
