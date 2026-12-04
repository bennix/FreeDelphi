program AIPreview;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, FDMedia, FDMarkdown, FDAI;
var
  Window: TForm;
  Markdown: TFDMarkdownView;
  Image: TFDImageViewer;
  Player: TFDMediaPlayer;
  Response: TFDAIResponse;
  Fixture: TStringList;
  Folder: string;
  Deadline: QWord;

function MediaLocation(const Value: string): string;
begin
  if (Pos('https://', Value) = 1) or (Pos('data:', Value) = 1) then Exit(Value);
  Result := ExpandFileName(Folder + '/' + Value);
end;

begin
  Application.Initialize;
  Window := TForm.CreateNew(nil);
  Fixture := TStringList.Create;
  try
    Window.Caption := 'FreeDelphi | AI response preview';
    Window.SetBounds(120, 100, 800, 500);
    Markdown := TFDMarkdownView.Create(Window);
    Markdown.Parent := Window;
    Markdown.Align := alTop;
    Markdown.Height := 150;
    Image := TFDImageViewer.Create(Window);
    Image.Parent := Window;
    Image.Align := alLeft;
    Image.Width := 300;
    Player := TFDMediaPlayer.Create(Window);
    Player.Parent := Window;
    Player.Align := alClient;
    Response := TFDAIResponse.Create(Window);
    Folder := ExtractFileDir(ExpandFileName(ParamStr(0)));
    while (Folder <> '/') and not FileExists(Folder + '/response.json') do
      Folder := ExtractFileDir(Folder);
    Fixture.LoadFromFile(Folder + '/response.json');
    Response.Parse(Fixture.Text);
    Markdown.Markdown := Response.Markdown;
    Window.Show;
    Image.LoadImage(MediaLocation(Response.Images[0]));
    Player.OpenURL(MediaLocation(Response.Videos[0]));
    Player.Play;
    if FindCmdLineSwitch('self-test') then begin
      Deadline := GetTickCount64 + 5000;
      repeat
        Application.ProcessMessages;
        Sleep(10);
      until (Player.PositionSeconds > 0.1) or (GetTickCount64 >= Deadline);
      if (Player.PositionSeconds <= 0.1) or (Pos('two-second', Markdown.RenderedText) = 0) or
         (Pos('**', Markdown.RenderedText) <> 0) or
         (Image.Picture.Width <> 320) then ExitCode := 1;
    end else
      while Window.Visible and not Application.Terminated do Application.HandleMessage;
  finally
    Fixture.Free;
    Window.Free;
  end;
end.
