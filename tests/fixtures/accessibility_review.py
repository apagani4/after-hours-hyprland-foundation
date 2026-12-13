"""Capture actual translated controls at a small logical resolution."""
import os
from pathlib import Path
import sys
import time

from PIL import Image, ImageChops

from review import Input, capture, check, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((960, 540, 1, 0, 0, 0))
    prepare()
    os.environ["LC_MESSAGES"] = "es_ES.UTF-8"
    s = Session(release)
    keys = Input(input_tool)
    s.start("--theme", "viaduct")
    try:
        s.msg("config-set", "shell.animation.enabled", "false")
        s.msg("config-set", "accessibility.high_contrast", "true")
        s.msg("config-set", "accessibility.font_scale", "1.15")
        s.panel("guide_panel")
        keys.move(304, 90)
        keys.click()
        time.sleep(.26)
        one = evidence / "01-guide-es-high-contrast.png"
        two = evidence / "02-guide-keyboard-focus.png"
        capture(one)
        keys.key(15)  # Tab goes through the native focus chain.
        time.sleep(.36)
        capture(two)
        first = Image.open(one).convert("RGB").crop((206, 50, 755, 485))
        second = Image.open(two).convert("RGB").crop((206, 50, 755, 485))
        check(ImageChops.difference(first, second).getbbox(), "No visible keyboard state")
        keys.key(1)
        until(lambda: not s.status()["panelOpen"], "Escape did not dismiss Guide")
        log = (s.state / "noctalia.log").read_text()
        check("language: es" in log, "Spanish did not load")
        check(s.msg("config-get", "shell.animation.enabled") == "false", "Reduced motion override not applied")
        print("PASS Spanish at 960×540, 115% text, high contrast, visible Tab focus and Escape")
    finally:
        s.stop()


if __name__ == "__main__":
    main()
