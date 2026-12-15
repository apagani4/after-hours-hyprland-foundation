"""Compare Noctalia release CPU and memory in matched isolated scenarios."""
import csv
import os
from pathlib import Path
import statistics
import subprocess as sp
import sys
import time

from nested_session import verify
from review import check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_audio import Audio
from review_session import Session
from spatial_review import until

CLK_TCK = os.sysconf("SC_CLK_TCK")
LOGICAL = os.cpu_count()
FIELDS = ["variant", "scene", "sample", "seconds", "clk_tck", "logical_cpus",
          "runtime_pct_one_core", "stack_pct_one_core", "stack_pct_total",
          "runtime_rss_kib", "runtime_pss_kib", "stack_rss_kib", "stack_pss_kib", "stack_processes"]


def sample_process(pid):
    proc = Path("/proc") / str(pid)
    try:
        # Split beyond the true comm field. A process name can contain spaces.
        fields = (proc / "stat").read_text().rsplit(")", 1)[1].split()
        status = (proc / "status").read_text().splitlines()
        rss = next(int(line.split()[1]) for line in status if line.startswith("VmRSS:"))
        smaps = (proc / "smaps_rollup").read_text().splitlines()
        pss = next(int(line.split()[1]) for line in smaps if line.startswith("Pss:"))
        return fields[19], int(fields[11]) + int(fields[12]), rss, pss
    except (OSError, StopIteration):
        return None


def isolated_processes(session):
    root = session.root
    identity = os.fsencode("AH_REVIEW_RUNTIME=" + str(root))
    result = {}
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if proc.stat().st_uid != os.getuid():
                continue
            if identity not in (proc / "environ").read_bytes().split(b"\0"):
                continue
            pid = int(proc.name)
            sample = sample_process(pid)
            if sample:
                result[pid] = sample
        except (OSError, ProcessLookupError):
            continue
    return result


def repeat(session, src, phase, writer, windows=3, seconds=6):
    time.sleep(2)
    runtime = session.pid()
    rows = []
    for index in range(windows):
        verify()
        before = isolated_processes(session)
        begin = time.monotonic()
        time.sleep(seconds)
        elapsed = time.monotonic() - begin
        after = isolated_processes(session)
        check(runtime in before and runtime in after and before[runtime][0] == after[runtime][0],
              "Runtime did not remain present")
        same = before.keys() & after.keys()
        total = sum(after[p][1] - before[p][1] for p in same if before[p][0] == after[p][0])
        main = after[runtime][1] - before[runtime][1]
        normal = 100.0 / (CLK_TCK * elapsed)
        row = [src, phase, index + 1, round(elapsed, 2), CLK_TCK, LOGICAL,
               round(main * normal, 3), round(total * normal, 3), round(total * normal / LOGICAL, 3),
               after[runtime][2], after[runtime][3],
               sum(x[2] for x in after.values()), sum(x[3] for x in after.values()), len(after)]
        writer.writerow(row)
        rows.append(row)
    print(src, phase, "CPU runtime / stack", statistics.median(r[6] for r in rows),
          statistics.median(r[7] for r in rows), "PSS KiB", statistics.median(r[10] for r in rows), flush=True)


def main():
    executable, variant, path, *selected = sys.argv[1:]
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    composition = os.environ.get("AFTER_HOURS_REVIEW_COMPOSITION", "calendar")
    check(composition in ("calendar", "system-atlas"), "Unexpected review composition")
    if composition == "system-atlas":
        # A controlled, session-local seed makes the multi-module case
        # repeatable without changing any saved profile or host settings.
        os.environ["AFTER_HOURS_SEED_SYSTEM_ATLAS_MODULES"] = "1"
    outputs((1366, 768, 1, 0, 0, 0), (1440, 900, 1, 0, 1366, 0))
    prepare()
    s = Session(executable)

    with Audio(), path.open("x", newline="", buffering=1) as file:
        writer = csv.writer(file, delimiter="\t")
        writer.writerow(FIELDS)
        s.start("--theme", "viaduct", official=variant == "official")

        def measure(phase):
            if not selected or phase in selected:
                repeat(s, variant, phase, writer)

        try:
            if selected == ["multimedia_open"]:
                artwork = s.repo / "assets/backgrounds/noctalia-creative/ambient-instrument-night-transit.svg"
                inspect()
                player = sp.Popen([sys.executable, "tests/fixtures/mpris_demo_publisher.py", "--art", artwork],
                                  stdout=sp.DEVNULL, stderr=sp.DEVNULL)
                try:
                    def playing():
                        inspect()
                        return sp.run(["playerctl", "--player", "after_hours_demo", "status"], text=True,
                                      capture_output=True, timeout=4).stdout.strip() == "Playing"

                    until(playing, "MPRIS sample player missing")
                    check(s.panel("media_ribbon").endswith(":media_ribbon"), "Media sample panel did not open")
                    measure("multimedia_open")
                finally:
                    if player.poll() is None:
                        player.terminate()
                    player.wait(timeout=5)
                return
            launcher_phases = {"launcher_hidden", "launcher_open", "launcher_closed"}
            if selected and set(selected) <= launcher_phases:
                s.msg("config-set", "dock.auto_hide", "true")
                measure("launcher_hidden")
                s.msg("panel-toggle", "launcher")
                until(lambda: s.status()["activePanelId"] == "launcher", "Launcher sample did not open")
                measure("launcher_open")
                s.msg("panel-toggle", "launcher")
                until(lambda: not s.status()["panelOpen"], "Launcher sample did not close")
                measure("launcher_closed")
                return
            measure("system_atlas_composition" if composition == "system-atlas" else "calendar_composition")
            s.msg("panel-toggle", "control-center")
            until(lambda: s.status().get("activePanelId") == "control-center",
                  "Control Center did not open for its measurement")
            measure("control_center_open")
            s.msg("panel-toggle", "control-center")
            until(lambda: not s.status().get("panelOpen"), "Control Center did not close after measurement")
            s.msg("desktop-widgets-hide")
            measure("widgets_hidden")
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
            launch("kitty", "Review sample")
            until(lambda: len(inspect()[1]) == 1, "Missing sample window")
            measure("occupied")
            s.panel("spatial_overview")
            measure("overview_open")
            s.panel("spatial_overview")
            measure("overview_closed")
            client = inspect()[1][0]
            mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{client["address"]}",action="set"}})',
                   client=client)
            measure("fullscreen")
        finally:
            s.stop()


if __name__ == "__main__":
    main()
