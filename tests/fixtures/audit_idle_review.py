"""Measure the same nested shell scene without polling its IPC during idle."""
from collections import Counter
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess as sp
import sys
import time

from measure_beta import sample_process
from nested_session import verify
from review import capture, check, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until
from widget_catalog_review import install_native_catalog


def main():
    runtime, destination = sys.argv[1:]
    evidence = Path(destination)
    evidence.mkdir(parents=True, exist_ok=False)
    root = verify()
    outputs((1920, 1080, 1, 0, 0, 0))
    prepare()
    bin_dir = root / "audit-bin"
    bin_dir.mkdir()
    trace = root / "audit-exec.tsv"
    for name in ("hyprctl", "jq", "playerctl", "curl"):
        path = shutil.which(name)
        if path:
            wrapper = bin_dir / name
            wrapper.write_text(
                "#!/bin/sh\n"
                'read -r parent < "/proc/$PPID/comm" || parent=""\n'
                'if [ "$parent" = noctalia ]; then\n'
                f'  printf "%s\\t%s\\n" "{name}" "$*" >> {shlex.quote(str(trace))}\n'
                "fi\n"
                f'exec {shlex.quote(path)} "$@"\n')
            wrapper.chmod(0o700)
    os.environ["PATH"] = str(bin_dir) + ":" + os.environ["PATH"]
    session = Session(runtime)
    player = None
    client = None
    try:
        session.start("--theme", "paper", "--mode", "ambient")
        session.stop()
        install_native_catalog(session, 1920, 1080)
        session.start("--theme", "paper", "--mode", "ambient", register=False)
        session.msg("config-set", "shell.lang", '"es"')
        session.msg("config-set", "desktop_widgets.widget.ah_system_atlas.enabled", "true")
        client = launch("kitty", "Audit synthetic client")
        until(lambda: client.poll() is None and session.status()["barVisible"], "Missing shell")
        pid = session.pid()
        time.sleep(3)
        trace.write_text("")
        proc = Path("/proc") / str(pid)
        origins = session.state / "state/noctalia/plugins/data/after-hours/window-tools/origins.json"
        writes = set()
        before = sample_process(pid)
        begin = time.monotonic()
        while time.monotonic() - begin < 27:
            if origins.is_file():
                writes.add(origins.stat().st_mtime_ns)
            time.sleep(.1)
        elapsed = time.monotonic() - begin
        after = sample_process(pid)
        check(before and after and before[0] == after[0], "Runtime changed during sample")
        children = sorted({int(x) for path in (proc / "task").glob("*/children")
                           for x in path.read_text().split()})
        take = {
            "seconds": round(elapsed, 3),
            "cpu_percent_of_one_core": round(100 * (after[1] - before[1]) / os.sysconf("SC_CLK_TCK") / elapsed, 3),
            "rss_kib": after[2], "pss_kib": after[3], "fd_count": len(list((proc / "fd").iterdir())),
            "live_children_at_end": len(children), "idle_commands": dict(Counter(trace.read_text().splitlines())),
            "observed_origin_rewrites": max(len(writes) - 1, 0),
        }
        client.terminate()
        client.wait(timeout=5)
        client = None
        player = sp.Popen([sys.executable, "tests/fixtures/mpris_demo_publisher.py",
                           "--title", "Grabación sintética para comprobar la cinta multimedia"])
        time.sleep(2)
        capture(evidence / "widgets.png")
        for panel in ("launcher", "spatial_overview", "control-center", "media_ribbon", "displays"):
            name = panel if panel in ("launcher", "control-center") else "after-hours/ambient-instrument:" + panel
            session.msg("panel-toggle", name)
            until(lambda: session.status().get("activePanelId") == name, f"Could not open {panel}")
            time.sleep(.5)
            if panel != "control-center":  # native Home can show account information
                capture(evidence / f"{panel}.png")
            session.msg("panel-toggle", name)
        log = session.state / "cache/noctalia/noctalia.log"
        logs = log.read_text(errors="replace").splitlines()
        diagnostics = [line for line in logs if re.search(r"\[(?:WRN|ERR|CRT)\]|\btraceback\b", line, re.I)]
        take["warnings_or_errors"] = len(diagnostics)
        (evidence / "diagnostics.txt").write_text("\n".join(diagnostics) + "\n")
        (evidence / "metrics.json").write_text(json.dumps(take, indent=2) + "\n")
        print(json.dumps(take, indent=2))
    finally:
        if player and player.poll() is None:
            player.terminate()
            player.wait(timeout=5)
        if client and client.poll() is None:
            client.terminate()
            client.wait(timeout=5)
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
