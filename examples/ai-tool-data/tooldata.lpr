program tooldata;
{$mode objfpc}{$H+}
uses cthreads, FDCocoaFloat, Interfaces, Forms, tooldataform, ToolDemo;
begin
  Application.Initialize;
  Application.CreateForm(TDataForm, DataForm);
  if ParamStr(1) = '--probe' then begin
    DataForm.Show;
    ProbeForm(DataForm.KeyEdit, DataForm.BaseEdit, DataForm.RunButton, DataForm.Output);
  end else Application.Run;
end.
