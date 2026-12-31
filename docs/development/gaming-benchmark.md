# Gaming benchmark on the owner's physical session

This is a manual protocol for the owner. It does not launch a game, switch
profiles, or require package installation. Use a game and an instrumentation
method you already use together. If the game or its anti-cheat does not
permit an overlay or injection, use its built-in benchmark. Leave unavailable
metrics blank.

## Matched runs

1. Set an identical resolution, refresh rate, fullscreen mode, graphics
   preset, frame cap and VRR policy in both variants. Record GPU driver,
   compositor version, game build, shell revision, power profile and display
   arrangement. Keep the second monitor attached for both variants. Leave
   background services and the game's shader cache in the same state.
2. A is the normal base shell. B is After Hours in Gaming mode using the
   owner's existing activation workflow. Verify the intended shell before
   measuring. Warm up each variant for the same period, such as 60 seconds,
   then record a repeatable 120-second built-in scene or replay. Use the same
   instrumentation settings across variants and keep any HUD display state
   identical. Repeat at least three times per variant, alternating A/B then B/A.
3. Run separate series with the second monitor idle and with the same
   local content playing there. Separately observe one intentional reveal
   and dismissal of the shell on the fullscreen output, and one focus
   change to the second screen. Keep these out of the closed-overlay baseline.
4. Save the original built-in benchmark or MangoHud log locally, if the
   approved setup provides one. Record mean FPS, p50/p95/p99 frame times
   in ms when individual frames are available, and 1% lows. If computed
   independently from per-frame times, define 1% low as 1000 divided by
   the mean of the slowest ceil(0.01 × sample count) frame times. Do not
   compare that value with a tool's differently defined percentile. When
   logs contain periodic FPS samples only, label them as such and use a
   built-in per-frame report for percentiles if available.
5. Collect VRR and scanout separately from the frame logger. Use
   `hyprctl -j monitors` for mode and the observed VRR field when present.
   `hyprctl getoption render:direct_scanout` reports configuration, so
   record active direct scanout only if independently confirmed by the
   compositor's existing output diagnostics. Take these observations
   outside the timed replay, or repeat the replay exclusively for
   diagnostics if opening an overlay would disturb the result.
   Opening the shell can require composition. An enabled policy alone
   cannot show that scanout or VRR stayed active.

## Read-only shell sample

Identify and verify the PID of each shell component beforehand with
`ps -p PID -o pid,comm,args`. Measure each component over the same replay,
including the base shell's corresponding panel and compositor if comparing
total desktop cost. The command below uses Python already required by
After Hours. It reads only the PID's stat and status. Start it with the
recording, without changing focus during the replay.

```sh
python3 - PID 120 <<'PY'
import os
from pathlib import Path
import sys
import time

proc = Path("/proc") / str(int(sys.argv[1]))
duration = float(sys.argv[2])

def sample():
    fields = (proc / "stat").read_text().rsplit(")", 1)[1].split()
    rss = next(line for line in (proc / "status").read_text().splitlines()
               if line.startswith("VmRSS:"))
    return fields[19], int(fields[11]) + int(fields[12]), int(rss.split()[1])

start, ticks, rss_start = sample()
begin = time.monotonic()
time.sleep(duration)
identity, end_ticks, rss_end = sample()
elapsed = time.monotonic() - begin
if start != identity:
    raise SystemExit("PID changed during measurement")
cpu = (end_ticks - ticks) * 100 / (elapsed * os.sysconf("SC_CLK_TCK"))
print(f"seconds={elapsed:.3f} CPU_one_core_percent={cpu:.3f} "
      f"RSS_start_KiB={rss_start} RSS_end_KiB={rss_end}")
PY
```

Record per run: variant, second-output scene, duration, mean FPS, 1% low
and definition, p50/p95/p99 ms, VRR observed, active scanout evidence,
shell/compositor RSS and CPU, and visual/focus anomalies. Report median
and range per variant, and retain the run order. When the difference is
within run-to-run spread, repeat or report no resolved difference.
