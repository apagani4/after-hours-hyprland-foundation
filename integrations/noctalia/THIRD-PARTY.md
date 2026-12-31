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

## Runtime development provenance

The runtime-development experiment did not vendor Noctalia or its build tree.
It used a clean checkout of upstream tag `v5.6.0` at commit `a5444b9` and the
tracked patch under `patches/noctalia-v5.6/0001-per-group-capsule-thickness.patch`.
Meson 1.12.1, Ninja 1.13.2 and CMake 4.5.1 were installed into a user-owned
isolated tool environment. nlohmann-json was taken from the official v3.12.0
line at checked-out commit `55f93686c01528224f448c19128836e7df245f72`; stb was
taken from the official upstream commit
`31c1ad37456438565541f4919958214b6e762fb4` matching the package metadata.
Those sources and build outputs remained outside the repository and no system
package database was modified.

The patch is a development artifact, not a redistribution of Noctalia. Any
future distribution of a derived runtime must retain Noctalia's MIT notice,
identify the exact upstream revision and disclose the After Hours changes.

The [Noctalia patch series](../../patches/README.md) includes upstream diff context. The exact upstream
notice from v5.6.0 is retained in
[`patches/noctalia-v5.6/LICENSE.upstream`](../../patches/noctalia-v5.6/LICENSE.upstream).
Neither runtime binary is distributed from this repository. Viaduct's new
artwork is documented in
[`viaduct.SOURCES.md`](../../assets/backgrounds/noctalia-creative/viaduct.SOURCES.md).
Fira Sans and the native application icon theme are resolved from the system.
No font or icon family has been bundled for this composition.
