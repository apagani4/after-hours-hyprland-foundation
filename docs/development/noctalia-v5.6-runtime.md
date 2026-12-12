# Noctalia v5.6 runtime development

This procedure builds a fixed upstream reference and a small After Hours
patch without installing system packages or replacing the authorized CachyOS
runtime.

## Inputs

- Upstream: `https://github.com/noctalia-dev/noctalia`
- Revision: tag `v5.6.0`, commit `a5444b9a2c2bc7c1aed5c59298a268e45de14055`
- Patch: `patches/noctalia-v5.6/0001-per-group-capsule-thickness.patch`
- Patch: `patches/noctalia-v5.6/0002-bar-group-contextual-panel.patch` (after 0001)
- Patches 0003–0006: grouped dock picker, contextual widget visibility, window metadata and dock gallery
- Patch 0007: owner-scoped suppression of dock tooltips while the gallery is open
- Official recovery runtime: the registered CachyOS `5.6.0-2.1` extraction

Build trees and source checkouts belong outside this repository. The current
machine keeps the patched source and build under
`$XDG_STATE_HOME/after-hours/runtime-development/noctalia-v5.6.0/`.

## Isolated tools

The tested tool versions are Meson 1.12.1, Ninja 1.13.2 and CMake 4.5.1 in a
user-owned environment. nlohmann-json and stb are built or staged into
temporary user prefixes; no `sudo`, pacman install or system database update
is part of this procedure.

## Reference and patched builds

Use variables for the source, build and dependency prefixes; do not put those
paths in distributable configuration:

```sh
python -m venv "$XDG_STATE_HOME/after-hours/build-tools/noctalia-v5.6"
"$XDG_STATE_HOME/after-hours/build-tools/noctalia-v5.6/bin/pip" install \
  'meson==1.12.1' 'ninja==1.13.2' 'cmake==4.5.1'

git clone --branch v5.6.0 --depth 1 \
  https://github.com/noctalia-dev/noctalia "$AH_SOURCE"
git -C "$AH_SOURCE" checkout --detach \
  a5444b9a2c2bc7c1aed5c59298a268e45de14055

"$TOOLROOT/bin/meson" setup "$AH_BUILD" "$AH_SOURCE" \
  --buildtype=release -Dtests=disabled -Djemalloc=auto \
  -Dnative_optimizations=false -Dprefix="$AH_BUILD/install"
PATH="$TOOLROOT/bin:$PATH" "$TOOLROOT/bin/ninja" -C "$AH_BUILD" -j2

git clone --no-local "$AH_SOURCE" "$AH_PATCHED_SOURCE"
git -C "$AH_PATCHED_SOURCE" apply \
  "$REPO/patches/noctalia-v5.6/0001-per-group-capsule-thickness.patch"
git -C "$AH_PATCHED_SOURCE" apply \
  "$REPO/patches/noctalia-v5.6/0002-bar-group-contextual-panel.patch"
git -C "$AH_PATCHED_SOURCE" apply \
  "$REPO/patches/noctalia-v5.6/0003-dock-window-picker.patch"
git -C "$AH_PATCHED_SOURCE" apply \
  "$REPO/patches/noctalia-v5.6/0004-desktop-widget-output-visibility.patch"
git -C "$AH_PATCHED_SOURCE" apply \
  "$REPO/patches/noctalia-v5.6/0005-dock-window-index-layout.patch"
git -C "$AH_PATCHED_SOURCE" apply \
  "$REPO/patches/noctalia-v5.6/0006-dock-window-gallery.patch"
git -C "$AH_PATCHED_SOURCE" apply \
  "$REPO/patches/noctalia-v5.6/0007-dock-gallery-tooltip-ownership.patch"
"$TOOLROOT/bin/meson" setup "$AH_PATCHED_BUILD" "$AH_PATCHED_SOURCE" \
  --buildtype=release -Dtests=disabled -Djemalloc=auto \
  -Dnative_optimizations=false -Dprefix="$AH_PATCHED_BUILD/install"
PATH="$TOOLROOT/bin:$PATH" "$TOOLROOT/bin/ninja" -C "$AH_PATCHED_BUILD" -j4
```

The reference build reached 861/861 targets. The current two-patch checkout
reached 865/865 targets with tests enabled; the additional targets are the
focused test executables. `capsule_group_style_persist_test`,
`config_widget_test`, `capsule_group_lane_override_test` and
`capsule_group_reconcile_test` passed directly.

## Isolated execution

The session launcher already accepts a runtime override and keeps the normal
registration untouched. The runtime root must expose `bin/noctalia` and
`share/noctalia/assets`; point `NOCTALIA_APP_ASSETS_DIR` and
`NOCTALIA_LIBRARY_ASSETS_DIR` at the corresponding checked-out source assets:

```sh
NOCTALIA_APP_ASSETS_DIR="$AH_PATCHED_SOURCE/assets" \
NOCTALIA_LIBRARY_ASSETS_DIR="$AH_PATCHED_SOURCE/lib/assets" \
./scripts/noctalia-session.sh start \
  --runtime "$AH_RUNTIME_ROOT/bin/noctalia" --theme observatory
```

Stop with Ctrl-C or use the recorded session operation, then verify:

```sh
./scripts/noctalia-session.sh restore
./scripts/noctalia-session.sh status
```

The official registered binary remains the fallback. Never enable the patched
runtime at login or run it beside another Noctalia instance.

## Patch contract

`capsule_thickness` is optional and constrained to the existing `0.1–1.0`
range. Missing values use the global bar setting. The patch changes group run
geometry and group hover/accordion geometry; the bar surface, exclusive zone,
ordinary widgets and tray retain their existing global contract. Settings does
not yet edit the new field, so this remains an advanced experimental override.

Patch 0002 adds optional `panel` and `panel_context` to a capsule group. The
group's explicit primary click uses the existing anchored panel callback and
takes precedence over a member's built-in primary action. Secondary, scroll
and other gestures remain widget-owned. It does not create another layer or
replace `PanelManager`.

Patch 0003 opens the native dock popup on primary click when an app has
multiple windows. Each row focuses its window through the compositor
backend. The nested close action requests a normal close for that window.
The popup shows the workspace if a window has an exact compositor ID or
an unambiguous app ID and title match. It keeps existing desktop actions
and favorites. The scroll view bounds the height for larger groups. No
capture session or animation loop is created by the picker.

Patch 0006 replaces the primary-click grouped menu with an anchored gallery.
Secondary click still opens the native application menu. The gallery uses
the existing XDG popup, switcher tiles and one-shot capture service. The
window membership and capture contract are documented in
[ADR 0041](../decisions/0041-dock-window-gallery.md). The previous runtime
can be re-registered with `runtime-experimental` after closing the alpha.
