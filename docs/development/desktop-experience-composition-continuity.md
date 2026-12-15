# Desktop Experience & Composition — Continuity

## Current checkpoint

- Implementation commit: `7f99f88bcb86d996eeb97f586a2dbe459a6e01d3`.
- Branch: `experiment/foundation-noctalia`.
- Private release: `7f99f88bcb86-2d2a2266f2c4`.
- Immediate rollback: `6dd9be3c9aec-2d2a2266f2c4`.
- Private session: stopped; no login activation.
- Runtime: Noctalia v5.6.0 with the audited 15-patch release artifact.
- Persistent evidence: `after-hours/previews/desktop-experience-composition/`.

## Completed in the latest regression pass

`desktop_compositions.luau` now preserves explicit `enabled=false` values and
remounts the saved-name input after each successful save. Nested pointer tests
cover built-in and saved-layout Apply/Undo, library JSON, distinct consecutive
names, restart persistence, interrupted-journal recovery and preserving later
external edits. The compact 931×511 review checks Control Center open/close,
the Tools surface, native widget-editor open/Escape and composition scrolling.

The isolated full-stack sample contains three six-second windows for a
multi-widget composition, Control Center, hidden widgets, an occupied synthetic
desktop, overview open/closed and synthetic fullscreen. It measures Noctalia
and the tagged process stack separately using `CLK_TCK=100`. Stack CPU is
variable in occupied/overview-closed states and is not attributed to one
process; do not make a performance or gaming claim from these samples.

After selecting the new private release, the full composition pointer fixture
was run once more with that release's own `runtime/bin/noctalia`; Apply/Undo,
disabled-state save/load, two different saved names, import, persistence and
interrupted recovery all passed. The release manifest's composition-plugin
hash matches the tested repository file.

## Known limits

- The composition panel remains Functional/Experimental. Explanatory copy is
  crowded at a 931×511 logical output even though its controls are reachable.
- The visual and physical-input experience has not been accepted by the owner.
- The native Noctalia test suite was not rerun; the release runtime was
  unchanged, and the previous 207/207 result is historical.
- The isolated compositor does not validate physical audio devices, actual
  monitor hardware, GPU performance, gaming, VRR or frame times.
- Widget-layout journaling provides conditional rollback, not an atomic
  multi-setting transaction.

## Safe continuation

From the experimental checkout, inspect `scripts/after-hours.py status` before
any release operation. Start only with the explicit private manager command
documented in `docs/development/beta-stage.md`; restore with the matching
`restore` command. The official runtime and historical shell remain available.
Run all automated pointer/keyboard interaction through `scripts/nested-review.sh`
and the guarded test input fixture. Never send virtual input or mutating IPC to
the personal compositor. Do not retain captures of the native Control Center
Home page because system services may reveal account information.

Next worthwhile work is limited to reviewing the compact composition panel's
copy/layout after owner feedback and completing a real user export-button
interaction test if the isolated clipboard fixture can do so without reading
host clipboard data. Avoid rebuilding Noctalia while changes remain limited to
plugin code and test fixtures.
