# Noctalia 5.6 source map and extension boundary

## Scope and provenance

This audit covers the authorized CachyOS runtime `5.6.0-2.1`, architecture
`x86_64_v4`, registered in the user's persistent state. The upstream source
was cloned read-only from the official repository at tag `v5.6.0`, commit
`a5444b9`. The package identifies its runtime as `v5.6.0-dirty`, so the tag is
the nearest reproducible upstream reference, not a byte-identity claim.

No source was copied into the repository and no downloaded source or binary
was executed. The local checkout was used only for inspection.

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
runtime. Prepare a source-level patch specification only; do not replace the
authorized binary or claim the patch is validated. The patch is deliberately
deferred because the workspace has no `meson` or `ninja`, and installing build
dependencies was outside the authorization. A future build must use the exact
upstream reference above, compare the CachyOS package patches, and validate
bar geometry, reserve space, hover targets, tray layout and fullscreen before
any runtime adoption.

The immediate product state therefore remains **Functional / Experimental**,
not Polished or Accepted. The regenerated captures show the current runtime;
they do not show the unbuilt patch.

## Reproducible build boundary

The package metadata lists Meson, Ninja/build tooling, `nlohmann-json`, `stb`,
`wayland-protocols` and the runtime development libraries among its build
requirements. `meson` and `ninja` are not currently installed. No build,
binary replacement or partial system update was attempted.

References:

- [Noctalia v5.6.0 source](https://github.com/noctalia-dev/noctalia/tree/v5.6.0)
- [Bar implementation](https://github.com/noctalia-dev/noctalia/blob/v5.6.0/src/shell/bar/bar.cpp)
- [Plugin bar widget](https://github.com/noctalia-dev/noctalia/blob/v5.6.0/src/shell/bar/widgets/plugin_widget.cpp)
- [Bar configuration schema](https://github.com/noctalia-dev/noctalia/blob/v5.6.0/src/config/schema/config_schema_bar.cpp)
- [Declarative UI documentation](https://docs.noctalia.dev/noctalia/v5.6.0/plugins/development/declarative-ui/)
