unit FDTools;
{$mode objfpc}{$H+}{$modeswitch objectivec1}
interface
uses Classes, SysUtils, fpjson, FDAI;
type
  TFDAIToolSession = class;
  TFDToolEvent = procedure(Sender: TObject; Arguments: TJSONObject; var Value: string) of object;
  TFDAITool = class(TComponent)
  private
    FSession: TFDAIToolSession;
    FToolName, FDescription, FParameters: string;
    FOnExecute: TFDToolEvent;
    procedure SetSession(Value: TFDAIToolSession);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Session: TFDAIToolSession read FSession write SetSession;
    property ToolName: string read FToolName write FToolName;
    property Description: string read FDescription write FDescription;
    property Parameters: string read FParameters write FParameters;
    property OnExecute: TFDToolEvent read FOnExecute write FOnExecute;
  end;

  TFDAIToolSession = class(TFDAIRequest)
  private
    FTools: TList;
    FMaxRounds: Integer;
    function InvokeTool(const NameOfTool, Raw: string): string;
    function Definitions: TJSONArray;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function Run(const Prompt: string): string;
  published
    property MaxRounds: Integer read FMaxRounds write FMaxRounds default 6;
  end;

implementation
uses jsonparser, CocoaAll, FDNetwork;

constructor TFDAITool.Create(AOwner: TComponent);
begin
  inherited;
  FParameters := '{"type":"object","properties":{}}';
end;

procedure TFDAITool.SetSession(Value: TFDAIToolSession);
begin
  if FSession <> nil then FSession.FTools.Remove(Self);
  FSession := Value;
  if Value <> nil then Value.FTools.Add(Self);
end;

destructor TFDAITool.Destroy;
begin
  SetSession(nil);
  inherited;
end;

constructor TFDAIToolSession.Create(AOwner: TComponent);
begin
  inherited;
  FTools := TList.Create;
  FMaxRounds := 6;
end;

destructor TFDAIToolSession.Destroy;
begin
  while FTools.Count > 0 do TFDAITool(FTools.Last).Session := nil;
  FTools.Free;
  inherited;
end;

function TFDAIToolSession.Definitions: TJSONArray;
var I, J: Integer; Tool: TFDAITool; Schema: TJSONData;
begin
  Result := TJSONArray.Create;
  try
    for I := 0 to FTools.Count-1 do begin
      Tool := TFDAITool(FTools[I]);
      if (Tool.ToolName = '') or (Length(Tool.ToolName)>64) or not Assigned(Tool.OnExecute) then
        raise EConvertError.Create('Each tool needs a name and handler');
      for J := 1 to Length(Tool.ToolName) do
        if not (Tool.ToolName[J] in ['A'..'Z','a'..'z','0'..'9','_','-']) then
          raise EConvertError.Create('Invalid tool name');
      for J := 0 to I-1 do if TFDAITool(FTools[J]).ToolName=Tool.ToolName then
        raise EConvertError.Create('Duplicate tool: '+Tool.ToolName);
      Schema := GetJSON(Tool.Parameters);
      if not (Schema is TJSONObject) then begin Schema.Free; raise EConvertError.Create('Expected a tool schema object') end;
      Result.Add(TJSONObject.Create(['type','function','function',TJSONObject.Create([
        'name',Tool.ToolName,'description',Tool.Description,'parameters',Schema])]));
    end;
  except Result.Free; raise end;
end;

function TFDAIToolSession.InvokeTool(const NameOfTool, Raw: string): string;
var I: Integer; Tool: TFDAITool; Args: TJSONData; Error: TJSONObject;
begin
  try
    for I := 0 to FTools.Count-1 do begin
      Tool := TFDAITool(FTools[I]);
      if Tool.ToolName <> NameOfTool then Continue;
      Args := GetJSON(Raw);
      try
        if not (Args is TJSONObject) then raise EConvertError.Create('Expected object arguments');
        Result := '';
        Tool.OnExecute(Tool,TJSONObject(Args),Result);
      finally Args.Free end;
      Exit;
    end;
    raise EConvertError.Create('Unknown tool: '+NameOfTool);
  except on E: Exception do begin
    Error := TJSONObject.Create(['error',E.Message]);
    try Result := Error.AsJSON finally Error.Free end;
  end end;
end;

function TFDAIToolSession.Run(const Prompt: string): string;
var Body, Message, Call: TJSONObject;
    Messages, Calls, Tools: TJSONArray;
    Reply, Node: TJSONData;
    Pool: NSAutoreleasePool;
    Data: NSData;
    Raw, ID, ToolName: string;
    Round, I: Integer;
    Seen: TStringList;
begin
  if Environment=nil then raise EConvertError.Create('Assign an AI environment');
  if FMaxRounds<1 then raise ERangeError.Create('MaxRounds must be positive');
  Pool := NSAutoreleasePool.alloc.init;
  Body := TJSONObject.Create;
  Seen := TStringList.Create;
  try
    Seen.CaseSensitive := True;
    Body.Add('model',Environment.Model);
    Messages := TJSONArray.Create;
    Body.Add('messages',Messages);
    Messages.Add(TJSONObject.Create(['role','user','content',Prompt]));
    Tools := Definitions;
    if Tools.Count>0 then Body.Add('tools',Tools) else Tools.Free;
    for Round := 0 to FMaxRounds do begin
      Data := FetchBytes(BuildJSONRequest(ExcludeTrailingPathDelimiter(Environment.BaseURL) +
        '/chat/completions',Environment.ResolveKey,Body.AsJSON,False));
      SetString(Raw,PAnsiChar(Data.bytes),Data.length);
      Reply := GetJSON(NormalizedJSON(Raw));
      try
        Node := Reply.FindPath('error.message');
        if Assigned(Node) then raise EInOutError.Create(Node.AsString);
        Node := Reply.FindPath('choices[0].message');
        if not (Node is TJSONObject) then raise EConvertError.Create('Missing assistant message');
        Message := TJSONObject(Node);
        Node := Message.Find('tool_calls');
        if Assigned(Node) and not (Node.JSONType in [jtNull,jtArray]) then
          raise EConvertError.Create('Invalid tool_calls');
        if not (Node is TJSONArray) or (Node.Count=0) then begin
          Result := Message.Get('content','');
          if Trim(Result)='' then raise EConvertError.Create('Model returned an empty answer');
          Exit;
        end;
        if Round=FMaxRounds then raise ERangeError.Create('Tool round limit reached');
        Calls := TJSONArray(Node);
        if Calls.Count>32 then raise ERangeError.Create('Too many tool calls in one response');
        for I := 0 to Calls.Count-1 do begin
          Call := Calls.Objects[I];
          ID := Call.Get('id','');
          if (ID='') or (Seen.IndexOf(ID)>=0) then raise EConvertError.Create('Missing or repeated tool call ID');
          Seen.Add(ID);
          if (Call.Get('type','')<>'function') or not (Call.Find('function') is TJSONObject) then
            raise EConvertError.Create('Invalid function call');
        end;
        Messages.Add(Message.Clone);
        for I := 0 to Calls.Count-1 do begin
          Call := Calls.Objects[I];
          ToolName := Call.Objects['function'].Get('name','');
          Messages.Add(TJSONObject.Create(['role','tool','tool_call_id',Call.Get('id',''),
            'content',InvokeTool(ToolName,Call.Objects['function'].Get('arguments',''))]));
        end;
      finally Reply.Free end;
    end;
  finally Seen.Free; Body.Free; Pool.drain end;
end;
end.
