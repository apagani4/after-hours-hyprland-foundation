# Phase 07 — Personalization Studio audit

Base: `2e6b383`  
Status: implemented and locally validated; the visual direction remains
provisional.

## Architecture

The live preference file moved outside the repository to the user's XDG config
directory. `config/personal/preferences.example.json` is the distributable
default. `Preferences.qml` owns one versioned schema, normalizes values and
uses Quickshell `FileView` atomic writes. `PersonalizationStudio.qml` is loaded
only when requested by the focused shell overlay. No new framework, daemon or
resident settings process was introduced.

Schema version 2 separates universal appearance/background/component values
from local per-monitor paths under `hardware`. Phase 06 flat JSON migrates on
load. Invalid JSON is copied to a `.invalid` sidecar and defaults are written.
Portable export clears the local paths; import validates the required sections
and preserves the current local paths.

## Implemented controls

- palette: After Hours and Paper Night;
- accent: coral, rose, gold and violet;
- surface opacity, density and animation scale;
- motion and reduced-motion switches;
- top/bottom bar position;
- visibility of workspaces, media, clock and network;
- Pigment Room, Nocturne Field and Nocturne Litho;
- independent local image selection per monitor;
- staged Apply/Cancel, Reset and Restore Defaults;
- validated portable profile import/export.

Monitor geometry, refresh rate and VRR intentionally remain outside the Studio.

## Visual evidence

Authentic full-resolution captures are stored outside Git in
`/tmp/after-hours-previews/phase-07/`:

- `studio-appearance.png`;
- `studio-atmosphere.png`;
- `studio-desk.png`;
- `studio-profiles.png`;
- `live-applied.png`.

They were inspected directly. The first exploratory capture was discarded
because it included private owner windows; subsequent evidence used empty
workspaces only.

## Functional evidence

- IPC opened and closed the Studio and switched its four sections.
- A live preference change moved the bar from 58 to 62 px, hid network state,
  changed palette/accent and applied a background without changing monitor
  geometry.
- Bottom bar placement produced a 58 px layer at y=1022 on both 1080 px
  monitors, then was restored to the top.
- The old flat preference shape migrated to schema 2 with bounded values.
- Invalid JSON was preserved as `.invalid` and replaced by safe defaults.
- Profile export removed local hardware paths; reset and import restored the
  exported universal accent while retaining empty local paths.
- Custom left/right backgrounds were written to the running hyprpaper config
  independently and then restored to Pigment Room.
- `scripts/install.sh --dry-run --shell --desktop` completed without applying
  changes.
- Waybar ran successfully for a controlled three-second fallback smoke test.
- The final Quickshell log contained only the known Qt ABI warning and
  `Configuration Loaded`; no current QML errors remained.

## Performance

Samples used `/proc/<pid>/stat` user/system time differences and `VmRSS`, with
one-second intervals. A fresh closed shell measured approximately `260796 KiB`
RSS and `0.200%` CPU over ten samples. With Studio open it measured
`319046 KiB` RSS and `0.200%` CPU. After closing, it settled around
`304259 KiB` RSS and `0.250%` CPU; four additional open/close cycles remained
around `314–329 MiB` without unbounded growth.

The Studio's QtQuick.Dialogs and QML component cache retain memory after the
first opening. It performs no periodic work while closed. These figures are
not a claim of improvement over earlier phases; they describe the current
feature cost on this host.

## Limitations

- A clean Arch/CachyOS installation has not yet been tested.
- The Qt 6.12.0 build versus 6.12.1 runtime warning remains unresolved.
- Local image validity is finally checked by the wallpaper helper; the Studio
  preview can show a missing-image state before Apply.
- GUI interaction was visually inspected and IPC exercised. No new input
  injection dependency was installed solely to automate pointer drags.
- The current schema offers curated palettes and sets, not arbitrary token
  authoring.
- The artistic direction is not owner-approved as final.

## Reversal

Use `git revert <phase-07-commit>` for the repository change. In the live
session, `scripts/shell-mode.sh waybar` leaves the native shell and
`scripts/shell-mode.sh quickshell` restores it. The local XDG preference file
can be restored from its backup or replaced with
`config/personal/preferences.example.json`; monitor and login configuration are
not modified by Studio.
