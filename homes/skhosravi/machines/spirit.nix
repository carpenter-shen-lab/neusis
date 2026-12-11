{ pkgs, ... }:
{
  imports = [ ../../common/home_manager.nix ];

  home = {
    username = "skhosravi";
    homeDirectory = "/home/skhosravi";
    packages = with pkgs; [
      pixi
      python3
      uv
    ];
  };

  programs.zsh.enable = true;
  programs.git = {
    enable = true;
    settings.user = {
      name = "Sara Khosravi";
      email = "srkhsrv21@gmail.com";
    };
  };
}
