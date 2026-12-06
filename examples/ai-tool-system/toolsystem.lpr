program toolsystem;
{$mode objfpc}{$H+}
uses cthreads, FDCocoaFloat, Interfaces, Forms, toolsystemform, ToolDemo;
begin
  Application.Initialize;
  Application.CreateForm(TSystemForm, SystemForm);
  if ParamStr(1) = '--probe' then begin
    SystemForm.Show;
    ProbeForm(SystemForm.KeyEdit, SystemForm.BaseEdit, SystemForm.RunButton, SystemForm.Output);
  end else Application.Run;
end.
