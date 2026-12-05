unit ToolDemo;
{$mode objfpc}{$H+}
interface
uses ToolWork;
procedure RunDemo(Kind: TDemoKind; const Title, DefaultPrompt: string);
implementation
uses Forms, Classes, Controls, StdCtrls, SysUtils, LCLIntf;
type
  TWindow = class(TForm)
  public
    Key,Base,Model,Prompt: TEdit;
    Output: TMemo;
    RunButton, OpenButton: TButton;
    Job: TToolWork;
    Kind: TDemoKind;
    Path: string;
    procedure Start(Sender:TObject);
    procedure Finished(Sender:TObject);
    procedure OpenResult(Sender:TObject);
    procedure Closing(Sender:TObject; var CanClose:Boolean);
  end;
procedure TWindow.Start(Sender:TObject);
begin
  if Job<>nil then Exit;
  if Trim(Key.Text)='' then begin Output.Text:='Enter your application API key.'; Exit end;
  Job:=TToolWork.Create(Kind);
  Job.Key:=Key.Text; Job.Model:=Model.Text; Job.BaseURL:=Base.Text; Job.Prompt:=Prompt.Text;
  Job.OnTerminate:=@Finished; Job.FreeOnTerminate:=True;
  RunButton.Enabled:=False; OpenButton.Enabled:=False; Output.Text:='Running…'; Job.Start;
end;
procedure TWindow.Finished(Sender:TObject);
begin
  Output.Text:=Job.Trace+LineEnding+Job.Answer+LineEnding+Job.Failure;
  Path:=Job.Artifact;
  if Path<>'' then Output.Lines.Add(Path);
  OpenButton.Enabled:=FileExists(Path); RunButton.Enabled:=True; Job:=nil;
end;
procedure TWindow.OpenResult(Sender:TObject);
begin
  OpenDocument(Path);
end;
procedure TWindow.Closing(Sender:TObject; var CanClose:Boolean);
begin
  CanClose:=Job=nil;
end;
procedure RunDemo(Kind:TDemoKind; const Title,DefaultPrompt:string);
var W:TWindow; J:TToolWork; K:string;
  function Edit(const Hint,Value:string; Y:Integer):TEdit;
  begin
    Result:=TEdit.Create(W); Result.Parent:=W; Result.SetBounds(12,Y,656,26);
    Result.Anchors:=[akLeft,akTop,akRight]; Result.TextHint:=Hint; Result.Text:=Value;
  end;
begin
  if ParamStr(1)='--probe' then begin
    J:=TToolWork.Create(Kind);
    try
      ReadLn(K); J.Key:=K; J.BaseURL:='https://zenmux.ai/api/v1';
      if ParamCount>1 then J.BaseURL:=ParamStr(2);
      J.Model:='openai/gpt-6.2-sol'; J.Prompt:=DefaultPrompt;
      J.Start; J.WaitFor;
      WriteLn(J.Trace,J.Answer,LineEnding,J.Artifact);
      if J.Failure<>'' then begin WriteLn(StdErr,J.Failure); ExitCode:=1 end;
    finally J.Free end;
    Exit;
  end;
  Application.Initialize;
  W:=TWindow.CreateNew(nil);
  try
    W.Kind:=Kind; W.Caption:=Title; W.SetBounds(100,100,680,490);
    W.Key:=Edit('ZenMux API Key','',12); W.Key.PasswordChar:='*';
    W.Base:=Edit('Base URL','https://zenmux.ai/api/v1',46);
    W.Model:=Edit('Model','openai/gpt-6.2-sol',80); W.Prompt:=Edit('Request',DefaultPrompt,114);
    W.RunButton:=TButton.Create(W); W.RunButton.Parent:=W; W.RunButton.SetBounds(12,150,110,28);
    W.RunButton.Caption:='Run / 运行'; W.RunButton.OnClick:=@W.Start;
    W.OpenButton:=TButton.Create(W); W.OpenButton.Parent:=W; W.OpenButton.SetBounds(132,150,180,28);
    W.OpenButton.Caption:='Open result / 打开结果'; W.OpenButton.Enabled:=False; W.OpenButton.OnClick:=@W.OpenResult;
    W.Output:=TMemo.Create(W); W.Output.Parent:=W; W.Output.SetBounds(12,186,656,290);
    W.Output.ReadOnly:=True; W.Output.ScrollBars:=ssAutoBoth; W.Output.Anchors:=[akLeft,akTop,akRight,akBottom];
    W.OnCloseQuery:=@W.Closing; W.ShowModal;
  finally W.Free end;
end;
end.
