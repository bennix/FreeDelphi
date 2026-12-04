program StreamChat;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, StdCtrls, ExtCtrls, SysUtils, Classes,
  FDAI, FDAIStream, FDMarkdown;

type
  TChat = class(TForm)
  private
    Prompt, KeyEdit, BaseEdit: TEdit;
    Config: TFDAIEnvironment;
    Actions: TButton;
    View: TFDStreamingMarkdownView;
    Stream: TFDAIStream;
    Status: TLabel;
    ExpectTest, DidFinish: Boolean;
    Updates: Integer;
    procedure Toggle(Sender: TObject);
    procedure Chunk(Sender: TObject; const Delta: string);
    procedure Complete(Sender: TObject);
    procedure Failed(Sender: TObject; const Reason: string);
  public
    constructor Create(AOwner: TComponent); override;
  end;

constructor TChat.Create(AOwner: TComponent);
var Bar: TPanel; ProbeKey: string;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Streaming Markdown';
  SetBounds(120, 120, 720, 440);
  Config := TFDAIEnvironment.Create(Self);
  ExpectTest := (ParamCount > 0) and (ParamStr(1) = '--probe');
  if ExpectTest and (ParamCount > 1) then begin
    Config.BaseURL := ParamStr(2);
    Config.APIKey := 'fixture';
  end else if ExpectTest then begin
    ReadLn(ProbeKey);
    Config.APIKey := ProbeKey;
  end;
  BaseEdit := TEdit.Create(Self);
  BaseEdit.Parent := Self;
  BaseEdit.Align := alTop;
  BaseEdit.Text := Config.BaseURL;
  BaseEdit.TextHint := 'API base URL';
  KeyEdit := TEdit.Create(Self);
  KeyEdit.Parent := Self;
  KeyEdit.Align := alTop;
  KeyEdit.PasswordChar := '*';
  KeyEdit.TextHint := 'Application API key';
  Stream := TFDAIStream.Create(Self);
  Stream.Environment := Config;
  Stream.OnDelta := @Chunk;
  Stream.OnComplete := @Complete;
  Stream.OnError := @Failed;
  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alTop;
  Bar.Height := 40;
  Actions := TButton.Create(Self);
  Actions.Parent := Bar;
  Actions.Align := alRight;
  Actions.Caption := 'Send';
  Actions.OnClick := @Toggle;
  Prompt := TEdit.Create(Self);
  Prompt.Parent := Bar;
  Prompt.Align := alClient;
  Prompt.Text := 'Give three short Markdown bullets about Object Pascal.';
  Status := TLabel.Create(Self);
  Status.Parent := Self;
  Status.Align := alBottom;
  Status.Caption := 'Ready';
  View := TFDStreamingMarkdownView.Create(Self);
  View.Parent := Self;
  View.Align := alClient;
end;

procedure TChat.Toggle(Sender: TObject);
begin
  if Stream.Active then begin
    Stream.Cancel;
    View.Flush;
    Status.Caption := 'Stopped';
    Actions.Caption := 'Send';
    Exit;
  end;
  try
    if not ExpectTest then begin
      Config.APIKey := KeyEdit.Text;
      Config.BaseURL := BaseEdit.Text;
    end;
    View.Clear;
    Updates := 0;
    Stream.Start(Prompt.Text);
    Status.Caption := 'Waiting';
    Actions.Caption := 'Stop';
  except
    on E: Exception do Failed(Self, E.Message);
  end;
end;

procedure TChat.Chunk(Sender: TObject; const Delta: string);
begin
  Inc(Updates);
  View.Append(Delta);
  Status.Caption := Format('Received %d updates', [Updates]);
end;

procedure TChat.Complete(Sender: TObject);
begin
  View.Flush;
  Status.Caption := 'Complete';
  Actions.Caption := 'Send';
  DidFinish := True;
end;

procedure TChat.Failed(Sender: TObject; const Reason: string);
begin
  View.Flush;
  Actions.Caption := 'Send';
  Status.Caption := Reason;
  if ExpectTest then WriteLn(StdErr, Reason);
end;

var Window: TChat; Deadline: QWord; Reported: Boolean;
begin
  try
  Application.Initialize;
  Application.CreateForm(TChat, Window);
  if not Window.ExpectTest then Application.Run
  else begin
    Window.Show;
    Reported := False;
    Window.Actions.Click;
    Deadline := GetTickCount64 + 120000;
    while Window.Stream.Active and (GetTickCount64 < Deadline) do begin
      Application.ProcessMessages;
      if not Reported and Window.Stream.Active and (Window.View.RenderedText <> '') then begin
        WriteLn('Rendered before completion');
        Flush(Output);
        Reported := True;
      end;
      Sleep(5);
    end;
    if not Window.DidFinish or (Window.Updates = 0) then Halt(1);
    WriteLn('Updates: ', Window.Updates, LineEnding, Window.View.RenderedText);
  end;
  except
    on E: Exception do begin
      WriteLn(StdErr, E.ClassName, ': ', E.Message);
      Halt(1);
    end;
  end;
end.
