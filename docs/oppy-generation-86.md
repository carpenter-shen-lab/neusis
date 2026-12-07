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

Main now consumes personal-config retirement commit
`12707181417762ca871c6ddaa242d7b591998c64`; its temporary pi-msg force-disable
was removed together with that input update. The absence assertions remain in
the Atuin configuration check. Historical gen86/gen87 deployment branches keep
their older input and compatibility override; they are not rewritten.

## Narrow Atuin cleanup successor

Generation 87 was activated on 2026-12-07 from
`deploy/oppy-atuin-cleanup-20261207`, commit
`0ec41546fdf6896c975a24d2748be2b5011e0b1f`. Its system is
`/nix/store/rswdy6awr4c0dggsqkla0i75r28jgs89-nixos-system-oppy-26.05.20261020.cd4ea8d`
and integrated Home Manager is
`/nix/store/cfhvnj889bvpn4dr44cl4xc9nwv4fn8h-home-manager-generation`.

The only source change from gen86 manages the MCP package/launcher and makes
the daemon require only its socket. The existing `After=agenix.service` and
key-file guard remain; an ordinary daemon restart must not trigger secret
decryption or generate a key. Normal Home Manager activation still runs its
existing agenix oneshot.

The kernel, T3 unit, agenix unit, and Atuin configuration were byte-identical.
The Home Manager dry-run planned Atuin stop/start plus the agenix oneshot, not
T3. Activation succeeded with T3's PID and the Atuin key unchanged. The managed
MCP launcher passed the isolated protocol/tool-list test.

After activation, the temporary `90-atuin-server-sync.conf` symlink and
`atuin-server-sync` user-profile entry were removed. The daemon now executes
the pinned Atuin binary directly; only the declarative `10-` package drop-in
remains. MCP and sync passed again after removal, and Spirit and Karkinos both
received the `deployment-check/oppy-gen87-cleanup` verification marker.

Current main contains unrelated changes and is not a substitute for the narrow
deployment branch.

## Remaining fleet reconciliation

Spirit and Karkinos still use user-profile Globus and temporary Atuin services.
Preserve Spirit's corrected agenix identity/shared-key configuration. Reconcile
each host separately; do not deploy an unrelated full-system upgrade as cleanup.
