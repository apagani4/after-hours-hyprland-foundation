"""Exercise the original System Atlas widget in the isolated compositor."""
import os
from pathlib import Path
import subprocess as sp
import sys
import time
import tomllib

from review import capture, check, inspect, outputs
from review_session import Session
from spatial_review import until


def main():
    runtime, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    os.environ["AFTER_HOURS_SEED_SYSTEM_ATLAS"] = "1"
    outputs((1366, 768, 1, 0, 0, 0))
    session = Session(runtime)
    session.start("--theme", "paper", "--mode", "everyday")
    try:
        settings = tomllib.loads(session.settings.read_text())
        widget = settings["desktop_widgets"]["widget"]["after_hours_system_atlas"]
        check(widget["type"] == "after-hours/system-atlas:atlas", "System Atlas was not seeded")
        check(session.status()["barVisible"], "Noctalia did not expose a live bar")
        time.sleep(2.2)
        inspect()
        check("system-atlas" in (session.state / "noctalia.log").read_text(),
              "System Atlas did not appear in the runtime log")
        capture(evidence / "01-system-atlas-compact.png")

        # config-set parses a TOML value; select strings must be quoted.
        session.msg("config-set", "desktop_widgets.widget.after_hours_system_atlas.settings.density", '"expanded"')
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["after_hours_system_atlas"]["settings"]["density"] == "expanded",
              "System Atlas density did not persist")
        time.sleep(1.0)
        capture(evidence / "02-system-atlas-expanded.png")

        session.msg("config-set", "desktop_widgets.widget.after_hours_system_atlas.settings.show_network", "true")
        session.msg("config-set", "desktop_widgets.widget.after_hours_system_atlas.settings.show_storage", "true")
        time.sleep(1.0)
        capture(evidence / "03-system-atlas-details.png")
        print("PASS System Atlas manifest, native runtime load, compact/expanded render and settings persistence")
    finally:
        try:
            session.stop()
        finally:
            os.environ.pop("AFTER_HOURS_SEED_SYSTEM_ATLAS", None)


if __name__ == "__main__":
    main()
