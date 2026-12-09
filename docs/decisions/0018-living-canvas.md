# ADR 0018 — Living Canvas as a spatial empty-workspace layer

Status: experimental implementation, not a final visual direction

Date: 2026-12-09

## Context

After Hours had a useful empty-workspace field and a per-monitor application
shelf, but the two experiences were still mostly linear: a few direct actions
above a separate shelf. The community review showed a recurring opportunity in
more mature shells: real desktop entries, contextual surfaces and declarative
desktop composition can become one discoverable starting point. The artistic
direction requires that this richness come from composition and relationships,
not from adding independent cards or permanent effects.

The repository already has a Quickshell process, shared MPRIS and DesktopEntry
models, versioned preferences, and a bottom-layer `LivingField`. Introducing a
new shell or daemon would duplicate lifecycle and state for a problem that can
be tested inside the existing architecture.

## Alternatives considered

### Keep LivingField and enlarge the action row

Rejected as the primary experiment. It would improve discoverability but keep
the same linear composition and would not test a different relationship between
the desktop, applications and media.

### Add a separate widget daemon or plugin framework

Rejected. It would add another lifecycle, dependency boundary and security
surface before we know which spatial behaviours are valuable. It also risks
duplicating DesktopEntries, MPRIS and monitor state.

### Adopt a free-form desktop editor immediately

Deferred. Free-form drag, resize, monitor matching and persistence are useful
but require a stronger geometry model, editor mode and recovery semantics than
the current preferences schema. Implementing them now would move complexity to
the user before the base composition has been accepted.

### Promote a spatial canvas inside the existing bottom layer

Selected for this experiment. It can be visible only on genuinely empty
workspaces, use real `.desktop` entries, offer direct MPRIS controls, and remain
inert while applications are tiled or fullscreen. It gives us a meaningful
visual and interaction comparison without replacing Quickshell or ApplicationDeck.

## Decision

Add `LivingCanvas.qml` as an optional replacement for `LivingField.qml`.

The canvas has two structurally different compositions selected through the
existing STUDIO preference flow:

- `orbit`: real favorite applications are arranged around a workspace mark;
  the center opens the real launcher and the surrounding entries launch real
  DesktopEntries.
- `editorial`: the clock, date, workspace state and application index use a
  quieter asymmetric reading order.

Both compositions expose direct SEARCH, TERMINAL, FILES and GUIDE actions.
When a real MPRIS player exists, its track identity is shown as an inline
instrument. Clicking it expands capability-gated previous/play/next controls;
it does not open a second media panel for the common play/pause action.

The canvas is still a bottom-layer, non-exclusive, empty-workspace-only
surface. It does not reserve tiling space, does not move windows, does not
capture audio, and does not create a resident process. `LivingField.qml` remains
available when the canvas is disabled.

Schema 9 adds only validated portable values:

```json
"desktop": {
  "canvasEnabled": true,
  "canvasLayout": "orbit"
}
```

No arbitrary commands, hardware identifiers or absolute paths are introduced.

## Why this is not yet a full visual editor

The first useful question is whether spatial composition improves the everyday
empty-workspace journey. Persisted free-form positions, resize handles,
multi-selection and monitor-specific layouts should follow only if the owner
finds this base interaction valuable. The current schema intentionally avoids
storing fragile pixel coordinates that would degrade across scale, resolution or
monitor changes.

## Performance and gaming implications

The canvas reuses the already-running Quickshell process and existing models.
It is not visible while a workspace has windows or fullscreen content. There is
no timer dedicated to the canvas; the clock follows the shell's shared tick.
The MPRIS controls are event/binding based and no analysis process is added.
This is an architectural expectation, not a performance claim; the live
process must still be measured after reload and while each composition is open.

## Reversal

Set `desktop.canvasEnabled` to `false` through STUDIO or the validated
preferences file to restore the prior `LivingField`. The repository rollback
reference is the local tag `phase-community-start-57d8918`. Stop the shell and
select Waybar through the existing `scripts/shell-mode.sh` recovery path if the
live QML needs to be removed.

## Limitations

- The layouts are responsive studies, not a persisted free-form editor.
- Pointer quality still needs owner-led validation in the real Wayland session.
- Real application launch depends on an installed and valid `.desktop` entry.
- Real media controls depend on the active player's advertised MPRIS
  capabilities.
- The unresolved Quickshell/Qt build-runtime mismatch remains unchanged.
- This is a new hypothesis and is not an owner-approved final art direction.
