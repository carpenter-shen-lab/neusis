#!/usr/bin/env python3
import argparse
import configparser
import os
from pathlib import Path
import stat
import tempfile


def install_legacy_key(source, target):
    config = configparser.ConfigParser(interpolation=None)
    try:
        with source.open(encoding="utf-8") as stream:
            config.read_file(stream)
        key = config.get("security", "secret_key")
    except (configparser.Error, UnicodeError):
        raise ValueError("could not read a literal [security] secret_key") from None

    if not key or not key.isascii() or not key.isprintable() or any(
        marker in key for marker in ('$', '"', "'", '`')
    ):
        raise ValueError("legacy key is not a plain Nix-generated INI value")

    target.parent.mkdir(mode=0o700, exist_ok=True)
    metadata = target.parent.lstat()
    if (
        not stat.S_ISDIR(metadata.st_mode)
        or metadata.st_uid != os.geteuid()
        or stat.S_IMODE(metadata.st_mode) != 0o700
    ):
        raise ValueError("credential directory must be private and owned by the caller")

    with tempfile.NamedTemporaryFile(dir=target.parent) as pending:
        pending.write(key.encode("ascii"))
        pending.flush()
        os.fsync(pending.fileno())
        os.link(pending.name, target)


def main():
    parser = argparse.ArgumentParser(description="Preserve a legacy NixOS Grafana key")
    parser.add_argument("legacy_ini", type=Path, help="verified pre-upgrade Grafana config")
    args = parser.parse_args()
    if os.geteuid() != 0:
        parser.exit(1, "Run as root on the Grafana host.\n")
    try:
        install_legacy_key(args.legacy_ini, Path("/var/lib/grafana-secrets/secret-key"))
    except (OSError, ValueError) as error:
        parser.exit(1, f"Grafana key not installed: {error}\n")
    print("Installed the legacy Grafana key without displaying it.")


if __name__ == "__main__":
    main()
