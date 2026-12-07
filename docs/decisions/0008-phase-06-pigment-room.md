# ADR 0008 — Phase 06 refinement: Pigment Room

## Status

Implemented as a reversible hypothesis; not owner-approved as the final
identity.

## Context

Nocturne Field corrected Ledger's repeated branding, redundant indicators and
global overlay dimming, but its large vector bands still read as a simple
technical environment. The bar also carried monitor/interface labels that had
little everyday value, while launcher and MIX surfaces gave too many elements
the same visual weight.

## Decision

Select **Pigment Room** as the Phase 06 environmental study. It uses two
original, offline-rendered SVG compositions with displaced brush forms,
transparent pigment layers and restrained grain. The left/right pair shares a
material vocabulary while remaining useful independently. The discarded
**Nocturne Litho** study is kept as a comparison asset; it improved the print
texture but retained the band grammar that caused the original criticism.

Keep the compact top instrument line, but remove persistent monitor names,
READY/FOCUSED labels and interface names. Increase essential type modestly,
use a drawn search icon and three-slider MIX icon, and retain text only where
it communicates a real state. Make the launcher one focused surface with live
DesktopEntries ranking and icon fallback. Reorder MIX so output volume is the
primary control, mute states are explicit, context is secondary, and session
lock is visually distinct.

Centralize user-facing choices in `config/personal/preferences.json`, loaded
through Quickshell's native `FileView`/`JsonAdapter`. The development script
passes this path explicitly; installation copies it beside the named shell.
The background helper reads the same document, with an environment override
for testing and future profile selection.

Motion is limited to short open/close scale and opacity transitions. No
permanent animation or high-frequency polling is added.

## Alternatives considered

- **Retain Nocturne Field unchanged:** safest technically, but it does not
  resolve the material and scale criticism.
- **Nocturne Litho:** useful printmaking comparison, rejected as the selected
  environment because it remains a band/stripe abstraction.
- **Live shader or animated painter:** rejected for this phase because it adds
  runtime GPU work and complicates distribution without proving a better daily
  composition.
- **A second configuration framework:** rejected; Quickshell's native JSON
  adapter is sufficient and avoids duplicated preference values.
- **Polling desktop entries or frequent process queries:** rejected; the
  documented `applicationsChanged` signal plus one startup refresh handles the
  observed asynchronous population without a resident loop.

## Consequences

The selected PNGs are larger than the Phase 05 exports and improve material
richness at the cost of more wallpaper disk/RAM cache. The SVG sources remain
the editable and scalable provenance. Waybar remains the lower-memory fallback.
The Qt 6.12.0 build versus 6.12.1 runtime warning is unchanged and still
requires official package alignment before production distribution.

## Verification

The live shell reloaded successfully on Quickshell 0.3.2. Launcher results,
icons/fallback marks, MIX hierarchy and both monitor backgrounds were captured
in `/tmp/after-hours-previews/phase-06/`. Full functional and performance
results are recorded in the phase audit.
