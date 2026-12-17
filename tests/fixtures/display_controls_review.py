"""Rearrange real nested outputs via the panel and exercise the detached revert."""
import json
import os
from pathlib import Path
import signal
import subprocess as sp
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0), (1920, 1080, 1.25, 1, -864, 0))
    prepare()
    s = Session(release)
    keys = Input(input_tool)
    helper = s.repo / "scripts/monitor-layout.py"

    def display(*args, fail=False):
        inspect()
        p = sp.run([helper, *args], text=True, capture_output=True, timeout=14)
        check((p.returncode != 0) == fail, f"{args}: {p.stderr}")
        return json.loads(p.stdout) if not fail else p.stderr

    def click(x, y):
        keys.move(x, y)
        keys.click()

    # Keep the window treatment out of this fixture so the display watchdog
    # is the only source of compositor writes after Noctalia dies.
    s.start("--theme", "viaduct", official=True)
    try:
        s.msg("config-set", "shell.lang", '"es"')
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        launch("kitty", "Archive")
        launch("dolphin")
        until(lambda: len(inspect()[1]) == 2, "Two real test applications required")
        s.panel("displays")
        time.sleep(.8)
        baseline = display("status")
        capture(evidence / "01-pantallas-antes.png")
        click(705, 600)  # Preview the selected Right relation.
        until(lambda: display("status")["pending"], "Preview did not start")
        pending = display("status")
        check(pending["monitors"]["Review-B"]["x"] == 1366,
              f"Right placement not applied: {pending}")
        check(pending["monitors"]["Review-B"] == {**baseline["monitors"]["Review-B"], "x": 1366},
              "Changing layout affected unrelated settings")
        time.sleep(.35)
        capture(evidence / "02-pantallas-confirmacion.png")
        click(880, 600)
        until(lambda: not display("status")["pending"], "Confirmation did not finish")
        check(display("status")["monitors"] == pending["monitors"], "Confirmation discarded the layout")
        display("revert")
        check(display("status")["monitors"] == baseline["monitors"], "Undo did not restore original geometry")
        keys.key(1)
        until(lambda: not s.status()["panelOpen"], "Escape did not leave Displays")
        check("already" in display("preview", baseline["layout"], "Review-B", "Review-A", "left", "0", fail=True),
              "Unchanged target accepted")
        check("share an edge" in display("preview", baseline["layout"], "Review-B", "Review-A",
                                           "right", "5000", fail=True), "Invalid offset accepted")
        preview = display("preview", baseline["layout"], "Review-B", "Review-A", "above", "64")
        check(preview["monitors"]["Review-B"]["x"] == 64 and preview["monitors"]["Review-B"]["y"] == -1536,
              "Vertical positioning and offset did not apply")
        check("Confirm or revert" in display("preview", baseline["layout"], "Review-B", "Review-A",
                                             "right", "0", fail=True), "Concurrent preview was accepted")
        # Kill the verified runtime. The display watchdog remains independent
        # of its process, plugin VM, launcher and Wayland surface.
        with os.fdopen(os.pidfd_open(s.pid())) as fd:
            signal.pidfd_send_signal(fd.fileno(), signal.SIGKILL)
        check(s.process.wait(timeout=12) != 0, "Runtime crash was hidden")
        end = time.monotonic() + 24
        status = display("status")
        while status["monitors"] != baseline["monitors"] or status["pending"]:
            check(time.monotonic() < end, "Watchdog did not restore the layout")
            time.sleep(.5)
            status = display("status")
        s.verify_shutdown()
        capture(evidence / "03-pantallas-restauradas-sin-runtime.png")
        # A separate compositor writer must keep control of changes it made
        # after the preview. Neither Keep nor a stale Undo may overwrite them.
        display("preview", baseline["layout"], "Review-B", "Review-A", "right", "0")
        mutate("eval", 'hl.monitor({output="Review-A",position="0x32"})')
        until(lambda: display("status")["monitors"]["Review-A"]["y"] == 32, "External layout did not apply")
        peer_layout = display("status")["monitors"]
        check("outside" in display("keep", fail=True), "Kept a superseded preview")
        check("outside" in display("revert", fail=True), "Reverted an external edit")
        status = display("status")
        check(status["monitors"] == peer_layout and not status["pending"], "External edit was not preserved")
        check("changed" in display("preview", baseline["layout"], "Review-B", "Review-A", "left", "0", fail=True),
              "Accepted a stale layout token")
        print("PASS UI preview/keep, undo, rotated fractional screen, offset, failure, expiry after runtime crash and external writer")
    finally:
        if s.process and s.process.poll() is None:
            s.stop()


if __name__ == "__main__":
    main()
