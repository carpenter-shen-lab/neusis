{
  users,
  machines,
  spirit,
}:
let
  cacheUsers = import ./cache-users.nix;
in
{
  "spirit/atticd.env.age".publicKeys = users ++ [ spirit ];
  "common/attic-signing-key.age".publicKeys = users ++ [ spirit ];
  "common/harmonia-signing-key.age".publicKeys = users ++ machines;
}
// builtins.listToAttrs (
  map (name: {
    name = "attic/users/${name}.age";
    value.publicKeys = cacheUsers.keysOf name;
  }) cacheUsers.names
)
