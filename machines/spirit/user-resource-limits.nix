{
  config,
  lib,
  pkgs,
  ...
}:
let
  uid = 1213;
in
{
  assertions = [
    {
      assertion = (config.users.users.skhosravi.uid or null) == uid;
      message = "Spirit resource limits require skhosravi's verified UID ${toString uid}.";
    }
  ];

  users.users.skhosravi.extraGroups = lib.mkForce [ "imaging" ];

  system.preSwitchChecks.spirit-skhosravi-uid = ''
    if ! passwd=$(${pkgs.glibc.getent}/bin/getent passwd) || ! ${pkgs.gawk}/bin/awk -F: '
      $1 == "skhosravi" || $3 == ${toString uid} {
        matches++
        if ($1 != "skhosravi" || $3 != ${toString uid}) mismatch = 1
      }
      END { exit (mismatch || matches != 1) }
    ' <<< "$passwd"; then
      echo "Spirit resource limits require skhosravi to be the sole account with UID ${toString uid}." >&2
      exit 1
    fi
  '';

  systemd.slices."user-${toString uid}" = {
    description = "Memory limits for skhosravi on Spirit";
    sliceConfig = {
      MemoryHigh = "320G";
      MemoryMax = "384G";
    };
  };
}
