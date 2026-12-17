{
  config,
  lib,
  pkgs,
  ...
}:
let
  server =
    if config.networking.hostName == "spirit" then "http://127.0.0.1:8080" else "http://spirit:8080";
in
{
  age.secrets.attic-push-token.file = ../../secrets/common/attic-push-token.age;

  nix.settings = {
    substituters = [ "${server}/neusis" ];
    trusted-public-keys = [ (lib.fileContents ./attic-signing-key.pub) ];
    fallback = true;
    connect-timeout = 5;
  };

  systemd.services.attic-watch-store = {
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [
      "network-online.target"
      "attic-cache.service"
    ];
    path = [ pkgs.attic-client ];
    environment.HOME = "/var/lib/attic-watch-store";
    serviceConfig = {
      StateDirectory = "attic-watch-store";
      Restart = "always";
      RestartSec = "30s";
    };
    script = ''
      attic login --set-default lab ${server} "$(cat ${config.age.secrets.attic-push-token.path})"
      exec attic watch-store lab:neusis
    '';
  };
}
