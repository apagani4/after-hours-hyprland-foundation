# ADR 0019 — Desktop quality reset: recognizable actions, icons and reserved dock

Status: implemented and reversible; visual direction remains provisional

Date: 2026-12-09

## Context

The live `LivingCanvas` orbit study exposed a product-quality problem rather
than a missing feature: application initials, empty icon slots, tiny labels,
duplicate launch paths and a bottom shelf drawn over tiled windows made the
desktop read as a prototype. The black-background captures from the previous
review had a second, independent cause: the optional `hyprpaper` helper was not
running while Hyprland had `force_default_wallpaper=0`.

The installed Quickshell 0.3.2 APIs resolve the application icons correctly.
The failure was in our representation: several components tested
`IconImage.source.length` even though `source` is a QUrl-like property. The
test evaluated false and hid an otherwise valid icon.

## Alternatives considered

### Keep the orbit canvas as the default

Rejected for now. It repeats dock favorites in a large spatial composition,
uses too much empty space for a small number of actions and does not provide a
stronger everyday journey than the dock. It remains available as an explicit
study and is still useful for future owner review.

### Keep the editorial canvas as the default

Rejected for now. It is structurally different from orbit, but the live
capture still reads as a decorative empty-workspace composition with small
secondary labels and duplicated launch actions. It remains a reversible
experiment rather than an accepted identity.

### Keep the existing bar and only enlarge selected labels

Rejected. The old bar used geometric marks for common actions, always displayed
`No track`, used fixed workspace slots and gave the secondary monitor almost no
context. The problem was hierarchy and discovery, not only font size.

### Use a new icon pack or change GNOME/KDE globally

Rejected. The current theme inherits Breeze, Breeze Dark and hicolor, and the
installed theme already resolves the tested application icons. Adding a new
pack would increase licensing and distribution scope without fixing the
component bug. The shell uses the existing theme only inside its own surfaces.

### Make the dock full-screen, non-exclusive and visually float over windows

Rejected. A real tiled-window capture demonstrated that the shelf obscured the
lower edge of both applications. The panel now reserves a 112 px bottom strip,
while its transparent upper area has no input region. Its context menu remains
inside a taller bottom-anchored layer and unfolds upward.

## Decision

1. Add `components/quickshell/ui/AHIcon.qml` as the shared resolver and
   renderer. It accepts a desktop-entry icon name, an absolute or `image://`
   source, a fallback theme icon and a role-aware fallback glyph. Application
   icons retain their themed identity; shell actions use named system symbols;
   unknown applications get an explicit fallback rather than a falsely empty
   slot.
2. Resolve Hyprland application identity through the installed Quickshell
   0.3.2 model's `toplevel.wayland.appId`, with `lastIpcObject.class` as a
   compatibility fallback. Do not rely on a non-existent direct `appId`
   property on `HyprlandToplevel`.
3. Redesign `FieldBar.qml` around real workspaces, the focused window or active
   player, explicit labelled actions, clock and status. Remove permanent
   `No track` text and replace geometric action marks with discoverable names
   and tooltips.
4. Make `ApplicationDeck.qml` content-sized, show real favorite/open-window
   icons, derive workspace destinations from live positive workspace IDs, and
   retain guarded focus, close, float/fullscreen, workspace and monitor actions.
5. Keep `LivingCanvas` and `LivingField` reversible studies, but make the
   distributable default and the current personal preference use wallpaper,
   FieldBar and ApplicationDeck without a contextual canvas. This is a quality
   gate, not an owner-approved final art direction.
6. Start the repository's optional background helper from the explicit
   `shell-mode.sh quickshell` and `waybar` launch paths. It is not enabled as a
   global systemd unit and does not alter GNOME or KDE.
7. Bump preferences to schema 10, set the default bar to 64 px and retain
   atomic persistence, migration, import/export and rollback.

The implementation follows the FreeDesktop icon/desktop-entry model and the
Quickshell 0.3.2 `hasThemeIcon`, `iconPath` and DesktopEntries APIs. Relevant
references:

- https://specifications.freedesktop.org/icon-theme/latest/
- https://specifications.freedesktop.org/desktop-entry/latest-single/
- https://quickshell.org/docs/v0.3.2/types/Quickshell/
- https://quickshell.org/docs/v0.3.2/types/Quickshell/DesktopEntries/
- https://quickshell.org/docs/v0.3.2/types/Quickshell/DesktopEntry/

## Validation evidence

- A temporary Quickshell icon probe resolved and rendered Kitty, Dolphin and
  Firefox icons through the active theme.
- The empty selected composition was captured at full resolution with the
  restored Pigment Room background.
- Two real synthetic windows (Kitty and Dolphin) were tiled on a demonstration
  workspace. The reserved dock capture showed the windows ending above the
  shelf rather than being covered by it.
- A safe context menu for the synthetic terminal resolved its real toplevel and
  displayed focus, graceful close, float/tile, fullscreen, live workspace and
  monitor actions.
- INDEX displayed real application icons and STUDIO remained functional after
  the schema/default change.
- The orbit/editorial comparison was captured; editorial remains a study and
  the quiet wallpaper-plus-bar-plus-dock composition was selected for the
  current default.

## Limitations

- Pointer and keyboard acceptance was not fully physical-testable in this
  session because `ydotool` and `wtype` are not installed. IPC and live window
  state tests were performed; owner-led pointer/keyboard acceptance remains
  required.
- The Qt build/runtime warning remains: the installed Quickshell package was
  built against Qt 6.12.0 while the runtime is Qt 6.12.1. No downgrade,
  partial update or package replacement was performed.
- The capture uses synthetic Kitty/Dolphin content, not a gaming benchmark.
  No claims about gaming performance are made.
- The unknown-application fallback is intentionally a letter when no icon can
  be resolved. A future release may add a role-specific generic application
  glyph, but it must not hide a genuine resolution failure.

## Reversal

- Restore the personal preferences backup created before this mission, or use
  STUDIO Reset/Cancel, to restore the previous canvas/default values.
- Re-enable a canvas explicitly with `desktop.contextualDesk=true` and
  `desktop.canvasEnabled=true`, choosing `orbit` or `editorial`.
- Revert the local commit or restore the tag
  `phase-quality-reset-start-8032c01` to return the repository files.
- Use `scripts/shell-mode.sh waybar` for the existing fallback. The wallpaper
  helper can be stopped through its existing script if the owner wants the
  previous black/default background behaviour for comparison.
