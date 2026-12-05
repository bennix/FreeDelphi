unit ToolWork;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, fpjson, FDAI, FDTools;
type
  TDemoKind = (dkData, dkSystem, dkPDF);
  TToolWork = class(TThread)
  private
    Kind: TDemoKind;
    Rows: TJSONArray;
    Analyzed: Boolean;
    Summary: string;
    procedure Invoke(Sender: TObject; Args: TJSONObject; var Value: string);
    function MakeDataset(Args: TJSONObject): string;
    function Analyze: string;
    function Draw: string;
    function PDF(Args: TJSONObject): string;
  protected
    procedure Execute; override;
  public
    Key, BaseURL, Model, Prompt, Answer, Failure, Trace, Folder, Artifact: string;
    constructor Create(AKind: TDemoKind);
  end;
implementation
uses Process, Math, StrUtils, FileUtil;

function EscHTML(const S: string): string;
begin
  Result := StringReplace(S,'&','&amp;',[rfReplaceAll]);
  Result := StringReplace(Result,'<','&lt;',[rfReplaceAll]);
  Result := StringReplace(Result,'>','&gt;',[rfReplaceAll]);
end;

procedure Save(const Path, S: string);
var FileStream: TFileStream;
begin
  FileStream := TFileStream.Create(Path,fmCreate);
  try if S<>'' then FileStream.WriteBuffer(S[1],Length(S)) finally FileStream.Free end;
end;

function TextField(Obj: TJSONObject; const Field: string; Limit: Integer): string;
var V: TJSONData;
begin
  V := Obj.Find(Field);
  if (V=nil) or (V.JSONType<>jtString) then raise EConvertError.Create('Expected text: '+Field);
  Result := Trim(V.AsString);
  if (Result='') or (Length(Result)>Limit) then raise EConvertError.Create('Invalid text length: '+Field);
end;

constructor TToolWork.Create(AKind: TDemoKind);
begin
  inherited Create(True);
  Kind := AKind;
end;

function TToolWork.MakeDataset(Args: TJSONObject): string;
var Input: TJSONArray; Row: TJSONObject; I: Integer; LabelText, CSV: string; V: TJSONData;
begin
  Input := Args.Arrays['rows'];
  if not (Input.Count in [2..48]) then raise ERangeError.Create('Provide 2 to 48 rows');
  CSV := 'label,value'+LineEnding;
  for I := 0 to Input.Count-1 do begin
    Row := Input.Objects[I];
    LabelText := TextField(Row,'label',80);
    if (LabelText[1] in ['=','+','-','@',#9,#13]) or (Pos(#10,LabelText)>0) then
      raise EConvertError.Create('Invalid category label');
    V := Row.Find('value');
    if (V=nil) or (V.JSONType<>jtNumber) then raise EConvertError.Create('Expected numeric value');
    if Abs(V.AsFloat)>1e12 then raise ERangeError.Create('Value out of range');
    CSV := CSV+'"'+StringReplace(LabelText,'"','""',[rfReplaceAll])+'",'+V.AsJSON+LineEnding;
  end;
  Save(Folder+'/dataset.csv',CSV);
  FreeAndNil(Rows);
  Rows := TJSONArray(Input.Clone);
  Analyzed := False;
  Artifact := '';
  Result := Format('Saved %d synthetic rows to dataset.csv',[Rows.Count]);
end;

function TToolWork.Analyze: string;
var Total,V: Double; I,Peak: Integer;
begin
  if Rows=nil then raise EInvalidOp.Create('Create a dataset first');
  Total := 0; Peak := 0;
  for I := 0 to Rows.Count-1 do begin
    V := Rows.Objects[I].Floats['value']; Total := Total+V;
    if V>Rows.Objects[Peak].Floats['value'] then Peak := I;
  end;
  Summary := Format('Rows: %d | Sum: %.2f | Mean: %.2f | Maximum: %s (%.2f)',
    [Rows.Count,Total,Total/Rows.Count,Rows.Objects[Peak].Strings['label'],Rows.Objects[Peak].Floats['value']]);
  Analyzed := True;
  Result := Summary;
end;

function TToolWork.Draw: string;
var I,Width: Integer; V,Scale: Double; S: string;
begin
  if not Analyzed then raise EInvalidOp.Create('Analyze the dataset first');
  Scale := 0;
  for I := 0 to Rows.Count-1 do Scale := Max(Scale,Abs(Rows.Objects[I].Floats['value']));
  S := '<!doctype html><meta charset="utf-8"><title>Dataset analysis</title><style>body{font:16px system-ui;margin:3em}td{padding:.3em}.axis{width:300px;position:relative;height:18px;background:linear-gradient(90deg,transparent 49.8%,#999 50%,transparent 50.2%)}i{position:absolute;background:#16796b;height:16px}</style><h1>Synthetic dataset</h1><p>'+EscHTML(Summary)+'</p><table>';
  for I := 0 to Rows.Count-1 do begin
    V := Rows.Objects[I].Floats['value'];
    if Scale=0 then Width:=0 else Width:=Round(150*Abs(V)/Scale);
    S := S+'<tr><td>'+EscHTML(Rows.Objects[I].Strings['label'])+'</td><td><div class="axis"><i style="left:'+
      IntToStr(150-Ord(V<0)*Width)+'px;width:'+IntToStr(Width)+'px"></i></div></td><td>'+
      Rows.Objects[I].Find('value').AsJSON+'</td></tr>';
  end;
  Save(Folder+'/chart.html',S+'</table>');
  Artifact := Folder+'/chart.html';
  Result := 'Created chart.html. '+Summary;
end;

function TeXText(const S: string): string;
var C: Char;
begin
  Result := '';
  for C in S do case C of
    '#','$','%','&','_','{','}': Result:=Result+'\'+C;
    '\': Result:=Result+'\textbackslash{}';
    '~': Result:=Result+'\textasciitilde{}';
    '^': Result:=Result+'\textasciicircum{}';
    else if (C>=#32) and (C<=#126) then Result:=Result+C
      else raise EConvertError.Create('Use printable English text for this pdfLaTeX demo');
  end;
end;

function TToolWork.PDF(Args: TJSONObject): string;
var Source,Log,Engine: string; Lines: TJSONArray; I: Integer;
begin
  Engine := '/Library/TeX/texbin/pdflatex';
  if not FileExists(Engine) then Engine := FindDefaultExecutablePath('pdflatex');
  if Engine='' then raise EInOutError.Create('Install pdfLaTeX (BasicTeX or TeX Live)');
  Source := '\documentclass{article}\begin{document}\section*{'+TeXText(TextField(Args,'title',150))+'}'+LineEnding;
  Lines := Args.Arrays['paragraphs'];
  if not (Lines.Count in [1..12]) then raise ERangeError.Create('Provide 1 to 12 paragraphs');
  for I := 0 to Lines.Count-1 do begin
    if (Lines[I].JSONType<>jtString) or (Length(Lines.Strings[I])>1600) then raise EConvertError.Create('Invalid paragraph');
    Source := Source+TeXText(Lines.Strings[I])+'\par'+LineEnding;
  end;
  Save(Folder+'/report.tex',Source+'\end{document}');
  if not RunCommandInDir(Folder,Engine,['-no-shell-escape','-halt-on-error','-interaction=batchmode','report.tex'],Log) then
    raise EInOutError.Create('PDF compilation failed. See report.log');
  Artifact := Folder+'/report.pdf';
  Result := 'Compiled report.pdf with pdfLaTeX';
end;

procedure TToolWork.Invoke(Sender: TObject; Args: TJSONObject; var Value: string);
var Name,Cmd: string; OK: Boolean;
begin
  Name := TFDAITool(Sender).ToolName;
  if Name='create_dataset' then Value := MakeDataset(Args)
  else if Name='analyze_dataset' then Value := Analyze
  else if Name='draw_chart' then Value := Draw
  else if Name='make_pdf' then Value := PDF(Args)
  else begin
    Cmd := TextField(Args,'query',40);
    if Cmd='os_version' then OK := RunCommand('/usr/bin/sw_vers',['-productVersion'],Value)
    else if Cmd='architecture' then OK := RunCommand('/usr/bin/uname',['-m'],Value)
    else raise EConvertError.Create('Select os_version or architecture');
    if not OK then raise EInOutError.Create('System query failed');
    Value := Trim(Value);
  end;
  Trace := Trace+Name+' → '+Value+LineEnding;
end;

procedure TToolWork.Execute;
const Empty = '{"type":"object","properties":{},"additionalProperties":false}';
var Env: TFDAIEnvironment; Session: TFDAIToolSession; ID: TGUID; Guide: string;
  procedure RegisterTool(const Name,Desc,Schema: string);
  var T: TFDAITool;
  begin
    T := TFDAITool.Create(Env); T.ToolName:=Name; T.Description:=Desc;
    T.Parameters:=Schema; T.OnExecute:=@Invoke; T.Session:=Session;
  end;
begin
  Env := TFDAIEnvironment.Create(nil);
  try
    try
      if Kind<>dkSystem then begin
        Folder := IncludeTrailingPathDelimiter(GetUserDir)+'Documents/FreeDelphi Tool Examples';
        if not ForceDirectories(Folder) and not DirectoryExists(Folder) then
          raise EInOutError.Create('Cannot create results folder');
        CreateGUID(ID);
        Folder := Folder+'/'+GUIDToString(ID);
        if not CreateDir(Folder) then raise EInOutError.Create('Cannot create run folder');
      end;
      Env.APIKey:=Key; Env.BaseURL:=BaseURL; Env.Model:=Model;
      Session:=TFDAIToolSession.Create(Env); Session.Environment:=Env;
      case Kind of
        dkData: begin
          RegisterTool('create_dataset','Store synthetic labeled numeric values requested by the user.',
            '{"type":"object","properties":{"rows":{"type":"array","items":{"type":"object","properties":{"label":{"type":"string"},"value":{"type":"number"}},"required":["label","value"]}}},"required":["rows"]}');
          RegisterTool('analyze_dataset','Compute statistics of the stored rows.',Empty);
          RegisterTool('draw_chart','Create the bar chart from the analyzed rows.',Empty);
          Guide:='Generate synthetic data for this request. Call create_dataset, analyze_dataset and draw_chart in that order before answering.';
        end;
        dkSystem: begin
          RegisterTool('system_info','Run one local macOS diagnostic and return its actual stdout.',
            '{"type":"object","properties":{"query":{"type":"string","enum":["os_version","architecture"]}},"required":["query"]}');
          Guide:='Use system_info for the requested values, then report actual results.';
        end;
        dkPDF: begin
          RegisterTool('make_pdf','Compile an English report using pdfLaTeX.',
            '{"type":"object","properties":{"title":{"type":"string"},"paragraphs":{"type":"array","items":{"type":"string"}}},"required":["title","paragraphs"]}');
          Guide:='Call make_pdf with plain printable ASCII English title and paragraphs, then summarize.';
        end;
      end;
      Answer:=Session.Run(Guide+LineEnding+Prompt);
      if (Trace='') or ((Kind<>dkSystem) and (Artifact='')) then
        raise EInvalidOp.Create('The model finished without producing the requested tool result. '+Answer);
    except on E:Exception do Failure:=E.Message end;
  finally Rows.Free; Env.Free end;
end;
end.
