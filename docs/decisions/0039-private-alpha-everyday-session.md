# ADR 0039 — Private alpha everyday session

## Status

Functional / Experimental. The private-alpha entry point was exercised on the
live two-output Wayland session and restored the historical shell afterwards.
It is opt-in and not enabled at login. Pointer and keyboard acceptance by the
owner remains pending because this environment has no approved physical-input
automation path.

## Need

The patched runtime, plugins and isolated profile were usable only after
remembering build paths and environment variables. That made everyday testing
too fragile and encouraged validating isolated IPC calls instead of a real
session. The alpha needs one reproducible entry point while preserving native
Noctalia Settings and the historical recovery path.

## Decision

`scripts/noctalia-session.sh private-alpha` selects the separately registered
patched Noctalia runtime, resolves its source asset roots, applies the
reversible Observatory window treatment and starts the isolated profile in
`everyday` mode by default. `runtime` and `runtime-experimental` keep their
records separate; the official CachyOS executable is never replaced.

The session modes are behaviour policies, not a second preferences system:

- `everyday` reserves the real dock and bar exclusive zones, keeps the
  ambient clock, and gives active media to the attached Media Ribbon.
- `ambient` keeps the desktop composition available for an idle session.
- `gaming` disables desktop widgets and enables native smart auto-hide; this
  is not a gaming-performance claim.

The mode is exported only to the experimental process. The ambient plugin
uses it to avoid duplicating media in the desktop scene during everyday use;
native `settings.toml` remains unchanged and continues to own user layout and
widget preferences.

The dock is seeded once with the first installed terminal, file manager and
browser desktop entries. Missing applications are omitted, so the portable
profile contains no dead host-specific commands. The seed can subsequently
be replaced through native Settings.

## Alternatives considered

- Ask the owner to export build paths manually: rejected because it is not a
  repeatable daily workflow.
- Copy or rewrite native Settings on every start: rejected because it would
  silently overwrite user changes.
- Use a second persistent preferences system for modes: rejected because it
  duplicates Noctalia's authority and complicates recovery.
- Make the everyday dock floating by default: rejected after observing tiled
  windows underneath it; the daily default now reserves its actual zone while
  gaming remains smart-auto-hidden.

## Validation

- `bash -n scripts/noctalia-session.sh`, repository validation and
  `git diff --check` passed.
- Registered official and patched runtimes remained separate.
- A real patched session loaded the plugin's four entries, bars, docks and
  wallpapers on both outputs.
- Media Ribbon was opened and closed through the runtime, with empty and
  local-fixture MPRIS states; track change was visible in the ribbon.
- Settings, launcher, widget edit mode and control center were opened and
  closed through their native IPC commands.
- Synthetic tiled windows confirmed the everyday dock did not cover content.
- A synthetic fullscreen window covered the occupied output while the other
  output retained its shell surfaces; the original workspace assignments were
  restored.
- The temporary Hyprland border, gap, rounding and shadow values were
  restored; SwayNC returned and Noctalia did not remain active.

## Limitations

The screenshots and MPRIS player are controlled demonstrations, not owner
acceptance or a daily-player test. Physical pointer activation of the bar
group, keyboard focus, Escape and outside-click behaviour still require a
short owner-led pass. The visual direction remains Experimental; Observatory
is not an approved final identity. The historical Qt/Quickshell compatibility
issue remains open.

## Reversal

Stop the foreground session with Ctrl-C or run:

```fish
bash scripts/noctalia-session.sh restore
```

This restores only services and temporary Hyprland appearance recorded before
the alpha. To use the historical shell directly, run the repository's normal
shell-mode recovery. The official runtime registration remains untouched.
