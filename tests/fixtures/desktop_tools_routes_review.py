"""Exercise the native System shortcut and reveal the lower Tools actions."""
from pathlib import Path
import subprocess as sp
import sys
import time

from review import Input, capture, inspect, outputs
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    session = Session(runtime)
    pointer = Input(input_binary)
    session.start("--theme", "paper", "--mode", "everyday")
    try:
        session.panel("desktop_tools_panel")
        time.sleep(.25)
        capture(evidence / "01-desktop-tools-top.png")
        pointer.move(899, 469)
        pointer.click()
        until(lambda: session.status().get("activePanelId") == "after-hours/ambient-instrument:displays",
              "Displays was not reachable by pointer from Desktop Tools")
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"), "Escape did not leave Displays")

        session.panel("desktop_tools_panel")
        for _ in range(3):
            pointer.scroll(800, 500, 900)
            time.sleep(.12)
        capture(evidence / "02-desktop-tools-system-route.png")
        pointer.move(899, 419)
        pointer.click()
        until(lambda: session.status().get("activePanelId") == "control-center",
              "System status shortcut did not open the native Control Center")
        inspect()
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"),
              "Escape did not close the native Control Center")

        session.panel("desktop_tools_panel")
        for _ in range(4):
            pointer.scroll(800, 500, 900)
            time.sleep(.12)
        time.sleep(.25)
        capture(evidence / "02-desktop-tools-bottom.png")
        sp.run(["wl-copy", "Synthetic text from the isolated Tools route test"], check=True, timeout=5)
        pointer.move(899, 422)
        pointer.click()
        until(lambda: session.status().get("activePanelId") == "clipboard",
              "Clipboard shortcut did not open the native clipboard panel")
        time.sleep(.25)
        capture(evidence / "03-clipboard-from-desktop-tools.png")
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"),
              "Escape did not close the native clipboard panel")
        print("PASS native System route through Desktop Tools, Escape return, lower actions by scrolling, and synthetic clipboard route")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
