# ADR 0066 — Integrate Viaduct's navigation into a material field bar

## Context

The Viaduct baseline used a nearly opaque continuous bar. The launcher sat
outside the workspace group, while Guide and the system actions formed a
separate visual language at the other end. The controls worked, but the bar
read as unrelated modules laid over the wallpaper.

## Decision

Use the existing native group system for a restrained Viaduct composition:

- launcher, workspaces and the existing Overview entry share the navigation
  group;
- the bar uses a low-opacity, blurred field so the artwork remains present;
- native groups keep their own material, radius and focus treatment;
- Guide, Studio and system actions remain discoverable and unchanged;
- the bar continues to reserve its native exclusive zone.

This is a profile-level composition change, not a new widget or runtime
patch. The other four appearances remain unchanged and available.

## Alternatives considered

- Keep the opaque bar: rejected because it preserved the visual flattening
  observed in the baseline.
- Add more statistics or labels: rejected because it would increase density
  without improving navigation.
- Replace the bar with a custom shell surface: rejected; the native groups,
  panels and accessibility behavior already work.

## Verification

The isolated everyday review passed after the fixture's Guide target was moved
to the interior of the relocated button. The resulting 1366×768 captures were
inspected empty and with synthetic Kitty, Dolphin and Firefox clients. The
bar remains readable and Guide, launcher search, Settings, Studio, Overview,
audio, notifications and clipboard routes still pass.

Classification: Functional / Experimental pending owner visual and physical
acceptance.
