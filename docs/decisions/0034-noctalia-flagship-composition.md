# ADR 0034 — Noctalia flagship composition

## Estado

Functional / Experimental. Observatory is a provisional flagship lead for
review; it is not an owner-approved identity, a login default or a replacement
for the historical shell.

## Contexto

The previous Noctalia captures showed a usable but generic bar, an ambient
widget that was too close to a normal status card, and a per-monitor active
window title that was actually compositor-global. The next step needed one
complete composition reviewed in real execution rather than another theme or
an isolated mock-up.

## Decisión

- Use Observatory as the provisional flagship because its photographic night
  atlas supports readable dark materials, a small top composition, a content-
  sized dock and a useful empty desktop without requiring a second dashboard.
- Keep native Noctalia Settings as the authority inside the isolated XDG
  session. The generated overlay owns only portable placement for one
  calendar and the per-output After Hours ambient scenes; the adapter is not
  re-run over a changed native Settings tree.
- Remove `active_window` from the scene capsule. Noctalia 5.6 exposes that
  title globally, so showing it in each monitor group produced a false
  duplicate. Launcher and real workspace indicators remain available.
- Keep the ambient widget as two genuinely different MPRIS compositions:
  compact is a horizontal instrument for everyday use, expanded is a larger
  editorial record with a primary cover plane. The widget remains hidden when
  idle by default and never fetches remote artwork.
- Keep the dock on `top` with no reserved space in this profile. A fullscreen
  client covers the dock on its own output while the second output keeps its
  own interface. This was verified with synthetic tiled clients and targeted
  fullscreen dispatches.
- Make the window treatment opt-in and reversible. `--window-treatment`
  records border gradients, border size, rounding and shadow values, applies a
  solid active treatment for the visual test, and restores the exact semantic
  values on exit or recovery.

## Alternativas consideradas

1. Keep the active-window title in every per-monitor group. Rejected after a
   full-resolution capture showed the same title on both monitors.
2. Keep the generated large clock alongside the calendar. Rejected because it
   duplicated the native clock and made the empty desktop feel like a widget
   dashboard; the calendar is now the single ambient information anchor.
3. Use `overlay` or a global hide command for fullscreen. Rejected because an
   overlay would remain above fullscreen and a global hide would remove the
   useful interface from the other monitor.
4. Fork or patch Noctalia. Not justified for this step: the live 5.6
   declarative UI, native Settings and existing plugin boundary were enough to
   implement the composition without creating an upstream-sync burden.

## Validación

The authorized extracted Noctalia 5.6 runtime was launched through the
isolated session helper. Captures were made at 3840×1080 with synthetic Kitty
windows titled `After Hours / Field Notes` and `After Hours / Control Room`;
no private windows were used in evidence. The real local MPRIS fixture loaded
repository artwork, changed to a second track and toggled to pause. STUDIO
opened through the runtime IPC and its appearance-only semantics were visible.

The fullscreen checks covered one output and both outputs. A fullscreen client
removed the bar and dock from its own output while the other output retained
its calendar, ambient scene and dock. This is compositor/IPC validation, not
physical pointer or keyboard acceptance and not a gaming benchmark.

Five one-second samples after stabilization used the host's actual
`CLK_TCK=100` and 16 logical CPUs. With widgets hidden and no fixture,
Noctalia measured 0–1.0% of one logical core, 0–0.062% of total capacity,
RSS about 265.2–265.3 MiB and PSS about 145.5–145.6 MiB. With the visible
MPRIS scene and fixture, it measured 3–5% of one logical core, 0.188–0.312%
of total capacity, RSS about 265.1–267.4 MiB and PSS about 145.4–147.7 MiB.
These are session samples, not proof of GPU, VRAM, frametime or gaming gains;
the one-second update policy explains part of the visible-media activity.

## Limitaciones y reversión

The visual direction is not accepted. The owner still needs to judge the
composition and perform a brief physical pointer/keyboard journey. The MPRIS
fixture is not a daily-player test. The runtime is the authorized CachyOS
5.6.0-2.1 `x86_64_v4` extraction and is not a portable distribution target.
The historical Qt/Quickshell compatibility issue remains open.

Start the isolated composition with:

```sh
./scripts/noctalia-session.sh start --theme observatory --window-treatment
```

Stop and recover with Ctrl-C or:

```sh
./scripts/noctalia-session.sh restore
```

No login autostart, historical compositor configuration, or repository binary
was replaced. The isolated native state remains outside the repository and
can be backed up with `./scripts/noctalia-session.sh backup`.

## Referencias

- Noctalia declarative UI 5.6: <https://docs.noctalia.dev/noctalia/v5.6.0/plugins/development/declarative-ui/>
- Noctalia bar: <https://docs.noctalia.dev/noctalia/v5.6.0/bar/>
- Noctalia dock: <https://docs.noctalia.dev/noctalia/v5.6.0/dock/>
- Hyprland dispatchers 0.57: <https://wiki.hypr.land/0.57.0/configuring/core/dispatchers/>
