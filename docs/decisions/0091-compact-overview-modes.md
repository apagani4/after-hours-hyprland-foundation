# Compact Overview modes

Status: Functional in nested review / Experimental pending owner use

## Decision

`overview_layout` now selects one of two persisted views in Noctalia's native
plugin settings:

- `quick_switcher` opens a compact six-column window grid ordered by
  Hyprland's `focusHistoryID`. A click focuses that window and closes the
  panel. Typing filters titles, app ids, workspaces and monitors; a bare digit
  keeps the 1–9 / 0 selection shortcut. `Tab`, `Shift+Tab` and arrows move the
  keyboard selection; `Enter` opens it. A small contextual row provides
  minimize and close for a keyboard-selected window.
- `desktop_strip` groups active and occupied workspaces by monitor in physical
  coordinate order. Monitor groups sit side by side; empty active workspaces
  stay compact, window tiles can be dragged between workspace drop zones, and
  one click focuses a window or workspace. The `+` control creates a workspace
  on its own monitor.

Both views use a content-fitted panel bounded at 580 logical pixels and have
no scroll container. Dense groups use bounded workspace cards; overflow is
counted instead of expanding a card.
Minimized and special workspace trays appear only when populated and use
compact, direct actions. Old values `lanes`, `focus_strip` and `storyboard`
render as `desktop_strip`; STUDIO still reads and journals the original value
so Apply and Undo can migrate it transactionally.

## API limits and alternatives

The v5.6.0 `ToplevelThumbnailCapture` service is internal C++ used by native
shell surfaces. The public plugin API has no method to capture a toplevel, so
the plugin uses application icons and window titles. Adding C++ or a
continuous screencopy process for this view would increase release and capture
lifecycle risk without a supported plugin contract.

Noctalia's declared `capture_keys` API calls `onKey(chord, pressed)` for keys
listed by the open panel, so normal press and release events can be observed.
The manifest parser rejects Super-family chords because they belong to the
compositor. There is no Super-release callback for an Alt+Tab-style lifecycle;
this view therefore uses `Tab`, arrows, numbers, `Enter` and `Escape` after
the compositor has opened it.

Plugin panels occupy their configured panel rectangle. The public UI API does
not provide a monitor-sized backdrop node or a full-screen layer surface from
inside a panel. A real scrim would need a separate native surface or a new C++
API. This change keeps the panel material bounded and distinct; it does not
claim to dim the wallpaper or the rest of the desktop. A future scrim should
be evaluated per output with input and focus behavior, not simulated with a
global dock or bar layer change.

## Validation and limits

Unit coverage verifies the recent-window sort and address tie-break. Nested
coverage uses real synthetic applications at 1366×768 and two 1920×1080
outputs at `[-1920, 0]` and `[0, 0]`; the single-output fixture populates eight
workspaces and twelve windows. It checks Super+Tab, panel key capture, one-click
focus, two-output group ordering, cross-output drag, true-fullscreen state,
`Tab`, `Shift+Tab`, arrows, Enter, Escape, and the native STUDIO
Draft/Apply/Undo setting flow. The single-output review
also types a title fragment and verifies the exact matching client opens, then
checks the bare-digit shortcut against live focus-history ordering. Process
RSS/PSS/CPU samples are observational nested measurements, not gaming or
host-performance claims. The fixture disables shell transitions and panel
transparency/shadows before taking no-effects captures.

The panel layout remains Experimental for physical daily use. There is no
full-screen scrim or live thumbnail, and the fixture does not establish that
the selected density or visual hierarchy is accepted by the owner.
