# Nested idle comparison

Baseline product revision `0d10edd`. The measured changes are the two
plugin compatibility fixes and the window-tools refresh policy. The same
Noctalia 5.6.0 artifact (SHA-256
`432f3217a5d3c6e902a994bde0e7ec9ab64760804f691ccb2bd4fbc9b8338066`)
was used with Hyprland 0.57.2 in both runs. Noctalia's local binary was
reused with the checkout's plugins and a fresh private profile each time.

The `tests/fixtures/audit_idle_review.py` fixture uses Paper, Ambient,
Spanish, one 1920×1080 head at scale 1, the synthetic widget catalog with
Atlas enabled and one synthetic Kitty client. The timed interval has no
external player and no input or fixture IPC. Launcher, Overview, Control
Center, Media Ribbon with synthetic MPRIS, and Displays are exercised
later. Control Center is checked by IPC without a screenshot.

| Metric | Baseline | Updated |
| --- | ---: | ---: |
| Idle interval, seconds | 27.019 | 27.018 |
| Noctalia CPU, percent of one core | 0.296 | 0.222 |
| Noctalia RSS, KiB | 302876 | 305704 |
| Noctalia PSS, KiB | 182588 | 185091 |
| Noctalia FDs at end | 75 | 75 |
| Live Noctalia children at end | 0 | 0 |
| Direct `hyprctl -j clients` starts in interval | 3 | 0 |
| Origin-file rewrites observed in interval | 3 | 0 |
| Runtime diagnostics across startup and panel exercise | 28 warnings | 12 warnings |

The command counter covers direct PATH calls to hyprctl, jq, curl and
playerctl. It is not a trace of every process. File mtime was sampled at
100 ms. The 12 remaining warnings are from two starts in the intentionally
isolated environment, which lacks normal system D-Bus, PipeWire and secret
storage and runs offline. The sample supports a churn reduction. CPU and
memory readings are single samples and include ordinary run-to-run variation.

The guarded Overview tray restored the same synthetic client by PID and
address after the fixture selected Desktop Strip explicitly and targeted
its compact row. The compact Displays review saved the layout at 931×511.
Repository validation, static plugin lint, Python compilation, Bash syntax
and Git whitespace checks passed. Gaming still requires the separate
[physical benchmark protocol](../development/gaming-benchmark.md).
