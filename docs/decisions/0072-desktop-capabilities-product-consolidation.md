# ADR 0072 — Desktop capabilities and private release consolidation

Status: Functional with Experimental boundaries; owner acceptance pending.

## Context

The private beta already has a recoverable Noctalia runtime, native Settings,
STUDIO, the dock gallery, overview, display transactions and the original
window-tools service. The next useful product step is to make three requested
capabilities honest and reusable: traditional window controls, a single
install/update/release path, and useful system information without a resident
daemon.

## Decision

Keep Noctalia v5.6.0 and the existing profile/release architecture. The
canonical user operation remains `scripts/after-hours.py`; `install` and
`update` preflight an audited build, stage an immutable release identity,
backup the stopped private profile and select `current`, while `previous` and
`rollback` remain available. Starting is a separate explicit operation and
does not enable login autostart.

Traditional controls remain an opt-in **Experimental** integration. The
official Hyprbars source is pinned to
`2e03a09a92ba8b0adcd2840a69d84ffc2174b886`, built outside the repository and
loaded only by the verified nested review. Its Lua buttons call the packaged
`after-hours/window-tools` service. That service re-reads the active client,
checks address and PID, refuses true fullscreen for maximize, and dispatches
the exact client. Minimize continues to use the private special workspace and
the existing origin/restore journal. Hyprbars is not loaded by the personal
compositor and is not a mandatory release dependency.

`after-hours/system-atlas` is an optional **Functional** widget. It uses
Noctalia 5.6's native system monitor API for CPU and RAM, with optional GPU,
storage and network rows. It updates on the native cadence, bounds its local
history, omits unavailable sensors, and does not execute host statistics
commands or start a polling daemon. Widget placement remains the user's
native Settings/editor choice.

## Alternatives considered

- Loading Hyprbars in the personal compositor: rejected because it is an
  external ABI-sensitive plugin and the owner has not authorized that change.
- Embedding a second release manager or persistent user service: rejected;
  the existing XDG staging pointers, detached supervisor and rollback path
  already provide the required lifecycle without autostart.
- Shelling out to `top`, `free`, `df` or sensors for System Atlas: rejected;
  it would duplicate native monitoring, add polling and risk false values.
- Automatically adding System Atlas to every appearance: rejected; widgets
  and their placement remain personal preferences.

## Validation and rollback

The nested Hyprbars fixture loads the pinned plugin, verifies the decoration,
clicks the real synthetic titlebar controls and checks maximize/restore,
minimize/restore and exact close. The packaged window-tools fixture also
checks maximize/restore and close through the Noctalia service. The staging
fixture must pass plan, install, update, user-state preservation, rollback,
restore and active-release removal guards before a release is selected.
System Atlas is reviewed in compact and expanded modes with real native
metrics, configuration change and persistence.

Use `python3 scripts/after-hours.py status` to inspect the selected release,
`restore` to stop the private session and recover the prior shell, and
`rollback` to select the previous inactive release. The official runtime,
historical shell, Quickshell and Waybar remain separate recovery paths.
