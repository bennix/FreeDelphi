program Planner;
{$mode objfpc}{$H+}
uses Interfaces, Forms, SysUtils, PlannerForm;
var Window: TPlanner;
begin
  Application.Initialize;
  try
    Application.CreateForm(TPlanner, Window);
    Window.Show;
    Window.InitializePlan;
    if FindCmdLineSwitch('self-test') then Window.CheckExample
    else Application.Run;
  except
    on E: Exception do begin
      WriteLn(StdErr, E.ClassName, ' ', E.Message);
      Halt(1);
    end;
  end;
end.
