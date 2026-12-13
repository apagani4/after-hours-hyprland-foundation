# Noctalia 5.6 source map and extension boundary

## Scope and provenance

This audit covers the authorized CachyOS runtime `5.6.0-2.1`, architecture
`x86_64_v4`, registered in the user's persistent state. The upstream source
was cloned read-only from the official repository at tag `v5.6.0`, commit
`a5444b9`. The package identifies its runtime as `v5.6.0-dirty`, so the tag is
the nearest reproducible upstream reference, not a byte-identity claim.

No Noctalia source, binary or build tree is copied into the repository. A
clean upstream reference and a separate patched checkout were built outside
the repository. The patched binary was executed only through the temporary
isolated After Hours session; the authorized CachyOS binary remained the
registered recovery runtime.

The reference build used Meson 1.12.1 and Ninja 1.13.2 from the isolated user
tool environment, with official nlohmann-json v3.12.0 and the package's stb
commit. It built 861/861 targets with `tests=disabled`. The patched checkout
used the same options and dependencies and also built 861/861 targets; its
focused capsule tests were then enabled and passed.

## Relevant implementation map

| Area | Source location at `v5.6.0` | Observed responsibility |
| --- | --- | --- |
| Bar surface and reserve | `src/shell/bar/bar.cpp`, `computeBarSurfaceSpec` | Computes dimensions, layer and exclusive zone from bar settings. `reserve_space` controls the exclusive zone. |
| Bar layout | `src/shell/bar/bar.cpp`, `layoutBarSections` | Lays out the three lanes, capsule runs, accordion clipping and hover targets. |
| Bar schema | `src/config/schema/config_schema_bar.cpp` | Defines global bar fields, monitor overrides and capsule-group fields. |
| Bar data model | `src/config/config_types.h` / `.cpp` | `BarConfig`, `BarCapsuleGroupStyle`, `WidgetBarCapsuleSpec` and group-to-widget translation. |
| Bar persistence | `src/config/config_overrides.cpp` | Serializes resolved capsule groups and other configuration values. |
| Plugin bar UI | `src/shell/bar/widgets/plugin_widget.cpp` | Builds the native bar tree, pointer callbacks, image/glyph/label content and drag/drop host. |
| Plugin control boundary | `plugin_widget.cpp`, `filterUnsupportedBarControls` | Drops `input`, `select` and `scroll` declarative controls from a bar tree because the bar has no keyboard focus and is clipped to bar thickness. |
| Desktop transforms | `src/shell/desktop/widget_transform.h` and desktop widget host | Computes scale, rotation, clipping and output-safe geometry. Transform ownership remains in the host. |
| Plugin layers | `src/scripting/plugin_layer_config.cpp` | Exposes layer, anchors, size, margins, exclusive zone, keyboard mode, click-through and output selection. |
| Dock geometry | `src/shell/dock/dock_geometry.cpp` | Computes full-output surface geometry, visual bleed and reserve-space behavior. |
| Dock lifecycle | `src/shell/dock/dock_instance.cpp` | Controls smart/slide auto-hide, input regions, blur removal while hidden, animation and icon magnification. |
| Panel focus | `src/shell/panel/panel_manager.cpp` | Owns keyboard focus modes and attached/floating panel lifecycle. |
| Group contextual action | `src/shell/bar/widget.cpp`, `Widget::installGestureHandlers` | Patch 0002 gives a capsule group one explicit primary panel action while reusing the bar callback and `PanelManager`. |

## Private beta boundary

The [audited private release](private-beta-candidate.md) now replays ten
patches on the same tag. The official package remains separately registered.

| Area | Source | Current boundary |
| --- | --- | --- |
| Dock search, app and window identity | `src/shell/dock/dock.cpp`, `dock_context_menu.cpp` | Native app IDs and compositor identities. The popup revalidates the handle and exact ID before acting. |
| Image lifetime | `src/capture/toplevel_thumbnail_capture.cpp`, `dock_context_menu.cpp` | Capture one outstanding request for the active page, at up to 512×320 per successful image. Closing or paging releases the queue and textures. |
| Overview | After Hours `workspace-model.luau` and `spatial_overview.luau` | Read live Hyprland layout when open. Work in logical coordinates, including the output transform. Guard exact client operations inside the compositor's Lua evaluation. |
| MPRIS data | `src/dbus/mpris/mpris_service.cpp` and `src/scripting/luau_host.cpp` | Native service owns player discovery and transport. Patch 0009 makes the current player's capability flags available to the plugin so controls can show unsupported states. |
| Window selection feedback | `src/shell/switcher/window_switcher_tile.cpp` | Patch 0010 adjusts gallery hover and selection styling while retaining the window switcher's native behavior. |
| General settings | `src/config/config_service.cpp`, `src/shell/panel/panel_manager.cpp` | Settings owns preferences; Studio submits native configuration commands and journals only its own intended operations. |

Noctalia owns session audio controls, MPRIS discovery, tray, notifications,
clipboard, wallpaper and native panels during the experimental session.
PipeWire, WirePlumber and application MPRIS publishers remain separate
providers. Brightness, network, Bluetooth, energy and lock actions exposed
by the runtime still depend on the target system and its authorization.
The experimental supervisor only stops services declared in verified local
ownership records. Registered recovery services and the existing desktop
are preserved when launching inside a child compositor.

## Concrete limitation selected for investigation

`BarConfig::capsuleThickness` is a single bar-level fraction. In
`layoutBarSections`, Noctalia computes one `capsuleCross` value and uses it
for every capsule run, while `BarCapsuleGroupStyle` currently exposes fill,
border, foreground, padding, radius, opacity, accordion behavior and spacing
but no group-level thickness. The code comment explicitly describes the
cross-size as “the same for every capsule”.

This matters to After Hours because a bar with a readable primary group, a
smaller utility group and a compact status group cannot express that hierarchy
through native group styling alone. It is a real layout limitation, not a
palette problem.

There is a second, independent boundary: declarative plugin controls that need
keyboard focus or scrolling are removed from bar trees. A richer control must
therefore live in a panel, desktop widget or another focus-capable surface.

## Options

1. **Configuration only.** Keep one global capsule thickness and use spacing,
   padding, opacity and grouping. Safe and immediately available, but it does
   not solve independent cross-axis hierarchy.
2. **Own plugin.** Useful for a new panel or desktop instrument. It cannot
   change the native bar layout contract, and it cannot restore input/select/
   scroll controls inside the bar.
3. **API expansion.** Add an optional group thickness to the schema and native
   model. This is the smallest source change that addresses the selected
   limitation, but still requires rebuilding and checking upstream behavior.
4. **Localized runtime patch.** Implement the same optional field in the
   group-to-run path and use a run-local cross-size. This is technically
   promising and smaller than a fork, but it requires the Noctalia C++ build
   toolchain and package-specific compatibility checks.
5. **Derived runtime.** Gives maximum control but creates an ongoing sync,
   packaging and distribution burden. It is not justified by this single
   limitation.

## Decision for this mission

Retain native configuration and the existing After Hours plugin for the live
runtime. Keep the localized patch as a separately applied, reproducible
experimental variant; do not replace or re-register the authorized CachyOS
binary. The patch is intentionally not promoted to a default because native
Settings does not yet expose the new group field and the package's complete
source/patch provenance is not available from the local package cache.

The focused implementation is validated as **Functional / Experimental**:
schema validation, persistence round-trip, build, launch, two-output layout,
synthetic one-output and simultaneous fullscreen, and exact session recovery
all passed. It is not Polished or Accepted. A production derivative still
needs upstream/package-source alignment, Settings integration, broader
orientation and scale coverage, and owner-led pointer/keyboard review.

The immediate product state therefore remains **Functional / Experimental**,
not Polished or Accepted. The persistent runtime-development captures include
both the official reference and the executed patched variant; they do not
constitute owner acceptance.

## Second boundary: group-level contextual panels

The next inspected limitation was gesture ownership. `Widget::installGestureHandlers`
resolves built-in and configured primary actions per widget, while the bar
already has a callback that opens an anchored panel. Patch 0002 adds optional
`panel` and `panel_context` to `BarCapsuleGroupStyle`, propagates them to each
member's `WidgetBarCapsuleSpec`, and makes an explicit group declaration own
the primary click. The implementation uses the existing `PanelManager` path;
it does not add a full-screen overlay or duplicate focus policy.

This is a demonstrated compiled capability, not a claim that every visual
interaction is accepted. Settings does not expose the new fields and physical
pointer/keyboard activation remains pending.

## Reproducible build boundary

The package metadata lists Meson, Ninja/build tooling, `nlohmann-json`, `stb`,
`wayland-protocols` and the runtime development libraries among its build
requirements. Meson, Ninja and CMake were provided in a user-owned isolated
Python environment; nlohmann-json and stb were staged into a persistent
user-owned prefix under the external runtime-development state tree. No sudo,
system package installation, partial update, downgrade or binary replacement
was performed.

The package metadata identifies CachyOS `5.6.0-2.1`, while its binary reports
`v5.6.0-dirty`. The upstream reference is therefore a source/build baseline,
not a claim of byte identity with the package. The package's declared build
environment and the upstream reference agree on the relevant major toolchain,
but no package source patch archive was available locally to prove exact
equivalence.

## Runtime consolidation and spatial boundary

The complete current After Hours source tree is upstream commit
`a5444b9a2c2bc7c1aed5c59298a268e45de14055` with patches `0001` through `0007`.
The seven patch SHA-256 values and the combined series hash are recorded in
`docs/development/noctalia-v5.6-runtime.md`. No later patch was present in the
repository or the external source checkouts inspected for this mission.

The nested review harness now waits for the command socket after a child-only
read query. Hyprland's event stream remains `.socket2.sock`; the command socket
is `.socket.sock` and is created lazily in this setup. The current host requires
the parent runtime directory for Aquamarine's transport, but the child
signature, IPC path and D-Bus/configuration state are independently checked.

For a first spatial overview, the native `WindowSwitcher` and
`ToplevelThumbnailCapture` remain the dock gallery's implementation boundary.
The new `spatial_overview.luau` uses Noctalia's plugin compositor subscription
plus fixed `hyprctl -j monitors/workspaces/clients` queries. It renders a live
workspace/window navigation surface and identity-checks focus/close actions.
It deliberately does not maintain a second thumbnail service or claim arbitrary
absolute geometry placement; the current declarative UI is used for grouped
workspace composition and verified geometry labels.

References:

- [Noctalia v5.6.0 source](https://github.com/noctalia-dev/noctalia/tree/v5.6.0)
- [Bar implementation](https://github.com/noctalia-dev/noctalia/blob/v5.6.0/src/shell/bar/bar.cpp)
- [Plugin bar widget](https://github.com/noctalia-dev/noctalia/blob/v5.6.0/src/shell/bar/widgets/plugin_widget.cpp)
- [Bar configuration schema](https://github.com/noctalia-dev/noctalia/blob/v5.6.0/src/config/schema/config_schema_bar.cpp)
- [Declarative UI documentation](https://docs.noctalia.dev/noctalia/v5.6.0/plugins/development/declarative-ui/)
