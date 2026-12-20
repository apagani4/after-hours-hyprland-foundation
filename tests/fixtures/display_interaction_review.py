"""Exercise display swap and edge-drag interactions in an isolated Spanish session."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    os.environ["LANG"] = "es_ES.UTF-8"
    os.environ["LC_ALL"] = "es_ES.UTF-8"
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    displays = outputs((1890, 905, 1, 0, -1890, 0), (1890, 905, 1, 0, 0, 0))
    check(displays[0]["x"] == -1890 and displays[1]["x"] == 0,
          "Negative and primary displays were not retained")
    prepare()
    session = Session(runtime)
    pointer = Input(input_binary)
    helper = session.repo / "scripts/monitor-layout.py"

    def display(*args, fail=False):
        inspect()
        result = sp.run([helper, *args], text=True, capture_output=True, timeout=16)
        check((result.returncode != 0) == fail, f"{args}: {result.stderr}")
        return json.loads(result.stdout) if result.stdout else result.stderr

    session.start("--theme", "viaduct")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        launch("kitty", "Synthetic display review")
        until(lambda: len(inspect()[1]) == 1, "Synthetic Kitty did not open")
        session.panel("displays")
        time.sleep(.6)
        baseline = display("status")
        check(baseline["monitors"]["Review-A"]["x"] == -1890
              and baseline["monitors"]["Review-B"]["x"] == 0,
              "Initial negative-origin layout changed")
        capture(evidence / "01-displays-1890x905-initial.png", "Review-A")
        display("save")
        pointer.move(1134, 235, "Review-A")
        pointer.click()
        until(lambda: display("status")["saved_active"],
              "Header refresh did not observe the isolated saved layout")

        # A plain surface drag exercises Noctalia's declarative drag source and
        # cardinal drop zone. region-drag sends no Super modifier or window IPC.
        pointer.drag_region("left", 1053, 330, 714, 330, output="Review-A")
        pending = display("status")
        check(pending["pending"] and pending["monitors"]["Review-B"]["x"] == -3780,
              f"Dragging Review-B to Review-A's left edge did not preview the placement: {pending}")
        time.sleep(.45)
        capture(evidence / "02-displays-edge-drag-pending.png", "Review-A")
        pointer.move(1114, 671, "Review-A")
        pointer.click()
        until(lambda: not display("status")["pending"], "Conservar did not finish the drag preview")
        kept = display("status")
        check(kept["undo"] and kept["saved"] and not kept["saved_active"],
              "Kept drag preview did not expose Undo and the saved arrangement")
        time.sleep(.45)
        capture(evidence / "03-displays-kept-three-actions.png", "Review-A")
        pointer.move(909, 671, "Review-A")
        pointer.click()
        until(lambda: display("status")["saved_active"],
              "Undo did not return to the saved screen positions")
        time.sleep(1.0)
        capture(evidence / "04-displays-after-undo-before-swap.png", "Review-A")

        # Undo returns to the saved geometry and the proposed ghost changes the
        # diagram scale. Re-measured from the fresh capture above: Intercambiar
        # moves from y=508 in the two-tile view to y=470 in the three-tile view.
        pointer.move(1118, 470, "Review-A")
        pointer.click()
        until(lambda: display("status")["pending"], "Intercambiar did not start a preview")
        swapped = display("status")
        check(swapped["pending"] and swapped["monitors"]["Review-A"]["x"] == 0
              and swapped["monitors"]["Review-B"]["x"] == -1890,
              f"Intercambiar did not preview both screen positions: {swapped}")
        time.sleep(.45)
        capture(evidence / "05-displays-swap-preview.png", "Review-A")
        display("keep")
        until(lambda: display("status")["undo"], "Swapped arrangement did not become undoable")
        time.sleep(.45)
        pointer.move(909, 671, "Review-A")
        pointer.click()
        until(lambda: display("status")["saved_active"], "Undo did not restore the swapped layout")
        time.sleep(.45)
        capture(evidence / "06-displays-fine-adjustment-collapsed.png", "Review-A")
        # On the current 1890x905 layout, the compact fine-adjustment toggle
        # sits below the direction row. Its input is absent until this click.
        pointer.move(775, 550, "Review-A")
        pointer.click()
        time.sleep(.45)
        capture(evidence / "07-displays-fine-adjustment-open.png", "Review-A")
        print("PASS Spanish display panel, edge drag, three-action footer, swap preview, and Undo at 1890x905")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
