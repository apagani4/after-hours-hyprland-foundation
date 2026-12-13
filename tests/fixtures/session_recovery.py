"""Run with nested-review.sh only. No personal service probes or signals."""
import json
import os
from pathlib import Path
import signal
import subprocess as sp
import sys
import time
import tomllib

from review import check, inspect, mutate, outputs
from review_session import Session


def decoration():
    result = {}
    for key in ("general:gaps_in", "general:gaps_out", "general:col.active_border",
                "general:col.inactive_border", "general:border_size", "decoration:rounding",
                "decoration:shadow:enabled", "decoration:shadow:range", "decoration:shadow:render_power"):
        inspect()
        option = json.loads(sp.check_output(["hyprctl", "-j", "getoption", key], timeout=3))
        result[key] = {k: v for k, v in option.items() if k not in ("option", "set")}
    return result


def main():
    s = Session(sys.argv[1])
    outputs((1366, 768, 1, 0, 0, 0), (1440, 2560, 1.25, 1, -2048, 0))
    mutate("eval", 'hl.config({general={gaps_in={top=4,right=5,bottom=6,left=7},'
           'col={active_border={colors={"rgba(ffff00ee)","rgba(aa112255)","rgba(ffeeddff)"},angle=31}}},'
           ' decoration={shadow={enabled=false}}})')
    before = decoration()
    s.run("runtime", sys.argv[2])
    s.start("--theme", "viaduct")
    check(s.run("private-alpha", fail=True).returncode == 4, "Duplicate launch accepted")
    check(decoration() != before, "No temporary decoration")
    s.msg("config-set", "dock.icon_size", "47")
    time.sleep(.4)
    s.stop("stop")
    check(decoration() == before, "Asymmetric gaps, shadow or gradient lost")
    print("PASS start, duplicate rejection, stop, all nine decoration values and layers")

    saved = tomllib.loads(s.settings.read_text())
    check(saved["dock"]["icon_size"] == 47, "Settings write failed")
    s.start(register=False)
    check("47" in s.msg("config-get", "dock.icon_size"), "Override lost on restart")
    check(tomllib.loads(s.settings.read_text())["desktop_widgets"] == saved["desktop_widgets"],
          "Widget state changed on restart")
    # Reject a record with a recycled PID fingerprint. Never signal that target.
    pidfile = s.state / "noctalia.pid"
    original = pidfile.read_bytes()
    record = json.loads(original)
    record["runtime"]["start"] = "0"
    pidfile.write_text(json.dumps(record))
    s.run("stop", fail=True)
    pidfile.write_bytes(original)
    s.pid()
    mutate("eval", "hl.config({decoration={rounding=17}})")
    s.stop()
    before["decoration:rounding"] = {"int": 17}
    check(decoration() == before, "Later preference overwritten")
    print("PASS restart, retained widgets and overrides, rejected stale PID, respected later edit")

    s.start(register=False)
    inspect()
    runtime = s.pid()
    os.kill(runtime, signal.SIGKILL)
    check(s.process.wait(timeout=15) != 0, "Runtime crash was hidden")
    check(decoration() == before, "No recovery on runtime failure")
    check(not (s.state / "session-state.json").exists(), "Crash left session record")
    # SIGKILL can leave a stale IPC file. The next launch must reclaim it.
    s.start(register=False)
    inspect()
    s.pid()
    s.process.kill()
    s.process.wait(timeout=3)
    s.run("restore")
    s.verify_shutdown()
    check(decoration() == before, "No recovery after supervisor failure")
    s.run("restore")
    print("PASS runtime crash, supervisor interruption, recovery, idempotent restore")
    s.run("backup")
    s.run("backup")
    check(len(list((s.state / "backups").iterdir())) == 2, "Backups collided")
    check((s.state / "runtime.path").read_text().splitlines()[0] == str(Path(sys.argv[2]).resolve()),
          "Changed the official registration")
    registered = s.state / "runtime.experimental.path"
    correct = registered.read_bytes()
    registered.write_text(str(s.runtime) + "\n" + "0" * 64 + "\n")
    check(s.run("private-alpha", fail=True).returncode == 3, "Changed binary hash accepted")
    registered.write_bytes(correct)
    print("PASS independent backups, official registration unchanged")


if __name__ == "__main__":
    main()
