# Oppy generation 86 reconciliation

Verified on 2026-12-07. This records deployment state, not authorization to
activate the current main branch or upgrade another host.

- Deployed source: `49b33eae9ad1ab8161fc3fdb99b224ca87ad58dc`, published as
  `deploy/oppy-gen86-20261207`. This preserves the narrow gen85-compatible base,
  Atuin 18.24.8, Globus 3.45.0, and pi-msg disablement without lock changes.
- Live and boot system:
  `/nix/store/43ikj6ayklbi1ad98n45l6igr5i3rimk-nixos-system-oppy-26.05.20261020.cd4ea8d`.
- Integrated Home Manager:
  `/nix/store/bkc0c3mk159cmykwv2grnj9y0338pilb-home-manager-generation`.

## Home Manager ownership

Use NixOS-integrated Home Manager for Oppy. Its activation reads the previous
generation from `~/.local/state/home-manager/gcroots/current-home` and uses
driver version 1. It does not update the older standalone
`~/.local/state/nix/profiles/home-manager` profile. That profile is retained for
historical rollback, not treated as the live activation baseline. Do not run a
standalone Home Manager switch over the NixOS-managed home.

The earlier service dry-run used the standalone profile and predicted a T3
restart. The actual gen86 activation kept T3's PID unchanged. Future comparisons
must use the current-home GC root and the proposed generation.

## Pi-msg retirement

Gen86 contains no pi-msg package, service, or secret. After verifying there were
no fallback units, the user authorized deleting the obsolete masks, drop-ins,
timer enablement, helper, runtime credentials, and dedicated local state. No new
archive was created. Ordinary Pi agent sessions were not removed.

The main-branch compatibility override disables pi-msg against the existing
locked personal-config input. When advancing that input to the retirement
change, remove the override too: the retired module no longer declares that
option. Keep the absence assertions in the Atuin configuration check.

## Remaining activation gates

Gen86 still uses the temporary Atuin bundle for MCP and the daemon's `90-`
drop-in. Do not remove either until a narrow successor provides the MCP launcher
and the intended agenix/key ordering, with closure comparison and sync tests.
Current main contains unrelated changes and is not a substitute for that narrow
successor.

Spirit and Karkinos still use user-profile Globus and temporary Atuin services.
Preserve Spirit's corrected agenix identity/shared-key configuration. Reconcile
each host separately; do not deploy an unrelated full-system upgrade as cleanup.
