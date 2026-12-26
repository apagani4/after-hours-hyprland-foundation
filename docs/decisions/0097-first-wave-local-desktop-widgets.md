# First wave of local desktop widgets

## Context

After Hours needs useful desktop surfaces for ordinary work without taking
layout authority away from Noctalia Settings or making background network
requests. Noctalia v5.6.0 exposes calendar snapshots, system snapshots, plugin
panels, and local plugin data, but its desktop-widget UI has no text-input
control.

## Decision

- Add an editorial clock, agenda, tasks and notes, Pomodoro timer, weekly
  schedule, and shortcuts sourced from native dock pins.
- Keep each widget instance's output, position, dimensions, and enable state in
  Noctalia settings.toml. The composition catalogue only operates on
  instances already created in the native widget editor.
- Store editable content in the plugin's private data directory. Tasks/notes
  and schedule changes use plugin panels with native text inputs; desktop
  widgets remain read views with small direct actions.
- The agenda merges Noctalia's already configured calendar snapshot with
  optional validated agenda.json content under the plugin data directory.
  No widget code requests calendar, weather, or other network data. An absent
  file is an empty local agenda, not a seeded event.
- Use only real systemStats fields in System Atlas. Missing optional sensors
  remain absent. Do not invent a battery API, process list, or audio spectrum.

The local agenda file format is:

    {
      "version": 1,
      "events": [
        {
          "id": "local-event-id",
          "title": "Example event",
          "start_ms": 1800000000000,
          "end_ms": 1800003600000,
          "all_day": false
        }
      ]
    }

Entries are validated, limited in count and title length, and only upcoming
events are shown. Local notes, tasks, timer state, and schedule content have
separate JSON files in the same plugin-owned data directory. None contains
widget geometry.

## Alternatives considered

- Adding widgets from plugin code was rejected because v5.6.0 has no instance
  creation or placement API and doing so would create a second layout store.
- Inline editing inside the desktop widget was rejected because that surface
  does not support ui.input; panel editing is the supported Noctalia plugin
  route.
- Fetching weather or external events was rejected for this phase. Any future
  external integration must be explicit opt-in with bounded caching.
- Reading battery/process/audio data from guessed or host-specific paths was
  rejected because the pinned API does not provide portable, truthful data for
  those surfaces.

## Status

The first wave is Experimental. Nested reviews cover synthetic local data,
real MPRIS snapshots from a local publisher, native system snapshots, and
configured dock pins. Owner use and visual acceptance remain open.
