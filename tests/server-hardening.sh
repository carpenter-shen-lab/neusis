#!/usr/bin/env bash
set -euo pipefail
repository=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
flake=${1:-path:$repository}
hosts=${2:-oppy spirit karkinos}
for host in $hosts; do
  nix eval --json --no-write-lock-file "$flake#nixosConfigurations.$host.config" --apply 'config: {
    firewall = {
      inherit (config.networking.firewall) enable trustedInterfaces allowedTCPPorts
        allowedUDPPorts allowedTCPPortRanges allowedUDPPortRanges filterForward
        checkReversePath interfaces extraInputRules;
      inherit (config.networking.nftables) flushRuleset;
      rules = config.networking.nftables.tables.nixos-fw.content;
    };
    ssh = config.services.openssh.settings;
    sshRecovery = {
      inherit (config.services.openssh) enable ports extraConfig;
    };
    sshClient = config.programs.ssh.extraConfig;
    podman = config.systemd.sockets.podman.socketConfig;
    polkit = config.security.polkit.extraConfig;
    users = builtins.mapAttrs (_: user: {
      inherit (user) isNormalUser extraGroups;
      shell = toString user.shell;
    }) config.users.users;
    ollama = config.services.ollama.host;
    versions = {
      nginx = config.services.nginx.package.version;
      openssh = config.services.openssh.package.version;
      tailscale = config.services.tailscale.package.version;
    };
  }' | jq -e --arg host "$host" '
    .firewall.enable and
    .firewall.trustedInterfaces == ["lo"] and
    .firewall.allowedTCPPorts == [22] and
    .firewall.allowedUDPPorts == [41641] and
    .firewall.allowedTCPPortRanges == [] and
    .firewall.allowedUDPPortRanges == [] and
    .firewall.filterForward == false and
    .firewall.checkReversePath == "loose" and
    .firewall.flushRuleset == false and
    (.firewall.interfaces | keys) == ["tailscale0"] and
    .firewall.interfaces.tailscale0.allowedTCPPorts ==
      (if $host == "oppy" then [80,443,8888]
       elif $host == "spirit" then [80,22000] else [80] end) and
    (.firewall.rules | contains("policy drop;")) and
    .sshRecovery.enable and .sshRecovery.ports == [22] and
    (.sshRecovery.extraConfig | split("\n") | map(sub("^ +"; "")) |
      [.[] | select(test("^(Match |KbdInteractiveAuthentication |PasswordAuthentication )"))]) ==
      ["Match Group wheel", "KbdInteractiveAuthentication yes"] and
    .ssh.PermitRootLogin == "no" and
    .ssh.UsePAM == true and
    .ssh.PasswordAuthentication == false and
    .ssh.KbdInteractiveAuthentication == false and
    .ssh.GatewayPorts == "no" and
    (.sshClient | contains("ForwardAgent no")) and
    (.sshClient | contains("ForwardAgent yes") | not) and
    .podman.SocketGroup == "wheel" and .podman.SocketMode == "0660" and
    (.polkit | contains("return polkit.Result.NO;")) and
    all(.users[]; if .isNormalUser and (.shell | endswith("/nologin") | not) and
      (.extraGroups | index("wheel") | not)
      then all(.extraGroups[]; . != "podman" and . != "docker" and
        . != "libvirtd" and . != "qemu-libvirtd" and . != "input")
      else true end) and
    .ollama == "127.0.0.1" and
    .versions == {nginx:"1.30.9",openssh:"10.6p2",tailscale:"1.106.3"} and
    (if $host == "oppy" then
       (.firewall.extraInputRules | contains("iifname \"ibp69s0\" ip saddr 192.0.2.2")) and
       (.firewall.extraInputRules | contains("ip saddr 100.117.220.62 tcp dport { 5556, 18080, 18081 }"))
     else .firewall.extraInputRules == "" end)
  ' >/dev/null
  printf '%s hardening policy passed.\n' "$host"
done
