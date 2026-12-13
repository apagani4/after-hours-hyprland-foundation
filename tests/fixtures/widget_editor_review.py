"""Verify saving widget positions through the native editor on a disposable profile."""
from pathlib import Path
import sys
import time
import tomllib

from review import Input, capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    s = Session(release)
    keys = Input(input_tool)

    def click(x, y):
        keys.move(x, y)
        keys.click()
        time.sleep(.28)

    def saved():
        return tomllib.loads(s.settings.read_text())["desktop_widgets"]["widget"]

    def editing():
        return any(layer["namespace"] == "noctalia-desktop-widgets-editor"
                   for output in inspect()[2].values() for level in output["levels"].values() for layer in level)

    s.start("--theme", "viaduct")
    try:
        initial = saved()
        original = initial["viaduct_calendar"]
        s.msg("desktop-widgets-edit")
        until(editing, "Native widget editor did not appear")
        time.sleep(.4)
        click(327, 196)
        click(635, 95)
        capture(evidence / "02-editor-calendar-cloned.png")
        click(1126, 95)
        until(lambda: not editing() and len(saved()) == 2, "Native editor did not save its clone")
        after = saved()
        new_id, = after.keys() - initial.keys()
        check(after["viaduct_calendar"] == original, "The original widget moved")
        clone = after[new_id]
        check(clone["output"] == original["output"] and
              (clone["cx"], clone["cy"]) != (original["cx"], original["cy"]),
              "The native clone did not receive its own position")
    finally:
        s.stop()
    s.start(register=False)
    try:
        check(saved() == after and not editing(), "Widget positions or editor state did not survive restart")
    finally:
        s.stop()
    print("PASS real widget selection, clone placement, Done, original preserved and positions retained on restart")


if __name__ == "__main__":
    main()
