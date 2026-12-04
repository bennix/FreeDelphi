unit FDImageGen;
{$mode objfpc}{$H+}{$modeswitch objectivec1}
interface
uses Classes, SysUtils, FDAI;
type
  TFDImageGenerator = class(TComponent)
  private
    FEnvironment: TFDAIEnvironment;
    FModel, FVertexBaseURL: string;
    procedure SetEnvironment(Value: TFDAIEnvironment);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    function Generate(const Prompt: string): string;
  published
    property Environment: TFDAIEnvironment read FEnvironment write SetEnvironment;
    property Model: string read FModel write FModel;
    property VertexBaseURL: string read FVertexBaseURL write FVertexBaseURL;
  end;
  TFDOpenAIFlare = class(TFDImageGenerator);
  TFDGeminiNanoBanana = class(TFDImageGenerator)
    constructor Create(AOwner: TComponent); override;
  end;
  TFDSeedreamFlash = class(TFDImageGenerator)
    constructor Create(AOwner: TComponent); override;
  end;

implementation
uses CocoaAll, FPJSON, JSONParser, StrUtils, FDNetwork;

constructor TFDImageGenerator.Create(AOwner: TComponent);
begin
  inherited;
  FModel := 'openai/gpt-image-2.6-flare';
end;

constructor TFDGeminiNanoBanana.Create(AOwner: TComponent);
begin
  inherited;
  Model := 'google/gemini-nano-banana-2.1';
end;

constructor TFDSeedreamFlash.Create(AOwner: TComponent);
begin
  inherited;
  Model := 'bytedance/doubao-seedream-5.0-flash';
end;

procedure TFDImageGenerator.SetEnvironment(Value: TFDAIEnvironment);
begin
  if FEnvironment = Value then Exit;
  if Assigned(FEnvironment) then FEnvironment.RemoveFreeNotification(Self);
  FEnvironment := Value;
  if Assigned(Value) then Value.FreeNotification(Self);
end;

procedure TFDImageGenerator.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FEnvironment) then FEnvironment := nil;
end;

function TFDImageGenerator.Generate(const Prompt: string): string;
var
  Base, Address, Provider, ShortName, Payload, Reply, ImageData, MIME: string;
  IsGemini, IsPredict: Boolean;
  Body: TJSONObject;
  Root, Part, Parts, DataNode: TJSONData;
  I, Slash: Integer;
  Pool: NSAutoreleasePool;
  Request: NSMutableURLRequest;
  Data: NSData;
begin
  if FEnvironment = nil then raise EInvalidOp.Create('Assign an AI environment');
  if Trim(Prompt) = '' then raise EConvertError.Create('Enter an image prompt');
  Slash := Pos('/', Model);
  if Slash < 2 then raise EConvertError.Create('Expected provider/model');
  Provider := Copy(Model, 1, Slash-1);
  ShortName := Copy(Model, Slash+1, MaxInt);
  Base := ExcludeTrailingPathDelimiter(FEnvironment.BaseURL);
  IsGemini := Provider = 'google';
  IsPredict := Provider = 'bytedance';
  if IsGemini or IsPredict then begin
    if FVertexBaseURL <> '' then Base := ExcludeTrailingPathDelimiter(FVertexBaseURL)
    else if EndsText('/v1', Base) then Base := Copy(Base, 1, Length(Base)-3) + '/vertex-ai/v1'
    else raise EConvertError.Create('Set VertexBaseURL for this endpoint');
    Address := Base + '/publishers/' + Provider + '/models/' + ShortName;
    if IsGemini then begin
      Address := Address + ':generateContent';
      Body := TJSONObject.Create(['contents', TJSONArray.Create([TJSONObject.Create(['role','user',
        'parts',TJSONArray.Create([TJSONObject.Create(['text',Prompt])])])]),'generationConfig',
        TJSONObject.Create(['responseModalities',TJSONArray.Create(['TEXT','IMAGE'])])]);
    end else begin
      Address := Address + ':predict';
      Body := TJSONObject.Create(['instances',TJSONArray.Create([TJSONObject.Create(['prompt',Prompt])]),
        'parameters',TJSONObject.Create(['sampleCount',1])]);
    end;
  end else begin
    Address := Base + '/images/generations';
    Body := TJSONObject.Create(['model',Model,'prompt',Prompt,'n',1]);
  end;
  try
    Payload := Body.AsJSON;
  finally
    Body.Free;
  end;
  Pool := NSAutoreleasePool.alloc.init;
  try
    Request := NSMutableURLRequest.requestWithURL(NSURL.URLWithString(NSString.stringWithUTF8String(PChar(Address))));
    Request.setHTTPMethod(NSSTR('POST'));
    Request.setTimeoutInterval(240);
    Request.setValue_forHTTPHeaderField(NSSTR('application/json'), NSSTR('Content-Type'));
    Request.setValue_forHTTPHeaderField(NSString.stringWithUTF8String(PChar('Bearer '+FEnvironment.ResolveKey)),NSSTR('Authorization'));
    Request.setHTTPBody(NSData.dataWithBytes_length(PChar(Payload),Length(Payload)));
    Data := FetchBytes(Request);
    SetString(Reply,PAnsiChar(Data.bytes),Data.length);
  finally
    Pool.drain;
  end;
  Root := GetJSON(Reply);
  try
    DataNode := nil;
    MIME := 'image/png';
    if IsGemini then begin
      Parts := Root.FindPath('candidates[0].content.parts');
      if Assigned(Parts) then for I := 0 to Parts.Count-1 do begin
        Part := Parts.Items[I];
        DataNode := Part.FindPath('inlineData.data');
        if Assigned(DataNode) then begin
          MIME := TJSONObject(Part.FindPath('inlineData')).Get('mimeType', MIME);
          Break;
        end;
      end;
    end else if IsPredict then begin
      DataNode := Root.FindPath('predictions[0].bytesBase64Encoded');
      Part := Root.FindPath('predictions[0].mimeType');
      if Assigned(Part) then MIME := Part.AsString;
    end else begin
      Part := Root.FindPath('data[0].url');
      if Assigned(Part) and StartsText('https://',Part.AsString) then Exit(Part.AsString);
      DataNode := Root.FindPath('data[0].b64_json');
    end;
    if Assigned(DataNode) then ImageData := DataNode.AsString;
    if ImageData = '' then raise EConvertError.Create('Response contains no generated image');
    Result := 'data:'+MIME+';base64,'+ImageData;
  finally
    Root.Free;
  end;
end;
end.
