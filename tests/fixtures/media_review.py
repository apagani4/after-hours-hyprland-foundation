"""Test transport and local artwork with an isolated MPRIS bus."""
import os
from pathlib import Path
import shutil
import subprocess as sp
import sys
import time

from PIL import Image, ImageChops

from review import Input, capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence, *options = sys.argv[1:]
    theme = options[0] if options else "viaduct"
    if theme not in ("viaduct", "paper", "dusk"):
        raise RuntimeError("Unexpected theme")
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    s = Session(release)
    keys = Input(input_tool)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    s.start("--theme", theme)
    procs = []
    original = s.repo / "assets/backgrounds/noctalia-creative/ambient-instrument-night-transit.svg"
    art = s.root / "work/Cover with spaces.svg"
    shutil.copyfile(original, art)
    broken = s.root / "work/Invalid cover.svg"
    broken.write_text("invalid image\n")

    def publisher(*args):
        inspect()
        with (s.root / "mpris.log").open("ab") as log:
            proc = sp.Popen([sys.executable, "tests/fixtures/mpris_demo_publisher.py", *args], stdout=log, stderr=log)
        procs.append(proc)
        return proc

    def players():
        inspect()
        return sp.run(["playerctl", "-l"], text=True, capture_output=True, timeout=5).stdout.splitlines()

    def control(action, player="after_hours_demo"):
        inspect()
        return sp.check_output(["playerctl", "--player", player, *action], text=True, timeout=5).strip()

    def click(x, y):
        keys.move(x, y)
        keys.click()
        time.sleep(.46)

    try:
        primary = publisher("--art", art)
        until(lambda: "after_hours_demo" in players(), "MPRIS player did not appear")
        time.sleep(.55)
        click(719, 28)
        check(str(s.status()["activePanelId"]).endswith(":media_ribbon"), "Media group did not open ribbon")
        start = evidence / "01-ribbon-playing.png"
        capture(start)
        until(lambda: float(control(("position",))) >= 3, "Playback position did not advance")
        later = evidence / "02-ribbon-position.png"
        capture(later)
        bounds = (965, 187, 1031, 206)
        first = Image.open(start).convert("RGB").crop(bounds)
        last = Image.open(later).convert("RGB").crop(bounds)
        check(ImageChops.difference(first, last).getbbox(), "Ribbon position label did not update")
        click(594, 231)
        until(lambda: control(("status",)) == "Paused", "Pause control did not reach player")
        capture(evidence / "03-ribbon-paused.png")
        click(637, 231)
        until(lambda: control(("metadata", "xesam:title")).startswith("Warm Signal"), "Next did not reach player")
        capture(evidence / "04-ribbon-long-title.png")
        secondary = publisher("--art", broken, "--secondary", "--read-only", "--unknown-length",
                              "--identity", "Read-only test player")
        until(lambda: "after_hours_demo_second" in players(), "Second player did not appear")
        # Noctalia's native selection chooses the remaining player.
        primary.terminate()
        primary.wait(timeout=5)
        until(lambda: players() == ["after_hours_demo_second"], "The first player remained present")
        time.sleep(1.3)
        capture(evidence / "05-ribbon-fallback-no-transport.png")
        secondary.terminate()
        secondary.wait(timeout=5)
        until(lambda: not players(), "Players remained on private bus")
        time.sleep(1.3)
        capture(evidence / "06-ribbon-no-player.png")
        incomplete = publisher("--incomplete", "--unknown-length")
        until(lambda: "after_hours_demo" in players(), "Incomplete player did not connect")
        time.sleep(1.3)
        capture(evidence / "07-incomplete-metadata.png")
        incomplete.terminate()
        incomplete.wait(timeout=5)
        keys.key(1)
        until(lambda: not s.status()["panelOpen"], "Media Ribbon did not dismiss")
        print("PASS Media Ribbon group click, encoded artwork, changing position, pause, next, read-only and empty states")
    finally:
        for proc in procs:
            if proc.poll() is None:
                proc.terminate()
                proc.wait(timeout=5)
        s.stop()


if __name__ == "__main__":
    main()
