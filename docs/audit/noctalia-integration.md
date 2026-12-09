# Noctalia integration — graphical study audit

Date: 2026-12-09

## Scope

This audit covers the authorized temporary graphical study on
`experiment/foundation-noctalia`. It does not claim installation, login
integration, migration, gaming improvement or owner acceptance.

The official CachyOS package artifact was inspected and extracted to a
temporary directory. Its dependencies were checked with `pacman -T`, and the
binary reported Noctalia 5.6.0. No package was installed and no system-wide
configuration was changed.

## Real surfaces exercised

- per-output top bar and bottom dock;
- launcher with real desktop-entry icons and search field;
- control center opened in the Audio context, with real output/input controls
  and application-stream state;
- native Settings window, including the custom After Hours palette;
- native desktop-widget editor;
- clock and calendar desktop widgets loaded from the study profile;
- normal Hyprland tiled application state using a synthetic Kitty window.

The preview used the existing Hyprpaper background and left SwayNC as the
notification owner. This avoided a competing notification server during the
first review. The Noctalia profile did not alter monitor modes, fullscreen,
VRR, login startup, GNOME, KDE or Plasma settings.

## Profile and preference authority

`integrations/noctalia/profiles/after-hours-study.toml` is a visual overlay,
not a second portable preference database. The adapter creates the seed TOML;
inside the temporary study, Noctalia's native settings and widget editor are
authoritative. The profile disables plugin auto-update, and no plugin was
enabled or executed. A built-in community source was initialized in the
temporary state by the runtime; it was not copied into the repository or
used by the composition. This behaviour should be resolved or explicitly
accepted before a future distributed integration.

## Visual findings

The candidate is a meaningful graphical test rather than a mockup. The
grouped bar gives the launcher, spaces, clock, ambient state and system
controls clearer relationships. The content-sized dock uses application
icons, activity dots and real pinned entries without a full-width reservation.
The empty desktop composition uses a large clock and calendar as optional
ambient anchors; the small bar clock remains a utility timestamp. The first
calendar layout clipped the final weekday column, so the profile was widened
to 400 logical pixels and recaptured.

The result is visually more finished than a configuration-only description,
but it still inherits Noctalia's visual language and the current Pigment Room
wallpaper. It is therefore a foundation study, not the final After Hours
identity. The next design decision should focus on original assets, app
appearance integration and whether the native settings model should replace
STUDIO for this branch.

## Functional validation

| Check | Result | Method |
|---|---|---|
| Generated TOML schema | Pass | adapter `--validate` with extracted binary |
| Preview start/stop | Pass | foreground process, Ctrl-C, exact PID cleanup |
| Quickshell restoration | Pass | `scripts/shell-mode.sh quickshell`; layers verified |
| Bar and dock on two outputs | Pass | Hyprland layer inspection |
| Launcher open/close | Pass | Noctalia IPC plus full-resolution capture |
| Audio control center | Pass | Noctalia IPC, real output/input state, capture |
| Settings window | Pass | Noctalia IPC, native window and capture |
| Widget editor | Pass | Noctalia IPC and capture |
| Synthetic app window | Pass | real Kitty window, synthetic text, normal close |
| Physical pointer/keyboard acceptance | Pending | requires owner-led session |
| Fullscreen/VRR/gaming | Not run | outside this non-disruptive study |

## Measurements

Samples used the same live session, `/proc` process CPU deltas over 20 seconds,
and `smaps_rollup` PSS. SwayNC and Hyprpaper were common auxiliaries.

| Shell state | RSS | PSS | CPU |
|---|---:|---:|---:|
| Quickshell restored, fresh | 349336 kB | 212746 kB | 0.1500% |
| Noctalia, widgets/dock visible, no panel | 298468 kB | 177089 kB | 2.0000% |

The Noctalia sample is lower in memory and higher in process CPU. Because this
was one host session and not a controlled gaming benchmark, no performance or
VRR conclusion is drawn. The old shell still emits the known Qt 6.12.0 build /
Qt 6.12.1 runtime warning on startup.

## Evidence

Privacy-reviewed evidence is under
`/tmp/after-hours-previews/noctalia-integration/`. Representative captures:

1. `baseline-current/empty-dp-1.png` — current shell before the study.
2. `noctalia-live/study-final/empty-dp-1.png` — Noctalia study, empty desktop.
3. `noctalia-live/study-final/apps-clean-dp-1.png` — synthetic Kitty window,
   real bar and dock.
4. `noctalia-live/study-final/control-center-audio-dp-1.png` — real audio
   control center.

Additional launcher, Settings and widget-editor captures are kept in the same
`study-final` directory. Early screenshots containing private special-workspace
content or fastfetch output were deleted and are not part of the evidence set.

## Rollback and next step

The live session was restored to Quickshell after the study. To repeat the
experiment, stop the active Quickshell shell, run the preview script with an
approved Noctalia binary, and restore Quickshell after Ctrl-C. Do not enable
Noctalia persistently. Before a production decision, obtain owner-led input
acceptance, decide notification/tray ownership, inspect the native settings vs
STUDIO boundary, and repeat the comparison with a longer controlled protocol.
