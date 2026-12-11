# ADR 0038 — Attached media ribbon for the contextual bar group

## Status

Functional / Experimental. The plugin panel and profile are implemented for
the isolated modified runtime, but pointer/keyboard acceptance remains
pending. This is not Polished or Accepted and does not change the default
runtime or login session.

## Need

Patch 0002 proved that a capsule group can own one anchored panel action, but
the Observatory profile still opened Noctalia's generic control center. That
made the new interaction technically real but visually interchangeable with a
normal shell configuration. The media group is a useful first journey because
it has real MPRIS state, direct transport actions and a clear relationship
between the bar summary and the expanded surface.

## Design

The `media` group becomes a single bar capsule. Its primary click opens
`after-hours/ambient-instrument:media_ribbon`, a plugin panel declared with
attached placement and `open_near_click`. The host owns the panel layer,
attachment geometry, reveal animation, focus, outside-click handling and
fullscreen policy. The plugin owns only the content tree:

- one artwork plane or a quiet no-art fallback;
- a small state label, title, artist and album rail;
- real progress and elapsed/total time;
- previous, play/pause and next actions through Noctalia's MPRIS IPC;
- explicit close affordance.

The content deliberately does not add another opaque card around itself. The
native attached panel decoration supplies the shared material, so the opening
reads as a continuation of the bar group rather than a detached dashboard.
The generated Observatory session keeps the ambient scene's media setting off
by default, so an active track is not duplicated in both the desktop scene and
the contextual ribbon. Native Settings may enable that alternative composition
deliberately.

## Alternatives

- Keep `control-center`: mature and functional, but generic and unrelated to
  the media group.
- Extend the native control center: higher maintenance cost and couples the
  first design experiment to unrelated system tabs.
- Add a full-screen overlay: rejected because it duplicates focus and input
  policy.
- Use a desktop widget only: useful ambient content, but not a contextual
  interaction from the bar.
- Use a plugin panel with attached placement: selected because it uses the
  existing native surface lifecycle while allowing an original composition.

## Scope and limitations

Remote artwork is ignored; only local MPRIS `file://` art is rendered. The
panel is closed when no action has opened it and updates at a bounded interval
only while open. It does not implement seeking because the available Noctalia
5.6 media IPC contract exposes transport actions but no validated seek path in
this project.

The runtime still requires patch 0002 for the group-level action. No new
Wayland protocol or permanent renderer is introduced.

## Reversal

Remove the `media` group panel declaration and restore `media` to the ambient
group, or use the official runtime/profile. Stop the isolated session with
`scripts/noctalia-session.sh restore`; the registered CachyOS runtime remains
unchanged.
