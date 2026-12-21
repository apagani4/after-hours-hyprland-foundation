# Noctalia v5.6 runtime development

## Current patch series · 2026-12-22

The current working series adds patch 0020,
`0020-restore-caller-xdg-for-launched-apps.patch`, after 0001–0019. It restores
the caller's XDG environment only for applications launched through
Noctalia's common DesktopEntry path; the Noctalia process keeps the isolated
session profile. See [ADR 0090](../decisions/0090-caller-xdg-for-launched-apps.md)
for the decision and limits. A fresh replay and complete Meson suite are
required before staging a release that includes this patch.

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
- Patch 0008: test only, byte-exact toml++ 3.5 golden plus original decoded values
- Patch 0009: expose existing MPRIS transport capabilities in the plugin snapshot
- Patch 0010: separate actual focus, keyboard selection and hover in the dock gallery
- Patch 0011: temporarily reveal an auto-hide dock with its native launcher
- Patch 0012: use existing Settings filters for technical bar options and improve Spanish labels
- Patch 0013: default to basic Settings and adapt filter groups and segmented controls to narrow windows
- Patch 0014: progressively disclose technical bar options
- Patch 0015: translated display names for independently placeable plugin widgets
- Patch 0016: per-output dock/bar Overlay promotion during the native fullscreen launcher lifecycle
- Patch 0017: click-through input regions for dock/bar while true fullscreen is active and the launcher is closed
- Patch 0018: fullscreen and Gaming restrictions for LockKeys OSD
- Patch 0019 commits input-region changes immediately and closes the launcher after a successful same-output dock action. The original trace had a pending dock region; the final nested route reaches the dock surface on both negative- and positive-origin outputs. See ADR 0084.
- Official recovery runtime: the registered CachyOS `5.6.0-2.1` extraction

Build trees and source checkouts belong outside this repository. The current
machine keeps the patched source and build under
`$XDG_STATE_HOME/after-hours/runtime-development/noctalia-v5.6.0/`.

## Isolated tools

The tested tool versions are Meson 1.12.1, Ninja 1.13.2 and CMake 4.5.1 in a
user-owned environment. The header-only nlohmann-json and stb dependencies
are staged persistently under the user-owned runtime-development tree; no
`sudo`, pacman install or system database update is part of this procedure.
`docs/development/nlohmann_json.pc.in` is copied into the dependency prefix
so Meson can resolve the verified 3.12.0 header tree without a system package.

The staged dependency fingerprints currently used are:

- `nlohmann/json.hpp` —
  `aaf127c04cb31c406e5b04a63f1ae89369fccde6d8fa7cdda1ed4f32dfc5de63`.
- `stb_image.h` —
  `dfc2aadda6295f67f677587773f25e5bf8c8ad427ed0db7c518525c91e72e020`.

## Pinned release procedure

Use the local upstream clone at `source/upstream` and the staged inputs
described above. The helper does not install dependencies, download wraps,
register a runtime or reuse an existing build directory. Use a fresh name.

```fish
./scripts/noctalia-build.py build review-release -j 4
./scripts/noctalia-build.py audit review-release
```

`replay NAME` applies every numbered patch in order with index and whitespace
checks in a fresh local clone. 0002 follows 0001. The gallery stack is
0003 → 0005 → 0006 → 0007. The output visibility work in 0004 and the
test adaptation in 0008 have their own scopes. Keep the whole order in CI.
An audit independently repeats the replay, compares the full diff and
license, checks include paths, versions and release flags, and fingerprints
the artifact and both asset trees. Keep its JSON alongside the external
build. The hash identifies that artifact, not every future compiler build.
Use the original build manifest for provenance. A later audit by itself
cannot prove how an arbitrary executable was built.

Run the suite in [a private review](nested-review.md), with
`NOCTALIA_APP_ASSETS_DIR` and `NOCTALIA_LIBRARY_ASSETS_DIR` pointing to
`assets` and `lib/assets` in the matching source, using the tool environment's
`meson test -C BUILD --no-rebuild -j4 --print-errorlogs`. Toolchain, headers,
source and Meson are development inputs. A staged user runtime needs the
executable, matching asset trees, notices, dynamic libraries and session
dependencies, without any requirement to install a compiler.

On the candidate control, clean v5.6.0 and the previous seven patches both
failed the same byte assertion. Five decimal strings in 158 lines differed
with toml++ 3.5.1. Independent parsing produced equal values. Patch 0008
pins those five exact shorter spellings for 3.5, compares the complete
serialized text byte-for-byte, and additionally checks the decoded original
table. No rounding tolerance, skipped sections or serialization changes.
The rebuilt eight-patch release passed 207/207. The source diff was
`a2adaa9a7cecc6ccff9c22648dc23569883dd589d506eb85534e36fb4d01759e`.

## Previous seven-patch release and reference procedure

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

AH_DEPS="$XDG_STATE_HOME/after-hours/runtime-development/noctalia-v5.6.0/deps"

PATH="$TOOLROOT/bin:$PATH" \
PKG_CONFIG_PATH="$AH_DEPS/nlohmann-json/share/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}" \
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
PATH="$TOOLROOT/bin:$PATH" \
PKG_CONFIG_PATH="$AH_DEPS/nlohmann-json/share/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}" \
"$TOOLROOT/bin/meson" setup "$AH_PATCHED_BUILD" "$AH_PATCHED_SOURCE" \
  --buildtype=release -Dtests=disabled -Djemalloc=auto \
  -Dnative_optimizations=false -Dprefix="$AH_PATCHED_BUILD/install"
PATH="$TOOLROOT/bin:$PATH" "$TOOLROOT/bin/ninja" -C "$AH_PATCHED_BUILD" -j4
```

The reproducible complete variant is based on upstream
`a5444b9a2c2bc7c1aed5c59298a268e45de14055`, with thirteen independently
hashed patches. The current patch-series/source-diff replay hash is
`d6df11bf88c827eba514d0eb90e66f6b1a149883ef008010704b2c55d75cd39f`.
The official recovery artifact remains CachyOS
`5.6.0-2.1`, `x86_64_v4`; it is not replaced by the locally built variant.

Build the complete release graph in a fresh external tree with `tests=enabled`
and `native_optimizations=false`, passing the persistent STB include prefix
and the persistent nlohmann-json pkg-config prefix. Record the resulting
`sha256sum` of `noctalia`, the `--version` output, and `ldd` output together;
the build-directory name is not an identity.

The complete release artifact validated for this review has SHA-256
`f60e8f205ae51e271a84c49198bc580e5271f5c2d04fd948492b979698b44863`, ELF
BuildID `cd65e059850477b57469d334c77c14e945c212e6`, and reports
`noctalia v5.6.0 (v5.6.0-dirty)`. It was configured as release,
`tests=enabled`, `native_optimizations=false`, `jemalloc=auto`, with the
staged STB and nlohmann-json inputs. The official CachyOS executable remains
registered separately as recovery.

The earlier focused tests included
`capsule_group_style_persist_test`, `config_widget_test`,
`capsule_group_lane_override_test` and `capsule_group_reconcile_test`; each
passed again in the complete build. With both asset variables set to the
persistent source assets, the full graph ran 207 tests: 206 passed and one
failed in the upstream `config_schema_roundtrip` golden comparison because of
host floating-point formatting (`0.89999997615814209` versus
`0.8999999761581421`). The failure is deterministic and unrelated to the
After Hours patch series; it is not reported as a clean full-suite pass.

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

## Audited 15-patch release · 2026-12-15

The current release build is desktop-capabilities-15-release, audited from
upstream commit a5444b9a2c2bc7c1aed5c59298a268e45de14055 and all patches
0001–0015. The release executable SHA-256 is
2d2a2266f2c4e2a2e09e3edb27f16210b38a09b596f3080a9a33f755e52439e1, ELF
BuildID cd90f59a226ee7b3ebf23b6482f055b57735e36b. Source-diff hash is
a6adb2cea8bafbd93fac9f039d147852ae2116f8f94bdfd7c96d066c65df7787.
Meson 1.12.1, Ninja 1.13.2 and CMake 4.5.1 ran in the user-owned tool
environment with release build, tests enabled, native optimizations disabled,
jemalloc automatic and wrap downloads disabled. The staged nlohmann-json
3.12.0 and STB headers are recorded in the manifest. The complete native
suite passed 207/207 with the matching source assets.

The build helper now writes after-hours-manifest.json into the exact build
directory consumed by scripts/after-hours.py stage, in addition to the
external audit copy. This closes the previous provenance handoff failure;
the release manager does not need a manually copied or reconstructed
manifest. After the final After Hours commit, rerun audit to update the
manifest's After Hours revision before staging. Audit was rerun after final
source commit 023892f1604f27f80ebf74c5dedc1efbd745f87c. The selected private
release is 023892f1604f-2d2a2266f2c4; its retained previous release is
9e93ee5ed794-c747770a9fe4.

The official CachyOS Noctalia 5.6.0-2.1 extraction remains registered
separately. The 15-patch release is a private experimental candidate and is
not enabled at login.

## Release follow-up · d5ccfcc

The minimized-window panel refinement used Noctalia's existing plugin-panel
`height = "content"` contract and did not change native runtime source. After
commit `d5ccfcc65932d2e675ba43bce02cfd4c55474da0`, the audit helper replayed
the pinned series and refreshed both the build companion manifest and its
external audit copy. Both now identify that project revision, the same
upstream commit, fifteen patch hashes, source-diff hash
`a6adb2cea8bafbd93fac9f039d147852ae2116f8f94bdfd7c96d066c65df7787`, and
the same runtime digest. The separate audit copy had previously retained
revision f449f6a; it was corrected from the exact validated build manifest.

The 207/207 native suite belongs to this unchanged runtime artifact and was
not rerun for the plugin-only follow-up. The nested update/rollback fixture
and the minimization fixture were rerun with the 15-patch artifact. The unified
manager now selects `d5ccfcc65932-2d2a2266f2c4`, with
`023892f1604f-2d2a2266f2c4` as previous. The profile remains stopped.


## Audited 16-patch release · 2026-12-18

The 0016 fullscreen reveal change is a small C++ patch appended to the
15-patch series, preserving the previous runtime and its manifest. It keeps
0011's suppression of unsolicited fullscreen dock reveal and promotes dock
and bar only on the output attached to the native launcher while that output
has a true-fullscreen foreign toplevel or active workspace. It does not write
the persistent dock-show/hide IPC settings or change `reserve_space`. The
launcher close callback clears the output and restores the configured layers.
`--no-super-in-gaming` remains the opt-out. The exact design alternatives and
rollback are recorded in [ADR 0078](../decisions/0078-fullscreen-launcher-layer-promotion.md).

The audited candidate was built from upstream
`a5444b9a2c2bc7c1aed5c59298a268e45de14055`, cleanly replaying patches 0001–0016.
The final project revision is `bb4d25a6b4cfeb516be216793cd471d02e77dff4`;
source-diff SHA-256 is `cc81aada207c3c0ec92cec86c90cb0c9b014da3fe834124f53be4f2fabcb394d`,
and patch 0016 SHA-256 is
`8fa3e064fdc10a7aff9661e55d0dee73963c70dd17f288e4fc2a5514dda7a836`.
The release executable SHA-256 is
`43586e87fd9bc9c59bf7acda03ea5bd725342b1d092a9107aeec771de391a1b3` and ELF
BuildID is `fe7180cd355d1cd2800dd56b02b79c806f3920ed`. The release build used
Meson 1.12.1, Ninja 1.13.2, release mode, `tests=enabled`,
`native_optimizations=false`, `jemalloc=auto`, `wrap_mode=nodownload`, and the
recorded staged nlohmann-json 3.12.0 and STB headers. With the matching app and
library asset variables set, the native test graph passed 207/207.

Nested review used the staged candidate and only private XDG, D-Bus, Wayland,
Hyprland IPC, and Xwayland identities. The Wayland test passed a single output
and two outputs with independent true-fullscreen clients: dock/bar reached
Overlay only on the launcher output and returned to their prior layers on
second Super/Escape, while both outputs' reserved geometry remained unchanged.
The Xwayland fixture verified the Xwayland child/peer, entered true fullscreen,
opened/closed the launcher and Overview, returned focus, and delivered a
synthetic center-button click through XTest to the verified Xwayland display.
The fullscreen launcher still requires composition while visible; no physical
frametime or VRR measurement was made. These results remain Experimental until
owner use on the physical machine.
