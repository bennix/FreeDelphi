program AIResponse;
{$mode objfpc}{$H+}
uses cwstring, SysUtils, Classes, fpjson, FDAI;
var
  Attachments: TFDAIAttachments;
  Response: TFDAIResponse;
  Request: TFDAIRequest;
  Environment: TFDAIEnvironment;
  Parts: TJSONArray;
  Folder, InputKey: string;
begin
  SetMultiByteConversionCodePage(CP_UTF8);
  SetTextCodePage(Output, CP_UTF8);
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
      WriteLn('Request contains ', Parts.Count, ' content parts.');
    finally
      Parts.Free;
    end;
    if ParamCount > 0 then begin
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
    WriteLn(Response.Markdown, LineEnding, Response.Images[0], LineEnding, Response.Videos[0]);
  finally
    Request.Free;
    Response.Free;
    Attachments.Free;
  end;
end.
