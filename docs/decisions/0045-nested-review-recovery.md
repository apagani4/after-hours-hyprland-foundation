# ADR 0045 — Recovering the isolated graphical review path

## Status

Functional / Experimental. The harness is usable for compositor and Noctalia
surface review; owner-presence pointer/keyboard acceptance remains pending.

## Context

The previous graphical review could not start because Hyprland reported
`CBackend::create() failed`. The failed attempts mixed three different
conditions: a headless backend without a seat, a nested launch without a valid
parent Wayland socket, and an XDG runtime path long enough to make Hyprland's
IPC pathname unusable. Treating these as one backend failure obscured the
actual recovery path.

The installed review host is Hyprland 0.57.2 with Aquamarine 0.16.0. The
personal compositor already owns the DRM seat, so the nested test must not try
to take it. Aquamarine can nevertheless create a Wayland-backed nested output
when it is given the absolute parent Wayland socket. The short runtime path is
also required because Hyprland embeds the instance signature in UNIX socket
paths.

## Decision

Use `scripts/nested-review.sh` for future graphical review. It:

1. captures and verifies the existing parent Wayland socket;
2. creates a disposable `/tmp/ah-review.XXXXXX` runtime with mode 0700;
3. starts Hyprland through `start-hyprland` with a minimal Lua fixture;
4. uses a private D-Bus session and private XDG state for the child command;
5. verifies the child Wayland socket and reports its event/command sockets;
6. runs the requested command only against `WAYLAND_DISPLAY=wayland-1`; and
7. stops only the watchdog and its descendants after the command exits.

The harness does not send pointer or keyboard events to the personal session,
does not stop the personal shell, and does not create persistent autostart.
The existing `tests/fixtures/review-pointer.c` remains restricted to the
disposable `/tmp/ah-review.` socket namespace.

On the current nested launch, Aquamarine creates the output and `.socket2.sock`
but no `.socket.sock`. Noctalia 5.6.0 still starts, binds Wayland, loads the
patched plugin and reports the Hyprland event/workspace backend. The missing
command socket is recorded as a harness limitation: it is not repaired with a
symlink and it prevents claiming `hyprctl` mutation tests in this environment.

The persistent experimental runtime link now resolves to the current
`build/group-panel/noctalia` release artifact. The older `build/patched`
artifact was missing the compiled 0002 schema even though the source checkout
contained the patch; using it produced `panel`/`panel_context` unknown-setting
warnings. The official CachyOS runtime remains the recovery path.

## Visual correction included in this recovery

The first live Guide run exposed three real v5.6 issues in our plugin rather
than an infrastructure failure:

- `ui.box` does not accept children/padding in this runtime, so the status
  line was silently discarded;
- the fixed 560px panel exceeded the 931×511 nested output; and
- several guessed glyph names produced missing-glyph warnings.

The Guide now uses a supported column surface, a content-height panel capped at
470px, known glyphs only, native Noctalia workspace switching and an explicit
native window-switcher route. This is a focused everyday improvement, not an
artistic acceptance of the full bar/dock composition. The native window
switcher is opened through its documented no-argument message; the Guide does
not advertise the historical `Super+Tab` Atlas binding as if it were the same
surface.

## Alternatives considered

- Headless Hyprland alone: rejected because the current session has no free
  seat and the headless path did not provide the required allocator.
- Running nested Hyprland against a named `wayland-1` without an absolute
  parent path: rejected because it can collide with the personal socket.
- Long-lived XDG state in the repository: rejected because it risks private
  state and exceeds IPC pathname limits.
- Symlinking `.socket2.sock` to `.socket.sock`: rejected because the sockets
  have different protocols and this would falsify the test boundary.
- Implementing the spatial overview now: deferred. The native switcher and
  thumbnail path remain available, but a trustworthy overview needs stable
  command-socket geometry and identity validation first.

## Validation

The child compositor was started successfully, `grim` captured its output, the
patched Noctalia runtime answered `msg status`, the plugin loaded, and Guide
and Launcher produced real surfaces. The final live log had no fatal, UI-tree,
unknown-setting or missing-glyph errors; expected warnings were limited to
absent PipeWire/WirePlumber in the private bus and the disposable environment.
The captures are stored under the persistent evidence root for this mission.

The current build target `noctalia` is up to date. Rebuilding the complete
Ninja graph is currently blocked by the missing temporary `nlohmann/json.hpp`
prefix required by a test target; this was not repaired by installing
packages. The native Settings open/close IPC returned `ok` in a separate
isolated run.

No physical pointer/keyboard acceptance is claimed. No personal window was
captured or mutated.

## Reversal

The code change is limited to the Guide plugin, its manifest, validation and
the review harness. Remove `scripts/nested-review.sh` and restore the plugin
files from the preceding commit to return to the previous repository state.
The official Noctalia runtime, the patched runtime registration, the personal
compositor and the historical Quickshell/Waybar shell are unchanged.
