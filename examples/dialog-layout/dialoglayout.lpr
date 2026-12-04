program DialogLayout;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, StdCtrls, SysUtils, IDEWindowIntf;

type
  TPreview = class(TForm)
    constructor Create(AOwner: TComponent); override;
  end;
  TLauncher = class(TForm)
    constructor Create(AOwner: TComponent); override;
    procedure OpenPreview(Sender: TObject);
  end;

constructor TPreview.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  Caption := 'Resize this preview, then close it';
  SetBounds(140, 140, 360, 240);
  TIDEDialogLayoutStorage.Create(Self);
end;

constructor TLauncher.Create(AOwner: TComponent);
var Button: TButton;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Dialog layout';
  SetBounds(80, 80, 320, 120);
  Button := TButton.Create(Self);
  Button.Parent := Self;
  Button.Align := alClient;
  Button.Caption := 'Open preview';
  Button.OnClick := @OpenPreview;
end;

procedure TLauncher.OpenPreview(Sender: TObject);
var Preview: TPreview;
begin
  Preview := TPreview.Create(Self);
  try Preview.ShowModal finally Preview.Free end;
end;

var Launcher: TLauncher; Preview: TPreview;
begin
  Application.Initialize;
  Application.CreateForm(TLauncher, Launcher);
  if FindCmdLineSwitch('self-test') then begin
    Preview := TPreview.Create(Launcher);
    Preview.Show;
    Preview.SetBounds(140, 140, 510, 310);
    Preview.Close;
    Preview.Free;
    Preview := TPreview.Create(Launcher);
    try
      if (Preview.Width <> 510) or (Preview.Height <> 310) then Halt(1);
    finally Preview.Free end;
  end else Application.Run;
end.
