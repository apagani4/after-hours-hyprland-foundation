# ADR 0045 — Recovering the isolated graphical review path

## Status

Functional / Experimental. The harness is usable for compositor and Noctalia
surface review; owner-presence pointer/keyboard acceptance remains pending.
Runtime provenance and the spatial overview supersede the earlier provisional
registration notes below; see ADR 0046 for the consolidated seven-patch build.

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
3. starts Hyprland directly with a minimal Lua fixture because the installed
   watchdog wrapper rewrites the nested transport on this host;
4. uses a private D-Bus session and private XDG config/state/data/cache for the
   child command; the parent runtime is retained only as Aquamarine transport;
5. discovers the child Wayland socket and waits for the real command socket;
6. verifies the child signature and runs the requested command only against
   that child Wayland/IPC identity; and
7. stops only the watchdog and its descendants after the command exits.

The harness does not send pointer or keyboard events to the personal session,
does not stop the personal shell, and does not create persistent autostart.
The existing `tests/fixtures/review-pointer.c` remains restricted to the
disposable `/tmp/ah-review.` socket namespace.

On the current nested launch, Aquamarine creates a Wayland child output and
`.socket2.sock`; the command socket is created lazily after a read-only
`hyprctl monitors -j` probe. The probe now waits for that socket and verifies
the returned monitor JSON before the caller can issue further child-scoped
queries. No symlink is used. The IPC directory is under the parent runtime
because that is where the compositor instance stores its socket, but the
random child signature is checked and the parent instance is never selected.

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

The previous missing temporary `nlohmann/json.hpp` prefix is now replaced by
a persistent user-owned header/pkg-config prefix; the full release graph is
being rebuilt separately with tests enabled. The native Settings open/close
IPC returned `ok` in a separate isolated run.

No physical pointer/keyboard acceptance is claimed. No personal window was
captured or mutated.

## Reversal

The harness change is limited to the review procedure and does not alter the
personal session. To reverse it, restore `scripts/nested-review.sh` and the
Guide/overview plugin files from the preceding commit. The official Noctalia
runtime, the patched runtime registration, the personal compositor and the
historical Quickshell/Waybar shell are unchanged.
