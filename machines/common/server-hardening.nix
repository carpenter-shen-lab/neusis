{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  securityPkgs = import inputs.nixpkgs-security {
    system = pkgs.stdenv.hostPlatform.system;
  };
  nginx = securityPkgs.callPackage (
    { callPackage, ... }@args:
    callPackage "${inputs.nixpkgs-security}/pkgs/servers/http/nginx/generic.nix" args {
      version = "1.30.9";
      hash = "sha256-rJ0r3ubaH5jhLu3yV3UEjassoiU6SXn1TwQC6q9BQDk=";
      flavor = "stable";
    }
  ) { zlib-ng = securityPkgs.zlib-ng.override { withZlibCompat = true; }; };
  isOppy = config.networking.hostName == "oppy";
  isSpirit = config.networking.hostName == "spirit";
in
{
  services.nginx.package = lib.mkForce nginx;
  services.openssh = {
    enable = true;
    package = securityPkgs.openssh;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      StreamLocalBindUnlink = "yes";
      GatewayPorts = "no";
      X11Forwarding = true;
    };
    extraConfig = ''
      Match Group wheel
          KbdInteractiveAuthentication yes
    '';
  };
  programs.ssh = {
    package = securityPkgs.openssh;
    extraConfig = ''
      Host *
          ForwardAgent no
    '';
  };
  services.tailscale.package = securityPkgs.tailscale;

  networking.nftables.enable = true;
  networking.nftables.flushRuleset = false;
  networking.firewall = {
    trustedInterfaces = lib.mkForce [ "lo" ];
    allowedTCPPorts = lib.mkForce [ 22 ];
    allowedUDPPorts = lib.mkForce [ config.services.tailscale.port ];
    allowedTCPPortRanges = lib.mkForce [ ];
    allowedUDPPortRanges = lib.mkForce [ ];
    checkReversePath = "loose";
    filterForward = false;
    interfaces = lib.mkForce {
      tailscale0 = {
        allowedTCPPorts = [
          80
          5000
        ]
        ++ lib.optionals isOppy [
          443
          8888
        ]
        ++ lib.optionals isSpirit [
          8080
          22000
        ];
      };
    };
    extraInputRules = lib.optionalString isOppy ''
      iifname "ibp69s0" ip saddr 192.0.2.2 tcp dport { 111, 2049, 20048 } accept
      iifname "ibp69s0" ip saddr 192.0.2.2 udp dport { 111, 2049, 20048 } accept
      iifname "tailscale0" ip saddr 100.117.220.62 tcp dport { 5556, 18080, 18081 } accept
    '';
  };
}
