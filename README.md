# After Hours Hyprland

An original, modular Hyprland environment by Andrés Pagani, aimed at Arch
Linux and CachyOS. The visual language is inspired by night jazz, urban
illustration, collage, printmaking, and controlled dark glass — not a clone of
any reference configuration.

## Current private beta

This branch keeps the historical Quickshell/Waybar shell as recovery and
offers an opt-in Noctalia 5.6.0 desktop. The private candidate has been
validated on CachyOS x86-64 with Hyprland 0.57.2; this is not a claim of
cross-distribution support or permission to redistribute the project. It does
not start at login. Once a release has been staged, launch it from this
checkout with `python3 scripts/after-hours.py start` and return to the previous
shell with `python3 scripts/after-hours.py restore`. The detached start returns
to the Fish prompt after readiness, so the launch terminal can be closed.
See [private staging and compatibility](docs/development/beta-stage.md) for
the Fish commands, dependencies, rollback and current limits.

## Foundation status

The portable baseline supports explicit dual-monitor modes, a primary output,
per-monitor VRR policy and workspace ownership through a local hardware
profile. The active login path remains unchanged and is managed by the host's
existing UWSM integration. See [the audit](docs/audit/phase-1-foundation.md)
and [the architecture decision](docs/decisions/0001-shell-architecture.md).

Phase 01 visual and architecture exploration adds an executable QtQuick study
with three switchable directions in [the prototype](prototypes/qtquick/README.md).
The current recommendation is now accepted for implementation: Quickshell as
the expressive primary shell, Waybar as fallback, and independent utilities
where they are simpler. See [ADR 0003](docs/decisions/0003-shell-architecture-phase-01.md)
and [the phase audit](docs/audit/phase-2-architecture-visual.md).

Phase 02 added the first native Quickshell shell in
[`components/quickshell/`](components/quickshell/), with reactive monitor,
Hyprland workspace, MPRIS, PipeWire, NetworkManager and desktop-entry
bindings. Waybar remains available as a fallback. See
[`docs/audit/phase-02-native-shell.md`](docs/audit/phase-02-native-shell.md)
and [`docs/decisions/0004-native-shell.md`](docs/decisions/0004-native-shell.md).

Phase 03 replaces the repeated capsule bar with three executable composition
studies. The selected `ledger` study uses an open editorial line, per-monitor
workspace indexing and a single focused-monitor overlay for launcher/control
surfaces. The rail and corner studies remain available for comparison; they
are explorations, not accumulated runtime widgets. See
[`prototypes/composition/README.md`](prototypes/composition/README.md) and
[`docs/audit/phase-03-composition.md`](docs/audit/phase-03-composition.md).

Phase 04 treated the shell, windows, terminal and notifications as one desktop
composition. The current Ledger revision uses a 72 px editorial band with
reserved panel space, a focused-monitor launcher/control sheet, warm window
borders, a portable Kitty profile and a scoped SwayNC theme. It remains a
reversible hypothesis rather than a final visual identity. See
[`docs/audit/phase-04-desktop.md`](docs/audit/phase-04-desktop.md) and
[`docs/decisions/0006-whole-desktop-composition.md`](docs/decisions/0006-whole-desktop-composition.md).

Phase 05 replaced Ledger as the active hypothesis with `Nocturne Field`: a
compact instrument line that separates the focused monitor from the secondary
display and removes permanent branding. Phase 06 keeps that useful structure
but selects `Pigment Room` as a more material environmental study: two
original offline-painted compositions, a larger and quieter information scale,
icon-led shell actions, a ranked real launcher and a MIX surface with explicit
control hierarchy. `Nocturne Field` and `Nocturne Litho` remain reversible
background studies. Start the selected backgrounds with
`scripts/background.sh start`; choose another set with
`AFTER_HOURS_BACKGROUND_SET=nocturne-field scripts/background.sh start`. The
direction remains a hypothesis pending owner review; see
[`docs/audit/phase-06-refinement.md`](docs/audit/phase-06-refinement.md).

Phase 07 adds `Personalization Studio`, a focused QML window opened from the
shell's studio mark or IPC. It edits a local, versioned preference file rather
than repository state, with staged Apply/Cancel behavior, defaults, migration,
atomic writes, invalid-file recovery, portable profile import/export, palette,
motion, density, component visibility and complementary background selection.
Local image paths stay in the hardware section and are omitted from portable
profiles. See [`docs/decisions/0009-personalization-studio.md`](docs/decisions/0009-personalization-studio.md).

Phase 08 expands the shell's ambition without replacing its working services.
It introduces a reusable design-control library, an executable component
gallery and `ATLAS`, a demand-loaded overview of real Hyprland workspaces and
windows. The bar now exposes a conditional real system tray and a direct Atlas
entry; INDEX, MIX and STUDIO reuse the new control construction where it adds
value. The Phase 07 implementation remains available at the local tag
`phase-07-reference`.

Phase 09 turns Atlas into a spatial, geometry-first overview and adds a
non-interactive `LivingField` layer for genuinely empty workspaces. Atlas
tracks real Hyprland workspace and toplevel events, maps window geometry to a
monitor board, supports keyboard activation and guarded workspace moves, and
can opt into one in-memory `ScreencopyView` frame per visible card. Geometry is
the default; previews never write window pixels to disk. The living field is a
bottom layer with no exclusive zone, so it withdraws as soon as a workspace
contains a window or an After Hours surface is open. The versioned preferences
expose both behaviours without introducing another daemon. See
[`docs/decisions/0011-phase-09-living-desktop.md`](docs/decisions/0011-phase-09-living-desktop.md)
and [`docs/audit/phase-09-living-desktop.md`](docs/audit/phase-09-living-desktop.md).

Phase 10 adds a real MPRIS `Listening Room`, a PipeWire-backed MIX console and
an organic peak-response study that is active only while a sound surface is
open. The visualizer offers ribbons, orbit and quiet constructions, with
reduced motion and optional colour response. STUDIO / Atmosphere now presents
complementary monitor previews, material notes and palette swatches. Per-app
audio routing remains in pavucontrol because untracked PipeWire nodes were not
stable on the installed Quickshell build. See
[`docs/decisions/0012-phase-10-sound-atmosphere.md`](docs/decisions/0012-phase-10-sound-atmosphere.md)
and [`docs/audit/phase-10-sound-atmosphere.md`](docs/audit/phase-10-sound-atmosphere.md).

Phase 11 adds the first everyday-instrument layer. A short-lived native OSD
responds to real PipeWire volume/mute changes and SwayNC attention state.
`EVERYDAY` brings capture, OCR, attention and optional clipboard actions into
one privacy-conscious surface; capture uses the host's `grim`/`slurp` and
`wl-clipboard` stack, while `cliphist` remains an explicit opt-in backend.
The bar exposes notification state without copying notification content into
the shell, and LivingField/Atlas were tightened so contextual space and window
geometry carry more information with less repetition. See
[`docs/decisions/0013-everyday-instruments.md`](docs/decisions/0013-everyday-instruments.md)
and [`docs/audit/phase-11-everyday-instruments.md`](docs/audit/phase-11-everyday-instruments.md).

Phase 12 adds the system experience layer without taking ownership away from
UWSM, logind or PAM. Hyprlock supplies a real lock surface with explicit
non-screenshot artwork, Hypridle supplies conservative inactivity and
pre-suspend handling, and a native SESSION surface exposes lock/session
actions with confirmation for disruptive commands. Schema 6 stores bounded
session preferences, while optional systemd user units remain disabled until
the owner reviews their activation and rollback. The installed Quickshell
Qt 6.12.0/6.12.1 mismatch remains unresolved; see
[`docs/decisions/0014-system-experience-and-reliability.md`](docs/decisions/0014-system-experience-and-reliability.md).

Phase 13 adds a narrow application-integration bridge. STUDIO now stores a
validated application appearance preference and can generate a Hyprland-only
UWSM environment profile plus a palette-aware Kitty include. Global GTK and
GSettings files, GNOME/KDE settings, Qt platform themes and browser profiles
are intentionally left alone. GTK dark preference and Kitty palette are real
integrations; Qt/KDE and browser chrome retain their native boundaries. See
[`docs/decisions/0015-application-integration.md`](docs/decisions/0015-application-integration.md)
and [`docs/audit/phase-13-application-integration.md`](docs/audit/phase-13-application-integration.md).

The experimental `experiment/reconstruction-next` branch contains Night
Assembly, a reversible next-generation foundation. It currently uses one
full-monitor Quickshell `Top` surface per monitor, with a `Region` mask for
the persistent rail and dock and on-demand keyboard focus for launcher,
controls, media and overview. Hyprpaper remains the wallpaper owner by
default, while the existing schema-11 preference file is consumed through a
read-only adapter. This branch is experimental and does not replace the
stable shell; see [`prototypes/reconstruction-next/README.md`](prototypes/reconstruction-next/README.md)
and [`docs/audit/next-foundation.md`](docs/audit/next-foundation.md).

## Product rethink: first-use navigation

The next direction is organized around complete desktop journeys rather than
the number of shell surfaces. The current reversible iteration adds a
per-monitor application shelf with portable favorites, real running-window
groups and guarded context actions, plus a focused-monitor `FIELD GUIDE`
opened by `Super+F1`. The guide and the empty field explain first actions,
while the shelf activates real Hyprland toplevels. See
[`docs/decisions/0016-product-experience-rethink.md`](docs/decisions/0016-product-experience-rethink.md)
[`docs/audit/product-rethink.md`](docs/audit/product-rethink.md) and
[`docs/audit/desktop-experience.md`](docs/audit/desktop-experience.md).

## Repository layout

```text
config/       portable Hyprland and component configuration
hardware/     host adaptations and generic examples
personal/     user-owned choices, never required by the base install
components/   future shell, notifications, launcher and control surfaces
scripts/      install, rollback and diagnostics
prototypes/   deliberately small architecture experiments
docs/         decisions, audits and roadmap
tests/        validation checks
assets/       publishable assets with provenance records
```

## Safety

The repository does not replace the live configuration automatically. The
installer supports `--dry-run`, optionally installs the shell with `--shell`
and the portable desktop profiles with `--desktop`, creates timestamped
backups, and has a paired rollback path. Read the scripts and documentation
before applying changes.

## Activation and fallback

The shell is isolated from the active Hyprland configuration. From the
repository root, use `scripts/shell-mode.sh quickshell` to start it, `waybar`
to switch to the fallback, `stop` to stop both, or `status` to inspect them.
The script does not change login, Hyprland, UWSM or system configuration.

After installing the optional desktop tools, run
`after-hours-application-profile apply` (or the repository script directly) to
generate the Hyprland-only application profile and the Kitty palette include.
The operation is atomic and reversible with
`after-hours-application-profile rollback`; it does not edit global
GTK/GSettings or Qt platform settings.

The optional everyday action bridge is installed with `scripts/install.sh
--tools` as `after-hours-action`. With the portable baseline, the first-use
bindings are `Super+Q` terminal, `Super+E` files, `Super+Space` search,
`Alt+Tab` switch, `Alt+F4` graceful close, `Super+F` fullscreen, `Super+Tab`
Atlas and `Super+F1` field guide. Existing host bindings are not silently
overwritten; inspect `hyprctl binds` and the generated backup before applying
the portable Lua configuration.

## Current limitations

This is an evolving composition release, not the final art-directed identity.
Quickshell `0.3.2` is still pre-1.0 and the local package reports it was built
against Qt `6.12.0` while the installed runtime is `6.12.1`; rebuild or package
alignment is required before treating it as production-stable. MPRIS shows an
empty state when no player is present, and notification rendering remains in
SwayNC rather than being replaced by a new daemon. The selected Pigment Room
PNG exports are larger than the Phase 05 background pair; this cache cost is
documented and may be revisited after owner review. The native audio peak
monitor is deliberately surface-scoped but costs materially more CPU while
open than the idle shell; CAVA and spectral analysis are deferred. Per-app
audio routing stays in pavucontrol. Atlas previews remain opt-in because the
installed Quickshell API exposes useful screencopy support but screenshot
capture has a materially different privacy and GPU lifecycle from
geometry-only mode. No per-process GPU or VRAM attribution was available in
this validation.

Phase 11 does not claim annotation or brightness support when the corresponding
host capabilities are absent. Satty/Swappy and `brightnessctl` were not
installed for validation. The current personal Hyprland file also contains a
`SUPER+SHIFT+S` conflict between screenshot and workspace movement; the
portable baseline does not silently edit that personal file, so owner review
is required before installing the new binds.

The current product-rethink iteration adds a per-monitor application shelf
with validated desktop-entry favorites, real open-window grouping and a
context menu for focus, graceful close, float/fullscreen and workspace/monitor
moves. It deliberately does not simulate minimisation. A physical owner
pointer walkthrough is still required, and gaming/fullscreen performance has
not been benchmarked by this prototype. The Qt/Quickshell build/runtime
mismatch remains open.

## Strategic foundation evaluation

The branch `experiment/foundation-noctalia` evaluates Noctalia as a mature,
reversible shell foundation. It adds a one-way adapter from the existing
schema-11 preferences to an original Noctalia palette and configuration; it
does not install, launch or promote Noctalia. Validate the generated profile
with `scripts/noctalia-adapter.sh --validate` when the approved package is
available. See [`docs/decisions/0025-strategic-foundation-reassessment.md`](docs/decisions/0025-strategic-foundation-reassessment.md)
and [`docs/audit/foundation-reassessment.md`](docs/audit/foundation-reassessment.md).
