# Native Quickshell shell

This is the first functional After Hours shell for Quickshell `0.3.2`. It is
kept isolated from the active Hyprland configuration until explicitly enabled.

Run it from the repository root in an existing Wayland session:

```bash
qs -p components/quickshell
```

The shell creates one layer-shell bar per detected monitor and binds to
Quickshell's native Hyprland, MPRIS, PipeWire, NetworkManager and desktop-entry
models. Notifications continue to be handled by the existing `swaync` daemon.

The host uses Hyprland's Lua configuration, so workspace clicks dispatch
`hl.dsp.focus({ workspace = N })`, not the legacy textual dispatcher form.

The active `field` composition is an exploratory combination of an ambient
procedural environment, a compact instrument line and focused utility sheets.
Tokens live in `Theme.qml`; user-facing choices are loaded through
`Preferences.qml` from the local XDG config file (or an explicit
`AFTER_HOURS_PREFERENCES` path). `PersonalizationStudio.qml` edits a staged
draft and applies it atomically; no personal path, host identifier or
simulated service value is embedded.

The preference schema is version 11. It separates universal appearance,
background and component choices from the `hardware` object containing local
monitor image paths. It also stores `desktop.contextualDesk`,
`desktop.contextualMedia`, the optional `LivingCanvas` composition, the
per-monitor application shelf options (persistent, floating, auto-hide, smart
and disabled) and the opt-in `atlas.previews` flag. Old Phase 06
flat JSON and schema-2 JSON are migrated on load. Invalid JSON is copied to a
`.invalid` sidecar before defaults are atomically restored. Portable profile
export deliberately clears those local paths.

The current visual study is **Night Press**. `FieldBar.qml` is composed as
three per-monitor instruments — orientation, focused context and utility —
instead of painting one continuous dashboard surface. `ApplicationDeck.qml`
uses an adaptive editorial shelf with real application icons and window groups.
`VisualStudy.qml` and `visual-study.qml` contain isolated `print`, `atelier`
and `signal` comparisons; they are synthetic visual prototypes and are not
loaded by the normal shell.

The launcher is backed by the live `DesktopEntries` model. It ranks name,
generic name and keyword matches, uses theme icons when available and falls
back to a quiet mark when an icon is absent. Quickshell 0.3.x can populate the
desktop index after the first frame, so the shell listens to the documented
change signal and performs one startup refresh rather than polling.

The product-rethink implementation adds a per-monitor `ApplicationDeck.qml`
without a new daemon. It reads real Hyprland workspaces and toplevels, resolves
portable desktop-entry favorites, activates real windows and provides guarded
context actions. Favorites can be pinned, unpinned and reordered from the
context menu. Open applications from other workspaces or monitors remain
returnable without inventing minimization. The older `WindowRibbon.qml` remains
as a fallback when the dock is disabled.
`CommandField.qml` is the focused-monitor `FIELD GUIDE`, opened through the
`after-hours` IPC target's `toggleHelp` function or `Super+F1`; it explains the
first everyday actions and reuses the shell's real actions. Both are loaded by
the existing shell and remain absent from the bar or overlay when unused.

Phase 08 adds a small reusable control library under `ui/`, with keyboard-aware
buttons, icon actions, sliders, switches, segmented selectors, search fields
and color swatches. Run `qs -p components/quickshell/gallery.qml` from a live
Wayland session to inspect the controls without changing the active shell.
The gallery is a development tool and exits with Escape.

`INDEX` searches desktop entries, deliberate live-window queries and shell
actions; its initial result set does not expose live window titles. `ATLAS` is opened from the focused bar through its diamond mark or with
`qs ipc call after-hours toggleAtlas`. It is a real spatial workspace/window
overview: the board maps each live toplevel's compositor geometry into the
selected monitor, shows active/floating/fullscreen state, supports keyboard
selection and guarded pointer dragging to a workspace drop target, and can
request activation. It is loaded through the existing `Loader` only while
open. Geometry-only mode is the default. When `atlas.previews` is enabled,
visible cards may use one in-memory `ScreencopyView` frame through the
Quickshell Wayland bridge; frames are not written to disk and disappear with
Atlas.

`LivingCanvas` is an optional bottom-layer study created per
monitor but rendered only for an empty, non-fullscreen workspace. Its orbit and
editorial studies use real desktop-entry favorites, direct search/terminal/files/guide
actions and an inline capability-gated MPRIS instrument. It has no exclusive
zone, no resident helper and no free-form pixel layout yet. `LivingField`
remains the reversible fallback when the canvas is disabled. The application
dock has its own restricted Wayland input mask and withdraws per monitor
during fullscreen.

The distributable defaults keep the empty-workspace studies disabled until a
user opts into them from STUDIO. This avoids presenting the earlier orbit
composition as a finished desktop identity while retaining both studies as
reversible experiments. The default bar is 64 px high so action labels and
workspace numbers remain legible at common 1080p scales.

`pigment-room` is the selected Phase 06 environment. `nocturne-field` and
`nocturne-litho` remain available to the background helper for comparison.

For live comparison, run `qs -p components/quickshell/study-rail.qml`,
`study-ledger.qml` or `study-corner.qml`. `shell.qml` exposes the Phase 06
field study; the earlier compositions remain reversible studies.
