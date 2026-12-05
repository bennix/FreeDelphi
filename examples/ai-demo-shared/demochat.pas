unit DemoChat;
{$mode objfpc}{$H+}
interface
procedure RunDemo(const Title, Model, Question: string; WithImage: Boolean);
implementation
uses Interfaces, Forms, Controls, StdCtrls, ExtCtrls, SysUtils, Classes,
  Dialogs, FDMedia, FDAI, FDAIStream, FDMarkdown;

var DemoTitle, DemoModel, DemoQuestion: string; UseImage: Boolean;
type
  TChat = class(TForm)
  private
    PictureFile: string;
    Preview: TFDImageViewer;
    procedure ChoosePicture(Sender: TObject);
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
var Bar: TPanel; Choose: TButton; ProbeKey, Folder, AssetName: string;
begin
  inherited CreateNew(AOwner);
  Caption := DemoTitle + ' · ' + DemoModel;
  SetBounds(120, 120, 720, 440);
  Config := TFDAIEnvironment.Create(Self);
  Config.Model := DemoModel;
  ExpectTest := (ParamCount > 0) and (ParamStr(1) = '--probe');
  if ExpectTest then begin
    ReadLn(ProbeKey);
    Config.APIKey := ProbeKey;
    if ParamCount > 1 then Config.BaseURL := ParamStr(2);
    if UseImage then PictureFile := ParamStr(3);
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
  Prompt.Text := DemoQuestion;
  Status := TLabel.Create(Self);
  Status.Parent := Self;
  Status.Align := alBottom;
  Status.Caption := 'Ready';
  if UseImage then begin
    Choose := TButton.Create(Self);
    Choose.Parent := Self;
    Choose.Align := alTop;
    Choose.Caption := '选择小猫图片（PNG / JPEG）';
    Choose.OnClick := @ChoosePicture;
  end;
  Preview := TFDImageViewer.Create(Self);
  Preview.Parent := Self;
  Preview.Align := alLeft;
  Preview.Width := 210;
  if UseImage then AssetName := 'kitten.jpg' else AssetName := 'daylight.jpg';
  if PictureFile = '' then begin
    Folder := ExtractFileDir(ExpandFileName(ParamStr(0)));
    while (Folder <> '/') and not FileExists(Folder+'/assets/'+AssetName) do
      Folder := ExtractFileDir(Folder);
    if Folder <> '/' then PictureFile := Folder+'/assets/'+AssetName;
  end;
  if PictureFile <> '' then Preview.LoadImage(PictureFile);
  View := TFDStreamingMarkdownView.Create(Self);
  View.Parent := Self;
  View.Align := alClient;
end;

procedure TChat.ChoosePicture(Sender: TObject);
var Dialog: TOpenDialog;
begin
  Dialog := TOpenDialog.Create(Self);
  try
    Dialog.Filter := 'Images|*.png;*.jpg;*.jpeg';
    if Dialog.Execute then begin
      Preview.LoadImage(Dialog.FileName);
      PictureFile := Dialog.FileName;
    end;
  finally Dialog.Free end;
end;

procedure TChat.Toggle(Sender: TObject);
var Attachments: TFDAIAttachments;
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
    if UseImage then begin
      if PictureFile = '' then raise Exception.Create('请先选择一张小猫图片');
      Attachments := TFDAIAttachments.Create(nil);
      try
        Attachments.Add(PictureFile);
        Stream.Start(Prompt.Text, Attachments);
      finally Attachments.Free end;
    end else Stream.Start(Prompt.Text);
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

procedure RunDemo(const Title, Model, Question: string; WithImage: Boolean);
var Window: TChat; Deadline: QWord; Reported: Boolean;
begin
  try
  DemoTitle := Title; DemoModel := Model; DemoQuestion := Question; UseImage := WithImage;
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
end;
end.
