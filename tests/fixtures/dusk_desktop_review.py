"""Review the Dusk appearance with real isolated applications at two geometries."""
from pathlib import Path
import sys
import time

from review import capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, evidence_root, geometry = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    if geometry == "1366":
        outputs((1366, 768, 1, 0, 0, 0))
        targets = ("Review-A",)
        capture_prefix = "1366"
    elif geometry == "1920-dual":
        monitors = outputs((1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0))
        check(monitors[0]["x"] == -1920 and monitors[1]["x"] == 0,
              "Dusk review lost the negative-origin output")
        targets = ("Review-A", "Review-B")
        capture_prefix = "1920-dual"
    else:
        raise RuntimeError("Unexpected Dusk review geometry")
    prepare()
    session = Session(runtime)
    processes = []
    session.start("--theme", "dusk", "--mode", "everyday")
    try:
        check(session.msg("config-get", "theme.mode") == "'dark'", "Dusk did not select dark mode")
        check(session.msg("config-get", "theme.custom_palette") == "'Dusk'", "Dusk palette did not load")
        session.msg("config-set", "shell.lang", '"es"')
        if geometry == "1920-dual":
            mutate("dispatch", 'hl.dsp.focus({ monitor = "Review-A" })')
        until(lambda: session.status().get("barVisible") is True, "Dusk shell did not settle")
        time.sleep(.65)
        check(not inspect()[1], "Dusk empty desktop unexpectedly contains a client")
        for target in targets:
            capture(evidence / f"01-dusk-empty-{capture_prefix}-{target}.png", target)
        processes.extend((
            launch("kitty", "Dusk synthetic terminal", "--config", "/work/dusk-kitty.conf"),
            launch("dolphin"),
            launch("firefox"),
        ))
        until(lambda: len(inspect()[1]) == 3, "Dusk Kitty, Dolphin and Firefox did not all map")
        time.sleep(1.2)
        clients = inspect()[1]
        classes = {client.get("class", "").lower() for client in clients}
        check(any("kitty" in item for item in classes)
              and any("dolphin" in item for item in classes)
              and any("firefox" in item for item in classes),
              f"Expected three actual synthetic applications, got {classes}")
        for target in targets:
            capture(evidence / f"02-dusk-synthetic-apps-{capture_prefix}-{target}.png", target)
        session.panel("theme_picker_panel")
        time.sleep(.5)
        capture(evidence / "03-dusk-studio-applied.png", "Review-A")
        print(f"PASS Dusk dark palette and real Kitty/Dolphin/Firefox at {geometry}")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()
        for process in processes:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=5)


if __name__ == "__main__":
    main()
