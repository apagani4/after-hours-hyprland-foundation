# Phase 05 — Artistic Recomposition audit

Base: `08a2810`
Result: local implementation hypothesis, not final owner-approved identity

## Critical review

The Phase 04 captures were inspected directly. The 72 px Ledger band reserved
82 px, repeated the same brand on both monitors, duplicated focus information,
and gave equal weight to workspace, media, clock and diagnostics. The launcher
had repeated rules and no visible icons in its earlier implementation. The
control room exposed useful values but read as a diagnostic panel. The default
Hyprland wallpaper did not support the visual language.

The problem was structural, so Phase 05 does not preserve Ledger's layout with
larger type or recolored cards.

## Implemented composition

`Nocturne Field` is a compact 56 px instrument line with a 66 px exclusive
zone. It uses a small pair of offset registration marks, a single workspace
sequence, a quiet media/status line, and time/audio/network only where they are
useful. The focused monitor exposes `FIND` and `MIX`; the secondary monitor
does not repeat those controls or the brand.

The environment is a complementary pair of original procedural compositions:
one warm, low arc and one higher counter-arc. SVG sources and PNG exports live
under `assets/backgrounds/`; the asset README records their authorship and
absence of third-party resources.

## Functional changes

- Launcher results use live `DesktopEntries`, show `IconImage` icons when a
  theme icon is available, filter live entries, and support Up/Down/Enter.
- Mix reads the live PipeWire sink/source, changes output volume, toggles output
  and microphone mute, opens SwayNC and pavucontrol, and requests
  `loginctl lock-session` for session locking.
- Only one overlay PanelWindow is created per monitor variant. This avoids the
  multi-window variant issue found during live testing and preserves the
  working focused-monitor behavior.
- `scripts/background.sh` creates a runtime hyprpaper configuration and uses a
  transient systemd user service when available. It has start, stop and status
  actions and does not alter login autostart.

## Real captures

The following captures were generated and visually inspected in
`/tmp/after-hours-previews/phase-05/`:

- `empty-clean-both.png`, `empty-clean-dp-1.png`, `empty-clean-dp-3.png`;
- `launcher-clean-both.png`;
- `control-clean-both.png`, `control-clean-dp-3.png`;
- `notification-clean-both.png`;
- `terminal-editor-browser-both.png`, `terminal-editor-dp-1.png`,
  `browser-dp-3.png`;
- `no-effects-final-both.png`, `no-effects-final-dp-1.png`,
  `no-effects-final-dp-3.png`.

The browser capture contains a local demonstration page, not an account or
conversation. The terminal and editor contain synthetic notes. A first editor
attempt used `nvim`, which was unavailable; it was closed and replaced with the
installed `micro` editor. The failed capture was not used as evidence.

## Measurements

Protocol: same live session, five-second warmup, fifteen one-second samples,
process RSS/CPU from `ps`, and global NVIDIA GPU/VRAM from `nvidia-smi`.

| Condition | RSS mean | Process CPU | Global GPU | Global VRAM |
|---|---:|---:|---:|---:|
| Quickshell field idle | 306804 KiB | 0.300% | 6.87% | 788.0 MiB |
| Waybar equivalent idle | 56242 KiB | 0.373% | 7.13% | 750.3 MiB |

The GPU and VRAM values are host-wide and were affected by other applications;
they are not attributed to either bar. No gaming frame-time claim is made. The
Quickshell RSS sample is higher than Waybar, so Waybar remains the recovery
choice. The Phase 04 launcher sample remains the only measured interaction
sample; no new numerical performance claim is made for the field overlays.

## Tests

- `bash -n scripts/install.sh scripts/rollback.sh scripts/shell-mode.sh
  scripts/background.sh`: passed.
- `tests/validate.sh`: passed after the Phase 05 additions.
- Quickshell loaded with no QML error; only the known Qt build/runtime warning
  was emitted. Two icon names without theme assets emitted non-fatal warnings.
- `hyprctl configerrors`: empty.
- Live monitors remained at 1920x1080, 74.973 Hz and 143.981 Hz with the
  physical left/right layout, and both retained `reserved: 0 66 0 0`.
- Launcher and Mix opened through the real Quickshell IPC target; SwayNC
  notification was delivered and visually integrated.
- `hyprpaper listactive` confirmed both original PNG assets were assigned.
- The optional wallpaper service stayed active through a transient systemd
  user unit; no login or UWSM change was made.
- `hyprctl keyword animations:enabled false` and the matching blur request
  returned `unknown request` on this Lua-configured Hyprland 0.57.2 session.
  The static capture therefore records a stable frame without opening
  animated overlays, but it is not proof of compositor-level reduced-effects
  mode.

## Limitations

- The Qt 6.12.0 build versus 6.12.1 runtime warning remains unresolved; no
  downgrade, partial update or local binary replacement was attempted.
- Keyboard and slider interaction were inspected through the live rendered
  shell and IPC state changes, but no input injection utility was installed.
- Mic mute and session lock actions were not toggled destructively during this
  mission; their bindings use live PipeWire and `loginctl` APIs and remain to be
  tested interactively by the owner.
- The original wallpaper pair is intentionally graphic and procedural, not a
  finished pictorial illustration. It is a portable environmental direction,
  not the final art decision.
- The existing Firefox process and other owner windows were not used in the
  evidence captures; demonstration windows used a temporary profile and local
  content.

## Reversal

The Phase 04 implementation remains in commit `08a2810`. Before live changes,
the host files were copied to the verified backup directory
`~/.config/hypr/backups/after-hours-20261207T224500Z` with `SHA256SUMS`.
Restore the backed-up Hyprland, Kitty, Fastfetch and SwayNC files, reload
Hyprland, stop the optional wallpaper helper with
`scripts/background.sh stop`, and launch Waybar with
`scripts/shell-mode.sh waybar` if needed. No login, UWSM, NVIDIA, kernel or
security setting was altered.
