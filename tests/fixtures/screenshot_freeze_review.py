"""Verify Noctalia's native screenshot-region freeze over a changing client."""
from pathlib import Path
import os
import subprocess as sp
import sys
import time

from PIL import Image, ImageChops

from review import Input, capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def screenshot_fallback_tools(root):
    tools = root / "screenshot-helper-tools"
    tools.mkdir(exist_ok=True)
    (tools / "slurp").write_text(
        '#!/bin/sh\n'
        'printf called > "$AH_REVIEW_SLURP_MARKER"\n'
        'if [ "${AH_REVIEW_SLURP_CANCEL:-0}" = 1 ]; then exit 1; fi\n'
        'printf "10,20 80x60\\n"\n')
    (tools / "grim").write_text(
        '#!/bin/sh\n'
        'printf "%s\\n" "$*" > "$AH_REVIEW_GRIM_MARKER"\n'
        'printf synthetic-image-payload\n')
    (tools / "wl-copy").write_text(
        '#!/bin/sh\ncat > "$AH_REVIEW_CLIPBOARD_MARKER"\n')
    for binary in tools.iterdir():
        binary.chmod(0o700)
    return tools


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    displays = outputs((1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    pointer = Input(input_binary)
    review_root = Path(os.environ["AH_REVIEW_RUNTIME"])
    fallback_tools = screenshot_fallback_tools(review_root)
    helper = session.repo / "scripts/after-hours-screenshot.sh"
    helper_markers = {
        "slurp": review_root / "fallback-slurp-called",
        "grim": review_root / "fallback-grim-called",
        "clipboard": review_root / "fallback-clipboard-payload",
    }
    session.start("--theme", "viaduct")
    try:
        pointer.move(450, 320, "Review-A")
        check(displays[0]["x"] == -1920 and displays[1]["x"] == 0,
              "The two-output freeze test lost its negative-origin output")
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
        pointer.key(1)
        until(lambda: not any(layer["namespace"] == "noctalia-screenshot-region"
                              for level in inspect()[2]["Review-A"]["levels"].values() for layer in level),
              "Escape did not cancel the first screenshot-region request")

        active_env = {**os.environ, "PATH": str(fallback_tools) + os.pathsep + os.environ["PATH"],
                      "AH_REVIEW_SLURP_MARKER": str(helper_markers["slurp"]),
                      "AH_REVIEW_GRIM_MARKER": str(helper_markers["grim"]),
                      "AH_REVIEW_CLIPBOARD_MARKER": str(helper_markers["clipboard"])}
        active = sp.run(["sh", str(helper)], env=active_env, text=True, capture_output=True, timeout=8)
        check(active.returncode == 0, f"Active screenshot helper failed: {active.stderr or active.stdout}")
        until(lambda: any(layer["namespace"] == "noctalia-screenshot-region"
                          for level in inspect()[2]["Review-A"]["levels"].values() for layer in level),
              "Active screenshot helper did not open Noctalia's region selector")
        pointer.key(1)
        until(lambda: not any(layer["namespace"] == "noctalia-screenshot-region"
                              for level in inspect()[2]["Review-A"]["levels"].values() for layer in level),
              "Escape did not cancel Noctalia's region selector")
        check(not any(path.exists() for path in helper_markers.values()),
              "Escape cancellation unexpectedly fell through to slurp/grim")
        print("PASS /bin/sh helper resolves nested Noctalia, and Escape cancellation does not trigger fallback")

        session.stop()
        cancelled_env = {**active_env, "AH_REVIEW_SLURP_CANCEL": "1"}
        cancelled = sp.run(["sh", str(helper)], env=cancelled_env, text=True,
                           capture_output=True, timeout=8)
        check(cancelled.returncode == 0 and helper_markers["slurp"].is_file()
              and not helper_markers["grim"].exists() and not helper_markers["clipboard"].exists(),
              "Stopped-session Escape in slurp did not exit quietly before grim/wl-copy")
        helper_markers["slurp"].unlink()

        fallback = sp.run(["sh", str(helper)], env=active_env, text=True,
                          capture_output=True, timeout=8)
        check(fallback.returncode == 0 and helper_markers["slurp"].is_file()
              and helper_markers["grim"].read_text().strip() == "-g 10,20 80x60 -"
              and helper_markers["clipboard"].read_bytes() == b"synthetic-image-payload",
              f"Stopped-session screenshot fallback failed: {fallback.stderr or fallback.stdout}")
        print("PASS stopped-session fallback runs slurp → grim → wl-copy; Escape is a quiet cancellation")
    finally:
        try:
            if session.process and session.process.poll() is None:
                # Escape is deliberately sent only through the private review
                # input fixture to cancel the region selection.
                pointer.key(1)
                time.sleep(.2)
        finally:
            if session.process and session.process.poll() is None:
                session.stop()


if __name__ == "__main__":
    main()
