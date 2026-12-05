{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit FreeDelphiControls;

{$warn 5023 off : no warning about unused units}
interface

uses
  FDMedia, FDAI, FDRegister, FDMarkdown, FDAIStream, FDImageGen, FDNetwork, FDTools,
  LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('FDRegister', @FDRegister.Register);
end;

initialization
  RegisterPackage('FreeDelphiControls', @Register);
end.
