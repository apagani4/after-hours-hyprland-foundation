# Overview layouts and native setting

Status: Functional / Experimental pending owner review

## Decision

The spatial Overview offers three views from one compositor snapshot and one
window identity model:

- **Mesa de dos carriles** shows occupied and active workspaces grouped by
  output, with window rows in compact cards.
- **Escenario de foco** gives the selected workspace a larger card and keeps
  the other occupied workspaces in a small output strip.
- **Tablero continuo** shows compact 16:9 workspace cards. It is labelled
  Experimental because dense workspace sets need more vertical scrolling and
  can make titles small.

Each output lists occupied workspaces and its active workspace, even when it
is empty, then offers a `+` action for the first unused positive workspace id.
The minimized tray appears only while a window is actually in
`special:after-hours-minimized`. Window tiles use the app icon and title.

The view preference is the declared `overview_layout` plugin setting in
Noctalia's native `[plugin_settings."after-hours/ambient-instrument"]` table.
The plugin manifest moves to version `0.11.0` for this new preference and UI.
STUDIO edits it as a Draft and uses its existing transactional Apply path.
No parallel After Hours preference file is introduced. If changing this
plugin-level setting reloads the panel after the final `config-set`, STUDIO
finalizes the journal only when every recorded native value already matches
its intended result; ambiguous or partial transactions remain recoverable.

## Capture API and moves

Noctalia v5.6.0 exposes no toplevel thumbnail/screencopy method in the public
plugin API. `ToplevelThumbnailCapture` is an internal C++ service used by
Noctalia's built-in switcher and the existing native dock gallery patch. A
plugin therefore uses resolved application icons and titles instead of
adding another C++ patch or a capture process.

The pinned declarative UI API supports panel drag sources and drop zones.
Overview uses it for moves between workspace cards, including across outputs,
and keeps its explicit Move selector for keyboard and pointer users. Every
operation checks the live window address, PID, class and source workspace; a
move also checks the destination workspace identity and output before
dispatching. `1`–`0`, arrow keys, Enter and Escape remain available in the
exclusive Overview panel.

## Validation

- Unit checks cover negative display origins, active/occupied workspace
  filtering, workspace creation, XWayland fullscreen visibility and stale
  source/destination identity rejection.
- Nested pointer and keyboard review used real Kitty, Dolphin and Firefox
  clients at 1366×768, plus two 1920×1080 outputs at `[-1920, 0]` and `[0, 0]`.
- All three views were captured on both topologies. STUDIO's select was
  changed with pointer/keyboard input; its native setting stayed unchanged
  until Apply, then persisted as `focus_strip` and reopened with an Applied
  state.
- A pointer drag moved a synthetic Kitty window from Review-A to Review-B
  while preserving its PID/address identity. The Review-A `+` control then
  focused the first unused workspace id.
- Noctalia's real config validator, repository validation and Python fixture
  syntax check passed. The test did not require a Noctalia C++ rebuild.

Evidence is stored in a fresh `$XDG_STATE_HOME/after-hours/previews/` folder.
It is nested synthetic evidence and is not an owner acceptance result.

## Limits

Noctalia's built-in thumbnail capture is not callable by third-party plugin
code. The fallback communicates that limit in the panel. Very dense workspace
sets may require scrolling; the continuity layout remains Experimental. The
visual hierarchy is provisional and is not a redesign or physical daily-use
acceptance.
