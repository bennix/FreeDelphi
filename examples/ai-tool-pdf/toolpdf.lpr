program toolpdf;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, ToolDemo, ToolWork;
begin
  RunDemo(dkPDF,'LaTeX PDF report','Generate a short English PDF explaining the water cycle.');
end.
