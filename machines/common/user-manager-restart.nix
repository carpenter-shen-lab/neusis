{
  systemd.services."user@".serviceConfig = {
    Restart = "on-failure";
    RestartSec = "5s";
  };
}
