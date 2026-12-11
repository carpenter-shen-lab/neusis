{ ... }:
{
  # This setups a SSH server. Very important if you're setting up a headless system.
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      StreamLocalBindUnlink = "yes";
      GatewayPorts = "no";
      X11Forwarding = true;
    };
  };

  programs.ssh.extraConfig = ''
    Host *
        ForwardAgent no
  '';
}
