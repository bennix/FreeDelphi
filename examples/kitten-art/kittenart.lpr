program KittenArt;
{$mode objfpc}{$H+}
uses cthreads, Math, Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Classes, SysUtils,
  Dialogs, Graphics, FDAI, FDImageGen, FDMedia;

type
  TImageJob = class(TThread)
  public
    Generator: TFDImageGenerator;
    Prompt, Location, Failure: string;
    procedure Execute; override;
  end;
  TStudio = class(TForm)
  private
    Config: TFDAIEnvironment;
    Generator: TFDOpenAIFlare;
    SaveButton: TButton;
    procedure SaveImage(Sender: TObject);
  private
    KeyEdit, BaseEdit, PromptEdit: TEdit;
    GenerateButton: TButton;
    Preview: TFDImageViewer;
    Status: TLabel;
    Job: TImageJob;
    procedure StartJob(Sender: TObject);
    procedure Finished(Sender: TObject);
    procedure CanCloseStudio(Sender: TObject; var CanClose: Boolean);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Probe;
  end;

procedure TImageJob.Execute;
begin
  try
    Location := Generator.Generate(Prompt);
  except
    on E: Exception do Failure := E.Message;
  end;
end;

constructor TStudio.Create(AOwner: TComponent);
var Folder: string;

  function Edit(const Hint, Initial: string): TEdit;
  begin
    Result := TEdit.Create(Self);
    Result.Parent := Self;
    Result.Align := alTop;
    Result.TextHint := Hint;
    Result.Text := Initial;
  end;
begin
  inherited CreateNew(AOwner);
  Caption := '画一只小猫 · openai/gpt-image-2.5-flare';
  SetBounds(100,100,720,600);
  Config := TFDAIEnvironment.Create(Self);
  GenerateButton := TButton.Create(Self);
  GenerateButton.Parent := Self;
  GenerateButton.Align := alTop;
  GenerateButton.Caption := '画一只小猫';
  GenerateButton.OnClick := @StartJob;
  PromptEdit := Edit('Image prompt', '画一只坐在窗台上的橘色小猫，柔和的自然光，画面中只有一只猫。');
  Generator := TFDOpenAIFlare.Create(Self);
  Generator.Environment := Config;
  Generator.Model := 'openai/gpt-image-2.5-flare';
  SaveButton := TButton.Create(Self);
  SaveButton.Parent := Self;
  SaveButton.Align := alBottom;
  SaveButton.Caption := '保存小猫图片（PNG）';
  SaveButton.Enabled := False;
  SaveButton.OnClick := @SaveImage;
  BaseEdit := Edit('API Base URL', Config.BaseURL);
  KeyEdit := Edit('Independent application API key', '');
  KeyEdit.PasswordChar := '*';
  Status := TLabel.Create(Self);
  Status.Parent := Self;
  Status.Align := alBottom;
  Status.Caption := '输入应用自己的 ZenMux API Key 后点击绘图。';
  Preview := TFDImageViewer.Create(Self);
  Preview.Parent := Self;
  Preview.Align := alClient;
  Folder := ExtractFileDir(ExpandFileName(ParamStr(0)));
  while (Folder <> '/') and not FileExists(Folder + '/assets/kitten.png') do
    Folder := ExtractFileDir(Folder);
  if Folder <> '/' then begin
    Preview.LoadImage(Folder + '/assets/kitten.png');
    SaveButton.Enabled := True;
    Status.Caption := '预览：模型生成的示例图。填写密钥后可重新绘制。';
  end;
  OnCloseQuery := @CanCloseStudio;
end;

procedure TStudio.StartJob(Sender: TObject);
begin
  if Assigned(Job) then Exit;
  Config.APIKey := KeyEdit.Text;
  Config.BaseURL := BaseEdit.Text;
  Job := TImageJob.Create(True);
  Job.FreeOnTerminate := True;
  Job.Generator := Generator;
  Job.Prompt := PromptEdit.Text;
  Job.OnTerminate := @Finished;
  GenerateButton.Enabled := False;
  Status.Caption := 'Generating image...';
  Job.Start;
end;

procedure TStudio.Finished(Sender: TObject);
begin
  try
    if Job.Failure <> '' then Status.Caption := Job.Failure
    else begin
      Preview.LoadImage(Job.Location);
      SaveButton.Enabled := True;
      Status.Caption := Format('%d × %d', [Preview.Picture.Width, Preview.Picture.Height]);
    end;
  except
    on E: Exception do Status.Caption := E.Message;
  end;
  GenerateButton.Enabled := True;
  Job := nil;
end;

procedure TStudio.CanCloseStudio(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := Job = nil;
end;

procedure TStudio.SaveImage(Sender: TObject);
var Dialog: TSaveDialog; PNG: TPortableNetworkGraphic;
begin
  Dialog := TSaveDialog.Create(Self);
  try
    Dialog.DefaultExt := 'png';
    Dialog.Filter := 'PNG|*.png';
    Dialog.FileName := 'kitten.png';
    Dialog.Options := Dialog.Options + [ofOverwritePrompt];
    if not Dialog.Execute then Exit;
    PNG := TPortableNetworkGraphic.Create;
    try PNG.Assign(Preview.Picture.Graphic); PNG.SaveToFile(Dialog.FileName) finally PNG.Free end;
  finally Dialog.Free end;
end;

procedure TStudio.Probe;
var Key: string; PNG: TPortableNetworkGraphic; Deadline: QWord;
begin
  ReadLn(Key);
  KeyEdit.Text := Key;
  if ParamCount > 2 then BaseEdit.Text := ParamStr(3);
  if ParamCount > 3 then PromptEdit.Text := ParamStr(4);
  Show;
  GenerateButton.Click;
  Deadline := GetTickCount64 + 300000;
  while Assigned(Job) and (GetTickCount64 < Deadline) do begin
    Application.ProcessMessages;
    Sleep(5);
  end;
  if Assigned(Job) or (Status.Caption <> Format('%d × %d', [Preview.Picture.Width, Preview.Picture.Height])) then
    raise Exception.Create(Status.Caption);
  PNG := TPortableNetworkGraphic.Create;
  try PNG.Assign(Preview.Picture.Graphic); PNG.SaveToFile(ParamStr(2)) finally PNG.Free end;
  WriteLn(Generator.Model,' ',Preview.Picture.Width,'x',Preview.Picture.Height);
end;

var Studio: TStudio;
begin
  { Metal rendering queues inherit the Cocoa main thread's floating-point mask. }
  {$if defined(DARWIN) and defined(CPUAARCH64)}
  SetExceptionMask([Low(TFPUException)..High(TFPUException)]);
  {$endif}
  Application.Initialize;
  try
    Application.CreateForm(TStudio, Studio);
    if ParamStr(1) = '--probe' then Studio.Probe else Application.Run;
  except
    on E: Exception do begin WriteLn(StdErr, E.Message); Halt(1) end;
  end;
end.
