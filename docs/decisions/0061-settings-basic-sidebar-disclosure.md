# ADR 0061 — Progressive disclosure in the native Settings sidebar

Status: Functional / Experimental; owner visual acceptance pending.

## Context

The existing Basic mode already hid advanced fields inside pages, but the
sidebar still listed nearly every low-frequency native section. At the tested
1366×768 tiled size this made the first-run Settings route feel like an
administration console even when Advanced was disabled. The problem was
navigation density, not missing native settings.

## Decision

Keep Noctalia's native settings registry, search, persistence and Advanced
toggle authoritative. In Basic mode, the sidebar presents the everyday
routes: Appearance, Wallpaper, Desktop, Dock, Panels, Launcher, Control
Center, Notifications and Keybinds. Low-frequency sections remain available
when Advanced is enabled or a search is active. If an already selected
advanced page is open, it remains visible until the user leaves it, so the
current route is never silently removed.

The content filter is unchanged. Bars continue to use the native dedicated
list, and the change to the Advanced toggle rebuilds the complete Settings
body so the navigation disclosure changes immediately. This is progressive
disclosure over the native registry, not a second schema or a competing
writer.

## Alternatives considered

- Hide only advanced fields: already present, but it leaves the navigation
  itself overwhelming.
- Remove low-frequency sections: rejected; that would make native features
  undiscoverable and break the Advanced contract.
- Add a separate After Hours Settings page: rejected; it would compete with
  native Settings and create another persistence authority.
- Put every section behind search: rejected; common routes must remain
  discoverable without remembering their names.

## Validation

The patched release compiled with all fourteen patches and passed the full
207-test Meson suite with the versioned source assets explicitly supplied.
The nested Settings fixture passed Basic mode, pointer activation of Advanced,
restart persistence and the existing narrow 931×511 review. A full-resolution
before/after capture is kept under the persistent visual-cohesion evidence
directory.

## Rollback

Remove `0014-settings-basic-sidebar-disclosure.patch` from the patch series
and rebuild, or select the prior staged release with `beta-stage.py rollback`.
Native settings values are not migrated or rewritten by this change.
