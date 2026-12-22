# Functional bar groups and tonal workspace selection

## Context

The Dusk and Viaduct bars painted implicit capsules around loose controls in
addition to the explicitly configured capsule groups. Paper added an opaque,
blurred full-width bar surface behind its own filled groups. The clock and
media player also occupied separate groups although both form one information
lane. Workspace cards in Overview repeated a one-pixel outline inside a toned
monitor container.

## Decision

Use three explicit bar groups: navigation, clock and media, and system
controls. Disable implicit per-widget capsules so Guide, minimized-window and
session actions remain distinct controls instead of inheriting another copy of
the group treatment. Keep capsule thickness at the supported bar-level key;
the old per-group key is not part of Noctalia v5.6.0's group schema.

Paper keeps its three functional group surfaces and removes the full-width bar
fill, blur and shadow behind them. Dusk and Viaduct retain their low-opacity
bar material. The dock stays a single material surface because it has no
second enclosing capsule or outline to remove. No workspace-dependent bar
opacity is simulated: the supported configuration is static and the native
runtime has no Lua hook for this state change.

Overview uses tonal steps for monitor and workspace surfaces. Its content gets
one surface fill so Paper's native soft panel mode does not let the desktop
show through the text and cards. The selected workspace is shown by a
primary-container fill, without a repeated outline; the focused client remains
represented inside its own window tile. The profile's native panel
transparency mode is unchanged.

## Alternatives considered

- Keep one capsule for each bar item: rejected because the groups would lose
  their functional meaning and continue to repeat the same contour.
- Keep Paper's full-width blurred surface: rejected because it layered a
  second, nearly identical material behind each of the three groups.
- Add runtime opacity transitions in Lua: rejected because Noctalia v5.6.0
  does not expose bar background opacity as a session-scoped widget setting;
  adding a fake preview would not affect the native bar.
- Remove all Overview containers: rejected because monitor and workspace
  hierarchy still needs tonal separation at the supported compact sizes.

## Validation and status

These are reversible configuration and Luau changes. Geometry, reserved bar
space and dock settings remain unchanged. Nested pointer and screenshot review
is required at both supported resolutions for Dusk, Paper and Viaduct. The
visual treatment remains **Experimental** until the owner uses it in a normal
session.

## First-run and contrast follow-up

Dusk, Paper and Viaduct seed clock and calendar on the left. Ambient mode
starts its media card at the top of the right column and hides the complete
card without playback. The bar already shows volume and the native Volume
widget couples icon and text scaling, so it remains an optional editor
choice. Existing desktop widget settings still take precedence over seeds.

Paper gives its three groups more opaque surfaces and places Guide and the
session controls on the system group's shared background. Overview uses a
lighter surface step for inactive windows and a borderless workspace action.
