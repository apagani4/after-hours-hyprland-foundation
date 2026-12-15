# System Atlas

`after-hours/system-atlas` is a **Functional** optional desktop widget suite.
It exposes the original combined widget and five independently placeable
entries (CPU, memory, graphics, storage and network) through Noctalia's
native widget editor. Each entry has a distinct translated picker label. That
label needs the small v5.6 runtime extension in patch 0015; without it,
Noctalia displays the plugin name for every entry and the native editor cannot
distinguish them.

The widgets use Noctalia v5.6's shared `SystemMonitorService` through the plugin API:
`noctalia.systemStats()` for CPU, RAM and network, `setGpuMonitoring(true)`
only when GPU metrics are selected, and `diskStats("/")` only when storage is
selected. It does not execute `top`, `free`, `df`, `sensors` or another host
command, and it does not start a polling daemon.

The compact layout gives CPU and RAM a quiet at-a-glance treatment. Expanded
mode adds a bounded 24-sample history graph; when optional sensors are
selected, a bounded summary replaces the graph to preserve the tile's width.
Missing sensors stay absent; the widget never substitutes a fake zero or a
synthetic temperature. The two-second render interval matches the native
monitor's normal CPU cadence, so faster updates would only redraw the same
snapshot.

Add it from Noctalia's native widget editor. The plugin is deliberately not
inserted into every appearance automatically: widget placement remains the
user's preference, and the existing native `sysmon` widget remains available.
When the plugin entry unloads it releases the GPU request. This widget is
Functional, not yet Polished or Accepted; the owner still needs to judge its
composition and utility during a real session.

The combined entry remains useful for users who prefer one compact-to-expanded
widget. The five individual modules are each editable and positionable through
the existing native editor; they do not add a competing layout store.

### Tile fit and optional detail refinement

The independent graphics widget uses a compact vertical hierarchy (load,
progress, VRAM and temperature) sized for the native 210×100 tile. Its GPU
request remains per-entry and asynchronous; evidence waits for the first
sample, while systems without readings retain an explicit unavailable state.
No values are synthesized.

The combined widget leaves material, padding and radius to Noctalia's native
desktop-widget wrapper, avoiding a second nested surface. When optional
details are enabled, they use a bounded, two-line summary rather than a row
whose CPU-temperature, storage and network children overflow a normal widget
width. In the 1366×768 isolated review, both GPU readings and the combined
detail state rendered without clipping. A log assertion now catches Luau
errors after live setting changes, not only manifest/initial-load errors.
These corrections are Functional pending owner visual acceptance.
