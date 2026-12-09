# Strategic foundation reassessment

Date: 2026-12-09

Status: experimental evaluation, based on the `experiment/foundation-noctalia`
worktree.

## Starting state

The active repository was clean at `d2a7b37`. The existing reconstruction-next
worktree remains at `8be2ec7`; the original reconstruction worktree remains at
`cda9193`. No active shell configuration was replaced and no live service was
cut over.

## Evidence-led decision

The current host has Quickshell 0.3.2 installed, but not Noctalia. The
configured CachyOS repository advertises Noctalia 5.6.0-2.1; the package is
not installed. A temporary download was inspected as a CachyOS repository
package artifact and extracted only to `/tmp`; the package was not installed
or substituted through pacman. Its binary reported
Noctalia 5.6.0. Noctalia upstream currently reports 5.7.0 and describes a
native Wayland/OpenGL ES runtime without Qt or GTK.

This is enough to select Noctalia for a configuration-first foundation
evaluation, not enough to claim a live functional migration. Installing the
package or stopping the existing notification/tray stack requires explicit
authorization and remains pending.

## References inspected

- [Noctalia architecture](https://github.com/noctalia-dev/noctalia/blob/main/ARCHITECTURE.md)
  for its native event loop, explicit UI phases, layer boundaries, per-output
  bars/dock, desktop-widget host, settings and plugin contracts.
- [Noctalia user documentation](https://github.com/noctalia-dev/noctalia/tree/main/docs/user)
  for current TOML configuration, launcher, dock, control center, widgets,
  theming, OSD and session ownership.
- [Noctalia packaging notes](https://github.com/noctalia-dev/noctalia/blob/main/PACKAGING.md)
  for runtime dependencies, startup, IPC, notification/tray conflicts and
  XDG data locations.
- [Impasto](https://github.com/andreumassanet/impasto), [Caelestia](https://github.com/caelestia-dots/shell),
  [Illogical Impulse](https://github.com/end-4/dots-hyprland), [Crom Fosc](https://github.com/iuer0/dotfiles),
  [ML4W](https://github.com/mylinuxforwork/dotfiles) and
  [HyDE](https://github.com/HyDE-Project/HyDE) as comparison references for
  elaboration, configuration depth and distribution. No source or asset was
  copied from them.

## What was implemented

`integrations/noctalia/` contains:

- an original After Hours palette with dark/light and terminal colors;
- a portable configuration adapter for schema-11 preferences;
- a dependency/license record and migration safety notes;
- a configuration that maps bar, dock, launcher, control center, OSD,
  motion, palette and notification ownership without copying Noctalia code.

`scripts/noctalia-adapter.sh` reads the existing JSON preference file, applies
bounded mappings, emits Noctalia TOML, and can validate the result when an
approved Noctalia binary is present. It never writes the After Hours
preference file and does not execute values from it as commands.

## Functional status

| Area | Status | Evidence |
|---|---|---|
| Noctalia package provenance | Functional inspection | `pacman -Si`, package metadata, extracted binary version |
| Adapter JSON parsing | Functional | generated config from example schema |
| TOML profile shape | Functional | extracted Noctalia validator |
| Custom palette | Functional data artifact | JSON schema checked against upstream docs/source |
| Live bar/dock/launcher | Pending authorization | Noctalia not installed or launched |
| Noctalia notifications/tray | Pending migration | ownership conflict intentionally avoided |
| Quickshell fallback | Preserved | existing branches/worktrees untouched |
| Visual quality of candidate | Pending live evidence | no honest screenshot without a running candidate |

The adapter is `Functional` as a migration artifact, not `Polished` or
`Accepted` as a desktop experience.

## Alternatives and future boundary

Configuration-only adoption (B) is the lowest-risk way to test whether a
mature shell closes the visual/functional gap. Deep derivation (C) is deferred
until a live review exposes a specific missing capability. Continuing
Quickshell (A) remains the rollback and may still be appropriate if Noctalia's
runtime, licensing boundary or visual freedom fails the review. Component
reuse (D) is rejected as a direct code strategy because the native surfaces
are not drop-in QML components.

## Limitations

- No actual Noctalia screen was captured because the package is not installed
  and no session-wide service ownership change was authorized.
- No performance comparison is valid yet; no RSS/CPU claim is made.
- The adapter maps a bounded subset of schema 11. It does not yet map custom
  local wallpaper files, per-monitor widget geometry, application templates,
  app-specific themes or legacy Preferences Apply/Cancel semantics.
- Noctalia 5.6.0-2.1 from CachyOS and upstream 5.7.0 are not interchangeable
  without a version-specific validation pass.
- The existing Qt/Quickshell compatibility warning remains relevant to the old
  shell, although it is not a dependency of the candidate Noctalia runtime.

## Next authorized step

Authorize installation of the official CachyOS Noctalia package, or provide a
separate test environment. Then run one isolated Noctalia-only session with
SwayNC, the old Quickshell shell and conflicting tray hosts stopped, capture
the empty/work/control/launcher states, measure RSS/PSS/CPU, and restore the
old shell. Do not enable persistent startup until that review passes.

## Graphical study update — 2026-12-09

The authorized disposable study was completed without installing the package
or changing the login session. The extracted official CachyOS Noctalia
5.6.0-2.1 binary ran in a separate XDG tree under `/tmp` after the active
Quickshell process was stopped, and the previous shell was restored afterwards.

The study exercised the real bar, per-output dock, launcher, audio control
center, Settings window and desktop-widget editor. The original After Hours
palette, a 44 px grouped bar, a 56 px content-sized dock and a real calendar
and clock composition were loaded from the branch profile. The calendar width
was increased after inspecting the first full-resolution capture because its
weekday columns were clipped.

The result is classified `Functional / Experimental`, not `Polished` or
`Accepted`. The candidate is visually more complete than the current shell in
the tested empty-workspace composition, but it still inherits Noctalia's
surface language and has not passed owner-led pointer and keyboard acceptance.
The native Noctalia Settings and widget editor were treated as the authority
inside this disposable run; the After Hours adapter was not rerun after those
surfaces were opened.

Measurements from comparable 20-second samples on the same session were:

| State | RSS | PSS | process CPU |
|---|---:|---:|---:|
| Quickshell restored, fresh | 349336 kB | 212746 kB | 0.1500% |
| Noctalia, widgets and dock visible, no panel | 298468 kB | 177089 kB | 2.0000% |

These are process measurements, not gaming benchmarks. SwayNC and Hyprpaper
remained common auxiliaries in both states. The Noctalia sample used native
PipeWire and Wayland services in-process; no additional notification daemon
was enabled. The Qt/Quickshell build-runtime warning remains present when the
old shell is restored.

Only privacy-reviewed DP-1 captures were retained as representative evidence.
Some early DP-3 and fastfetch captures were deleted because the existing
special workspace or terminal exposed local content. The final evidence is in
`/tmp/after-hours-previews/noctalia-integration/`.
