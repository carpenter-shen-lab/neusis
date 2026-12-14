# Neusis

> In geometry, the neusis (νεῦσις; from Ancient Greek νεύειν (neuein) 'incline towards'; plural: νεύσεις, neuseis) is a geometric construction method that was used in antiquity by Greek mathematicians.
> -- Wikipedia

Neusis provides nixos configs.

The canonical repository and PR target is
[`carpenter-shen-lab/neusis`](https://github.com/carpenter-shen-lab/neusis).
After cloning, run `gh repo set-default carpenter-shen-lab/neusis`.
The former `shntnu/neusis` repository is retained for historical references.

## Documentation

Operational documentation for the lab fleet (Oppy, Spirit, Karkinos) lives
in [broadinstitute/imaging-server-maintenance][ism] (Broad-internal):

- [`RUNBOOK_NIX.md`][runbook-nix] — NixOS procedures, including how to add a
  user to neusis.
- [`policies/user-access.md`][policy-access] and
  [`policies/user-lifecycle.md`][policy-lifecycle] — account states (active /
  locked / removed), onboarding/offboarding policy, group memberships,
  Tailscale ACL.
- [`MAINTENANCE_LOG.md`][log] — chronological incident record.

[ism]: https://github.com/broadinstitute/imaging-server-maintenance
[runbook-nix]: https://github.com/broadinstitute/imaging-server-maintenance/blob/main/RUNBOOK_NIX.md
[policy-access]: https://github.com/broadinstitute/imaging-server-maintenance/blob/main/policies/user-access.md
[policy-lifecycle]: https://github.com/broadinstitute/imaging-server-maintenance/blob/main/policies/user-lifecycle.md
[log]: https://github.com/broadinstitute/imaging-server-maintenance/blob/main/MAINTENANCE_LOG.md

## Getting started

linux machines

```bash
nixos-rebuild switch --flake .#karkinos
```

macos machines

```bash
darwin-rebuild switch --flake .#darwin001
```

## Deployment safeguards

Oppy, Karkinos and Spirit reject an incoming configuration whose hostname differs
from the live kernel hostname. This uses `system.preSwitchChecks`, **before**
services stop or the bootloader is updated; ordinary activation scripts are too
late. Use the correct flake output and `--target-host` for remote deployments.

For a deliberate rename or first activation on an installer, set
`NEUSIS_ALLOW_HOSTNAME_CHANGE=1` in the **target's** activation environment, e.g.
`sudo env NEUSIS_ALLOW_HOSTNAME_CHANGE=1 /path/to/new-system/bin/switch-to-configuration test`.
Do not set this globally. `NIXOS_NO_CHECK=1` bypasses all NixOS pre-switch checks,
including this guard.

The check belongs to the **incoming closure**. It does not protect against older
unguarded generations or other flakes. External configurations (including
personal machine flakes) can opt in with:

```nix
imports = [ inputs.neusis.nixosModules.safe-switch ];
neusis.safeSwitch.enable = true;
```

A rejected rebuild may already have changed `/nix/var/nix/profiles/system`.
Inspect it and restore the known-good generation before rebooting; this guard
does not undo profile changes or remove bad generations from history.

The shared libvirt configuration also bounds guest-service stops to 300 seconds
instead of infinity. This is a total budget; machines with many/slow guests can
set a larger finite `systemd.services.libvirt-guests.serviceConfig.TimeoutStopSec`.
See the [Oppy incident and recovery runbook](machines/oppy/INCIDENT-2026-09-18-wedged-switch.md).

Run the focused regression checks without activating a system:

```bash
nix build .#checks.x86_64-linux.switch-safety --no-link
```

### Fleet Globus CLI rollout

Oppy, Spirit, and Karkinos share a pinned Globus CLI package until the fleet's
locked nixpkgs provides 3.45.0 or newer. Verify the replacement package and keep
the version assertion when retiring the temporary package. Do not refresh the
fleet lock just to update Globus unless the candidate actually contains the fix.

Build each host's closure without switching. From a checkout containing the
rollout change, run:

```bash
for host in oppy spirit karkinos; do
  nix build --no-link --print-out-paths "path:$PWD#nixosConfigurations.$host.config.system.build.toplevel" || break
done
```

Review each candidate's changes against that host's `/run/current-system` with
`nix store diff-closures` before activation. Keep unrelated system changes out
of this rollout. Review changed systemd units and compare any integrated Home
Manager generation with the live home configuration, including standalone
overrides, before accepting the candidate. Switch one host at a time in a
maintenance window with the hostname guard enabled. Karkinos's flake output is
`karkinos`; its expected kernel hostname is `GPFDA-11A`.

After each switch, verify `/run/current-system/sw/bin/globus --version` and the
host's migration service health before proceeding. Check the system path
explicitly because a user-profile Globus CLI can shadow it. BRIM's coordinator
uses a separate patched virtual environment; no Globus logout or consent
revocation is part of this rollout. Record the prior generation for rollback.

## Server security baseline

Oppy, Spirit, and Karkinos use a default-deny IPv4/IPv6 host firewall, including
on Tailscale. SSH remains available on port 22. Non-admins must use keys; `wheel`
administrators can also use PAM keyboard-interactive authentication for recovery.
Direct SSH password authentication and root login are disabled. SSH agent
forwarding is off by default; explicit personal host overrides remain the user's
choice. This baseline does not change Chiral's SSH policy.
Use SSH port forwarding for local notebooks, language servers, and Ollama.

Web ingress across the tailnet uses nginx on port 80. Oppy additionally allows
its HTTPS Serve endpoint and existing VM port 8888; Spirit allows Syncthing on
22000. Oppy's NFS/RPC ports are restricted to Spirit's InfiniBand source address,
and private application origins to Karkinos. The firewall does not flush
Tailscale/libvirt tables or change forwarded VM traffic. Rootful Podman and
system libvirt management require administrator membership; regular users retain
rootless Podman without privileged supplementary groups.

Security packages are selected separately from the host/kernel and application
runtime pins in `machines/common/server-hardening.nix`: nginx 1.30.9, OpenSSH
10.6p2, and Tailscale 1.106.3. Update the dedicated `nixpkgs-security` input and
nginx source hash as advisories require; rebuilding an old lock is not patching.
No unattended system switching or automatic reboot is enabled by this change.

Run `bash tests/server-hardening.sh` to check all three policies, or pass a flake
reference and host names to check a reproduced deployment source. Before a live
switch, review `dry-activate`, preserve existing runtime overrides and account
UIDs, and arm a timed rollback. Verify a fresh key login, an administrator's
keyboard-interactive fallback, NFS, and private ingress before cancelling
rollback. Do not deploy unrelated dirty-checkout work.

Run `nix build .#checks.x86_64-linux.deployment-preservation --no-link` to
check Spirit's preserved account/key/UID, Oppy's personal activation safeguards,
and Karkinos's GUID-verified ZFS import and Ollama mount ordering. These checks
complement, rather than replace, comparison against each host's active source
and a privileged dry-activation before deployment.

## Updating your own home-manager profile

### Optional shell history tooling

Atuin is opt-in, not part of the shared onboarding defaults. Enable it only in
the requesting user's Home Manager profile:

```nix
programs.atuin.enable = true;
```

The background daemon is a separate opt-in (`programs.atuin.daemon.enable = true`).
On high-core-count servers, check its thread count before enabling it; threads
count toward the user's systemd task limit. Existing personal configurations are
independent of these defaults. When opting out, disable shell integration and
both the user daemon service and socket, but preserve the user's history database.

The `amunoz` Oppy profile separately pins Atuin 18.24.8 and opts into Threads
conversation capture with a five-minute daemon sync interval. Capture applies to
supported local agent conversations, not only sessions launched through T3;
tool arguments and results remain excluded. Its `atuin-mcp` launcher uses the
same package as the CLI and daemon. Other users and the standalone personal
profiles on Spirit/Karkinos are unchanged. The personal configuration input and
all existing dependency pins are preserved; only `nixpkgs-atuin` is added.

### Applying profile changes

You can rebuild your home-manager profile without waiting for a full
`nixos-rebuild` — from any fleet machine:

```bash
home-manager switch --flake github:carpenter-shen-lab/neusis#<username>@<machine>
```

Reads your `homes/<username>/machines/<machine>.nix` entry from the
latest neusis `main`, rebuilds the profile, and swaps it in. Useful when
you add a package to your home config and want it live in seconds
without a system rebuild.

`shsingh` runs the same command against his personal flake instead:

```bash
home-manager switch --flake github:shntnu/nixos-config#shsingh@oppy
```
