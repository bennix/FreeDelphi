program Pattern;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, SysUtils, PatternFrame;
var Window: TForm; Scroller: TScrollBox; Editor: TPatternEditor;
begin
  Application.Initialize;
  Window := TForm.CreateNew(nil);
  try
    Window.Caption := 'FreeDelphi | Pixel pattern';
    Window.SetBounds(100, 100, 620, 400);
    Scroller := TScrollBox.Create(Window);
    Scroller.Parent := Window;
    Scroller.Align := alClient;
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
