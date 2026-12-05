program Pattern;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, SysUtils, PatternFrame, patternlayout;
var Window: TPatternLayout; Scroller: TScrollBox; Editor: TPatternEditor;
begin
  Application.Initialize;
  Window := TPatternLayout.Create(nil);
  try
    Scroller := Window.LayoutScroller;
    Editor := TPatternEditor.Create(Window);
    Editor.Parent := Scroller;
    Editor.SetBounds(0, 0, 610, 360);
    Editor.Prepare;
    Window.Show;
    if FindCmdLineSwitch('self-test') then Editor.Check
    else while Window.Visible and not Application.Terminated do Application.HandleMessage;
  finally
    Window.Free;
  end;
end.
