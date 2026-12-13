# ADR 0046 — Consolidated Noctalia runtime and first spatial overview

## Status

Functional / Experimental. The runtime provenance and isolated command IPC are
reproducible. The spatial overview is a real plugin surface backed by live
Hyprland JSON, but it is not an accepted visual identity and has not received
owner-presence pointer/keyboard acceptance.

## Context

The previous review registered an ambiguous `build/group-panel/noctalia` path,
kept a vanished temporary nlohmann-json include prefix in the build graph and
reported the nested command socket as absent. The current Hyprland/Aquamarine
host also requires the parent runtime directory for the nested Wayland
transport. These details made it difficult to distinguish a runtime problem
from a test-harness problem.

After Hours also had a native dock gallery for one application's windows but no
surface for understanding the complete workspace arrangement. Noctalia 5.6's
plugin runtime can subscribe to Hyprland's event stream and run fixed argv
queries, while its declarative panels provide scrollable, keyboard-focusable
controls. That is sufficient for a first metadata-and-geometry overview
without duplicating Noctalia's capture service.

## Decision

1. Keep the official CachyOS runtime as recovery and build the complete local
   release variant outside the repository from the fixed upstream commit plus
   patches 0001–0007. The source checkout, dependency headers and build output
   are user-owned state, not distributable repository content.
2. Resolve nlohmann-json through a persistent header-only pkg-config prefix and
   stage STB headers in the include layout expected by Noctalia. The build
   uses `tests=enabled`, release mode and no native-CPU requirement.
3. Use `scripts/nested-review.sh` with direct Hyprland execution, private
   D-Bus/config/state/data/cache, an absolute parent Wayland transport and an
   exact child instance signature. A read-only monitor query waits for the
   lazily-created command socket; no socket symlink is allowed.
4. Implement `spatial_overview` as an original local plugin panel. It queries
   `monitors`, `workspaces` and `clients` on open and after relevant compositor
   events. It groups real windows by workspace, shows real monitor and geometry
   metadata, and dispatches focus, close and workspace actions only after a
   fresh identity check. It uses no background thumbnail capture.
5. Keep the overview distinct from the dock gallery: the gallery answers
   “which window of this application?”, while the overview answers “where are
   my workspaces and windows?”. Geometry is shown as verified metadata rather
   than a fake canvas because the declarative API does not expose arbitrary
   absolute child placement in this first version.
6. Use Hyprland's current Lua dispatcher expressions for mutations. The
   overview passes only a freshly verified `address:0x...` selector to
   `hl.dsp.focus` or `hl.dsp.window.close`; it does not reuse the removed
   legacy `focuswindow`/`closewindow` argv form. Workspace navigation uses
   `hl.dsp.focus({ workspace = "..." })`. Guide's close action follows the
   same runtime syntax.

## Alternatives considered

- Keep the ambiguous build directory: rejected because a path name did not
  prove the full patch series.
- Reinstall nlohmann-json or STB system-wide: rejected by the no-administrative-
  install restriction and unnecessary for header-only development inputs.
- Symlink `.socket2.sock` to `.socket.sock`: rejected because the protocols
  differ.
- Add a native runtime patch for absolute-positioned overview tiles now:
  deferred. The real metadata and action journey can be tested first; a native
  layout extension is justified only if the grouped representation fails a
  visual review.
- Reuse the dock gallery's thumbnail sessions for every overview window:
  rejected for first delivery because it would create a larger capture budget,
  privacy surface and lifecycle problem before the navigation model is proven.

## Validation boundary

The nested harness now returns a child Wayland socket, child command socket,
monitor JSON, workspace JSON and client JSON. The overview's action paths are
identity-checked in code and were exercised in the nested compositor through
the focus, workspace and close dispatch path. Automated pointer/keyboard
events remain confined to the nested compositor and are not owner-presence
acceptance. Fullscreen, multiple outputs and real daily-player behavior remain
experimental.

The complete release build was executed in the nested harness with the local
plugin. The plugin loaded seven entries, the overview rendered from live
Hyprland state, and three synthetic Wayland clients produced verifiable class,
title, workspace and geometry rows. The second capture pass had no missing
glyph or custom-palette fallback warnings. Repeated isolated samples measured
0–1% of one logical CPU for the runtime in the tested idle/overview states;
this is not a gaming benchmark. The full upstream test graph passed 206/207
tests; the single remaining golden-format failure is recorded in the runtime
development document.

## Recovery

Do not register the new build as the official runtime. Re-register the prior
verified experimental path or use the official runtime through
`scripts/noctalia-session.sh`. Stop the nested harness by letting its command
exit. The personal compositor and historical Quickshell/Waybar shell are not
part of the overview lifecycle.
