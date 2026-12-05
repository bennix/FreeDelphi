program ImageModels;
{$mode objfpc}{$H+}
uses cthreads, Math, Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Classes, SysUtils,
  FDAI, FDImageGen, FDMedia;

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
    Models: TComboBox;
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
var G: TFDImageGenerator;
  function Edit(const Hint, Initial: string): TEdit;
  begin
    Result := TEdit.Create(Self);
    Result.Parent := Self;
    Result.Align := alTop;
    Result.TextHint := Hint;
    Result.Text := Initial;
  end;
  procedure AddModel(Generator: TFDImageGenerator);
  begin
    Generator.Environment := Config;
    Models.Items.AddObject(Generator.Model, Generator);
  end;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | AI image models';
  SetBounds(100,100,720,600);
  Config := TFDAIEnvironment.Create(Self);
  GenerateButton := TButton.Create(Self);
  GenerateButton.Parent := Self;
  GenerateButton.Align := alTop;
  GenerateButton.Caption := 'Generate image';
  GenerateButton.OnClick := @StartJob;
  PromptEdit := Edit('Image prompt', 'A small blue sailboat on a calm lake, flat illustration');
  Models := TComboBox.Create(Self);
  Models.Parent := Self;
  Models.Align := alTop;
  Models.Style := csDropDownList;
  G := TFDOpenAIFlare.Create(Self);
  AddModel(G);
  AddModel(TFDGeminiNanoBanana.Create(Self));
  AddModel(TFDSeedreamFlash.Create(Self));
  Models.ItemIndex := 0;
  BaseEdit := Edit('API Base URL', Config.BaseURL);
  KeyEdit := Edit('Independent application API key', '');
  KeyEdit.PasswordChar := '*';
  Status := TLabel.Create(Self);
  Status.Parent := Self;
  Status.Align := alBottom;
  Status.Caption := 'Enter the application API key and choose a model.';
  Preview := TFDImageViewer.Create(Self);
  Preview.Parent := Self;
  Preview.Align := alClient;
  OnCloseQuery := @CanCloseStudio;
end;

procedure TStudio.StartJob(Sender: TObject);
begin
  if Assigned(Job) then Exit;
  Config.APIKey := KeyEdit.Text;
  Config.BaseURL := BaseEdit.Text;
  Job := TImageJob.Create(True);
  Job.FreeOnTerminate := True;
  Job.Generator := TFDImageGenerator(Models.Items.Objects[Models.ItemIndex]);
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

procedure TStudio.Probe;
var Key: string; Deadline: QWord;
begin
  Models.ItemIndex := StrToInt(ParamStr(2));
  ReadLn(Key);
  KeyEdit.Text := Key;
  if ParamCount > 2 then BaseEdit.Text := ParamStr(3);
  Show;
  GenerateButton.Click;
  Deadline := GetTickCount64 + 300000;
  while Assigned(Job) and (GetTickCount64 < Deadline) do begin
    Application.ProcessMessages;
    Sleep(5);
  end;
  if Assigned(Job) then raise Exception.Create('Timed out waiting for image');
  if not GenerateButton.Enabled or (Preview.Picture.Width < 1) then
    raise Exception.Create(Status.Caption);
  WriteLn(Models.Text, ' ', Preview.Picture.Width, 'x', Preview.Picture.Height);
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
