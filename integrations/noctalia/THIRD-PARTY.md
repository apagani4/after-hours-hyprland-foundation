# Noctalia dependency and attribution record

After Hours does not copy Noctalia source code, fonts, icons, artwork or
configuration files into this repository. The adapter targets an installed
Noctalia runtime as an external dependency.

- Project: [Noctalia](https://github.com/noctalia-dev/noctalia)
- License: MIT
- License text: [upstream LICENSE](https://github.com/noctalia-dev/noctalia/blob/main/LICENSE)
- Runtime basis inspected: CachyOS package `5.6.0-2.1` (MIT), architecture
  `x86_64_v4`. The corresponding upstream source was inspected read-only at
  the exact `v5.6.0` tag, commit `a5444b9`; the package reports a
  `v5.6.0-dirty` runtime build, so the tag is a source reference rather than
  a claim that the package is byte-identical to upstream.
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
