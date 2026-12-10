# Noctalia dependency and attribution record

After Hours does not copy Noctalia source code, fonts, icons, artwork or
configuration files into this repository. The adapter targets an installed
Noctalia runtime as an external dependency.

- Project: [Noctalia](https://github.com/noctalia-dev/noctalia)
- License: MIT
- License text: [upstream LICENSE](https://github.com/noctalia-dev/noctalia/blob/main/LICENSE)
- Runtime basis inspected: CachyOS package `5.6.0-2.1` (MIT), with upstream
  source inspected at the current `main` revision during this mission.
- Required attribution when redistributing Noctalia itself: retain the
  upstream copyright and MIT permission notice. This adapter does not
  redistribute that binary or its assets.

The palette and TOML adapter in this directory are original After Hours work.
No upstream visual identity is presented as After Hours artwork.

The local `plugins/ambient-instrument` directory is original After Hours Lua
and metadata, licensed MIT as declared in its `plugin.toml`. It uses Noctalia's
documented plugin API and native MPRIS model; it does not vendor Noctalia
source, community plugins, fonts, icons or artwork. Its media artwork path is
restricted to local `file://` resources and remote artwork is not fetched by
the widget.

The isolated Observatory composition uses three local crops of NASA's 2016
Black Marble Earth-at-night image. The source is public-domain U.S. government
imagery; the source URL, attribution and project modifications are recorded in
`assets/backgrounds/noctalia-creative/observatory.SOURCES.md`. The JPEG crops
are not a runtime dependency of the historical shell.
