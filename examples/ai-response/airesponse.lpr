program AIResponse;
{$mode objfpc}{$H+}
uses cwstring, Interfaces, Forms, Controls, StdCtrls, SysUtils, Classes, fpjson, FDAI;
var
  Attachments: TFDAIAttachments;
  Response: TFDAIResponse;
  Request: TFDAIRequest;
  Environment: TFDAIEnvironment;
  Parts: TJSONArray;
  Folder, InputKey: string;
  PartCount: Integer;
  SelfTest: Boolean;
  Window: TForm;
  OutputView: TMemo;
begin
  SetMultiByteConversionCodePage(CP_UTF8);
  SetTextCodePage(Output, CP_UTF8);
  SelfTest := (ParamCount = 1) and (ParamStr(1) = '--self-test');
  Folder := ExtractFileDir(ExpandFileName(ParamStr(0)));
  while (Folder <> '/') and not FileExists(Folder + '/airesponse.lpr') do
    Folder := ExtractFileDir(Folder);
  Attachments := TFDAIAttachments.Create(nil);
  Response := TFDAIResponse.Create(nil);
  Request := TFDAIRequest.Create(nil);
  Environment := TFDAIEnvironment.Create(Request);
  Request.Environment := Environment;
  try
    if (ParamCount > 0) and (ParamStr(1) = '--probe') then begin
      ReadLn(InputKey);
      Environment.APIKey := InputKey;
      if ParamCount > 1 then Environment.Model := ParamStr(2);
      Response.Parse(Request.SendConfigured('Reply with the single word READY.'));
      WriteLn(Response.Markdown);
      Exit;
    end;
    Attachments.Add(Folder + '/airesponse.lpr');
    Attachments.Add(Folder + '/../media-studio/assets/frame.png');
    Parts := Attachments.MessageParts('Describe this program and image.');
    try
      if (Parts.Count <> 3) or
        (Pos('data:image/png;base64,', Parts.FindPath('[2].image_url.url').AsString) <> 1) then
        raise Exception.Create('Attachment encoding failed');
      PartCount := Parts.Count;
      if (ParamCount > 0) and not SelfTest then
        WriteLn('Request contains ', PartCount, ' content parts.');
    finally
      Parts.Free;
    end;
    if (ParamCount > 0) and not SelfTest then begin
      Request.Endpoint := ParamStr(1);
      if ParamCount > 1 then Request.Model := ParamStr(2);
      ReadLn(InputKey);
      Response.Parse(Request.Send(InputKey,
        'Describe this program and image.', Attachments));
      WriteLn(Response.Markdown);
      Exit;
    end;
    Response.Parse('{"choices":[{"message":{"content":[{"type":"text","text":"## Media preview"},' +
      '{"type":"image_url","image_url":{"url":"frame.png"}},' +
      '{"type":"video_url","video_url":{"url":"motion.mp4"}}]}}]}');
    if (Response.Markdown <> '## Media preview') or (Response.Images[0] <> 'frame.png') or
      (Response.Videos[0] <> 'motion.mp4') then raise Exception.Create('Response routing failed');
    Application.Initialize;
    Window := TForm.CreateNew(nil);
    try
      Window.Caption := 'FreeDelphi | AI Response';
      Window.SetBounds(120, 100, 560, 300);
      OutputView := TMemo.Create(Window);
      OutputView.Parent := Window;
      OutputView.Align := alClient;
      OutputView.ReadOnly := True;
      OutputView.Lines.Add('Offline response / 离线响应');
      OutputView.Lines.Add('Request parts / 请求片段: ' + IntToStr(PartCount));
      OutputView.Lines.Add('');
      OutputView.Lines.Add('Markdown: ' + Response.Markdown);
      OutputView.Lines.Add('Image / 图片: ' + Response.Images[0]);
      OutputView.Lines.Add('Video / 视频: ' + Response.Videos[0]);
      if SelfTest then begin
        Window.Show;
        Application.ProcessMessages;
        if Pos(Response.Videos[0], OutputView.Text) = 0 then
          raise Exception.Create('Missing video in result window');
      end else
        Window.ShowModal;
    finally
      Window.Free;
    end;
  finally
    Request.Free;
    Response.Free;
    Attachments.Free;
  end;
end.
