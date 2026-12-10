# ADR 0029 — Noctalia art and local extension boundary

## Status

Experimental / Functional. Not an accepted visual identity.

## Context

The isolated Noctalia captures showed a stronger technical base than the old
Quickshell studies, but also exposed three visible problems: a persistent
empty media state, a family of wallpapers built from near-identical waves,
and a desktop composition whose widgets read as unrelated objects. The
mission needs a perceptible artistic step without another runtime rewrite.

## Alternatives

1. Continue editing only TOML and palettes. This is safe and portable, but
   cannot give the media composition its own information hierarchy or add a
   new photographic material.
2. Fork or replace the Noctalia runtime. This would maximize visual control,
   but would multiply maintenance, synchronization and licensing work before
   the current base has been exhausted.
3. Keep the official runtime isolated, use native configuration for shell
   ownership, add one original local plugin, and introduce a small licensed
   art library. This keeps mature services while reserving original work for
   places where configuration is insufficient.

## Decision

Choose option 3 for this phase.

The Observatory profile uses a dark photographic Earth-at-night composition,
content-sized dock proportions and a restrained bar rather than another
variant of the existing wave wallpapers. The built-in media widget hides when
there is no active or playing player. `ambient-instrument` remains a local
plugin, but now presents real MPRIS artwork when it is a local file, status,
title, artist, album, position, duration and transport controls. It does not
fetch remote artwork, run a media daemon or invent spectral data.

The official Noctalia runtime remains the owner of its bar, dock, wallpaper,
desktop widgets and notification daemon inside the isolated session. Native
Settings remains the live authority there; the JSON adapter is an explicit
seed/import path only. No community plugin is enabled or executed.

## Verified technical boundary

Noctalia 5.6 supports desktop widgets through the native configuration and
editor, and its plugin API exposes a desktop-widget entry, the MPRIS model,
visibility control and declarative progress/image/button primitives. The
implementation uses those documented capabilities instead of a second
service. The built-in media widget supports hiding empty and idle states, so
the bar no longer needs to display “Nothing Playing” in the default empty
case.

## Art and rights

The Observatory JPEGs are crops of NASA's 2016 Black Marble Earth-at-night
image, recorded in the sidecar source manifest. The source is public-domain
U.S. government imagery; no external fonts, icons or community artwork were
copied. The plugin and configuration are original After Hours work under the
licenses already declared in the repository.

## Reversal

Use the session launcher with `restore`, or stop its foreground process, to
return the previously detected shell. The Observatory profile and plugin can
be removed from the isolated profile without touching the historical shell.
No login unit, system package or permanent Noctalia configuration is enabled
by this decision.
