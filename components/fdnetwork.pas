unit FDNetwork;
{$mode objfpc}{$H+}{$modeswitch objectivec1}
interface
uses Classes, SysUtils, CocoaAll;

type
  TFDBytesEvent = procedure(const Bytes: RawByteString) of object;
  TFDEndEvent = procedure(const ErrorText: string) of object;
  TFDTransfer = class
  private
    FSession: NSURLSession;
    FRequest: NSURLRequest;
    FDelegate: NSObject;
    FQueue: NSOperationQueue;
    FProxy: NSDictionary;
    FRetried, FReceived: Boolean;
    procedure Connect(Proxy: NSDictionary);
  public
    OnBytes: TFDBytesEvent;
    OnEnd: TFDEndEvent;
    constructor Create(Request: NSURLRequest; Queue: NSOperationQueue);
    destructor Destroy; override;
    procedure Start;
  end;

function FetchBytes(Request: NSURLRequest): NSData;
function HasProxyRoute(URL: NSURL): Boolean;

implementation
uses StrUtils;

function Env(const Key: string): string;
begin
  Result := GetEnvironmentVariable(LowerCase(Key));
  if Result = '' then Result := GetEnvironmentVariable(UpperCase(Key));
end;

function ProxyFor(URL: NSURL): NSDictionary;
var Raw, Host, Entry, Rule, Scheme: string; Rules: TStringArray; Proxy: NSURL;
    Dict: NSMutableDictionary; Port: NSNumber;
  procedure SetEntry(const Key: string; Value: id);
  begin
    Dict.setObject_forKey(Value, NSString.stringWithUTF8String(PChar(Key)));
  end;
begin
  Result := nil;
  if (URL = nil) or (URL.host = nil) then Exit;
  Host := LowerCase(URL.host.UTF8String);
  Rules := Env('no_proxy').Split([',']);
  for Entry in Rules do begin
    Rule := LowerCase(Trim(Entry));
    if StartsStr('.',Rule) then Delete(Rule,1,1);
    if (Rule = '*') or (Rule = Host) or ((Rule <> '') and EndsStr('.'+Rule,Host)) then Exit;
  end;
  Raw := Env(string(URL.scheme.UTF8String)+'_proxy');
  if Raw = '' then Raw := Env('all_proxy');
  if Raw = '' then Exit;
  if Pos('://',Raw) = 0 then Raw := 'http://'+Raw;
  Proxy := NSURL.URLWithString(NSString.stringWithUTF8String(PChar(Raw)));
  if (Proxy = nil) or (Proxy.host = nil) then Exit;
  Scheme := LowerCase(Proxy.scheme.UTF8String);
  Port := Proxy.port;
  Dict := NSMutableDictionary.dictionary;
  if (Scheme = 'socks5') or (Scheme = 'socks5h') then begin
    if Port = nil then Port := NSNumber.numberWithInt(1080);
    SetEntry('SOCKSEnable', NSNumber.numberWithInt(1));
    SetEntry('SOCKSProxy',Proxy.host);
    SetEntry('SOCKSPort',Port);
  end else if Scheme = 'http' then begin
    if Port = nil then Port := NSNumber.numberWithInt(80);
    SetEntry('HTTPEnable',NSNumber.numberWithInt(1));
    SetEntry('HTTPProxy',Proxy.host);
    SetEntry('HTTPPort',Port);
    SetEntry('HTTPSEnable',NSNumber.numberWithInt(1));
    SetEntry('HTTPSProxy',Proxy.host);
    SetEntry('HTTPSPort',Port);
  end else Exit;
  Result := Dict;
end;

function HasProxyRoute(URL: NSURL): Boolean;
begin
  Result := ProxyFor(URL) <> nil;
end;

type
  TFDSessionDelegate = objcclass(NSObject, NSURLSessionDataDelegateProtocol)
    Owner: TFDTransfer;
    procedure received(Session: NSURLSession; Task: NSURLSessionDataTask; Data: NSData);
      message 'URLSession:dataTask:didReceiveData:';
    procedure ended(Session: NSURLSession; Task: NSURLSessionTask; Error: NSError);
      message 'URLSession:task:didCompleteWithError:';
  end;

function StatusError(Task: NSURLSessionTask): string;
var Response: NSURLResponse; Code: NSInteger;
begin
  Result := '';
  Response := Task.response;
  if (Response = nil) or not Response.isKindOfClass(NSHTTPURLResponse.classClass) then
    Exit('Missing HTTP response');
  Code := NSHTTPURLResponse(Response).statusCode;
  if (Code < 200) or (Code >= 300) then Result := Format('HTTP %d',[Code]);
end;

procedure TFDSessionDelegate.received(Session: NSURLSession; Task: NSURLSessionDataTask; Data: NSData);
var Chunk: RawByteString; Reason: string;
begin
  if (Owner = nil) or (Session <> Owner.FSession) then Exit;
  Owner.FReceived := True;
  Reason := StatusError(Task);
  if Reason <> '' then Exit;
  if Assigned(Owner.OnBytes) then begin
    SetString(Chunk,PAnsiChar(Data.bytes),Data.length);
    Owner.OnBytes(Chunk);
  end;
end;

procedure TFDSessionDelegate.ended(Session: NSURLSession; Task: NSURLSessionTask; Error: NSError);
var Reason: string;
begin
  if (Owner = nil) or (Session <> Owner.FSession) then Exit;
  if (Error <> nil) and not Owner.FReceived and (Task.response = nil) and
     not Owner.FRetried and (Owner.FProxy <> nil) and
     Error.domain.isEqualToString(NSURLErrorDomain) and
     ((Error.code = NSURLErrorCannotFindHost) or (Error.code = NSURLErrorCannotConnectToHost) or
      (Error.code = NSURLErrorDNSLookupFailed) or (Error.code = NSURLErrorNotConnectedToInternet)) then begin
    Owner.FRetried := True;
    Session.finishTasksAndInvalidate;
    Owner.Connect(nil);
    Exit;
  end;
  if Error <> nil then Reason := Error.localizedDescription.UTF8String
  else Reason := StatusError(Task);
  Session.finishTasksAndInvalidate;
  if Assigned(Owner.OnEnd) then Owner.OnEnd(Reason);
end;

constructor TFDTransfer.Create(Request: NSURLRequest; Queue: NSOperationQueue);
begin
  inherited Create;
  FRequest := Request.copy;
  FQueue := Queue;
  FProxy := ProxyFor(Request.URL);
  if FProxy <> nil then FProxy.retain;
  FDelegate := TFDSessionDelegate.alloc.init;
  TFDSessionDelegate(FDelegate).Owner := Self;
end;

procedure TFDTransfer.Connect(Proxy: NSDictionary);
var Config: NSURLSessionConfiguration;
begin
  Config := NSURLSessionConfiguration.ephemeralSessionConfiguration;
  if Proxy <> nil then Config.setConnectionProxyDictionary(Proxy);
  if FSession <> nil then FSession.release;
  FSession := NSURLSession.sessionWithConfiguration_delegate_delegateQueue(Config,
    NSURLSessionDelegateProtocol(FDelegate), FQueue);
  FSession.retain;
  FSession.dataTaskWithRequest(FRequest).resume;
end;

procedure TFDTransfer.Start;
begin
  Connect(FProxy);
end;

destructor TFDTransfer.Destroy;
begin
  TFDSessionDelegate(FDelegate).Owner := nil;
  if FSession <> nil then begin
    FSession.invalidateAndCancel;
    FSession.release;
  end;
  FDelegate.release;
  if FProxy <> nil then FProxy.release;
  FRequest.release;
  inherited;
end;

type
  TCollector = class
    Data: NSMutableData;
    Signal: NSConditionLock;
    Failure: string;
    procedure Add(const Bytes: RawByteString);
    procedure Done(const ErrorText: string);
  end;

procedure TCollector.Add(const Bytes: RawByteString);
begin
  Data.appendBytes_length(PChar(Bytes),Length(Bytes));
end;

procedure TCollector.Done(const ErrorText: string);
begin
  Failure := ErrorText;
  Signal.lock;
  Signal.unlockWithCondition(1);
end;

function FetchBytes(Request: NSURLRequest): NSData;
var Collector: TCollector; Transfer: TFDTransfer; Queue: NSOperationQueue;
begin
  Collector := TCollector.Create;
  Queue := NSOperationQueue.alloc.init;
  Queue.setMaxConcurrentOperationCount(1);
  Collector.Data := NSMutableData.data;
  Collector.Signal := NSConditionLock.alloc.initWithCondition(0);
  Transfer := TFDTransfer.Create(Request,Queue);
  try
    Transfer.OnBytes := @Collector.Add;
    Transfer.OnEnd := @Collector.Done;
    Transfer.Start;
    Collector.Signal.lockWhenCondition(1);
    Collector.Signal.unlock;
    Queue.waitUntilAllOperationsAreFinished;
    if Collector.Failure <> '' then raise EInOutError.Create(Collector.Failure);
    Result := Collector.Data;
  finally
    Transfer.Free;
    Queue.release;
    Collector.Signal.release;
    Collector.Free;
  end;
end;
end.
