program KittenArt;
{$mode objfpc}{$H+}
uses cthreads, FDCocoaFloat, Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Classes, SysUtils,
  Dialogs, Graphics, FDAI, FDImageGen, FDMedia, kittenartlayout;

type
  TImageJob = class(TThread)
  public
    Generator: TFDImageGenerator;
    Prompt, Location, Failure: string;
    procedure Execute; override;
  end;
  TStudio = class(TKittenartLayout)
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
  PrepareCocoaThread;
  try
    Location := Generator.Generate(Prompt);
  except
    on E: Exception do Failure := E.Message;
  end;
end;

constructor TStudio.Create(AOwner: TComponent);
var Folder: string;

begin
  inherited Create(AOwner);

  Config := Request.ConfiguredEnvironment;
  GenerateButton := LayoutGenerateButton;
  GenerateButton.OnClick := @StartJob;
  PromptEdit := LayoutPromptEdit;
  Generator := TFDOpenAIFlare.Create(Self);
  Generator.Request := Request;
  Generator.Model := 'openai/gpt-image-2.6-flare';
  SaveButton := LayoutSaveButton;
  SaveButton.Enabled := False;
  SaveButton.OnClick := @SaveImage;
  BaseEdit := LayoutBaseEdit;
  BaseEdit.Text := Config.BaseURL;
  KeyEdit := LayoutKeyEdit;
  Status := LayoutStatus;
  Preview := LayoutPreview;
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
  Application.Initialize;
  try
    Application.CreateForm(TStudio, Studio);
    if ParamStr(1) = '--probe' then Studio.Probe else Application.Run;
  except
    on E: Exception do begin WriteLn(StdErr, E.Message); Halt(1) end;
  end;
end.
