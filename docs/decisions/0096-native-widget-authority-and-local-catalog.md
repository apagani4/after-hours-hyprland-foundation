# Native widget authority and local catalog

## Context

After Hours compositions need to arrange existing desktop widgets, explain
missing roles, and provide a first set of local desktop surfaces. Noctalia
v5.6.0 is pinned at `a5444b9a2c2bc7c1aed5c59298a268e45de14055`. Its plugin
API can read effective settings and render plugin desktop-widget entries, but
it has no plugin call to create, enable, position, size, or assign an output to
a new desktop-widget instance. The native desktop-widget editor owns instance
creation. Noctalia Settings owns each instance's `output`, `cx`, `cy`,
`box_width`, `box_height`, rotation, enabled state, and widget settings.

The previous composition panel kept user snapshots in
`desktop-compositions.json`. That file made the plugin a second layout store
and could outlive or disagree with the native settings that actually control
the desktop.

## Decision

- Keep built-in recipes in the plugin code. Apply them only to matching
  instances already present in native `desktop_widgets` settings through the
  existing `config-set` route.
- Show present/active/missing widget roles and open Noctalia's native editor
  when the selected recipe needs an absent role. Never synthesize a widget
  instance from a plugin.
- Remove composition snapshot save/import/export controls and stop reading or
  writing `desktop-compositions.json`. Existing user files with that name are
  left untouched and ignored. Keep only the small before/after transaction
  journal used for crash-safe Undo; it is not a layout catalog.
- Share a 304 px column and 16 px gap grid vocabulary between After Hours
  plugin packages. Recipe application writes native `box_width` and
  `box_height` only when those native fields already exist, and never changes
  `widget_order`, widget-specific settings, favorites, or unknown widget
  types.
- Store tasks, notes, timer state, and weekly schedule content in the plugin's
  owner-only data directory. This is widget content, not output or geometry.
  Edit structured content in plugin panels because v5.6 desktop widgets do
  not expose the declarative text input control used by plugin panels.

## API audit and boundaries

- `noctalia.getSetting` reads settings. `desktopWidget.setVisible` controls a
  running widget's visibility. Neither API adds an instance or edits its
  placement. The native editor can add native and plugin desktop-widget types.
- `noctalia.calendarEvents()` returns a read-only merged snapshot from the
  calendars already configured in Noctalia. It returns `nil` before the first
  successful sync; it cannot edit accounts or events. The After Hours agenda
  adds no network requests and distinguishes unsynced from an empty agenda.
- The Noctalia v5.6 Lua API has no general weather data getter. The native
  WeatherService and native weather UI remain the supported route; a complete
  After Hours weather widget is deferred until a documented read API exists.
- System statistics expose real CPU, RAM/swap, network, and one aggregate GPU
  snapshot, plus disk mount/stat APIs. Optional unavailable readings remain
  absent or visibly unavailable. The API does not expose a list of GPUs or a
  battery service. The process API offers matching checks, not a process list
  or per-process resource accounting.
- Plugins can send notifications but do not get a general notification
  history stream for a desktop widget. Notification management stays in the
  Control Center.
- Plugins can read the active MPRIS snapshot. They cannot read Noctalia's
  PipeWire spectrum samples; native `audio_visualizer` and
  `fancy_audio_visualizer` are the supported real-spectrum widgets. No fake
  spectrum is generated.
- Per-output current-client snapshots are not available to these desktop
  widgets. `desktop_empty` is therefore kept as a contract vocabulary value
  with a safe visible fallback and is not offered as a misleading setting.
- Apps and ordinary actions belong in the dock/launcher or Control Center.
  A desktop quick-access widget reuses actual native dock pin IDs and app
  icons rather than introducing a second app list.

## Alternatives considered

- Add and position widgets through plugin settings: rejected because the v5.6
  API has no such instance-creation call; pretending otherwise would create a
  parallel layout authority.
- Keep the saved snapshot library beside native settings: rejected because
  it duplicates output and geometry state and can become stale. Users can
  arrange the native instances directly; recipes remain one-click starting
  points over instances already present.
- Add local sysfs reads for battery or invented fallbacks for missing sensors:
  rejected because v5.6 offers no clean portable battery API and fabricated
  measurements would misrepresent the system.
- Add external calendar/weather/GitHub requests from the widgets: rejected for
  this phase. Calendar is read from existing Noctalia configuration; future
  network integrations must be explicit opt-in with bounded cache/interval.

## Status

The native ownership boundary and local data surfaces are **Experimental**.
The nested tests exercise synthetic settings and content only. Physical daily
use, visual refinement, and owner acceptance remain open.
