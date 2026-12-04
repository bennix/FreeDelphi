unit FDMedia;
{$mode objfpc}{$H+}{$modeswitch objectivec1}
interface
uses Classes, SysUtils, Controls, ExtCtrls, CocoaAll, AVFoundation, AVKit;

type
  TFDMediaPlayer = class(TCustomControl)
  private
    FView: AVPlayerView;
    FPlayer: AVPlayer;
    FDownload: string;
  protected
    procedure DestroyWnd; override;
  public
    procedure OpenURL(const Location: string);
    function PositionSeconds: Double;
    procedure Play;
    procedure Pause;
  published
    property Align;
    property Anchors;
  end;

  TFDImageViewer = class(TImage)
  public
    constructor Create(AOwner: TComponent); override;
    procedure LoadImage(const Location: string);
  end;

implementation
uses CoreMedia, Base64, StrUtils, FDNetwork;

procedure TFDMediaPlayer.DestroyWnd;
begin
  Pause;
  if FView <> nil then begin
    FView.removeFromSuperview;
    FView.release;
    FView := nil;
  end;
  FPlayer := nil;
  if FDownload <> '' then DeleteFile(FDownload);
  FDownload := '';
  inherited DestroyWnd;
end;

procedure TFDMediaPlayer.OpenURL(const Location: string);
var
  Host: NSView;
  URL: NSURL;
  Address: NSString;
  Download, Previous: string;
  Data: NSData;
  Id: TGUID;
begin
  Address := NSString.stringWithUTF8String(PChar(Location));
  if Pos('https://', LowerCase(Location)) = 1 then
  begin
    URL := NSURL.URLWithString(Address);
    if HasProxyRoute(URL) then begin
      Data := FetchBytes(NSURLRequest.requestWithURL(URL));
      CreateGUID(Id);
      Download := GetTempDir + 'freedelphi-' + GUIDToString(Id) + '.' + string(URL.pathExtension.UTF8String);
      if not Data.writeToFile_atomically(NSString.stringWithUTF8String(PChar(Download)),True) then
        raise EInOutError.Create('Unable to cache short video');
      URL := NSURL.fileURLWithPath(NSString.stringWithUTF8String(PChar(Download)));
    end;
  end else begin
    if not FileExists(Location) then raise EInOutError.CreateFmt('File missing: %s', [Location]);
    URL := NSURL.fileURLWithPath(Address);
  end;
  if FView = nil then begin
    Host := NSView(Pointer(Handle));
    FView := AVPlayerView.alloc.initWithFrame(Host.bounds);
    FView.setAutoresizingMask(NSViewWidthSizable or NSViewHeightSizable);
    Host.addSubview(FView);
  end;
  Pause;
  FPlayer := AVPlayer.playerWithURL(URL);
  FView.setPlayer(FPlayer);
  Previous := FDownload;
  FDownload := Download;
  if Previous <> '' then DeleteFile(Previous);
end;

function TFDMediaPlayer.PositionSeconds: Double;
begin
  if FPlayer = nil then Exit(0);
  Result := CMTimeGetSeconds(FPlayer.currentTime);
end;

procedure TFDMediaPlayer.Play;
begin
  if FPlayer <> nil then FPlayer.play;
end;

procedure TFDMediaPlayer.Pause;
begin
  if FPlayer <> nil then FPlayer.pause;
end;

constructor TFDImageViewer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Stretch := True;
  Proportional := True;
  Center := True;
end;

procedure TFDImageViewer.LoadImage(const Location: string);
var
  Data: NSData;
  URL: NSURL;
  Stream: TMemoryStream;
  Separator: Integer;
  Bytes: RawByteString;
begin
  if not (StartsText('data:image/', Location) or StartsText('https://', Location)) then begin
    Picture.LoadFromFile(Location);
    Exit;
  end;
  Stream := TMemoryStream.Create;
  try
    if StartsText('data:image/', Location) then begin
      Separator := Pos(',', Location);
      if (Separator = 0) or not EndsText(';base64', Copy(Location, 1, Separator - 1)) then
        raise EConvertError.Create('Expected a base64 image');
      Bytes := DecodeStringBase64(Copy(Location, Separator + 1, MaxInt), True);
      if Bytes <> '' then Stream.WriteBuffer(Bytes[1], Length(Bytes));
    end else begin
      URL := NSURL.URLWithString(NSString.stringWithUTF8String(PChar(Location)));
      if URL = nil then raise EConvertError.Create('Invalid image URL');
      Data := FetchBytes(NSURLRequest.requestWithURL(URL));
      if Data = nil then raise EInOutError.Create('Unable to download image');
      if Data.length > 0 then Stream.WriteBuffer(Data.bytes^, Data.length);
    end;
    Stream.Position := 0;
    Picture.LoadFromStream(Stream);
  finally
    Stream.Free;
  end;
end;
end.
