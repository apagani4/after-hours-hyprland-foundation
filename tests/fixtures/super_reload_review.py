"""Verify opt-in Super launcher reactivation after a compositor reload."""
from pathlib import Path
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0), (1440, 900, 1, 0, 1366, 0))
    prepare()
    session = Session(release)
    keys = Input(input_tool)
    session.start("--theme", "viaduct", "--super-launcher")
    try:
        launch("kitty", "Super reload target")
        until(lambda: len(inspect()[1]) == 1, "Synthetic target did not map")
        target = inspect()[1][0]
        count = lambda: len([bind for bind in read("binds")
                             if bind["description"] == "After Hours launcher"])
        check(count() == 2, "Initial Super bindings were not installed")
        mutate("reload")
        until(lambda: count() == 2, "Super bindings were not restored after reload")
        mutate("dispatch", f'hl.dsp.focus({{window="address:{target["address"]}"}})', client=target)
        keys.key(125)
        until(lambda: session.status()["activePanelId"] == "launcher", "Reloaded Super did not open launcher")
        capture(evidence / "01-super-reloaded.png")
        keys.key(1)
        until(lambda: not session.status()["panelOpen"], "Escape did not close reloaded launcher")
        until(lambda: read("activewindow").get("address") == target["address"],
              "Reloaded launcher did not restore focus")
        check(count() == 2, "Super reload created duplicate bindings")
        print("PASS Super reactivation after compositor reload, focus, Escape and duplicate guard")
    finally:
        session.stop()


if __name__ == "__main__":
    main()
