# ADR 0041 — Dock window gallery

**Status** Experimental, exercised in nested Hyprland with synthetic clients.

Primary-click on a grouped app opens a bounded gallery anchored to the dock
with the existing XDG popup positioning, grab and outside dismissal. Up to
three windows share a page. An application heading, the window cards and the
application actions occupy separate bands. The individual close button stays
visible. The secondary-click menu retains desktop-entry actions. Viaduct and
Paper supplied different material and contrast checks. Neither profile needs
a new configuration field.

## Identity and capture

- `Dock::openItemMenu` supplies the grouped window snapshot and a live lookup
  using the same application and output filters. `DockGallery::current`
  correlates by backend order and exact identifier/handle or live WLR handle.
  Window actions retain the original card identity, revalidate on dispatch
  and dismiss the grab before acting. A title alone cannot match a target.
- `CompositorPlatform::extHandleForCompositorWindowId` checks the live ext
  handle resolved by the Hyprland mapping or the backend's exact ext join.
  The gallery never resolves by similar titles or converts an output image
  into a thumbnail. If capture is unavailable, the same card shows its real
  metadata and app icon. If the windows lack usable identity or the output is
  too small, the previous menu remains available.
- `ToplevelThumbnailCapture` reuses `ext_foreign_toplevel_list_v1`,
  `ext_foreign_toplevel_image_capture_source_manager_v1` and
  `ext_image_copy_capture_manager_v1`. Its SHM buffer uses compositor-provided
  dimensions. The result is resized to at most 512×320 for the gallery.
  `WindowSwitcherTile::bind` uploads the RGBA image through the native image
  control and retains the same aspect ratio.
- The gallery requests one frame per visible eligible window and runs one
  request at a time. Page changes, matched membership or minimized-state
  changes invalidate the page's captures. Titles and locations refresh from
  compositor events. A moved client keeps its identity. New app windows
  appear on the next opening. Known minimized windows are skipped. A failure
  or a one-second upstream timeout leaves the metadata card available.
- The native capture releases its frame, session, source, buffer, mapping and
  descriptor on completion or cancellation. The popup owns the resized
  images and scene textures. Closing it clears both. No files are written
  for previews and no polling or frame subscriptions run in the background.

## Alternatives

An expanded context menu retained a long linear scan and left little width for
identifying images. A fullscreen reuse of the switcher lost the spatial
connection to the dock and occupied the output during a localized task. A
separate capture flow would duplicate identity, Wayland handling and teardown.
The patch keeps the shared tile and capture primitives in the anchored surface.

The native overview candidate is the existing switcher, which already
handles keyboard, selection, MRU, scope, output changes and capture. A future
workspace view could group its entries by backend assignment and request
only visible previews. Representing tiled geometry accurately across all
workspaces requires additional geometry from the compositor. The
[Illogical Impulse showcase](https://ii.clsty.link/en/general/showcase/),
[Caelestia](https://github.com/caelestia-dots/shell) and
[KDE Plasma Overview](https://kde.org/announcements/megarelease/6/)
informed that distinction between an application gallery and spatial
navigation. No external UI code or assets were imported.

## Validation boundary

Tests used nested Hyprland 0.57.2 with private Wayland, IPC, D-Bus and XDG
state and an allowlist of synthetic clients. Input and close targets were
verified against the current geometry and identities. PNGs persist outside
Git. Protocol observations came from a separate Wayland client trace with
only synthetic windows. The native controls and backend tests passed. Other
compositors, physical input and varied scale/edge combinations remain open.
The official runtime and recorded previous release remain available.
