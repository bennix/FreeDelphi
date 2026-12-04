unit FDAIStream;
{$mode objfpc}{$H+}{$modeswitch objectivec1}
interface
uses Classes, SysUtils, FDAI, CocoaAll, FDNetwork;

type
  TFDStreamEvent = procedure(Sender: TObject; const Value: string) of object;
  TFDAIStream = class(TFDAIRequest)
  private
    FTransfer: TFDTransfer;
    FPending, FEventData: RawByteString;
    FOnDelta, FOnError: TFDStreamEvent;
    FOnComplete: TNotifyEvent;
    procedure Ended(const Reason: string);
    procedure Receive(const Chunk: RawByteString);
    procedure DispatchEvent;
    procedure Fail(const Reason: string);
    procedure Finish;
    function GetActive: Boolean;
  public
    destructor Destroy; override;
    procedure Start(const Prompt: string; Attachments: TFDAIAttachments = nil);
    procedure Cancel;
    property Active: Boolean read GetActive;
  published
    property OnDelta: TFDStreamEvent read FOnDelta write FOnDelta;
    property OnError: TFDStreamEvent read FOnError write FOnError;
    property OnComplete: TNotifyEvent read FOnComplete write FOnComplete;
  end;

implementation
uses FPJSON, JSONParser;

procedure TFDAIStream.Ended(const Reason: string);
begin
  if Reason <> '' then Fail(Reason) else Fail('Stream closed before [DONE]');
end;

procedure TFDAIStream.Start(const Prompt: string; Attachments: TFDAIAttachments);
var Request: NSMutableURLRequest;
begin
  if Active then raise EInvalidOp.Create('Stream already active');
  if Environment = nil then raise EInvalidOp.Create('Assign an AI environment');
  Request := BuildChatRequest(ExcludeTrailingPathDelimiter(Trim(Environment.BaseURL)) +
    '/chat/completions', Environment.Model, Environment.ResolveKey, Prompt, Attachments, True);
  FTransfer := TFDTransfer.Create(Request,NSOperationQueue.mainQueue);
  FTransfer.OnBytes := @Receive;
  FTransfer.OnEnd := @Ended;
  FTransfer.Start;
end;

function TFDAIStream.GetActive: Boolean;
begin
  Result := FTransfer <> nil;
end;

procedure TFDAIStream.Cancel;
begin
  FreeAndNil(FTransfer);
  FPending := '';
  FEventData := '';
end;

destructor TFDAIStream.Destroy;
begin
  Cancel;
  inherited;
end;

procedure TFDAIStream.Fail(const Reason: string);
begin
  Cancel;
  if Assigned(FOnError) then FOnError(Self, Reason);
end;

procedure TFDAIStream.Finish;
begin
  Cancel;
  if Assigned(FOnComplete) then FOnComplete(Self);
end;

procedure TFDAIStream.DispatchEvent;
var Root, Content: TJSONData; Payload, Delta: string;
begin
  Payload := FEventData;
  FEventData := '';
  if Payload = '' then Exit;
  if Trim(Payload) = '[DONE]' then begin Finish; Exit end;
  Root := GetJSON(NormalizedJSON(Payload));
  try
    Content := Root.FindPath('error.message');
    if Content <> nil then raise EInOutError.Create(Content.AsString);
    Content := Root.FindPath('choices[0].delta.content');
    if (Content <> nil) and (Content.JSONType = jtString) then Delta := Content.AsString;
  finally
    Root.Free;
  end;
  if (Delta <> '') and Assigned(FOnDelta) then FOnDelta(Self, Delta);
end;

procedure TFDAIStream.Receive(const Chunk: RawByteString);
var P: SizeInt; Line: RawByteString;
begin
  FPending := FPending + Chunk;
  while Active do begin
    P := Pos(#10, FPending);
    if P = 0 then Exit;
    Line := Copy(FPending, 1, P - 1);
    Delete(FPending, 1, P);
    if (Line <> '') and (Line[Length(Line)] = #13) then Delete(Line, Length(Line), 1);
    if Line = '' then begin
      try DispatchEvent except on E: Exception do Fail(E.Message) end;
    end
    else if Copy(Line, 1, 5) = 'data:' then begin
      Delete(Line, 1, 5);
      if Copy(Line, 1, 1) = ' ' then Delete(Line, 1, 1);
      if FEventData <> '' then FEventData := FEventData + #10;
      FEventData := FEventData + Line;
    end;
  end;
end;
end.
