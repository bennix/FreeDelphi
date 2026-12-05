program ImageModels;
{$mode objfpc}{$H+}
uses cthreads, Math, Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Classes, SysUtils,
  FDAI, FDImageGen, FDMedia, imagemodelslayout;

type
  TImageJob = class(TThread)
  public
    Generator: TFDImageGenerator;
    Prompt, Location, Failure: string;
    procedure Execute; override;
  end;
  TStudio = class(TImagemodelsLayout)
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
  procedure AddModel(Generator: TFDImageGenerator);
  begin
    Generator.Environment := Config;
    Models.Items.AddObject(Generator.Model, Generator);
  end;
begin
  inherited Create(AOwner);

  Config := TFDAIEnvironment.Create(Self);
  GenerateButton := LayoutGenerateButton;
  GenerateButton.OnClick := @StartJob;
  PromptEdit := LayoutPromptEdit;
  Models := LayoutModels;
  Models.Style := csDropDownList;
  G := TFDOpenAIFlare.Create(Self);
  AddModel(G);
  AddModel(TFDGeminiNanoBanana.Create(Self));
  AddModel(TFDSeedreamFlash.Create(Self));
  Models.ItemIndex := 0;
  BaseEdit := LayoutBaseEdit;
  BaseEdit.Text := Config.BaseURL;
  KeyEdit := LayoutKeyEdit;
  Status := LayoutStatus;
  Preview := LayoutPreview;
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
