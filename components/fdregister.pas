unit FDRegister;
{$mode objfpc}{$H+}
interface
procedure Register;
implementation
uses Classes, FDMedia, FDAI, FDMarkdown, FDAIStream, FDImageGen;
{$R fdpalette.res}

procedure Register;
begin
  RegisterComponents('FreeDelphi Media', [TFDImageViewer, TFDMediaPlayer]);
  RegisterComponents('FreeDelphi AI Images', [TFDOpenAIFlare, TFDGeminiNanoBanana, TFDSeedreamFlash]);
  RegisterComponents('FreeDelphi AI', [TFDAIEnvironment, TFDAIAttachments, TFDAIRequest, TFDAIResponse, TFDAIStream, TFDMarkdownView, TFDStreamingMarkdownView]);
end;
end.
