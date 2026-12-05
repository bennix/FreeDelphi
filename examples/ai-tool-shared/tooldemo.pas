unit ToolDemo;
{$mode objfpc}{$H+}
interface
uses Classes, Forms, SysUtils, StdCtrls, ToolWork, FDAI;

type
  TToolController = class(TComponent)
  private
    Job: TToolWork;
    RunButton, OpenButton: TButton;
    Output: TMemo;
    Path: string;
    procedure Finished(Sender: TObject);
  public
    procedure Start(Request: TFDAIRequest; Kind: TDemoKind; const Key, Base, Model, Prompt: string;
      RunControl, OpenControl: TButton; ResultControl: TMemo);
    procedure OpenResult;
    function Idle: Boolean;
  end;
procedure ProbeForm(KeyEdit, BaseEdit: TEdit; RunButton: TButton; Output: TMemo);

implementation
uses LCLIntf;

function TToolController.Idle: Boolean;
begin
  Result := Job = nil;
end;

procedure TToolController.Start(Request: TFDAIRequest; Kind: TDemoKind; const Key, Base, Model, Prompt: string;
  RunControl, OpenControl: TButton; ResultControl: TMemo);
begin
  if not Idle then Exit;
  Output := ResultControl;
  if Trim(Key) = '' then begin Output.Text := 'Enter your application API key.'; Exit end;
  RunButton := RunControl;
  OpenButton := OpenControl;
  if (Request = nil) or (Request.Environment = nil) then begin
    Output.Text := 'Assign Request.Environment in the form designer.';
    Exit;
  end;
  Job := TToolWork.Create(Kind);
  Request.Environment.APIKey := Key;
  Request.Environment.BaseURL := Base;
  Request.Environment.Model := Model;
  Job.Request := Request;
  Job.Prompt := Prompt;
  Job.OnTerminate := @Finished;
  Job.FreeOnTerminate := True;
  OpenButton.Enabled := False;
  RunButton.Enabled := False;
  Output.Text := 'Running…';
  Job.Start;
end;

procedure TToolController.Finished(Sender: TObject);
begin
  Output.Text := Job.Trace + LineEnding + Job.Answer + LineEnding + Job.Failure;
  Path := Job.Artifact;
  if Path <> '' then Output.Lines.Add(Path);
  if (ParamStr(1) = '--probe') and (Job.Failure <> '') then ExitCode := 1;
  OpenButton.Enabled := FileExists(Path);
  RunButton.Enabled := True;
  Job := nil;
end;

procedure TToolController.OpenResult;
begin
  OpenDocument(Path);
end;

procedure ProbeForm(KeyEdit, BaseEdit: TEdit; RunButton: TButton; Output: TMemo);
var Key: string;
begin
  ReadLn(Key);
  KeyEdit.Text := Key;
  if ParamCount > 1 then BaseEdit.Text := ParamStr(2);
  RunButton.Click;
  while not RunButton.Enabled do begin
    Application.ProcessMessages;
    Sleep(5);
  end;
  WriteLn(Output.Text);
end;
end.
