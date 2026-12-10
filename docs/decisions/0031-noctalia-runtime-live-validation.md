# Decision 0031 — Recover an official Noctalia runtime for live validation

## Context

The isolated Noctalia foundation could no longer be executed because its
temporary extracted runtime had disappeared. Static Luau and TOML checks were
not enough to validate the selector or `ambient-instrument` against the real
Noctalia 5.6 runtime.

## Decision

Use the official CachyOS Noctalia package as a user-owned extracted runtime,
without pacman installation, database updates, sudo, partial upgrades or
changes to the login session. The exact package used for this validation was:

- Package: `noctalia-5.6.0-2.1-x86_64_v4.pkg.tar.zst`
- Published package page: `https://packages.cachyos.org/package/cachyos-extra-znver4/x86_64_v4/noctalia`
- Published SHA-256: `b732c33100a31c2f874e440ea660bbd2028fa036b799b557f7a68edf3e98674e`
- Packager: `CachyOS <admin@cachyos.org>`
- License declared by package metadata: MIT

The archive and signature were fetched from an official CachyOS mirror listed
by the CachyOS mirror configuration, checked against the published digest and
verified using the host CachyOS keyring before extraction. The extracted tree
is retained under the user's XDG data area and is not part of Git. The
launcher now requires both the executable and the adjacent
`usr/share/noctalia/assets` tree, including the English translation resource.

## Consequences

This gives the project a reproducible local validation target and preserves
the exact runtime expected by the local plugin (`plugin_api = 51`). It is
architecture-specific (`x86_64_v4`) and must not be presented as a universal
distribution artifact. A future update must repeat source, signature, digest,
dependency and plugin-compatibility checks before registration.

The runtime is not installed system-wide, enabled at login, or used to
replace Quickshell or Waybar. Noctalia owns only the explicitly isolated
session while `noctalia-session.sh start` is in the foreground. Ctrl-C or
`restore` returns ownership to the services detected before the test.

## Validation and rollback

```sh
./scripts/noctalia-session.sh runtime /path/to/extracted/usr/bin/noctalia
./scripts/noctalia-session.sh status
./scripts/noctalia-session.sh start --theme observatory
./scripts/noctalia-session.sh restore
```

Rollback is process/session restoration, not package removal: stop the
foreground session or run `restore`, keep the historical shell and Waybar
available, and remove only the user-owned extracted runtime directory when it
is no longer needed. Do not remove a runtime while a session is using it.

## Status

`Functional / Experimental`: live startup, plugin loading, MPRIS states,
appearance changes, synthetic fullscreen and evidence capture were completed.
Physical pointer acceptance, real daily-player acceptance and long-window
gaming measurements remain open.
