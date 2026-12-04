program Survey;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Classes, SysUtils;

type
  TSurvey = class(TForm)
  private
    Participant: TEdit;
    Language: TComboBox;
    Newsletter: TCheckBox;
    Submissions: TListBox;
    Submit: TButton;
    procedure AddResponse(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  end;

constructor TSurvey.Create(AOwner: TComponent);
var
  Header: TPanel;
  Prompt: TLabel;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Developer survey';
  SetBounds(120, 120, 520, 380);
  Header := TPanel.Create(Self);
  Header.Parent := Self;
  Header.Align := alTop;
  Header.Height := 164;
  Prompt := TLabel.Create(Self);
  Prompt.Parent := Header;
  Prompt.Caption := 'Your name';
  Prompt.SetBounds(16, 12, 140, 24);
  Participant := TEdit.Create(Self);
  Participant.Parent := Header;
  Participant.SetBounds(16, 36, 190, 28);
  Prompt.FocusControl := Participant;
  Language := TComboBox.Create(Self);
  Language.Parent := Header;
  Language.Style := csDropDownList;
  Language.SetBounds(224, 36, 170, 28);
  Language.Items.Add('Object Pascal');
  Language.Items.Add('Swift');
  Language.ItemIndex := 0;
  Newsletter := TCheckBox.Create(Self);
  Newsletter.Parent := Header;
  Newsletter.Caption := 'Subscribe to updates';
  Newsletter.SetBounds(16, 76, 240, 24);
  Submit := TButton.Create(Self);
  Submit.Parent := Header;
  Submit.Caption := 'Add response';
  Submit.SetBounds(16, 112, 145, 32);
  Submit.OnClick := @AddResponse;
  Submissions := TListBox.Create(Self);
  Submissions.Parent := Self;
  Submissions.Align := alClient;
end;

procedure TSurvey.AddResponse(Sender: TObject);
var Entry: string;
begin
  if Trim(Participant.Text) = '' then begin
    Participant.SetFocus;
    Exit;
  end;
  Entry := Trim(Participant.Text) + ' | ' + Language.Text;
  if Newsletter.Checked then Entry := Entry + ' | subscribed';
  Submissions.Items.Add(Entry);
  Participant.Clear;
end;

var Window: TSurvey;
begin
  Application.Initialize;
  Application.CreateForm(TSurvey, Window);
  if FindCmdLineSwitch('self-test') then begin
    Window.Show;
    Window.Participant.Text := 'Ada';
    Window.Language.ItemIndex := 1;
    Window.Newsletter.Checked := True;
    Window.Submit.Click;
    if (Window.Submissions.Items.Count <> 1) or
       (Window.Submissions.Items[0] <> 'Ada | Swift | subscribed') then
      Halt(1);
  end else Application.Run;
end.
