"""Capture the Paper empty desktop and three real isolated applications."""
from pathlib import Path
import sys
import time

from review import capture, check, inspect, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, _input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    session.start("--theme", "paper")
    processes = []
    try:
        session.msg("config-set", "shell.lang", '"es"')
        until(lambda: session.status().get("barVisible") is True, "Paper shell did not settle")
        time.sleep(.5)
        check(not inspect()[1], "The empty-desktop capture contains a client")
        capture(evidence / "01-paper-desktop.png")
        processes.extend((launch("kitty", "Paper synthetic terminal"),
                          launch("dolphin"), launch("firefox")))
        until(lambda: len(inspect()[1]) == 3, "Kitty, Dolphin and Firefox did not all map")
        titles = {client.get("title", "") for client in inspect()[1]}
        check(any("Paper synthetic terminal" in title for title in titles),
              f"Synthetic Kitty title missing: {titles}")
        capture(evidence / "02-paper-synthetic-apps.png")
        print("PASS Paper empty desktop and Kitty/Dolphin/Firefox synthetic clients")
    finally:
        for process in processes:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=5)
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
