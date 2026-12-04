unit ConfigForm;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, StdCtrls, FDAI;
type
  TConfigWindow = class(TForm)
    Environment: TFDAIEnvironment;
    Request: TFDAIRequest;
    KeyEdit, BaseEdit, ModelEdit: TEdit;
    KeyLabel, BaseLabel, ModelLabel, StatusLabel: TLabel;
    ApplyButton: TButton;
    procedure ApplyClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  end;
implementation
{$R *.lfm}
procedure TConfigWindow.FormCreate(Sender: TObject);
begin
  BaseEdit.Text := Environment.BaseURL;
  ModelEdit.Text := Environment.Model;
end;

procedure TConfigWindow.ApplyClick(Sender: TObject);
begin
  if (Trim(KeyEdit.Text) = '') or (Trim(BaseEdit.Text) = '') or (Trim(ModelEdit.Text) = '') then begin
    StatusLabel.Caption := 'Enter a key, API base URL and model.';
    Exit;
  end;
  Environment.APIKey := KeyEdit.Text;
  Environment.BaseURL := Trim(BaseEdit.Text);
  Environment.Model := Trim(ModelEdit.Text);
  StatusLabel.Caption := 'Configured for ' + Request.Environment.Model;
end;
end.
