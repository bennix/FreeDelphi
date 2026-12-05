unit FDCocoaFloat;
{$mode objfpc}{$H+}
interface

{ Apply Cocoa's floating-point defaults before starting native work on this thread. }
procedure PrepareCocoaThread;

implementation
{$if defined(DARWIN) and defined(CPUAARCH64)}
uses Math;
{$endif}

procedure PrepareCocoaThread;
begin
  {$if defined(DARWIN) and defined(CPUAARCH64)}
  SetExceptionMask([Low(TFPUException)..High(TFPUException)]);
  {$endif}
end;

initialization
  PrepareCocoaThread;
end.
