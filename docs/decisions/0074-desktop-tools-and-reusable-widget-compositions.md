# ADR 0074 — Desktop tools and reusable widget compositions

Status: Functional / Experimental; owner acceptance pending.

## Context

The private alpha already had native Noctalia Settings, STUDIO, the widget
editor, Displays, Guide and a reversible compositor-preferences panel. These
routes worked independently but were not discoverable from one everyday entry
point. STUDIO composed palette, wallpaper and bar/dock appearance; it did not
offer reusable desktop-widget layouts. Users would otherwise need to save and
restore widget positions manually or duplicate full appearance profiles.

## Decision

Add one original `Tools` shortcut to the existing native Control Center in all
five distributable appearance profiles. It opens a small route panel that
links to existing Noctalia or After Hours surfaces. The native Control Center
continues to own network, Bluetooth, audio, media and notification behavior.
No parallel settings page or service is added.

Add `Desktop compositions` as a focused plugin panel. It supplies four built-in
widget layouts and a bounded private user library. It manages only known clock,
calendar, Ambient Instrument and System Atlas instances, changing `enabled`,
`cx`, `cy`, `placement_width` and `placement_height` through Noctalia's
`config-set` IPC. Adding widgets and editing widget-specific options remains in
the native editor. Favorites, widget order/settings, output assignments, bar,
dock and behavior preferences are preserved.

Selections are drafts. Apply writes a private journal before a sequence of
native config mutations. Undo and interrupted recovery compare current values
with the transaction's target before reverting them; values changed later by
another writer are preserved. This is a conditional rollback protocol, not an
atomic multi-key transaction.

The custom library uses a versioned JSON schema stored with the plugin's
private data. It omits connector names and widget contents, stores normalized
position against a sorted logical output role and per-type index, accepts
explicit clipboard import only, and is bounded to eight items. A saved layout
can be mapped across output connector names; the same relative geometry
requires matching output-role order.

Extend the existing compositor-preferences allowlist with pointer acceleration
profile and keyboard repeat rate/delay. They use the existing typed snapshot,
apply, persistence, external-edit check and baseline reset path.

## Alternatives considered

- Add another Settings application: rejected; the native Settings registry
  remains authoritative.
- Put every everyday control in the bar: rejected; that would crowd the five
  appearance profiles and repeat native Control Center controls.
- Make STUDIO write desktop-widget geometry: rejected for this iteration;
  appearance composition and widget layout have different scope and rollback
  semantics.
- Replace the native widget editor: rejected; it already handles instances,
  output choice and widget-specific settings.
- Import arbitrary TOML or file paths: rejected; explicit clipboard JSON is
  bounded, schema-checked and limited to known widget types.
- Persist connector names in portable layouts: rejected; names are machine
  local. The format maps output roles and clearly does not promise identical
  geometry when monitor order changes.

## Validation and rollback

Nested tests opened the Tools tile through Noctalia's Control Center, opened
Desktop compositions by pointer, verified draft-only selection, applied and
undid a preset, checked favorite/widget-setting/order preservation, saved a
layout, rejected invalid clipboard data, imported and applied a valid layout,
checked normalized coordinates, restarted Noctalia and verified library
persistence. A controlled interrupted-transaction journal recovered after
restart and preserved a later external widget-position edit.

The preference panel was tested through pointer interaction for natural scroll,
acceleration profile and repeat sliders; Hyprland values were checked directly,
survived a runtime restart and returned to their initial effective values on
Reset. Tests ran only in the verified nested compositor. The owner has not
accepted the visual treatment or performed physical input validation in a
daily session.

The final visual pass found one missing `compositions.close` translation and
the import fixture captured before Noctalia had painted the imported draft.
Both locale catalogs now define the close label, the static validator checks
the composition key set, and the fixture waits for the declarative frame
before saving its imported-state evidence. The final capture shows the
imported layout as a one-widget Draft with a successful message. Export is
provided through the native clipboard API, but the pointer fixture currently
covers save/import rather than the copy button.

## Regression follow-up — 2026-12-15

An expanded state regression found that the Lua expression
`type(value) == "boolean" and value or true` cannot preserve `false`: a
disabled widget was silently treated as enabled when composing, saving or
previewing a layout. A shared `enabledOrDefault` helper now distinguishes an
explicit boolean from a missing legacy value. The nested test covers false
through built-in apply/undo, save, saved-layout apply/undo and library JSON.

A second-save interaction exposed that Noctalia 5.6 declarative text inputs
retain their native edit buffer while a node key is unchanged. Clearing only
the Lua `value` did not clear the visible field, so the next layout name was
appended to the previous one. Successful save now increments that input's key
generation, remounting only the name field. A pointer-driven test saves two
different names consecutively and verifies the bounded library contents.

The compact review now sends a bounded virtual wheel event only to the
verified nested compositor. At 931×511 logical pixels, Control Center can be
opened/closed, the Tools surface fits, the native widget editor opens and
closes with Escape, and the composition choices remain reachable by scrolling.
Some descriptive copy is visually crowded at that height; this surface remains
Functional/Experimental rather than Polished. Captures of the native Control
Center Home page are intentionally not retained because it can include account
data.

A matched isolated release sample used the 15-patch Noctalia v5.6.0 artifact,
two virtual outputs, a System Atlas widget composition, and three six-second
windows per state after two seconds of settling. `CLK_TCK=100`, 16 logical CPUs.
Median Noctalia CPU / PSS was: System Atlas 0.667% / 214085 KiB, Control Center
open 0.333% / 221795 KiB, widgets hidden 0.167% / 197374 KiB, synthetic window
occupied 0.167% / 196244 KiB, overview open 0.333% / 198271 KiB, overview
closed 0.167% / 198231 KiB, and synthetic fullscreen 0.167% / 198195 KiB.
The corresponding stack CPU / PSS medians were 0.833% / 391632, 0.5% / 399342,
0.333% / 374921, 3.667% / 582276, 0.333% / 584303, 3.5% / 584271 and 0.333% /
599843 KiB. Stack CPU in the occupied and overview-closed states varied across
the three windows (1.167–3.833% and 0.833–4% of one core), and process-level
attribution was not recorded. These are isolated functional samples, not a
gaming benchmark or a performance claim. Raw tab-separated values are retained
with the persistent evidence.

To roll back, remove the `desktop_tools` shortcut from the native profile to
hide the route, or disable `after-hours/ambient-instrument` in the isolated
Noctalia profile. Existing widget layouts remain in native Settings. Delete
only the composition transaction/library files within that private profile
when resetting the optional saved-layout feature; never edit host Settings or
the main Hyprland configuration for rollback.
