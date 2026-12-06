program toolpdf;
{$mode objfpc}{$H+}
uses cthreads, FDCocoaFloat, Interfaces, Forms, toolpdfform, ToolDemo;
begin
  Application.Initialize;
  Application.CreateForm(TPdfForm, PdfForm);
  if ParamStr(1) = '--probe' then begin
    PdfForm.Show;
    ProbeForm(PdfForm.KeyEdit, PdfForm.BaseEdit, PdfForm.RunButton, PdfForm.Output);
  end else Application.Run;
end.
