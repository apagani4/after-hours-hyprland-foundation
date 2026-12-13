"""Verify explicit persistent display save and safe reapplication in isolation."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys

from review import check, inspect, mutate, outputs


def main():
    repo, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    helper = Path(repo) / "scripts/monitor-layout.py"
    outputs((1366, 768, 1, 0, 0, 0), (1440, 900, 1, 0, 1366, 0))

    def run(*args, fail=False):
        inspect()
        result = sp.run([helper, *args], text=True, capture_output=True, timeout=18)
        check((result.returncode != 0) == fail, f"{args}: {result.stderr}")
        return json.loads(result.stdout) if result.stdout else None

    baseline = run("status")
    check(not baseline["saved"], "Unexpected saved display state before the test")
    run("save")
    saved_file = Path(os.environ["XDG_STATE_HOME"]) / "after-hours/display-layout.json"
    check(saved_file.is_file() and saved_file.stat().st_mode & 0o077 == 0, "Saved layout is not private")
    current = run("status")
    check(current["saved"] and current["saved_active"], "Saved layout was not acknowledged")
    (evidence / "saved-layout.json").write_text(saved_file.read_text())

    mutate("eval", 'hl.monitor({output="Review-B",position="1366x64"})')
    moved = run("status")
    check(moved["saved"] and not moved["saved_active"], "Saved layout did not remain available after an edit")
    pending = run("restore_saved")
    check(pending["pending"] and pending["monitors"] == baseline["monitors"],
          "Saved layout was not applied as a confirmation preview")
    run("keep")
    final = run("status")
    check(final["saved"] and final["saved_active"] and not final["pending"],
          "Confirmed saved layout did not persist")
    check(final["monitors"] == baseline["monitors"], "Saved layout changed display capabilities")
    print("PASS explicit save, compatible reapply, confirmation preview and persistent permissions")


if __name__ == "__main__":
    main()
