{
  config,
  lib,
  options,
  ...
}:
let
  poolGuid = "13966998787188798356";
  zpool = "${config.boot.zfs.package}/sbin/zpool";
in
{
  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # /work uses native ZFS mounts, so fstab cannot discover its pool.
  boot.zfs.extraPools = [ "zstore" ];

  systemd.services.zfs-import-zstore = lib.mkIf (!(options.virtualisation ? qemu)) {
    script = lib.mkForce ''
      for attempt in {1..60}; do
        if ${zpool} list -H zstore >/dev/null 2>&1 || ${zpool} import -N -d /dev/disk/by-id ${poolGuid}; then
          break
        fi
        sleep 1
      done
      actual=$(${zpool} get -H -o value guid zstore 2>/dev/null || true)
      if [[ $actual != ${poolGuid} ]]; then
        echo "Expected zstore pool ${poolGuid}, found ''${actual:-no imported pool}" >&2
        exit 1
      fi
      echo "Verified zstore pool ${poolGuid}"
    '';
  };
}
