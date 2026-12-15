# Desktop Experience & Composition — Continuity

## Current checkpoint

- Implementation commit: `75d28a21d533ff43c066bcd52269b28565a4b814`.
- Branch: `experiment/foundation-noctalia`.
- Private release: `75d28a21d533-2d2a2266f2c4`.
- Immediate rollback: `302e4c6e7915-2d2a2266f2c4`.
- Private session: stopped; no login activation.
- Runtime: Noctalia v5.6.0 with the audited 15-patch release artifact.
- Persistent evidence: `after-hours/previews/daily-driver-feature-closure/`.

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

## Daily driver closure · 2026-12-15

Ambient Instrument 0.10.0 maps Noctalia's native `media_player` and `sysmon`
desktop widgets into the reusable composition roles. A selection reports
missing required roles before Apply, links to the native widget editor and
labels partial Apply; it does not create widgets or rewrite their
settings/order/favorites. The layout preview is explicitly schematic. The
panel is 476 logical pixels high and essential actions remain reachable at
931×511, though explanatory text is still dense.

Desktop Tools now shows the actual session mode as informational state and
links to the native System and Clipboard surfaces. It reports command errors
instead of silently failing. Compositor Preferences exposes three additional
touchpad toggles only when touchpad capability is detected, using the existing
typed, allowlisted transaction helper. Fastfetch uses OS logo autodetection.
No external icon/font package or administrative dependency was added.

Feature commit `302e4c6` was followed by `75d28a2`, which updates the repository
validator to require Ambient Instrument 0.10.0. The release manager staged
source commit `75d28a21d533ff43c066bcd52269b28565a4b814` as
`75d28a21d533-2d2a2266f2c4`; `302e4c6e7915-2d2a2266f2c4` is the rollback.
The artifact was re-audited against this exact project commit, upstream
`a5444b9a2c2bc7c1aed5c59298a268e45de14055`, the fixed fifteen-patch series,
and the release binary SHA-256. It was not rebuilt because no Noctalia C++ or
patch source changed. Four interactions were rerun with the staged binary in
verified nested Hyprland: native-role Apply/Undo and missing-widget route;
native System/Clipboard route and Escape; the full composition transaction;
and the 931×511 compact layout. All passed, with synthetic clipboard text and
synthetic apps only. The same four reviews were repeated against the
final `75d28a2` staged release. Evidence is under
`after-hours/previews/daily-driver-feature-closure/75d28a2/`.

The private release is selected but stopped. The official runtime remains
separate; no user service, autostart, personal compositor IPC or personal
input was used. Full distro portability, physical touchpad behavior, owner
acceptance, and project-wide licensing remain open. The 207/207 native suite
is a prior result, not a test rerun for this plugin-only change.
