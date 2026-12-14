# Optional traditional window controls

After Hours keeps traditional close, maximize/restore and minimize controls as
an **Experimental** integration. They use the pinned Hyprbars source only in a
verified nested Hyprland review; the plugin is not bundled as a runtime
dependency, not loaded by the personal compositor and not enabled at login.

The declarative bridge is `scripts/hyprbars-controls.lua`. It configures three
compact buttons and delegates all three actions to the existing
`after-hours/window-tools` service. Hyprbars focuses the window owning the
clicked titlebar before spawning the action; the service then re-reads the
active client and validates its address and PID before issuing an exact Lua
dispatch. The service remains the authority for maximized state and origin
metadata/restore; a titlebar action is not allowed to invent a second
minimization store.

The isolated review fixture `tests/fixtures/hyprbars_review.py` validates the
actual pointer path with synthetic clients: maximize/restore changes and
returns the verified state, minimize moves the exact client to a private
special workspace and returns it by address, and close removes that client.
The packaged `window-tools` service is also covered by
`tests/fixtures/minimize_review.py`; the fixture never runs against the
personal compositor.

## Boundary and limitations

- The experiment depends on the separately compiled, pinned Hyprbars artifact
  for the installed Hyprland 0.57.2 ABI. Loading it in the personal session
  requires a separate explicit authorization and is intentionally not part of
  the private release's normal start path.
- Hyprbars uses compositor decorations, so CSD applications may still show
  their own controls. Application-specific `hyprbars:no_bar` rules and a
  fullscreen exemption must be reviewed before any daily-session adoption.
- The maximize button uses Hyprland's `mode = "maximized"`, not fullscreen;
  true fullscreen clients are refused. Minimize recovery remains the
  `window-tools` service, including its known tiled-geometry limitations.
- The small `scripts/hyprbars-window-action.py` helper is retained for the
  isolated pointer harness and exact-identity diagnostics. The Lua bridge does
  not depend on a variable exported only by the Noctalia child; it calls the
  packaged service through the existing `noctalia` CLI.
- `buttons_on_hover` reduces permanent chrome in the experiment; the bar still
  reserves its configured decoration height while visible. This is not a
  replacement for Noctalia's everyday no-decoration mode.

## Isolated command

From the repository, use the existing nested review procedure and pass the
verified `.so` plus the isolated pointer helper only when the test environment
has been checked. Do not copy the command into a personal Hyprland session.
