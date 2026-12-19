"""Review the display layout panel at a compact native output size."""
from pathlib import Path
import os
import sys
import time

from review import Input, capture, inspect, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence_root, *options = sys.argv[1:]
    os.environ["LANG"] = "es_ES.UTF-8"
    os.environ["LC_ALL"] = "es_ES.UTF-8"
    theme = options[0] if options else "viaduct"
    if theme not in ("viaduct", "paper"):
        raise RuntimeError("Unexpected theme")
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((931, 511, 1, 0, 0, 0), (640, 480, 1, 1, 931, 0))
    prepare()
    session = Session(runtime)
    pointer = Input(input_binary)
    session.start("--theme", theme)
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.panel("displays")
        time.sleep(.6)
        inspect()
        capture(evidence / "display-compact.png", "Review-A")
        pointer.move(626, 455, output="Review-A")
        pointer.click()
        saved = session.state / "state/after-hours/display-layout.json"
        until(saved.is_file, "The fully visible Save arrangement button did not persist the isolated layout")
        capture(evidence / "display-compact-saved.png", "Review-A")
        print("PASS 931x511 Save arrangement footer remained visible and accepted a guarded pointer click")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
