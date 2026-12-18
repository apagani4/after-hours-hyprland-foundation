"""Review the Spanish display footer with two full-size, offset outputs."""
import json
from pathlib import Path
import os
import sys
import time

from review import Input, capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    displays = outputs((1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0))
    check(displays[0]["x"] == -1920 and displays[1]["x"] == 0,
          "Full-size negative and primary outputs were not retained")
    prepare()
    session = Session(runtime)
    pointer = Input(input_binary)
    session.start("--theme", "viaduct")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        check(session.panel("displays") == "after-hours/ambient-instrument:displays",
              "Organizar pantallas did not open")
        time.sleep(.5)
        inspect()
        capture(evidence / "displays-fullsize-negative.png", "Review-A")
        capture(evidence / "displays-fullsize-primary.png", "Review-B")

        # The panel is 550×528 and centred on the 1920×1080 output. Click the
        # rightmost primary footer action on a freshly checked pointer target.
        pointer.move(1192, 786, "Review-A")
        pointer.click()
        saved = Path(os.environ["XDG_STATE_HOME"]) / "after-hours/display-layout.json"
        until(saved.is_file, "The Spanish Save arrangement action did not persist the isolated layout")
        record = json.loads(saved.read_text())
        check(record.get("version") == 2 and len(record.get("monitors", {})) == 2,
              "Save arrangement did not preserve the two synthetic outputs")
        capture(evidence / "displays-fullsize-saved.png", "Review-A")
        print("PASS Spanish display panel at full-size output geometry, negative origin, and guarded Save click")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
