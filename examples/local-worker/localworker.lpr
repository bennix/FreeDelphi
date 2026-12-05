program LocalWorker;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, SysUtils, SimpleIPC, Process, UTF8Process, AsyncProcess,
  XMLConf, EventLog, WorkerForm;

procedure Worker(const Channel, Instance: string);
var Client: TSimpleIPCClient;
begin
  Client := TSimpleIPCClient.Create(nil);
  try
    Client.ServerID := Channel;
    Client.ServerInstance := Instance;
    Client.Active := True;
    Client.SendStringMessage('Inventory complete');
  finally
    Client.Free;
  end;
end;

procedure RunExample(Window: TWorkerResultForm);
var
  Server: TSimpleIPCServer;
  Background: TAsyncProcess;
  Inspect: TProcess;
  ShowResult: TProcessUTF8;
  Config: TXMLConfig;
  Log: TEventLog;
  Owner: TComponent;
  Folder, StatusFile, Report: string;
  Deadline: QWord;
  SelfTest: Boolean;
begin
  SelfTest := (ParamCount = 1) and (ParamStr(1) = '--self-test');
  Owner := TComponent.Create(nil);
  try
    if SelfTest then
      Folder := GetTempDir + 'freedelphi-worker-' + IntToStr(GetProcessID)
    else Folder := GetAppConfigDir(False);
    if not ForceDirectories(Folder) then raise EInOutError.Create(Folder);
    StatusFile := IncludeTrailingPathDelimiter(Folder) + 'status.xml';
    Config := TXMLConfig.Create(Owner);
    Config.FileName := StatusFile;
    Log := TEventLog.Create(Owner);
    Log.LogType := ltFile;
    Log.FileName := IncludeTrailingPathDelimiter(Folder) + 'worker.log';
    Log.Active := True;
    Server := TSimpleIPCServer.Create(Owner);
    Server.ServerID := 'freedelphiworker' + IntToStr(GetProcessID);
    Server.Active := True;
    Background := TAsyncProcess.Create(Owner);
    Background.Executable := ExpandFileName(ParamStr(0));
    Background.Parameters.Add('--worker');
    Background.Parameters.Add(Server.ServerID);
    Background.Parameters.Add(Server.InstanceID);
    Background.Execute;
    Deadline := GetTickCount64 + 10000;
    while not Server.PeekMessage(10, True) do begin
      Application.ProcessMessages;
      if GetTickCount64 >= Deadline then raise Exception.Create('Worker response timed out');
    end;
    Report := Server.StringMessage;
    Background.WaitOnExit(2000);
    if Background.Running or (Background.ExitStatus <> 0) or (Report <> 'Inventory complete') then
      raise Exception.Create('Worker did not complete');
    Log.Info(Report);
    Config.SetValue('Worker/LastResult', UnicodeString(Report));
    Config.Flush;
    Inspect := TProcess.Create(Owner);
    Inspect.Executable := '/bin/test';
    Inspect.Parameters.Add('-s');
    Inspect.Parameters.Add(Log.FileName);
    Inspect.Options := [poWaitOnExit];
    Inspect.Execute;
    if Inspect.ExitStatus <> 0 then raise Exception.Create('No log was written');
    ShowResult := TProcessUTF8.Create(Owner);
    ShowResult.Executable := '/bin/cat';
    ShowResult.Parameters.Add(StatusFile);
    ShowResult.Options := [poWaitOnExit, poUsePipes];
    ShowResult.Execute;
    with TStringList.Create do
    try
      LoadFromStream(ShowResult.Output);
      if (ShowResult.ExitStatus <> 0) or (Pos(Report, Text) = 0) then
        raise Exception.Create('Status XML is missing the worker result');
      WriteLn(Text);
      if Assigned(Window) then Window.OutputView.Text := Text + LineEnding + Folder;
    finally
      Free;
    end;
    if SelfTest then begin
      Log.Active := False;
      DeleteFile(Log.FileName);
      DeleteFile(StatusFile);
      RemoveDir(Folder);
    end else WriteLn('Results: ', Folder);
  finally
    Owner.Free;
  end;
end;

var Window: TWorkerResultForm;
begin
  if (ParamCount = 3) and (ParamStr(1) = '--worker') then Worker(ParamStr(2), ParamStr(3))
  else begin
    Application.Initialize;
    try
      if (ParamCount = 1) and (ParamStr(1) = '--self-test') then RunExample(nil)
      else begin
        Application.CreateForm(TWorkerResultForm, Window);
        RunExample(Window);
        Application.Run;
      end;
    except
      on E: Exception do begin
        WriteLn(StdErr, E.Message);
        ExitCode := 1;
      end;
    end;
  end;
end.
