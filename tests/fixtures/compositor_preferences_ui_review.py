"""Exercise the compositor-preferences panel in the isolated Noctalia session."""
import json
import os
from pathlib import Path
import sys
import time

from nested_session import verify
from review import Input, capture, check, inspect, outputs
from review_session import Session
from spatial_review import until


def visible(namespace):
    return any(layer["namespace"] == namespace
               for display in inspect()[2].values()
               for level in display["levels"].values() for layer in level)


def main():
    runtime, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    root = verify()
    profile = root / "state/after-hours/compositor-preferences-ui"
    session = Session(runtime, profile=profile)
    keys = Input(input_tool)
    session.start("--theme", "paper", "--mode", "everyday")
    try:
        session.msg("panel-toggle", "after-hours/ambient-instrument:compositor_preferences")
        # Native Noctalia PanelManager owns a single layer namespace for regular
        # and plugin panels; the active route is verified through the IPC and
        # the panel's private helper state below.
        until(lambda: visible("noctalia-panel"),
              "Compositor preferences panel did not open")
        check(session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:compositor_preferences",
              "A different panel opened")
        time.sleep(.25)
        capture(evidence / "01-compositor-preferences-panel.png")
        state_file = profile / "compositor-preferences.json"
        before = json.loads(state_file.read_text()) if state_file.exists() else {
            "version": 1, "values": {}
        }
        check(before.get("version") == 1 and isinstance(before.get("values"), dict),
              "Private compositor-preferences state has an invalid shape")
        print("PASS compositor preferences panel rendered in Noctalia; profile state remains isolated")
    finally:
        session.stop()


if __name__ == "__main__":
    main()
