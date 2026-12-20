"""Review the isolated per-process Kitty reference against the Paper appearance."""
from pathlib import Path
import sys
import time

from review import capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    session.start("--theme", "paper")
    try:
        check(session.msg("config-get", "theme.mode") == "'light'", "Paper light mode did not apply")
        time.sleep(.8)
        capture(evidence / "01-paper-empty-before-kitty.png", "Review-A")
        launch("kitty", "Paper warm terminal", "--config", "/work/paper-kitty.conf")
        until(lambda: len(inspect()[1]) == 1, "Paper Kitty did not open")
        mutate("dispatch", 'hl.dsp.focus({ monitor = "Review-A" })')
        time.sleep(.7)
        clients = inspect()[1]
        kitty = next((client for client in clients if client.get("class") == "kitty"), None)
        check(kitty is not None and kitty["size"][0] > 600 and kitty["size"][1] > 350,
              f"Kitty content was not a visible real application window: {clients}")
        capture(evidence / "02-paper-warm-kitty.png", "Review-A")
        print("PASS Paper light session with an isolated real Kitty using paper-kitty.conf")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
