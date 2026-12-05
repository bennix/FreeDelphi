unit FDAI;
{$mode objfpc}{$H+}{$modeswitch objectivec1}
interface
uses Classes, SysUtils, fpjson, CocoaAll;

type
  TFDAIAttachments = class(TComponent)
  private
    FFiles: TStringList;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Add(const FileName: string);
    procedure Remove(Index: Integer);
    function MessageParts(const Prompt: string): TJSONArray;
  end;

  TFDAIEnvironment = class(TComponent)
  private
    FBaseURL, FModel, FAPIKey: string;
  public
    constructor Create(AOwner: TComponent); override;
    function ResolveKey: string;
    property APIKey: string write FAPIKey;
  published
    property BaseURL: string read FBaseURL write FBaseURL;
    property Model: string read FModel write FModel;
  end;

  TFDAIRequest = class(TComponent)
  private
    FEndpoint, FModel: string;
    FEnvironment: TFDAIEnvironment;
    procedure SetEnvironment(Value: TFDAIEnvironment);
    function Post(const Address, ModelName, APIKey, Prompt: string; Attachments: TFDAIAttachments): string;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    function PrepareChat(const Prompt: string; Attachments: TFDAIAttachments;
      Streaming: Boolean): NSMutableURLRequest;
    function PrepareJSON(const Address, Payload: string): NSMutableURLRequest;
    function ConfiguredEnvironment: TFDAIEnvironment;
    function SendConfigured(const Prompt: string; Attachments: TFDAIAttachments = nil): string;
    function Send(const APIKey, Prompt: string; Attachments: TFDAIAttachments): string;
  published
    property Environment: TFDAIEnvironment read FEnvironment write SetEnvironment;
    property Endpoint: string read FEndpoint write FEndpoint;
    property Model: string read FModel write FModel;
  end;

  TFDAIBoundRequest = class(TFDAIRequest)
  private
    FRequest: TFDAIRequest;
    procedure SetRequest(Value: TFDAIRequest);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    function Transport: TFDAIRequest;
  published
    property Request: TFDAIRequest read FRequest write SetRequest;
  end;

  TFDAIResponse = class(TComponent)
  private
    FMarkdown: string;
    FImages, FVideos: TStringList;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Parse(const JSON: string);
    property Markdown: string read FMarkdown;
    property Images: TStringList read FImages;
    property Videos: TStringList read FVideos;
  end;

function BuildChatRequest(const Address, ModelName, APIKey, Prompt: string;
  Attachments: TFDAIAttachments; Streaming: Boolean): NSMutableURLRequest;
function BuildJSONRequest(const Address, APIKey, Payload: string; Streaming: Boolean): NSMutableURLRequest;
function NormalizedJSON(const Input: string): string;

implementation
uses jsonparser, base64, FDNetwork;

constructor TFDAIEnvironment.Create(AOwner: TComponent);
begin
  inherited;
  FBaseURL := 'https://zenmux.ai/api/v1';
  FModel := 'google/gemini-4-neon';
end;

function TFDAIEnvironment.ResolveKey: string;
begin
  Result := FAPIKey;
  if Result = '' then raise EConvertError.Create('Missing API key');
end;

procedure TFDAIRequest.SetEnvironment(Value: TFDAIEnvironment);
begin
  if FEnvironment = Value then Exit;
  if FEnvironment <> nil then FEnvironment.RemoveFreeNotification(Self);
  FEnvironment := Value;
  if Value <> nil then Value.FreeNotification(Self);
end;

procedure TFDAIRequest.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FEnvironment) then FEnvironment := nil;
end;

procedure TFDAIBoundRequest.SetRequest(Value: TFDAIRequest);
begin
  if FRequest = Value then Exit;
  if Assigned(FRequest) then FRequest.RemoveFreeNotification(Self);
  FRequest := Value;
  if Assigned(Value) then Value.FreeNotification(Self);
end;

procedure TFDAIBoundRequest.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FRequest) then FRequest := nil;
end;

function TFDAIBoundRequest.Transport: TFDAIRequest;
begin
  if Assigned(FRequest) then Result := FRequest else Result := Self;
end;

function TFDAIRequest.ConfiguredEnvironment: TFDAIEnvironment;
begin
  if FEnvironment = nil then raise EConvertError.Create('Assign an AI environment first');
  Result := FEnvironment;
end;

function TFDAIRequest.PrepareChat(const Prompt: string; Attachments: TFDAIAttachments;
  Streaming: Boolean): NSMutableURLRequest;
var Config: TFDAIEnvironment;
begin
  Config := ConfiguredEnvironment;
  Result := BuildChatRequest(ExcludeTrailingPathDelimiter(Trim(Config.BaseURL)) +
    '/chat/completions', Config.Model, Config.ResolveKey, Prompt, Attachments, Streaming);
end;

function TFDAIRequest.PrepareJSON(const Address, Payload: string): NSMutableURLRequest;
begin
  Result := BuildJSONRequest(Address, ConfiguredEnvironment.ResolveKey, Payload, False);
end;

function TFDAIRequest.SendConfigured(const Prompt: string; Attachments: TFDAIAttachments): string;
var Pool: NSAutoreleasePool; Data: NSData;
begin
  Pool := NSAutoreleasePool.alloc.init;
  try
    Data := FetchBytes(PrepareChat(Prompt, Attachments, False));
    SetString(Result, PAnsiChar(Data.bytes), Data.length);
  finally
    Pool.drain;
  end;
end;

constructor TFDAIRequest.Create(AOwner: TComponent);
begin
  inherited;
  FEndpoint := 'https://zenmux.ai/api/v1/chat/completions';
  FModel := 'google/gemini-4-neon';
end;

function TFDAIRequest.Send(const APIKey, Prompt: string; Attachments: TFDAIAttachments): string;
begin
  Result := Post(FEndpoint, FModel, APIKey, Prompt, Attachments);
end;

function BuildChatRequest(const Address, ModelName, APIKey, Prompt: string;
  Attachments: TFDAIAttachments; Streaming: Boolean): NSMutableURLRequest;
var
  Body: TJSONObject;
  Content: TJSONArray;
  Payload: string;
begin
  if Trim(ModelName) = '' then raise EConvertError.Create('A model is required');
  if Assigned(Attachments) then Content := Attachments.MessageParts(Prompt)
  else Content := TJSONArray.Create([TJSONObject.Create(['type','text','text',Prompt])]);
  Body := TJSONObject.Create(['model', ModelName, 'stream', Streaming, 'messages',
    TJSONArray.Create([TJSONObject.Create(['role','user','content',Content])])]);
  try
    Payload := Body.AsJSON;
  finally
    Body.Free;
  end;
  Result := BuildJSONRequest(Address, APIKey, Payload, Streaming);
end;

function BuildJSONRequest(const Address, APIKey, Payload: string; Streaming: Boolean): NSMutableURLRequest;
var URL: NSURL; Request: NSMutableURLRequest;
begin
  URL := NSURL.URLWithString(NSString.stringWithUTF8String(PChar(Address)));
  if (URL = nil) or (URL.host = nil) then raise EConvertError.Create('Invalid endpoint');
  Request := NSMutableURLRequest.requestWithURL(URL);
  Request.setTimeoutInterval(120);
  Request.setHTTPMethod(NSSTR('POST'));
  Request.setValue_forHTTPHeaderField(NSSTR('application/json'), NSSTR('Content-Type'));
  if APIKey <> '' then Request.setValue_forHTTPHeaderField(
    NSString.stringWithUTF8String(PChar('Bearer ' + APIKey)), NSSTR('Authorization'));
  Request.setHTTPBody(NSData.dataWithBytes_length(PChar(Payload), Length(Payload)));
  if Streaming then Request.setValue_forHTTPHeaderField(NSSTR('text/event-stream'), NSSTR('Accept'));
  Result := Request;
end;

function TFDAIRequest.Post(const Address, ModelName, APIKey, Prompt: string; Attachments: TFDAIAttachments): string;
var
  Pool: NSAutoreleasePool;
  Request: NSMutableURLRequest;
  Data: NSData;
begin
  if Trim(ModelName) = '' then raise EConvertError.Create('A model is required');
  Pool := NSAutoreleasePool.alloc.init;
  try
    Request := BuildChatRequest(Address, ModelName, APIKey, Prompt, Attachments, False);
    Data := FetchBytes(Request);
    SetString(Result, PAnsiChar(Data.bytes), Data.length);
  finally
    Pool.drain;
  end;
end;

constructor TFDAIAttachments.Create(AOwner: TComponent);
begin
  inherited;
  FFiles := TStringList.Create;
end;

destructor TFDAIAttachments.Destroy;
begin
  FFiles.Free;
  inherited;
end;

procedure TFDAIAttachments.Add(const FileName: string);
begin
  if FFiles.Count >= 5 then raise ERangeError.Create('Up to five attachments');
  if not FileExists(FileName) then raise EFOpenError.Create(FileName);
  FFiles.Add(ExpandFileName(FileName));
end;

procedure TFDAIAttachments.Remove(Index: Integer);
begin
  FFiles.Delete(Index);
end;

function TFDAIAttachments.MessageParts(const Prompt: string): TJSONArray;
var
  AttachmentPath, Ext, Mime, Data: string;
  Input: TFileStream;
begin
  Result := TJSONArray.Create;
  try
    Result.Add(TJSONObject.Create(['type','text','text',Prompt]));
    for AttachmentPath in FFiles do begin
      Input := TFileStream.Create(AttachmentPath, fmOpenRead or fmShareDenyWrite);
      try
        SetLength(Data, Input.Size);
        if Data <> '' then Input.ReadBuffer(Data[1], Length(Data));
      finally
        Input.Free;
      end;
      Ext := LowerCase(ExtractFileExt(AttachmentPath));
      if Ext = '.png' then Mime := 'image/png'
      else if (Ext = '.jpg') or (Ext = '.jpeg') then Mime := 'image/jpeg'
      else if Ext = '.webp' then Mime := 'image/webp'
      else if Ext = '.gif' then Mime := 'image/gif'
      else Mime := '';
      if Mime <> '' then
        Result.Add(TJSONObject.Create(['type','image_url','image_url',
          TJSONObject.Create(['url','data:' + Mime + ';base64,' + EncodeStringBase64(Data)])]))
      else begin
        if Pos(#0, Data) > 0 then raise EConvertError.Create('Unsupported attachment: ' + AttachmentPath);
        Result.Add(TJSONObject.Create(['type','text','text',ExtractFileName(AttachmentPath) + LineEnding + Data]));
      end;
    end;
  except
    Result.Free;
    raise;
  end;
end;

constructor TFDAIResponse.Create(AOwner: TComponent);
begin
  inherited;
  FImages := TStringList.Create;
  FVideos := TStringList.Create;
end;

destructor TFDAIResponse.Destroy;
begin
  FVideos.Free;
  FImages.Free;
  inherited;
end;

function NormalizedJSON(const Input: string): string;
var Pool: NSAutoreleasePool;
    Data: NSData;
    Document: id;
    Failure: NSError;
begin
  Pool := NSAutoreleasePool.alloc.init;
  try
    Failure := nil;
    Data := NSData.dataWithBytes_length(PChar(Input), Length(Input));
    Document := NSJSONSerialization.JSONObjectWithData_options_error(Data, 0, @Failure);
    if Document = nil then raise EConvertError.Create('Invalid JSON response');
    Data := NSJSONSerialization.dataWithJSONObject_options_error(Document, 0, @Failure);
    if Data = nil then raise EConvertError.Create('Invalid response document');
    SetString(Result, PAnsiChar(Data.bytes), Data.length);
  finally
    Pool.drain;
  end;
end;

procedure TFDAIResponse.Parse(const JSON: string);
var
  Root, MessageNode, Content, Part, Node: TJSONData;
  Text: string;
  Pictures, Movies: TStringList;
  I: Integer;
  procedure ReadMedia(Item: TJSONData);
  var URL: TJSONData;
  begin
    URL := Item.FindPath('image_url.url');
    if Assigned(URL) and (URL.JSONType = jtString) then Pictures.Add(URL.AsString);
    URL := Item.FindPath('video_url.url');
    if Assigned(URL) and (URL.JSONType = jtString) then Movies.Add(URL.AsString);
  end;
begin
  { Foundation decodes consecutive Unicode escapes before FPC 3.2.2 reads them. }
  Root := GetJSON(NormalizedJSON(JSON));
  Pictures := TStringList.Create;
  Movies := TStringList.Create;
  try
    MessageNode := Root.FindPath('choices[0].message');
    if not Assigned(MessageNode) then begin
      Node := Root.FindPath('error.message');
      if Assigned(Node) then raise EConvertError.Create(Node.AsString);
      raise EConvertError.Create('Missing choices[0].message');
    end;
    Text := '';
    Content := MessageNode.FindPath('content');
    if Assigned(Content) then
      case Content.JSONType of
        jtString: Text := Content.AsString;
        jtArray: for I := 0 to Content.Count - 1 do begin
          Part := Content.Items[I];
          Node := Part.FindPath('text');
          if Assigned(Node) and (Node.JSONType = jtString) then Text := Text + Node.AsString;
          ReadMedia(Part);
        end;
      end;
    Node := MessageNode.FindPath('images');
    if Assigned(Node) and (Node.JSONType = jtArray) then
      for I := 0 to Node.Count - 1 do ReadMedia(Node.Items[I]);
    if (Text = '') and (Pictures.Count + Movies.Count = 0) then
      raise EConvertError.Create('Response contains no supported content');
    FImages.Assign(Pictures);
    FVideos.Assign(Movies);
    FMarkdown := Text;
  finally
    Movies.Free;
    Pictures.Free;
    Root.Free;
  end;
end;
end.
