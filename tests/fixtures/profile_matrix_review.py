"""Capture all six distributable appearances in identical isolated conditions."""
from pathlib import Path
import sys
import time

from nested_session import verify
from review import capture, inspect, outputs
from review_session import Session


THEMES = ("viaduct", "observatory", "paper", "atelier", "tidal", "dusk")


def main():
    release, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    root = verify()
    for theme in THEMES:
        profile = root / "state" / "after-hours" / ("appearance-" + theme)
        session = Session(release, profile=profile)
        try:
            session.start("--theme", theme)
            inspect()
            time.sleep(.65)
            capture(evidence / (theme + ".png"))
        finally:
            session.stop()
    print("PASS six appearances captured at 1366×768 with isolated profiles")


if __name__ == "__main__":
    main()
