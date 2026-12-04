program TabNotes;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, StdCtrls, Classes, SysUtils, ExtendedTabControls;
type
  TNotes = class(TForm)
  private
    Tabs: TExtendedTabControl;
    AddButton: TExtendedTabToolButton;
    Count: Integer;
    procedure AddNote(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Check;
  end;

constructor TNotes.Create(AOwner: TComponent);
var Toolbar: TExtendedTabToolbar;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Tabbed notes';
  SetBounds(120,120,600,380);
  Tabs := TExtendedTabControl.Create(Self);
  Tabs.Parent := Self;
  Tabs.Align := alClient;
  Tabs.ShowToolBar := tsRight;
  AddButton := TExtendedTabToolButton.Create(Self);
  AddButton.Caption := 'New note';
  AddButton.OnClick := @AddNote;
  Tabs.ToolBar.AcceptButton(AddButton);
  Toolbar := AddButton.Parent as TExtendedTabToolbar;
  Toolbar.ShowCaptions := True;
  Toolbar.ButtonWidth := 88;
  AddNote(Self);
end;

procedure TNotes.AddNote(Sender: TObject);
var Sheet: TExtendedTabSheet; Note: TMemo;
begin
  Inc(Count);
  Sheet := TExtendedTabSheet.Create(Self);
  Sheet.Caption := 'Note '+IntToStr(Count);
  Sheet.Parent := Tabs;
  Note := TMemo.Create(Sheet);
  Note.Parent := Sheet;
  Note.Align := alClient;
  Tabs.ActivePage := Sheet;
end;

procedure TNotes.Check;
var First: TExtendedTabSheet;
begin
  First := Tabs.ActivePage;
  TMemo(First.Controls[0]).Text := 'First note';
  AddButton.Click;
  if Tabs.ActivePage = First then raise Exception.Create('New note did not open');
  TMemo(Tabs.ActivePage.Controls[0]).Text := 'Second note';
  Tabs.ActivePage := First;
  if (Tabs.Pages[1].Caption <> 'Note 2') or (TMemo(First.Controls[0]).Text <> 'First note') then
    raise Exception.Create('Tab content mismatch');
end;

var Window: TNotes;
begin
  Application.Initialize;
  try
    Application.CreateForm(TNotes,Window);
    if FindCmdLineSwitch('self-test') then begin Window.Show; Window.Check end
    else Application.Run;
  except
    on E: Exception do begin WriteLn(StdErr,E.Message); Halt(1) end;
  end;
end.
