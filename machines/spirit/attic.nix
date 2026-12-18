{ config, pkgs, ... }:
let
  settingsFile = (pkgs.formats.toml { }).generate "atticd.toml" config.services.atticd.settings;
in
{
  age.secrets.atticd-env.file = ../../secrets/spirit/atticd.env.age;
  age.secrets.attic-signing-key.file = ../../secrets/common/attic-signing-key.age;

  services.atticd = {
    enable = true;
    environmentFile = config.age.secrets.atticd-env.path;
    settings = {
      listen = "[::]:8080";
      jwt = { };
      compression.type = "zstd";
      garbage-collection = {
        interval = "12 hours";
        default-retention-period = "30 days";
      };
    };
  };

  systemd.services.attic-cache = {
    wantedBy = [ "multi-user.target" ];
    requires = [ "atticd.service" ];
    after = [ "atticd.service" ];
    path = [
      pkgs.attic-server
      pkgs.curl
      pkgs.jq
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      EnvironmentFile = config.age.secrets.atticd-env.path;
    };
    script = ''
      url=http://127.0.0.1:8080/_api/v1/cache-config/neusis
      until curl -s -o /dev/null http://127.0.0.1:8080/; do sleep 1; done
      token=$(atticadm -f ${settingsFile} make-token --sub attic-cache --validity 10m --pull neusis --create-cache neusis)
      if curl -sf -o /dev/null -H "Authorization: Bearer $token" "$url"; then
        exit 0
      fi
      jq -n --rawfile key ${config.age.secrets.attic-signing-key.path} '{
        keypair: { Keypair: ($key | rtrimstr("\n")) },
        is_public: true,
        store_dir: "/nix/store",
        priority: 41,
        upstream_cache_key_names: [ "cache.nixos.org-1" ]
      }' | curl -sf -X POST -H "Authorization: Bearer $token" -H "Content-Type: application/json" --data @- "$url"
    '';
  };
}
