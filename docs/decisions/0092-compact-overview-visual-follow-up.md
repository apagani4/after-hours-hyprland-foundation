# Visual follow-up for the compact Overview

Status: Functional in nested review. Physical review pending.

The desktop strip uses one reading group per monitor, in physical order.
Occupied spaces share a grid within their monitor. Empty active spaces get
short drop targets with the same workspace IDs and click handlers as occupied
spaces. The conmutador places the number before the app icon so clipping a
long title cannot hide the shortcut. Its legend includes 0 for item ten,
matching the existing keyboard behavior.

The centered panel stays opaque in the no-effects review. Moving it to avoid
a particular wallpaper widget would depend on its position and output size.
An arbitrary desktop widget can still sit behind the panel. Keeping the panel
centered also keeps the launch location predictable. The public plugin API
does not offer a monitor-sized scrim.

Ambient Instrument uses a tinted surface only under the metadata when the
whole-widget background is disabled. Foreground colors are paired with that
surface independently of the shell palette. Transport buttons inside that
plane retain their own background for contrast on light palettes.

The isolated app fixture uses a Settings-only implementation of the desktop
portal on the test bus. It verifies the preference through rendered pixels
in Zenity. This fixture establishes how a real libadwaita client consumes the
preference. It does not configure a portal service in the shipped shell.
