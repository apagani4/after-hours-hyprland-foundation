"""Verify Noctalia's native screenshot-region freeze over a changing client."""
from pathlib import Path
import subprocess as sp
import sys
import time

from PIL import Image, ImageChops

from review import capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    session.start("--theme", "viaduct")
    try:
        session.msg("config-set", "shell.screenshot.freeze_screen", "true")
        check(session.msg("config-get", "shell.screenshot.freeze_screen").lower() == "true",
              "Noctalia's native freeze_screen setting did not apply")
        launch("kitty", "Synthetic screenshot freeze target")
        until(lambda: len(inspect()[1]) == 1, "Synthetic screenshot target did not map")
        target = inspect()[1][0]
        mutate("dispatch", f'hl.dsp.window.float({{window="address:{target["address"]}",action="set"}})',
               client=target)
        mutate("dispatch", f'hl.dsp.window.resize({{window="address:{target["address"]}",'
               'x=820,y=500,relative=false})', client=target)
        until(lambda: next(c for c in inspect()[1] if c["address"] == target["address"])
              ["size"] == [820, 500], "Could not set a controlled target geometry")

        result = sp.run([runtime, "msg", "screenshot-region"], text=True,
                        capture_output=True, timeout=8)
        check(result.returncode == 0, f"screenshot-region failed: {result.stderr or result.stdout}")
        until(lambda: any(layer["namespace"] == "noctalia-screenshot-region"
                          for level in inspect()[2]["Review-A"]["levels"].values() for layer in level),
              "Noctalia screenshot region overlay did not appear")
        time.sleep(.65)
        before_path = evidence / "freeze-before-resize.png"
        after_path = evidence / "freeze-after-resize.png"
        before_window = next(c for c in inspect()[1] if c["address"] == target["address"])
        capture(before_path)
        mutate("dispatch", f'hl.dsp.window.resize({{window="address:{target["address"]}",'
               'x=640,y=420,relative=false})', client=before_window)
        until(lambda: next(c for c in inspect()[1] if c["address"] == target["address"])
              ["size"] == [640, 420], "The compositor did not accept the post-capture resize")
        time.sleep(.4)
        capture(after_path)

        x, y = before_window["at"]
        w, h = before_window["size"]
        box = (int(x) + 8, int(y) + 8, int(x + w) - 8, int(y + h) - 8)
        first = Image.open(before_path).convert("RGB").crop(box)
        second = Image.open(after_path).convert("RGB").crop(box)
        check(ImageChops.difference(first, second).getbbox() is None,
              "The screenshot overlay changed with the resized client; the captured frame was not frozen")
        live = next(c for c in inspect()[1] if c["address"] == target["address"])
        check(live["pid"] == target["pid"] and live["size"] == [640, 420],
              "Underlying client identity or geometry did not change during the frozen overlay")
        check(any(layer["namespace"] == "noctalia-screenshot-region"
                  for level in inspect()[2]["Review-A"]["levels"].values() for layer in level),
              "Screenshot overlay disappeared before the frozen comparison")
        print("PASS screenshot-region captured a stable frozen frame while the same client resized from 820x500 to 640x420")
    finally:
        try:
            if session.process and session.process.poll() is None:
                # Escape is deliberately sent only through the private review
                # input fixture to cancel the region selection.
                from review import Input
                Input(input_binary).key(1)
                time.sleep(.2)
        finally:
            if session.process and session.process.poll() is None:
                session.stop()


if __name__ == "__main__":
    main()
