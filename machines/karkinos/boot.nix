{
  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # /work uses native ZFS mounts, so fstab cannot discover its pool.
  boot.zfs.extraPools = [ "zstore" ];
}
