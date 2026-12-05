program toolsystem;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, ToolDemo, ToolWork;
begin
  RunDemo(dkSystem,'System diagnostics','查询本机 macOS 版本和处理器架构，并列出两个实际返回值。');
end.
