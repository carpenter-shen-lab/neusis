{
  users,
  machines,
  spirit,
}:
let
  configs = map (f: import f { pkgs = null; }) [
    ../users/cslab.nix
    ../users/cslab_karkinos.nix
    ../users/cslab_spirit.nix
  ];
  active = builtins.concatMap (
    c: (c.admins or [ ]) ++ (c.regulars or [ ]) ++ (c.guests or [ ])
  ) configs;
  names = builtins.attrNames (
    builtins.listToAttrs (
      map (u: {
        name = u.username;
        value = null;
      }) active
    )
  );
  keyOf = p: builtins.head (builtins.split "\n" (builtins.readFile p));
  usable = k: builtins.match "(ssh-ed25519|ssh-rsa) .*" k != null;
  unique = builtins.foldl' (acc: k: if builtins.elem k acc then acc else acc ++ [ k ]) [ ];
  keysOf =
    name:
    unique (
      builtins.filter usable (
        builtins.concatMap (u: map keyOf (u.sshKeys or [ ])) (
          builtins.filter (u: u.username == name) active
        )
      )
    );
in
{
  "spirit/atticd.env.age".publicKeys = users ++ [ spirit ];
  "common/attic-signing-key.age".publicKeys = users ++ [ spirit ];
  "common/harmonia-signing-key.age".publicKeys = users ++ machines;
}
// builtins.listToAttrs (
  map (name: {
    name = "attic/users/${name}.age";
    value.publicKeys = keysOf name;
  }) names
)
