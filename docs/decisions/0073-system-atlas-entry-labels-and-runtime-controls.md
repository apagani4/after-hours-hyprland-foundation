# ADR 0073 — Compositor preferences and modular System Atlas entries

Status: Functional in isolated review; visual and physical acceptance pending.

## Context

The owner asked for an accessible graphics-facing route to safe Hyprland
preferences and for System Atlas to be useful as independently placed desktop
widgets. Hyprland exposes typed runtime options, but it does not offer a
portable user-facing control surface for the selected subset. Noctalia's
declarative plugin UI can present controls, while the existing native widget
editor can place multiple entries from one plugin. In Noctalia 5.6, however,
the editor labels every entry with the plugin's single manifest name.

## Decision

Keep Noctalia Settings as authority for its own configuration. Add a narrowly
allowlisted After Hours compositor-preferences panel which validates types and
ranges, applies only the supported `hl.config` properties in the current
isolated compositor, stores a private snapshot and journal, and restores only
values that still match After Hours' last applied value. It rejects stale
expectations and preserves subsequent external edits. It does not evaluate
arbitrary Lua or write the user's main Hyprland config. The graphical set now
also includes the libinput pointer-acceleration profile and keyboard repeat
rate/delay. Their typed options remain in the existing private preference
document and use the same Apply, restart persistence and baseline Reset path.

Keep System Atlas as one plugin and retain its original combined widget. Add
five independently placeable modules that read Noctalia's native monitor API.
Extend the pinned Noctalia 5.6 manifest with the optional, translated
`display_name_key` field for desktop-widget entries so the native picker can
name these modules without changing the general plugin entry label or creating
five duplicate plugin packages. Patch 0015 includes strict manifest parsing,
translation-catalog lookup and focused coverage; older manifests continue to
fall back to the plugin name.

Keep Hyprbars controls opt-in and out of the default beta runtime. Its pinned
third-party plugin now uses owner-bound window address/PID placeholders and a
release-relative adapter. The isolated fixture tests actual virtual-pointer
button events, deliberately switches focus during async startup, and validates
the exact client actions. The optional controls remain Experimental because
the ABI-bound plugin is not installed or loaded in a personal compositor.

## Alternatives considered

- Replacing all Hyprland settings with an After Hours preferences database:
  rejected; this would compete with native config and external edits.
- Accepting arbitrary Lua expressions from a UI: rejected; the panel uses a
  fixed property allowlist and typed validation.
- Splitting System Atlas into five plugin packages: rejected; it duplicates
  metadata and settings and makes upgrades noisier.
- Leaving all picker labels identical: rejected; it makes selecting the
  individual modules ambiguous.
- Bundling/loading Hyprbars by default: rejected; it is an external ABI
  dependency and remains opt-in pending owner approval.

## Validation and rollback

The compositor-preferences fixture verifies typed Apply, stale-token rejection,
external-edit preservation, persistence, reset and recovery inside a verified
nested compositor. The System Atlas fixture loads the combined and individual
entries through Noctalia, edits the native widget surface with isolated virtual
input, and checks configuration persistence. Hyprbars is compiled against the
installed Hyprland 0.57.2 headers and its pointer actions are tested on two
synthetic clients only. Full runtime build and release staging evidence is
recorded in `docs/development/beta-candidate-progress.md`.

Noctalia rejects duplicate plugin entry IDs across entry kinds. The desktop
tools shortcut therefore keeps the ID `desktop_tools`, while its panel uses
`desktop_tools_panel`; the first live run exposed this registry rule because
the plugin and its existing widgets were ignored. The manifest now has a
static uniqueness check and the nested UI test opens the tile from the native
Control Center.

To roll back, restore the previous private release with the unified release
manager. The preferences panel can reset its journaled options; the System
Atlas modules can be removed or rearranged in the native widget editor. Do not
load Hyprbars in a non-test compositor.
