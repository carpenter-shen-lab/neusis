{ config, lib, ... }:
let
  host = config.neusis.tailscale.hostName;
  peers = lib.remove host [
    "oppy"
    "spirit"
    "karkinos"
  ];
  attic = if host == "spirit" then "http://127.0.0.1:8080" else "http://spirit:8080";
in
{
  age.secrets.harmonia-signing-key.file = ../../secrets/common/harmonia-signing-key.age;

  services.harmonia.cache = {
    enable = true;
    signKeyPaths = [ config.age.secrets.harmonia-signing-key.path ];
  };

  nix.settings = {
    substituters = map (p: "http://${p}:5000") peers ++ [ "${attic}/neusis" ];
    trusted-public-keys = [
      (lib.fileContents ./harmonia-signing-key.pub)
      (lib.fileContents ./attic-signing-key.pub)
    ];
    fallback = true;
    connect-timeout = 5;
  };
}
