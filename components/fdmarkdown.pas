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
{$linklib cmark-gfm}

function cmark_markdown_to_html(Source: PChar; Length: SizeUInt; Options: LongInt;
  Extensions: Pointer): PChar; cdecl; external 'cmark-gfm';
procedure FreeCBuffer(Buffer: Pointer); cdecl; external 'c' name 'free';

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
    Fragment: PChar;
    HTML: string;
    Data: NSData;
    Storage: NSTextStorage;
    Span: NSRange;
    Style: NSParagraphStyle;
    PlainList: NSMutableParagraphStyle;
    Pos: NSUInteger;
begin
  if FText = nil then Exit;
  if FMarkdown = '' then begin
    FText.setString(NSSTR(''));
    Exit;
  end;
  Fragment := cmark_markdown_to_html(PChar(FMarkdown), Length(FMarkdown), 0, nil);
  if Fragment = nil then raise EConvertError.Create('Unable to parse Markdown');
  try
    HTML := '<meta charset="utf-8"><style>body{font:14px -apple-system,sans-serif}' +
      'pre,code{font-family:Menlo,monospace}</style>' + StrPas(Fragment);
  finally
    FreeCBuffer(Fragment);
  end;
  Data := NSData.dataWithBytes_length(PChar(HTML), Length(HTML));
  Styled := NSAttributedString.alloc.initWithHTML_documentAttributes(Data, nil);
  if Styled = nil then raise EConvertError.Create('Unable to render Markdown');
  try
    Storage := FText.textStorage;
    Storage.beginEditing;
    try
      Storage.setAttributedString(Styled);
      Pos := 0;
      while Pos < Styled.length do begin
        Style := NSParagraphStyle(Styled.attribute_atIndex_effectiveRange(
          NSParagraphStyleAttributeName, Pos, @Span));
        if (Style <> nil) and (Style.textLists.count > 0) then begin
          { The HTML importer already includes each visible list marker. }
          PlainList := NSMutableParagraphStyle(Style.mutableCopy);
          PlainList.setTextLists(NSArray.array_);
          Storage.addAttribute_value_range(NSParagraphStyleAttributeName, PlainList, Span);
          PlainList.release;
        end;
        Pos := NSMaxRange(Span);
      end;
    finally
      Storage.endEditing;
    end;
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
