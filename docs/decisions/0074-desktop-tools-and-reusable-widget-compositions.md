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

To roll back, remove the `desktop_tools` shortcut from the native profile to
hide the route, or disable `after-hours/ambient-instrument` in the isolated
Noctalia profile. Existing widget layouts remain in native Settings. Delete
only the composition transaction/library files within that private profile
when resetting the optional saved-layout feature; never edit host Settings or
the main Hyprland configuration for rollback.
