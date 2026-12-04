program ConfigDemo;
{$mode objfpc}{$H+}
uses Interfaces, Forms, SysUtils, ConfigForm;
var Window: TConfigWindow;
begin
  Application.Initialize;
  Application.CreateForm(TConfigWindow,Window);
  if FindCmdLineSwitch('self-test') then begin
    Window.KeyEdit.Text := 'sample-only';
    Window.ModelEdit.Text := 'fixture-model';
    Window.ApplyButton.Click;
    if (Window.Request.Environment <> Window.Environment) or
       (Window.Request.Environment.ResolveKey <> 'sample-only') or
       (Window.StatusLabel.Caption <> 'Configured for fixture-model') then Halt(1);
  end else Application.Run;
end.
