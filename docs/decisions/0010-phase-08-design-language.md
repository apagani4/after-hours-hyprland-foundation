# ADR 0010 — Phase 08 design language and desktop experience

## Status

Implemented as an expanded, reversible hypothesis. The design language and
Atlas experience remain subject to owner review.

## Context

Phase 07 delivered a reliable configurable shell, but the representation of
INDEX, MIX and STUDIO still shared too much of the same generic Qt surface
logic. The owner asked for a more complete desktop experience with greater
compositional and interactive ambition while preserving the working services,
portable preferences and Waybar recovery path.

The reference repository `iuer0/dotfiles` demonstrates a broad Quickshell
integration: bar, side panel, desktop widgets, appearance and settings
surfaces, media, screenshot tooling, lock/login treatment and extensive
configuration. Its scope is useful as an ambition reference; its Catalan
identity, code and visual language are not reused.

## Alternatives considered

- **Continue extending each surface independently:** minimal immediate work,
  but it would preserve the inconsistent control construction that made the
  shell feel like a prototype.
- **Adopt a Qt style/theme package:** could provide broad styling, but would
  introduce a global style dependency and reduce control over the expressive
  construction. Native Controls were retained and wrapped selectively.
- **Build every control from plain `Item` objects:** maximum visual freedom,
  but it would repeat focus, keyboard and accessibility behavior. The library
  keeps `Button`, `Slider`, `Switch` and `TextField` as the behavioral base.
- **Implement a visual overview with window screenshots:** more cinematic,
  but it introduces screencopy permissions, GPU buffers, privacy concerns and
  lifecycle cost. A real metadata overview was chosen first.
- **Implement ATLAS as a resident desktop widget:** visible at all times, but
  it would compete with applications and increase idle complexity. It is
  loaded by the existing `Loader` only when invoked.
- **Add a new daemon or framework:** rejected because SystemTray, Hyprland,
  MPRIS, PipeWire and the preference service already provide the required
  integration points.

## Decision

Create a small control vocabulary in `components/quickshell/ui/`:
`AHButton`, `AHIconButton`, `AHSlider`, `AHSwitch`, `AHSegmented`,
`AHSearchField` and `AHSwatch`. They use Theme tokens for typography, spacing,
materials and states while preserving native Qt Quick Control behavior.

Add `ComponentGallery.qml` and `gallery.qml` as an executable review surface.
It is not started by the normal shell and does not become a permanent panel.

Add `WindowAtlas.qml` as a demand-loaded surface. It uses
`Hyprland.workspaces`, each workspace's `toplevels` and the Wayland toplevel
activation request. It presents metadata and state, not screenshots. Special
workspaces are excluded from the user-facing rail. The Atlas entry is exposed
in the focused bar and through the `after-hours` IPC target.

Add a conditional SystemTray row using Quickshell's native SystemTray model.
It occupies space only when real tray items exist and activates the published
item on click; no simulated items are shown.

Keep the current JSON preference schema, wallpaper service, MPRIS/PipeWire/
NetworkManager bindings, installer, rollback and Waybar fallback unchanged in
their responsibilities. The Phase 07 commit is tagged locally as
`phase-07-reference`.

## Consequences

The shell has a more recognizable construction and a functional workspace
overview without adding a resident helper process or new dependency. The
gallery gives future changes a place to be compared consistently. Atlas is
useful immediately for workspace/window orientation, but it does not yet
provide thumbnails, drag-and-drop or screen sharing. Those features remain
separate decisions because they carry materially different privacy and GPU
costs.

The system tray module starts tracking tray contents when referenced. It is
conditional in the bar, but the actual host may have no items to display. The
Qt 6.12.0 build versus 6.12.1 runtime warning remains and is not hidden or
worked around.

No additional package, font file, icon pack or third-party artwork was added.
The library uses portable system font names with fallback, and the gallery
uses the existing project palette only.

## Verification

- Native gallery launched as an independent Quickshell config and inspected at
  full monitor resolution.
- Atlas opened in the live shell with empty workspaces and with two controlled
  demonstration terminals; metadata and focused-window state were visible.
- INDEX, MIX and STUDIO were opened after the shell was restarted from a clean
  log; the current log contains no QML errors, only the known Qt mismatch
  warning.
- The user's normal workspace and special-workspace visibility were restored
  after visual tests.
- Full evidence and performance measurements are recorded in the Phase 08
  mission report.
