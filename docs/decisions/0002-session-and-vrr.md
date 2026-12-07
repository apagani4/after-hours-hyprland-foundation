# ADR 0002: UWSM and mixed-refresh VRR policy

**Status:** accepted for the current host

UWSM remains enabled. The current login process is Plasma Login Manager →
`uwsm start -e -D Hyprland hyprland.desktop` → systemd user graphical session →
Hyprland. The live session has active UWSM units, working portals, and a clean
Hyprland service with no warning-level journal entries. Changing the launcher
would add risk without evidence of a benefit.

The local hardware profile configures each output at its highest validated
mode. VRR is enabled only on the output that advertises support, with a
fullscreen-only policy (`vrr=2`). The non-capable output remains disabled and
windowed applications keep their existing behaviour. A future gaming test
should verify fullscreen behaviour with a real workload.
