"""Capture the three daily palettes at native sizes with synthetic clients."""
import os
from pathlib import Path
import subprocess as sp
import sys
import time

from nested_session import verify
from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


THEMES = ("dusk", "paper", "viaduct")


def resize(width, height):
    mutate("eval", f'hl.monitor({{output="Review-A",mode="{width}x{height}@60",'
           'position="0x0",scale=1,transform=0})')
    until(lambda: next(m for m in inspect()[0] if m["name"] == "Review-A")["width"] == width,
          f"Review-A did not resize to {width}×{height}")
    check(next(m for m in inspect()[0] if m["name"] == "Review-A")["height"] == height,
          f"Review-A has a wrong height after resizing to {width}×{height}")


def close_apps(processes):
    for process in processes:
        if process.poll() is None:
            process.terminate()
    for process in processes:
        try:
            process.wait(timeout=4)
        except sp.TimeoutExpired:
            process.kill()
            process.wait(timeout=4)
    until(lambda: not read("clients"), "Synthetic applications did not close")


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    pointer = Input(input_binary)
    root = verify()
    repo = Path(os.environ["AH_REVIEW_REPO"])
    prepare()
    for theme in THEMES:
        profile = root / "state" / "after-hours" / ("phase2-appearance-" + theme)
        session = Session(runtime, repo=repo, profile=profile)
        processes = []
        try:
            resize(1366, 768)
            session.start("--theme", theme, "--mode", "everyday")
            session.msg("config-set", "shell.lang", '"es"')
            check(session.msg("config-get", "shell.lang") == "'es'", f"{theme} did not select Spanish")
            check(session.status().get("barVisible") is True, f"{theme} shell did not settle")
            time.sleep(.65)
            check(not inspect()[1], f"{theme} empty desktop unexpectedly contains a client")
            pointer.move(1320, 720, "Review-A")
            capture(evidence / f"desktop-{theme}-1366x768.png", "Review-A")

            processes.extend((launch("kitty", f"{theme.title()} synthetic terminal"),
                              launch("dolphin"), launch("firefox")))
            until(lambda: len(inspect()[1]) == 3, f"{theme} synthetic applications did not all map")
            classes = {client.get("class", "").lower() for client in inspect()[1]}
            check(any("kitty" in name for name in classes)
                  and any("dolphin" in name for name in classes)
                  and any("firefox" in name for name in classes),
                  f"Unexpected {theme} synthetic clients: {classes}")
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
            time.sleep(.55)
            pointer.move(1320, 720, "Review-A")
            capture(evidence / f"apps-{theme}-1366x768.png", "Review-A")
            close_apps(processes)
            processes.clear()

            resize(1920, 1080)
            time.sleep(.6)
            pointer.move(1860, 1000, "Review-A")
            capture(evidence / f"desktop-{theme}-1920x1080.png", "Review-A")
            resize(1366, 768)
            session.stop()
        finally:
            if session.process and session.process.poll() is None:
                session.stop()
            close_apps(processes) if processes else None
    print("PASS Dusk, Paper and Viaduct at 1366×768 and 1920×1080, Spanish shell, and real synthetic Kitty/Dolphin/Firefox")


if __name__ == "__main__":
    main()
