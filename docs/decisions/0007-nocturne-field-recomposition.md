# ADR 0007 — Recompose the shell as Nocturne Field

Status: implemented as a reversible Phase 05 hypothesis

## Context

The Phase 04 Ledger shell was functional but read as a rigid instrumentation
panel: a tall repeated band, permanent branding, duplicated focus information,
and utility surfaces that were visually stronger than their tasks. The owner
authorized abandoning Ledger and asked for a desktop identity that did not
depend on a wallpaper alone.

The artistic reference defines composition before effects, materials with
intention, contrast and rest, meaningful motion, selection and honest
separation between real functions and studies. A useful external reference is
the New Typography tradition: MoMA describes asymmetrical placement of type and
image on a blank field as a way to organize information with clarity, not as a
decorative style. The implementation uses that principle only as a compositional
starting point; it does not copy an artwork or another configuration.

## Decision

Make `field` the active Quickshell study, replacing `ledger` in `shell.qml`:

- reduce the reserved top line from 82 px to 66 px, with a 56 px shell band;
- remove permanent After Hours branding, editorial slogans and the duplicated
  large active-workspace readout;
- show one compact workspace sequence per monitor, with occupied and focused
  states carrying the hierarchy;
- keep search and Mix actions on the focused monitor only; let the secondary
  monitor remain quieter;
- use two original procedural static backgrounds as a complementary pair;
- keep the launcher and Mix sheets functional, with desktop-entry icons,
  keyboard navigation, PipeWire output/microphone actions, SwayNC, pavucontrol
  and session lock;
- remove the global overlay veil so the environment remains visible while an
  utility sheet is open;
- use systemd user-session ownership for the optional hyprpaper helper rather
  than adding a permanent compositor autostart.

The background assets are authored as SVG and exported to PNG locally. No
third-party image or font asset is included.

## Alternatives considered

- Increase Ledger's text and keep its geometry: rejected because it would fix
  legibility without changing the rigid information model.
- Add more cards, blur, glow or a larger logo: rejected because that would add
  decoration without clarifying task hierarchy.
- Use a live shader or animated wallpaper: rejected for this phase because a
  static export gives atmosphere with lower idle cost and simpler distribution.
- Reuse a third-party wallpaper: rejected because redistribution rights were
  not confirmed.
- Keep full-screen overlay dimming: rejected after live capture showed that it
  obscured the environmental composition; the sheet itself now establishes
  focus.

## Consequences

The desktop has a stronger identity when empty and remains quieter when apps
are open. The shell still uses Quickshell and therefore retains its larger
memory footprint than Waybar. The wallpaper helper is optional and its runtime
configuration is generated under the user runtime directory. Hardware-specific
monitor names are confined to the live test helper; the art assets and shell
remain portable in the repository.

The direction is not owner-approved final design. Ledger remains available in
the previous commit and can be restored by the documented backup procedure.
Monitor names are discovered at runtime and are not stored in the repository.
