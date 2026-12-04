unit PlannerForm;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils, Forms, Controls, Calendar, ComboEx, ExtCtrls, EditBtn,
  StdCtrls, ValEdit;

type
  TPlanner = class(TForm)
    SessionTitle: TLabeledEdit;
    TimeLabel, MinutesLabel, FormatLabel, TopicsLabel: TLabel;
    SessionDate: TCalendar;
    StartTime: TTimeEdit;
    Duration: TCalcEdit;
    Format: TComboBoxEx;
    Tracks: TCheckComboBox;
    Online: TToggleBox;
    Generate: TButton;
    Summary: TValueListEditor;
    procedure InitializePlan;
    procedure GenerateClick(Sender: TObject);
  public
    procedure CheckExample;
  end;

implementation
{$R *.lfm}

procedure TPlanner.InitializePlan;
begin
  Format.ItemsEx.AddItem('Workshop');
  Format.ItemsEx.AddItem('Presentation');
  Format.ItemIndex := 0;
  Tracks.AddItem('Pascal', cbChecked, True);
  Tracks.AddItem('Databases', cbUnchecked, True);
  Tracks.AddItem('AI', cbUnchecked, True);
  StartTime.Time := EncodeTime(9, 0, 0, 0);
  Duration.AsInteger := 45;
  GenerateClick(Self);
end;

procedure TPlanner.GenerateClick(Sender: TObject);
var I: Integer; Topics: string; Finish: TDateTime;
begin
  Topics := '';
  for I := 0 to Tracks.Items.Count - 1 do
    if Tracks.Checked[I] then begin
      if Topics <> '' then Topics := Topics + ', ';
      Topics := Topics + Tracks.Items[I];
    end;
  Finish := SessionDate.DateTime + Frac(StartTime.Time) + Duration.AsInteger / 1440;
  Summary.Strings.BeginUpdate;
  try
    Summary.Strings.Clear;
    Summary.Values['Session'] := SessionTitle.Text;
    Summary.Values['Format'] := Format.Text;
    Summary.Values['Topics'] := Topics;
    Summary.Values['Ends'] := FormatDateTime('yyyy-mm-dd hh:nn', Finish);
    if Online.Checked then Summary.Values['Location'] := 'Online'
    else Summary.Values['Location'] := 'Classroom';
  finally
    Summary.Strings.EndUpdate;
  end;
end;

procedure TPlanner.CheckExample;
begin
  SessionDate.DateTime := EncodeDate(2026, 12, 5);
  StartTime.Time := EncodeTime(23, 30, 0, 0);
  Duration.AsInteger := 90;
  Online.Checked := True;
  Tracks.Checked[2] := True;
  Generate.Click;
  if (Summary.Values['Ends'] <> '2026-12-06 01:00') or
     (Summary.Values['Topics'] <> 'Pascal, AI') or
     (Summary.Values['Location'] <> 'Online') then
    raise Exception.Create('Session details did not reach the summary');
end;
end.
