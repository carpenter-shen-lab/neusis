#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/cache-secrets.sh [--rotate] [--plain DIR]

Creates the caches' secrets with age, from the recipients in secrets/secrets.nix:
  secrets/common/harmonia-signing-key.age  harmonia's signing key (every machine)
  secrets/spirit/atticd.env.age            attic's token key
  secrets/common/attic-signing-key.age     attic's signing key
  secrets/attic/users/<user>.age           an attic token per lab user, for that user only: pull and
                                           push to neusis, or for admins create, pull and push any cache
and machines/common/{harmonia,attic}-signing-key.pub.

Run again after users change: it keeps the server and signing keys and mints the
missing user tokens (decrypting the server key with your agenix identity). To give a user
new rights (made admin, say), delete their token and run it again.
  --rotate     new keys and tokens for everything; every old token stops working
  --plain DIR  write everything unencrypted to DIR instead (for tests)
EOF
}

rotate=
plain=
while [ $# -gt 0 ]; do
  case $1 in
    --rotate) rotate=1 ;;
    --plain) plain=$2; shift ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
  shift
done

self=$(cd "$(dirname "$0")" && pwd)/$(basename "$0")
if [ -n "$plain" ]; then
  mkdir -p "$plain"
  plain=$(cd "$plain" && pwd)
fi
cd "$(git -C "$(dirname "$self")" rev-parse --show-toplevel)"
if [ -z "${ATTIC_SECRETS_SHELL:-}" ]; then
  ATTIC_SECRETS_SHELL=1 exec nix shell --inputs-from . \
    nixpkgs#attic-server nixpkgs#openssl nixpkgs#jq nixpkgs#coreutils nixpkgs#age agenix \
    -c "$self" ${rotate:+--rotate} ${plain:+--plain "$plain"}
fi

validity=${ATTIC_TOKEN_VALIDITY:-1y}
umask 077
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

users=$(nix eval --json -f secrets/secrets.nix --apply builtins.attrNames |
  jq -r '.[] | select(startswith("attic/users/")) | ltrimstr("attic/users/") | rtrimstr(".age")')

fresh=1
if [ -z "$plain" ] && [ -z "$rotate" ] && [ -f secrets/spirit/atticd.env.age ]; then
  fresh=
  (cd secrets && agenix -d spirit/atticd.env.age) >"$tmp/atticd.env"
else
  printf 'ATTIC_SERVER_TOKEN_RS256_SECRET_BASE64="%s"\n' \
    "$(openssl genrsa -traditional 4096 | base64 -w0)" >"$tmp/atticd.env"
fi
keypair() {
  nix --extra-experimental-features nix-command key generate-secret --key-name "$1" >"$tmp/$2"
  nix --extra-experimental-features nix-command key convert-secret-to-public <"$tmp/$2" >"$tmp/$2.pub"
}

cat >"$tmp/atticd.toml" <<'EOF'
listen = "[::]:8080"
[database]
url = "sqlite:///dev/null"
[storage]
type = "local"
path = "/var/empty"
[chunking]
nar-size-threshold = 65536
min-size = 16384
avg-size = 65536
max-size = 262144
EOF
set -a
. "$tmp/atticd.env"
set +a
admins=$(nix eval --json -f secrets/cache-users.nix admins | jq -r '.[]')
token() {
  if printf '%s\n' "$admins" | grep -qx "$1"; then
    set -- "$1" --pull '*' --push '*' --create-cache '*'
  else
    set -- "$1" --pull neusis --push neusis
  fi
  atticadm -f "$tmp/atticd.toml" make-token --sub "$@" --validity "$validity"
}

put() {
  if [ -n "$plain" ]; then
    mkdir -p "$plain/$(dirname "$2")"
    cp -f "$1" "$plain/$2"
  else
    mkdir -p "secrets/$(dirname "$2")"
    recipients=()
    while IFS= read -r key; do
      recipients+=(--recipient "$key")
    done < <(nix eval --json -f secrets/secrets.nix --apply "r: r.\"$2\".publicKeys" | jq -r '.[]')
    age "${recipients[@]}" -o "secrets/$2.new" <"$1"
    mv -f "secrets/$2.new" "secrets/$2"
  fi
  echo "wrote $2"
}

signing() {
  keypair "$1" "$2-signing-key"
  put "$tmp/$2-signing-key" "common/$2-signing-key.age"
  cp -f "$tmp/$2-signing-key.pub" "${plain:-machines/common}/$2-signing-key.pub"
  echo "wrote $2-signing-key.pub: $(cat "$tmp/$2-signing-key.pub")"
}

if [ -n "$fresh" ] || [ ! -f secrets/common/harmonia-signing-key.age ]; then
  signing neusis-harmonia harmonia
fi
if [ -n "$fresh" ]; then
  put "$tmp/atticd.env" spirit/atticd.env.age
  signing neusis attic
fi

for user in $users; do
  if [ -n "$fresh" ] || [ ! -f "secrets/attic/users/$user.age" ]; then
    token "$user" >"$tmp/user-token"
    put "$tmp/user-token" "attic/users/$user.age"
  fi
done
if [ -z "$plain" ] && [ -d secrets/attic/users ]; then
  for f in secrets/attic/users/*.age; do
    [ -e "$f" ] || continue
    user=$(basename "$f" .age)
    if ! printf '%s\n' "$users" | grep -qx "$user"; then
      rm -f "$f"
      echo "removed attic/users/$user.age"
    fi
  done
fi
