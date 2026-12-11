{ self, lib, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux (
        let
          spirit = self.nixosConfigurations.spirit.config;
          karkinos = self.nixosConfigurations.karkinos.config;
          oppyHome = self.nixosConfigurations.oppy.config.home-manager.users.amunoz;
          sara = spirit.users.users.skhosravi;
          saraKey = builtins.readFile ../../homes/skhosravi/id_rsa.pub;
          hindsightSource = toString oppyHome.home.file.".local/share/hindsight-client/hindsight.ts".source;
          hindsightEntry =
            toString
              oppyHome.home.file.".local/share/hindsight-client/hindsight-memory.mjs".source;
          hindsightRunner = oppyHome.home.file.".local/bin/hindsight-memory".text;
          poolImport = karkinos.systemd.services.zfs-import-zstore.script;
          ollama = karkinos.systemd.services.ollama;
        in
        {
          deployment-preservation =
            assert sara.isNormalUser && sara.uid == 1213;
            assert lib.any (keyFile: builtins.readFile keyFile == saraKey) sara.openssh.authorizedKeys.keyFiles;
            assert spirit.home-manager.users.skhosravi.home.homeDirectory == "/home/skhosravi";
            assert !(oppyHome.home.file.".ssh/config".enable or false);
            assert !(oppyHome.xdg.configFile."oama/config.yaml".enable or false);
            assert builtins.dirOf hindsightSource == builtins.dirOf hindsightEntry;
            assert lib.elem hindsightEntry (lib.splitString " " hindsightRunner);
            assert lib.elem "zstore" karkinos.boot.zfs.extraPools;
            assert lib.hasInfix "for attempt in {1..60}" poolImport;
            assert lib.hasInfix "import -N -d /dev/disk/by-id 13966998787188798356" poolImport;
            assert lib.hasInfix "get -H -o value guid zstore" poolImport;
            assert lib.hasInfix "if [[ $actual != 13966998787188798356 ]]" poolImport;
            assert lib.elem "zfs-mount.service" ollama.requires;
            assert lib.elem "zfs-mount.service" ollama.after;
            assert ollama.unitConfig.AssertPathIsMountPoint == "/work/tools";
            pkgs.runCommand "deployment-preservation" { } ''
              touch "$out"
            '';
        }
      );
    };
}
