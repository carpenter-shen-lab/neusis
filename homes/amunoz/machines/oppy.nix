{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  atuinMcp = pkgs.writeShellScriptBin "atuin-mcp" ''
    exec ${lib.getExe config.programs.atuin.package} mcp "$@"
  '';
in
{
  # Sourced from afermg/nixos-config through the `amunoz-nixos-config` input.
  # The exported Oppy profile includes the shared personal configuration plus
  # host-specific secrets and services, so this file intentionally
  # does not duplicate that wiring or import Neusis's common Home Manager modules.
  imports = [
    ../configs/agent-clis
    inputs.amunoz-nixos-config.homeModules."amunoz-oppy"
    ../configs/t3code
  ];

  services.pi-msg.enable = lib.mkForce false;

  home.packages = [ atuinMcp ];
  home.file.".local/bin/atuin-mcp".source = "${atuinMcp}/bin/atuin-mcp";
  systemd.user.services.atuin-daemon.Unit.Requires = lib.mkForce [ "atuin-daemon.socket" ];

  # Reuse the personal configuration, but select Atuin 18.24.8 (agent-session
  # sync) from a pinned nixpkgs. Older packages predate migrations already
  # present in this user's history database, so never select an older Atuin.
  programs.atuin.package = lib.mkForce (
    inputs.nixpkgs-atuin.legacyPackages.${pkgs.stdenv.hostPlatform.system}.atuin
  );

  # Match the settings already live on Oppy, Spirit and Karkinos: sync shell
  # history and agent conversations every five minutes; never capture tool
  # arguments/results.
  programs.atuin.settings = {
    filter_mode = "global";
    daemon.sync_frequency = 300;
    threads = {
      capture = true;
      capture_tools = false;
    };
  };

  # A previous targeted Home Manager rollout left this path ahead of the user
  # profile. Manage it here too so it cannot diverge from the daemon's package.
  home.file.".local/bin/atuin".source = lib.getExe config.programs.atuin.package;

  # Apply the same package over an older unit until the system's Home Manager
  # generation is rebuilt. This generated drop-in can also be deployed alone,
  # without restarting unrelated user services or rolling out a system change.
  xdg.configFile."systemd/user/atuin-daemon.service.d/10-home-manager-package.conf".text = ''
    [Service]
    ExecStart=
    ExecStart=${lib.getExe config.programs.atuin.package} daemon start
    ExecStartPre=
    ExecStartPre=${pkgs.coreutils}/bin/test -s ${config.home.homeDirectory}/.local/share/atuin/key
    UMask=0077
  '';

  systemd.user.services.atuin-daemon.Service = {
    ExecStartPre = [
      "${pkgs.coreutils}/bin/test -s ${config.home.homeDirectory}/.local/share/atuin/key"
    ];
    UMask = "0077";
  };
}
