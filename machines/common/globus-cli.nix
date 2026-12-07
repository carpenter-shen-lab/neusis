{
  lib,
  outputs,
  pkgs,
  ...
}:
let
  globusCli = outputs.packages.${pkgs.stdenv.hostPlatform.system}.globus-cli;
in
{
  environment.systemPackages = [ globusCli ];

  assertions = [
    {
      assertion = lib.versionAtLeast globusCli.version "3.45.0";
      message = "The fleet Globus CLI must include the logout token revocation fix (3.45.0 or later).";
    }
  ];
}
