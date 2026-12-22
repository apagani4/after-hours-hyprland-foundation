"""Capture the first-use Guide pages in an isolated Spanish desktop."""
from pathlib import Path
import os
import sys
import time

from PIL import Image

from review import Input, capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session


def main():
    runtime, input_tool, evidence_root = sys.argv[1:]
    os.environ["LANG"] = "es_ES.UTF-8"
    os.environ["LC_ALL"] = "es_ES.UTF-8"
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    pointer = Input(input_tool)
    session.start("--theme", "viaduct", "--mode", "everyday")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.panel("guide_panel")
        inspect()
        applications = evidence / "guide-applications.png"
        capture(applications)
        # Freshly measured from the centered 560×484 Guide at 1366×768.
        pointer.move(676, 243)
        pointer.click()
        time.sleep(.45)
        check(str(session.status().get("activePanelId", "")).endswith(":guide_panel"),
              "Guide closed while opening the desktop page")
        first_use = evidence / "guide-first-use.png"
        capture(first_use)
        before = Image.open(applications).convert("RGB").getpixel((676, 243))
        after = Image.open(first_use).convert("RGB").getpixel((676, 243))
        check(sum(abs(a - b) for a, b in zip(before, after)) > 40,
              "The desktop page tab did not become selected")
        print("PASS Guide opens in Spanish and remains available on the first-use desktop page")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
