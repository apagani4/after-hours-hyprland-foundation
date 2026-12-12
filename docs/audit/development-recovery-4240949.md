# Development recovery and live Guide review — `4240949` working tree

## Scope

This audit records the first graphical evidence regenerated after the nested
compositor failure. These images are new captures of the working tree after
the Guide correction; they are not the lost captures from the preceding
mission and do not claim that `4240949` itself contained the correction.

## Environment

- Hyprland 0.57.2, Aquamarine 0.16.0.
- Noctalia v5.6.0 patched release build `build/group-panel/noctalia`, based on
  the authorized CachyOS runtime sources and the existing After Hours patch
  series. The persistent experimental runtime link was corrected to this
  latest build; the official CachyOS runtime was not changed.
- One nested output reported as 931×511 logical pixels by the parent Wayland
  compositor.
- Private D-Bus and XDG directories; synthetic empty desktop content only.
- Observatory profile, copied palettes, local `ambient-instrument` plugin and
  an isolated wallpaper override.

## Reproduced cause and recovery

The previous `CBackend::create()` failure came from the test setup, not from a
new Noctalia regression: a headless/seat path was unavailable while the
personal session owned DRM, and nested attempts without a valid absolute
parent socket could not connect. A long XDG runtime path also exceeded the
UNIX IPC socket limit. `scripts/nested-review.sh` now makes the nested Wayland
transport explicit and uses a short runtime path.

The child exposes an event socket but no command socket. Noctalia itself
connects to the available Hyprland event/workspace backend, but external
`hyprctl` mutation and geometry checks remain an explicit pending boundary.

## Implemented and observed

- Noctalia validated its configuration and answered `msg status`.
- The patched runtime loaded `after-hours/ambient-instrument` and created a
  real bar and dock.
- The first live Guide run exposed and corrected the discarded `ui.box`
  content, excessive fixed panel height and unsupported glyph names.
- Guide now shows live compositor/bar/dock/theme context, plain everyday
  actions, native workspace switching and a real native window-switcher route.
  The route uses the documented no-argument IPC form; the historical
  `Super+Tab` Atlas binding is not presented as the same surface.
- Launcher opened as a real Noctalia surface.
- The final Noctalia log had no fatal, parser, UI-tree, unknown-setting or
  missing-glyph errors after the experimental runtime link was corrected.
  PipeWire/WirePlumber absence is expected inside the private bus and is not a
  desktop-media validation. `settings-open` and `settings-close` returned
  `ok` in a separate isolated run; Settings is a separate graphical window,
  not part of `msg status`.

## Evidence

Persistent evidence directories:

`$XDG_STATE_HOME/after-hours/previews/development-recovery/4240949/`

and the final working-tree captures:

`$XDG_STATE_HOME/after-hours/previews/development-recovery/worktree-final/`

The final reviewed images are:

1. `09-desktop-empty-final.png` — real nested Observatory desktop.
2. `10-guide-final.png` — real corrected Guide surface.
3. `11-launcher-final.png` — real native Launcher surface from the first
   corrected run.
4. `worktree-final/15-desktop-empty-final.png` through
   `worktree-final/18-launcher-final.png` — regenerated with the current
   `build/group-panel` runtime, Observatory wallpaper, Guide, STUDIO and
   Launcher. These are working-tree captures, not historical `4240949`
   captures.
5. `worktree-final/19-performance.txt` — comparable 4-second process sample
   with `CLK_TCK=100`; no private application content.

Earlier files in the same directory preserve the baseline and intermediate
diagnostic captures. None are added to Git.

## Quality classification

| Area | Classification | Evidence boundary |
| --- | --- | --- |
| Nested review harness | Functional | Starts the child and captures it without touching the parent. |
| Guide layout/actions | Functional / Experimental | Real surface and IPC routes; pointer/keyboard acceptance pending. |
| Native launcher route | Functional / Experimental | Opened and captured; search/action traversal not owner-accepted. |
| Settings IPC route | Functional / Experimental | `settings-open` and `settings-close` returned `ok`; visual Settings review remains separate. |
| Full spatial overview | Pending | No reliable child command socket/geometry path yet. |
| Full visual identity | Experimental | The bar and dock remain conventional and owner review is open. |

## Limitations and next step

The available child event socket is sufficient to prove startup and shell
surface rendering, but not enough to validate fixed `hyprctl` close actions,
safe geometry-targeted input, multi-window overview placement or fullscreen
dispatches. The next technical step is to establish a nested command-socket
path or a compositor-supported in-process fixture, then implement the overview
from real workspace/window identity data. Until then the native Noctalia
window switcher is exposed as the discoverable interim route.

## Recovery

The test harness stops only its own watchdog descendants. The personal
Wayland session, Noctalia registration, Quickshell, Waybar, Hyprpaper and
SwayNC were not stopped or modified during this review. A normal session
recovery remains `scripts/noctalia-session.sh restore` if the private alpha is
ever launched separately.
