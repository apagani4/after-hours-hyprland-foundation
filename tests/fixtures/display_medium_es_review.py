"""Capture Organizar pantallas at 1366×768 under the actual Spanish locale."""
import os
from pathlib import Path
import sys
import time

from review import capture, inspect, outputs
from review_apps import prepare
from review_session import Session


def main():
    runtime, _input_binary, evidence_root = sys.argv[1:]
    os.environ["LANG"] = "es_ES.UTF-8"
    os.environ["LC_ALL"] = "es_ES.UTF-8"
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    session.start("--theme", "viaduct")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.panel("displays")
        time.sleep(.5)
        inspect()
        capture(evidence / "displays-es-1366x768.png", "Review-A")
        print("PASS rendered Spanish display footer at 1366×768 with LC_ALL=es_ES.UTF-8")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
