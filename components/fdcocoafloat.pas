unit FDCocoaFloat;
{$mode objfpc}{$H+}
interface

{ Apply Cocoa's floating-point defaults before starting native work on this thread. }
procedure PrepareCocoaThread;

implementation
{$if defined(DARWIN) and defined(CPUAARCH64)}
uses Math, BaseUnix;
var
  OriginalIllegal, NativeIllegal: SigActionRec;
  PreviousInit: procedure;
  Manager: TUnicodeStringManager;

{ Darwin reports trapped ARM floating-point instructions as SIGILL. Restore
  Cocoa's non-trapping FP mode in the saved context and retry the instruction.
  Forward every other instruction fault to the existing Pascal handler. }
procedure NativeInstruction(Sig: LongInt; Info: PSigInfo; Context: PSigContext); cdecl;
const FPExceptionClass = $2c;
      TrapEnables = $9f00;
begin
  with Context^.uc_mcontext^ do
    if ((__es.__esr shr 26) = FPExceptionClass) and ((__fs.__fpcr and TrapEnables) <> 0) then
    begin
      __fs.__fpcr := __fs.__fpcr and not TrapEnables;
      Exit;
    end;
  OriginalIllegal.Sa_Handler(Sig, Info, Context);
end;

procedure InitializeThread;
begin
  PrepareCocoaThread;
  if Assigned(PreviousInit) then PreviousInit;
end;
{$endif}

procedure PrepareCocoaThread;
begin
  {$if defined(DARWIN) and defined(CPUAARCH64)}
  SetExceptionMask([Low(TFPUException)..High(TFPUException)]);
  {$endif}
end;

initialization
  {$if defined(DARWIN) and defined(CPUAARCH64)}
  if (FpSigAction(SIGILL, nil, @OriginalIllegal) = 0) and
     ((OriginalIllegal.Sa_Flags and SA_SIGINFO) <> 0) then
  begin
    NativeIllegal := OriginalIllegal;
    NativeIllegal.Sa_Handler := @NativeInstruction;
    FpSigAction(SIGILL, @NativeIllegal, nil);
  end;
  GetWideStringManager(Manager);
  PreviousInit := Manager.ThreadInitProc;
  Manager.ThreadInitProc := @InitializeThread;
  SetWideStringManager(Manager);
  {$endif}
  PrepareCocoaThread;
end.
