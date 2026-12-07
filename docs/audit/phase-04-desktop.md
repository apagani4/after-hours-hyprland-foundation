# Phase 04 audit — Desktop as a whole

Date: 2026-12-07
Base: local commit `54dff16`
Status: implemented and locally validated; visual direction remains provisional

## Critical review

The Phase 03 captures showed a 48 px line with small labels, equal visual weight
for unrelated modules, a stock blue slider, a 78% dim layer and repeated
surfaces on both monitors. More importantly, the Ledger `PanelWindow` used only
top/right anchors, so the intended exclusive zone was not active. The live
layout reported no reserved space. These were separate visual and compositor
layout causes, not one styling defect.

## Implementation

- Reworked the Ledger bar into a 72 px editorial band with larger workspace
  indicators, monitor context, focus hierarchy and a restrained information
  line.
- Added complete top/left/right panel anchors and an 82 px exclusive zone.
- Reworked launcher and Control Room into focused-monitor sheets with live
  desktop entries, PipeWire volume, NetworkManager state and real actions.
- Reduced the overlay dim to 34% and removed the default blue slider styling.
- Added warm Hyprland active/inactive borders, 7/18 gaps and a SwayNC toggle.
- Added portable Kitty, Fastfetch and SwayNC profiles; no global GTK/Qt theme
  was changed.
- Extended the installer and rollback pair with the optional `--desktop` mode.

## Package and Qt investigation

The installed Quickshell is `0.3.2-1.1` from the signed CachyOS extra
repository and the configured Arch candidate is `0.3.2-1`. The installed Qt
runtime is `6.12.1`, while package metadata reports a `6.12.0` build context.
`pacman -Qkk quickshell` reported no altered files and the binary links to the
system Qt6 libraries. Upstream documentation states that Quickshell uses
private Qt APIs and must be rebuilt for each Qt release. No downgrade, partial
upgrade or local binary replacement was performed. The recommended next step
is to use an official repository rebuild when available; a local package build
would be a separately documented maintenance choice.

## Captures

Clean captures are stored outside the repository in
`/tmp/after-hours-previews/phase-04/`:

- empty desktop, each monitor and combined view;
- terminal/browser and clean tiled windows;
- launcher and Control Room on each relevant monitor;
- integrated SwayNC notification;
- all listed states at full monitor resolution.

The captures were visually inspected. The empty and tiled states show the
stronger band and warm borders; the launcher leaves the other monitor usable;
the Control Room uses the focused monitor and custom warm slider; the clean
notification uses the same plum/coral material. A no-effects review was also
performed by observing the static states with blur and decorative animation
absent.

## Measurements

Protocol: same Hyprland session, empty test workspaces, 5 s warm-up, 15 one-
second samples; process RSS/CPU from `ps`; GPU and VRAM from host-level
`nvidia-smi`. Host GPU/VRAM values are not attributable to a single process.

| Condition | RSS mean | Process CPU mean | Host GPU mean | Host VRAM mean |
| --- | ---: | ---: | ---: | ---: |
| Quickshell idle | 252796.8 KiB | 0.707% | 0.00% | 574.0 MiB |
| Waybar idle | 56405.1 KiB | 0.527% | 0.00% | 534.7 MiB |
| Quickshell launcher | 283011.5 KiB | 3.393% | 0.60% | 631.7 MiB |

These are local observations, not a gaming benchmark or a claim of frame-time
improvement. No permanent animation, fast timer or unbounded polling was added.

## Validation and limitations

- `bash -n` passed for install, rollback and shell-mode scripts.
- `tests/validate.sh` passed.
- Hyprland reload returned `ok`; `hyprctl configerrors` was empty.
- `hyprctl layers` showed a 1920x72 bar on each output and `hyprctl monitors`
  showed an 82 px reserved top zone.
- Real launcher, volume, network, notification and workspace interactions were
  exercised with non-private demo content.
- Kitty reload, SwayNC JSON reload and SwayNC CSS reload succeeded.
- Waybar fallback remains available and was measured.
- Fullscreen/VRR was not benchmarked with a real game; the existing DP-3
  fullscreen-only VRR policy was preserved.
- `eac-status` was not rerun without root because the utility requires root;
  no authentication bypass was attempted. The owner reported the latest manual
  EAC check as passing.
- Microphone, lock/unlock and portal screen sharing remain pending interactive
  tests. Wallpaper assets were not added because no redistributable provenance
  was established.

## Rollback

The live configuration backup is the timestamped backup created before this
mission. Restore the backed-up Hyprland, Kitty and Fastfetch files, remove the
mission-added SwayNC files if desired, reload Hyprland, and use
`scripts/shell-mode.sh waybar` or `stop` to leave Quickshell. The portable
installer has a paired `scripts/rollback.sh` for its own `--desktop` backup.
The current shell was not added to login autostart.

## Local commit

The final local commit is recorded after the final audit. No remote was created,
no push was performed, and no secret or credential was added.
