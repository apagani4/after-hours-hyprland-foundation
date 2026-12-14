# System Atlas

`after-hours/system-atlas` is a **Functional** optional desktop widget. It
uses Noctalia v5.6's shared `SystemMonitorService` through the plugin API:
`noctalia.systemStats()` for CPU, RAM and network, `setGpuMonitoring(true)`
only when GPU metrics are selected, and `diskStats("/")` only when storage is
selected. It does not execute `top`, `free`, `df`, `sensors` or another host
command, and it does not start a polling daemon.

The compact layout gives CPU and RAM a quiet at-a-glance treatment. Expanded
mode adds a bounded 24-sample history graph and optional native GPU, storage
and network rows. Missing sensors stay absent; the widget never substitutes a
fake zero or a synthetic temperature. The two-second render interval matches
the native monitor's normal CPU cadence, so faster updates would only redraw
the same snapshot.

Add it from Noctalia's native widget editor. The plugin is deliberately not
inserted into every appearance automatically: widget placement remains the
user's preference, and the existing native `sysmon` widget remains available.
When the plugin entry unloads it releases the GPU request. This widget is
Functional, not yet Polished or Accepted; the owner still needs to judge its
composition and utility during a real session.
