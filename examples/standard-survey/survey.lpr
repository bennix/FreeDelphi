program Survey;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Classes, SysUtils, surveylayout;

type
  TSurvey = class(TSurveyLayout)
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
  inherited Create(AOwner);

  Header := LayoutHeader;
  Prompt := LayoutPrompt;
  Participant := LayoutParticipant;
  Prompt.FocusControl := Participant;
  Language := LayoutLanguage;
  Language.Style := csDropDownList;

  Language.Items.Add('Object Pascal');
  Language.Items.Add('Swift');
  Language.ItemIndex := 0;
  Newsletter := LayoutNewsletter;
  Submit := LayoutSubmit;
  Submit.OnClick := @AddResponse;
  Submissions := LayoutSubmissions;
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
