{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  hindsightClient = "${inputs.amunoz-nixos-config.outPath}/modules/shared/config/hindsight";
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

  home.file.".ssh/config".enable = lib.mkForce false;
  xdg.configFile."oama/config.yaml".enable = lib.mkForce false;
  home.file.".local/share/hindsight-client/hindsight.ts".source =
    lib.mkForce "${hindsightClient}/hindsight.ts";
  home.file.".local/share/hindsight-client/hindsight-memory.mjs".source =
    lib.mkForce "${hindsightClient}/hindsight-memory.mjs";
  home.file.".local/bin/hindsight-memory".text = lib.mkForce ''
    #!${pkgs.runtimeShell}
    exec ${pkgs.nodejs}/bin/node ${hindsightClient}/hindsight-memory.mjs "$@"
  '';

  home.packages = [
    pkgs.awscli2
    atuinMcp
  ];

  home.file.".local/bin/atuin-mcp".source = "${atuinMcp}/bin/atuin-mcp";
  systemd.user.services.atuin-daemon.Unit.Requires = lib.mkForce [ "atuin-daemon.socket" ];

  programs.atuin = {
    package = lib.mkForce (
      inputs.nixpkgs-atuin.legacyPackages.${pkgs.stdenv.hostPlatform.system}.atuin
    );
    settings = {
      threads = {
        capture = true;
        capture_tools = false;
      };
      daemon.sync_frequency = 300;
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
