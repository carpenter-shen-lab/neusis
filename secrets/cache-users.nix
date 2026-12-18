let
  configs = map (f: import f { pkgs = null; }) [
    ../users/cslab.nix
    ../users/cslab_karkinos.nix
    ../users/cslab_spirit.nix
  ];
  usernames = l: map (u: u.username) l;
  active = builtins.concatMap (
    c: (c.admins or [ ]) ++ (c.regulars or [ ]) ++ (c.guests or [ ])
  ) configs;
  unique = builtins.foldl' (acc: x: if builtins.elem x acc then acc else acc ++ [ x ]) [ ];
  keyOf = p: builtins.head (builtins.split "\n" (builtins.readFile p));
  usable = k: builtins.match "(ssh-ed25519|ssh-rsa) .*" k != null;
in
{
  names = unique (usernames active);
  admins = unique (builtins.concatMap (c: usernames (c.admins or [ ])) configs);
  keysOf =
    name:
    unique (
      builtins.filter usable (
        builtins.concatMap (u: map keyOf (u.sshKeys or [ ])) (
          builtins.filter (u: u.username == name) active
        )
      )
    );
}
