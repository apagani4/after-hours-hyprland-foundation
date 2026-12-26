"""Verify per-process terminal colors on the real isolated desktop."""
import os
from pathlib import Path
import subprocess as sp
import sys
import time

from PIL import Image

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
    s.start("--theme", "viaduct", "--app-colors")
    s.msg("config-set", "shell.lang", '"es"')
    check(s.msg("config-get", "shell.lang") == "'es'",
          "Application color review did not select Spanish")
    time.sleep(.65)

    def click(x, y):
        keys.move(x, y)
        keys.click()
        time.sleep(.43)

    def launch_guide():
        # Match the current Viaduct bar geometry used by everyday_review.py;
        # the previous edge coordinate landed in the session/dead-zone group.
        click(1250, 31)
        until(lambda: str(s.status()["activePanelId"]).endswith(":guide_panel"), "Guide did not open")
        click(498, 378)
        until(lambda: not s.status()["panelOpen"], "Guide remained over terminal")

    def read_at(path, client):
        x, y = client["at"]
        w, h = client["size"]
        return Image.open(path).convert("RGB").getpixel((x + w - 42, y + h - 42))

    try:
        launch_guide()
        until(lambda: len(inspect()[1]) == 1, "The dark terminal did not open")
        first = inspect()[1][0]["pid"]
        s.msg("theme-mode-set", "light")
        s.msg("color-scheme-set", "custom", "Paper")
        time.sleep(.6)
        launch_guide()
        until(lambda: len(inspect()[1]) == 2, "The second terminal did not open")
        path = evidence / "01-kitty-light-and-dark.png"
        keys.move(1320, 720)
        capture(path)
        clients = inspect()[1]
        dark = next(c for c in clients if c["pid"] == first)
        light = next(c for c in clients if c["pid"] != first)
        check(max(read_at(path, dark)) < 60 and min(read_at(path, light)) > 200,
              "Terminal backgrounds did not come from both palettes")
        inspect()
        helper = s.repo / "scripts/noctalia-terminal.py"
        env = {**os.environ, "NOCTALIA_CONFIG_HOME": str(s.state / "config"),
               "PATH": str(s.runtime.parent) + os.pathsep + os.environ["PATH"]}
        sp.run([sys.executable, helper, "alacritty"], env=env, check=True, timeout=5)
        until(lambda: any(c["class"] == "Alacritty" for c in inspect()[1]), "Alacritty did not open")
        path = evidence / "02-alacritty-light.png"
        keys.move(1320, 720)
        capture(path)
        alacritty = next(c for c in inspect()[1] if c["class"] == "Alacritty")
        check(min(read_at(path, alacritty)) > 200, "Alacritty did not use Paper")
        print("PASS Kitty dark retains its colors, new Kitty and Alacritty take Paper light")
    finally:
        s.stop()


if __name__ == "__main__":
    main()
