"""Compare a voluntary launcher dock click without fullscreen on both outputs."""
from pathlib import Path
import os
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_tool, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    displays = outputs((1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0))
    check([m["name"] for m in displays] == ["Review-A", "Review-B"], "Unexpected output order")
    prepare()
    pointer = Input(input_tool)
    session = Session(runtime, repo=Path(os.environ["AH_REVIEW_REPO"]))
    session.start("--theme", "viaduct", "--super-launcher")
    try:
        check(not inspect()[1], "Normal control unexpectedly has a client")
        marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "synthetic-kitty-launch-requested"
        for output in ("Review-A", "Review-B"):
            marker.unlink(missing_ok=True)
            pointer.move(500, 300, output)
            pointer.key(125)
            until(lambda: session.status().get("activePanelId") == "launcher",
                  f"Launcher did not open on {output}")
            pointer.move(500, 300, output)
            # With no running review client the dock has four icons, so the
            # Kitty center is 924. Fullscreen fixtures add the fifth running
            # app and use 888 instead.
            pointer.move(924, 1030, output)
            time.sleep(.45)
            capture(evidence / f"{output.lower()}-hover.png", output)
            pointer.click(allow_hover_redraw=True)
            time.sleep(.8)
            clients = inspect()[1]
            print("A13_NORMAL_OUTPUT_CONTROL", {
                "output": output,
                "kitty_marker": marker.exists(),
                "panel_open": session.status().get("panelOpen"),
                "clients": [{key: c.get(key) for key in ("class", "title", "address", "pid")} for c in clients],
            })
            check(marker.exists(), f"Normal dock click did not launch Kitty on {output}")
            expected_xdg = [f"XDG_{key}={os.environ[f'XDG_{key}']}" for key in (
                "CONFIG_HOME", "STATE_HOME", "DATA_HOME", "CACHE_HOME", "DATA_DIRS")]
            expected_xdg.append("AFTER_HOURS_APP_XDG_CONFIG_HOME=<unset>")
            observed_xdg = marker.read_text().splitlines()
            check(observed_xdg == expected_xdg,
                  f"Dock-launched Kitty inherited private XDG roots on {output}: {observed_xdg}")
            check(not session.status().get("panelOpen"), f"Normal dock click did not close launcher on {output}")
            for client in clients:
                if (client.get("class") or "").lower() == "kitty":
                    mutate("eval", f'hl.dispatch(hl.dsp.window.close({{window="address:{client["address"]}"}}))',
                           client=client)
            if session.status().get("panelOpen"):
                pointer.key(1)
                until(lambda: not session.status().get("panelOpen"), f"Could not close launcher on {output}")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
