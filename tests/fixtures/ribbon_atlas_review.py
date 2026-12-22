"""Review real widget and panel rectangles on the same isolated output."""
import os
from pathlib import Path
import subprocess as sp
import sys
import time

from review import capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session


def main():
    runtime, directory = sys.argv[1:]
    evidence = Path(directory)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1920, 1080, 1, 0, 0, 0))
    prepare()
    os.environ["AFTER_HOURS_SEED_SYSTEM_ATLAS"] = "1"
    session = Session(runtime)
    session.start("--theme", "dusk")
    player = None
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.msg("config-set", "desktop_widgets.widget.after_hours_system_atlas.cx", "1610")
        inspect()
        player = sp.Popen([sys.executable, "tests/fixtures/mpris_demo_publisher.py",
                           "--title", "Nos infiltramos en una crónica nocturna junto al mar y sus estaciones"])
        time.sleep(2)
        check(str(session.panel("media_ribbon")).endswith(":media_ribbon"), "Media Ribbon did not open")
        capture(evidence / "media-ribbon-system-atlas.png")
        print("PASS captured Media Ribbon and the right-side System Atlas seed")
    finally:
        if player is not None:
            player.terminate()
            player.wait(timeout=5)
        session.stop()


if __name__ == "__main__":
    main()
