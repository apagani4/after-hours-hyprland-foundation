# ADR 0002: UWSM and mixed-refresh VRR policy

**Status:** accepted for the current host

UWSM remains enabled. The current login process is Plasma Login Manager →
`uwsm start -e -D Hyprland hyprland.desktop` → systemd user graphical session →
Hyprland. The live session has active UWSM units, working portals, and a clean
Hyprland service with no warning-level journal entries. Changing the launcher
would add risk without evidence of a benefit.

DP-1 is configured at its highest advertised non-VRR mode, 74.97 Hz, and
DP-3 at 143.98 Hz. Only DP-3 advertises VRR. The host policy is per-monitor
`vrr=2`, fullscreen-only. This avoids enabling VRR on the Lenovo and avoids
claiming desktop VRR is active when the current desktop is windowed. A future
gaming test should verify fullscreen behavior with a real workload.
