unit FDMarkdown;
{$mode objfpc}{$H+}{$modeswitch objectivec1}
interface
uses Classes, SysUtils, Controls, ExtCtrls, CocoaAll;

type
  TFDMarkdownView = class(TCustomControl)
  private
    FScroll: NSScrollView;
    FText: NSTextView;
    FMarkdown: string;
    procedure SetMarkdown(const Value: string);
    procedure Render;
  protected
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
  public
    function RenderedText: string;
  published
    property Markdown: string read FMarkdown write SetMarkdown;
    property Align;
    property Anchors;
  end;

  TFDStreamingMarkdownView = class(TFDMarkdownView)
  private
    FBuffer: string;
    FTimer: TTimer;
    procedure RefreshText(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Append(const Delta: string);
    procedure Clear;
    procedure Flush;
  end;

implementation
uses CocoaScrollers;

type
  FDMarkdownAttributedString = objccategory external(NSAttributedString)
    function initWithMarkdownString_options_baseURL_error(source: NSString;
      options: id; baseURL: NSURL; error: NSErrorPtr): id;
      message 'initWithMarkdownString:options:baseURL:error:';
  end;

constructor TFDStreamingMarkdownView.Create(AOwner: TComponent);
begin
  inherited;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 40;
  FTimer.OnTimer := @RefreshText;
end;

procedure TFDStreamingMarkdownView.Append(const Delta: string);
begin
  FBuffer := FBuffer + Delta;
  FTimer.Enabled := True;
end;

procedure TFDStreamingMarkdownView.RefreshText(Sender: TObject);
begin
  Flush;
end;

procedure TFDStreamingMarkdownView.Flush;
begin
  FTimer.Enabled := False;
  Markdown := FBuffer;
end;

procedure TFDStreamingMarkdownView.Clear;
begin
  FBuffer := '';
  Flush;
end;

procedure TFDMarkdownView.CreateWnd;
var Host: NSView;
begin
  inherited;
  Host := TCocoaManualScrollHost(Pointer(Handle)).lclContentView;
  FScroll := NSScrollView.alloc.initWithFrame(Host.bounds);
  FScroll.setHasVerticalScroller(True);
  FText := NSTextView.alloc.initWithFrame(FScroll.bounds);
  FText.setVerticallyResizable(True);
  FText.setEditable(False);
  FText.setSelectable(True);
  FText.setAutoresizingMask(NSViewWidthSizable);
  FText.textContainer.setWidthTracksTextView(True);
  FScroll.setDocumentView(FText);
  Host.addSubview(FScroll);
  FScroll.setAutoresizingMask(NSViewWidthSizable or NSViewHeightSizable);
  Render;
end;

procedure TFDMarkdownView.DestroyWnd;
begin
  if FScroll <> nil then begin
    FScroll.removeFromSuperview;
    FScroll.release;
    FScroll := nil;
    FText.release;
    FText := nil;
  end;
  inherited;
end;

procedure TFDMarkdownView.Render;
var Styled: NSAttributedString;
    Failure: NSError;
begin
  if FText = nil then Exit;
  if FMarkdown = '' then begin
    FText.setString(NSSTR(''));
    Exit;
  end;
  Failure := nil;
  Styled := NSAttributedString.alloc.initWithMarkdownString_options_baseURL_error(
    NSString.stringWithUTF8String(PChar(FMarkdown)), nil, nil, @Failure);
  if Styled = nil then raise EConvertError.Create('Unable to render Markdown');
  try
    FText.textStorage.setAttributedString(Styled);
  finally
    Styled.release;
  end;
end;

procedure TFDMarkdownView.SetMarkdown(const Value: string);
begin
  FMarkdown := Value;
  Render;
end;

function TFDMarkdownView.RenderedText: string;
begin
  if FText = nil then Exit('');
  Result := FText.string_.UTF8String;
end;
end.
