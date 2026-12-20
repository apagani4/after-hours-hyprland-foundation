"""Capture the compositor preferences surface at a second native resolution."""
from pathlib import Path
import hashlib
import subprocess as sp
import sys
import time

from review import Input, capture, check, inspect, outputs
from review_session import Session
from spatial_review import until


def main():
    runtime, input_tool, evidence, width, height = sys.argv[1:]
    width, height = int(width), int(height)
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((width, height, 1, 0, 0, 0))
    session = Session(runtime)
    pointer = Input(input_tool)
    session.start("--theme", "paper", "--mode", "everyday")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.msg("panel-toggle", "after-hours/ambient-instrument:compositor_preferences")
        until(lambda: session.status().get("activePanelId")
              == "after-hours/ambient-instrument:compositor_preferences",
              "Compositor preferences did not open")
        time.sleep(.45)
        layers = inspect()[2]
        check(any(layer["namespace"] == "noctalia-panel" for screen in layers.values()
                  for level in screen["levels"].values() for layer in level),
              "Noctalia panel layer is not visible")
        monitor = inspect()[0][0]
        check((monitor["width"], monitor["height"]) == (width, height),
              f"Nested monitor geometry changed: {monitor}")
        # Compare only the panel body so the clock or other shell animation
        # cannot make a stationary scroll view look like it moved.
        panel_x = max(0, width // 2 - 300)
        panel_y = max(0, height // 2 - 330)
        panel_w = min(600, width - panel_x)
        panel_h = min(650, height - panel_y)
        panel_region = f"{panel_x},{panel_y} {panel_w}x{panel_h}"
        pointer.move(20, height - 20)
        before_scroll = sp.check_output(
            ["grim", "-t", "ppm", "-g", panel_region, "-"], timeout=4)
        capture(evidence / f"compositor-preferences-{width}x{height}.png")
        for _ in range(16):
            pointer.scroll(width // 2, height // 2, delta=1200)
            time.sleep(.1)
        pointer.move(20, height - 20)
        after_scroll = sp.check_output(
            ["grim", "-t", "ppm", "-g", panel_region, "-"], timeout=4)
        check(hashlib.sha256(before_scroll).digest() != hashlib.sha256(after_scroll).digest(),
              "Wheel input did not scroll the compositor preferences content")
        capture(evidence / f"compositor-preferences-{width}x{height}-lower.png")
        session.msg("panel-toggle", "after-hours/ambient-instrument:compositor_preferences")
        until(lambda: not session.status().get("panelOpen"), "Preferences panel did not close")
    finally:
        session.stop()
    print(f"PASS compositor preferences panel within {width}x{height} at native scale")


if __name__ == "__main__":
    main()
