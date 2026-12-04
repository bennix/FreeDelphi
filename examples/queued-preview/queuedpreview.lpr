program QueuedPreview;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, StdCtrls, ExtCtrls,
  LResources, Graphics, Arrow, JSONPropStorage;

type
  TPreview = class(TForm)
  private
    Entry: TEdit;
    Apply: TButton;
    ResultPanel: TPanel;
    Queue: TLazComponentQueue;
    Idle: TIdleTimer;
    Store: TJSONPropStorage;
    Received: TLabel;
    DeliveredCount: Integer;
    procedure Enqueue(Sender: TObject);
    procedure Deliver(Sender: TObject);
    procedure Resolve(Reader: TReader; const AName: string; var AClass: TComponentClass);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Check;
  end;

constructor TPreview.Create(AOwner: TComponent);
var Direction: TArrow; Folder: string;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Queued label preview';
  SetBounds(120,120,640,240);
  if FindCmdLineSwitch('self-test') then Folder := GetTempDir + 'fd-preview-'+IntToStr(GetProcessID)
  else Folder := GetAppConfigDir(False);
  if not ForceDirectories(Folder) then raise EInOutError.Create(Folder);
  Store := TJSONPropStorage.Create(Self);
  Store.JsonFileName := IncludeTrailingPathDelimiter(Folder)+'preview.json';
  Store.RootObjectPath := 'Preview';
  Entry := TEdit.Create(Self);
  Entry.Parent := Self;
  Entry.SetBounds(16,40,240,30);
  Entry.Text := Store.ReadString('caption','Ready to preview');
  Direction := TArrow.Create(Self);
  Direction.Parent := Self;
  Direction.ArrowType := atRight;
  Direction.SetBounds(274,40,32,30);
  ResultPanel := TPanel.Create(Self);
  ResultPanel.Parent := Self;
  ResultPanel.SetBounds(324,25,284,70);
  Apply := TButton.Create(Self);
  Apply.Parent := Self;
  Apply.SetBounds(16,110,240,35);
  Apply.Caption := 'Queue preview';
  Apply.OnClick := @Enqueue;
  Queue := TLazComponentQueue.Create(Self);
  Queue.OnFindComponentClass := @Resolve;
  Idle := TIdleTimer.Create(Self);
  Idle.Enabled := False;
  Idle.Interval := 50;
  Idle.OnTimer := @Deliver;
  Idle.AutoEnabled := True;
end;

procedure TPreview.Resolve(Reader: TReader; const AName: string; var AClass: TComponentClass);
begin
  if SameText(AName,'TLabel') then AClass := TLabel;
end;

procedure TPreview.Enqueue(Sender: TObject);
var Template: TLabel; Packet: string;
begin
  Template := TLabel.Create(nil);
  try
    Template.Caption := Entry.Text;
    Packet := Queue.ConvertComponentAsString(Template);
    Queue.Write(Packet[1],Length(Packet));
    Idle.FireOnIdle := True;
  finally
    Template.Free;
  end;
end;

procedure TPreview.Deliver(Sender: TObject);
var Item: TComponent;
begin
  if not Queue.HasComponent then Exit;
  Item := nil;
  if not Queue.ReadComponent(Item,ResultPanel) then Exit;
  Received.Free;
  Received := TLabel(Item);
  Idle.FireOnIdle := Queue.HasComponent;
  Received.Parent := ResultPanel;
  Received.Align := alClient;
  Received.Alignment := taCenter;
  Received.Layout := tlCenter;
  Store.WriteString('caption',Received.Caption);
  Inc(DeliveredCount);
end;

procedure TPreview.Check;
var Deadline: QWord; Location: string;
begin
  Entry.Text := 'First preview';
  Apply.Click;
  Entry.Text := StringOfChar('x',6000)+' delivered on idle';
  Apply.Click;
  Deadline := GetTickCount64+3000;
  repeat
    Application.ProcessMessages;
    Application.Idle(False);
    Sleep(5);
  until (DeliveredCount = 2) or (GetTickCount64 >= Deadline);
  if (DeliveredCount <> 2) or not Assigned(Received) then raise Exception.Create('Idle delivery timed out');
  if (Received.Caption <> Entry.Text) or (Store.ReadString('caption','') <> Entry.Text)
    then raise Exception.Create('Preview or JSON persistence failed');
  Location := Store.JsonFileName;
  FreeAndNil(Store);
  DeleteFile(Location);
  RemoveDir(ExtractFileDir(Location));
end;

var Window: TPreview;
begin
  Application.Initialize;
  try
    Application.CreateForm(TPreview,Window);
    if FindCmdLineSwitch('self-test') then begin
      Window.Show;
      Window.Check;
    end else Application.Run;
  except
    on E: Exception do begin WriteLn(StdErr,E.Message); Halt(1) end;
  end;
end.
