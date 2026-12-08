# ADR 0011 — Phase 09 living desktop and spatial interaction

## Status

Implemented as a reversible Phase 09 hypothesis. Atlas geometry and the
contextual field are functional, but their visual direction and preview policy
remain subject to owner review.

## Context

Phase 08 supplied a demand-loaded Atlas listing real workspaces and window
metadata. It was useful for orientation but did not yet express the spatial
relationship between a monitor, its workspaces and its windows. The desktop
also had no meaningful state when a workspace was genuinely empty. Phase 09
needed to deepen both experiences without making the shell a permanent
dashboard, adding a new daemon, storing private window images, or moving the
user's applications automatically.

The installed Quickshell 0.3.2 package exposes Hyprland workspace/toplevel
models, Wayland toplevel handles and a `ScreencopyView` bridge. The official
API references are [Hyprland](https://quickshell.org/docs/v0.3.1/types/Quickshell.Hyprland/Hyprland/),
[HyprlandToplevel](https://quickshell.org/docs/v0.3.1/types/Quickshell.Hyprland/HyprlandToplevel/),
[HyprlandWorkspace](https://quickshell.org/docs/v0.3.1/types/Quickshell.Hyprland/HyprlandWorkspace/),
[Toplevel](https://quickshell.org/docs/v0.3.1/types/Quickshell.Wayland/Toplevel/),
[ScreencopyView](https://quickshell.org/docs/v0.3.1/types/Quickshell.Wayland/ScreencopyView/)
and [WlrLayershell](https://quickshell.org/docs/v0.3.0/types/Quickshell.Wayland/WlrLayershell/).

## Alternatives considered

### Atlas representation

- **Metadata list:** cheapest and stable, but does not communicate spatial
  relationships.
- **Geometry-first board:** uses compositor-reported `at` and `size`, shows
  the real monitor coordinate system and keeps privacy and GPU cost bounded.
- **Static in-memory screencopy:** improves recognition for users who benefit
  from visual context, but introduces capture capability, GPU-buffer and
  privacy concerns. It is retained as explicit opt-in.
- **Live thumbnails:** potentially cinematic, but more expensive, harder to
  pause correctly and unnecessary for the first useful overview. Deferred.
- **Files on disk:** rejected because window contents are private by default
  and persistence would outlive the UI interaction.

### Spatial actions

- **Only activate a window:** safe but leaves workspaces as passive cards.
- **Pointer drag to a workspace rail:** selected because it maps to a clear
  spatial action while keeping the compositor as the source of truth. The
  address is validated against live toplevels immediately before dispatch.
- **Automatic tiling or re-layout:** rejected; Atlas must not rearrange a
  user's work without an explicit action.

### Empty-workspace composition

- **Resident dashboard:** rejected because it competes with applications and
  costs resources even when irrelevant.
- **Exclusive overlay or reserved panel:** rejected because it changes the
  usable layout and risks overlap with tiled windows.
- **Bottom-layer contextual field:** selected. It has no input handlers, no
  exclusive zone and withdraws when a real window, fullscreen state or After
  Hours overlay occupies the workspace.

### Event and lifecycle model

- **Fast polling:** rejected; it wastes resources and can race compositor
  state.
- **Hyprland raw events plus targeted refresh:** selected for workspace,
  window and focus changes. Atlas is loaded only while visible, and the
  contextual field shares the shell's clock pulse rather than starting a
  monitor-local timer.

## Decision

Implement a geometry-first `WindowAtlas.qml` using each workspace's live
`toplevels` collection. The selected monitor determines the board coordinate
system. Cards display app identity, title, compositor geometry and floating /
fullscreen / active state. Keyboard navigation and activation are available;
pointer dragging changes the target workspace only on release. The move path
uses the host's Lua dispatcher when present and a validated textual fallback
otherwise. It refreshes the model after dispatch and ignores malformed or
stale addresses.

When `preferences.atlasPreviews` is true, a card may create a non-live
`ScreencopyView` from the toplevel's Wayland handle. The view is visible only
inside Atlas, uses no file output and is never created in geometry-only mode.
No portal permission is weakened and no live capture mode is enabled.

Implement `LivingField.qml` as a per-monitor `WlrLayershell` bottom layer with
`exclusiveZone: 0` and `focusable: false`. It renders only for a real empty
workspace, no fullscreen window and no open After Hours overlay. It may show
real MPRIS context when that preference is enabled; it never invents media
state. The composition is deliberately background-only so the user retains
normal focus and pointer behaviour.

Schema 3 adds `desktop.contextualDesk`, `desktop.contextualMedia` and
`atlas.previews`. Personalization Studio stages and applies these values with
the existing atomic, validated preference service.

## Consequences

Atlas now gives a user a spatial explanation of the desktop and a deliberate
way to move a live window between workspaces. It remains opaque while open,
which prevents private applications behind the overview from leaking through
its surface. Geometry mode is portable and inexpensive; opt-in preview mode
is more expressive but must remain capability-sensitive.

The living field gives empty workspaces a quiet composition without taking
space from applications. It repeats on monitors by design because each empty
workspace is its own contextual surface; future work may develop stronger
cross-monitor composition if it remains useful rather than decorative.

The current Quickshell build warns that it was compiled against Qt 6.12.0
while the host runtime is Qt 6.12.1. No package manipulation was performed.
The installed model can also expose stale or disappearing toplevel objects
during compositor transitions; targeted refreshes and address validation
reduce but cannot eliminate that race. A live-thumbnail mode is therefore
not considered production-ready.

## Verification and rollback

- Empty workspace, two real controlled terminal windows, Atlas geometry,
  workspace movement and opt-in screencopy were exercised in the live session.
- The empty field was captured on both outputs, with Pigment Room and
  Nocturne Field; the Nocturne/reduced-motion preference was restored after
  capture.
- Atlas was opened and closed for six cycles; fresh 20-second process-tick
  measurements were collected for idle, open and post-close states.
- `hyprctl configerrors`, repository validation, shell syntax, JSON validation,
  installer dry-run and `git diff --check` passed.
- Revert the local Phase 09 commit to return to the Phase 08 implementation,
  or use the `phase-08-reference` tag. The normal runtime fallback remains
  `scripts/shell-mode.sh waybar`; close overlays through the shell IPC target.
