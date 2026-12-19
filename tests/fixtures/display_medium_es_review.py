"""Capture Organizar pantallas at 1366×768 under the actual Spanish locale."""
import json
import os
from pathlib import Path
import sys
import time

from review import Input, capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    os.environ["LANG"] = "es_ES.UTF-8"
    os.environ["LC_ALL"] = "es_ES.UTF-8"
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    pointer = Input(input_binary)
    session.start("--theme", "viaduct")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.panel("displays")
        time.sleep(.5)
        inspect()
        capture(evidence / "displays-es-1366x768-pointer-review.png", "Review-A")
        pointer.move(842, 603, "Review-A")
        pointer.click()
        saved = session.state / "state/after-hours/display-layout.json"
        until(saved.is_file, "The Spanish Save action did not persist at 1366×768")
        record = json.loads(saved.read_text())
        check(record.get("version") == 2 and len(record.get("monitors", {})) == 1,
              "The medium-size Save action did not retain the synthetic output")
        capture(evidence / "displays-es-1366x768-pointer-review-saved.png", "Review-A")
        print("PASS Spanish display footer at 1366×768, including guarded Save click")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
