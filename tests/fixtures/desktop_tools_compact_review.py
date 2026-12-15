"""Check Control Center and composition surfaces on a short logical output."""
from pathlib import Path
import sys
import time

from review import Input, capture, check, inspect, outputs
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((931, 511, 1, 0, 0, 0))
    session = Session(runtime)
    pointer = Input(input_binary)
    session.start("--theme", "paper", "--mode", "everyday")
    try:
        monitor = inspect()[0][0]
        check((monitor["width"], monitor["height"], monitor["scale"]) == (931, 511, 1),
              "The short logical output was not applied")
        session.msg("panel-toggle", "control-center")
        until(lambda: session.status().get("activePanelId") == "control-center",
              "Control Center did not open on the short output")
        # The native Home page can display host account data. Check it without
        # preserving pixels, then close it before capturing any After Hours UI.
        session.msg("panel-toggle", "control-center")
        until(lambda: not session.status().get("panelOpen"),
              "Control Center did not close on the short output")
        session.panel("desktop_tools_panel")
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:desktop_tools_panel",
              "Desktop tools did not open on the short output")
        time.sleep(.35)
        capture(evidence / "02-desktop-tools-931x511.png")
        # Freshly reviewed capture at 931x511 places the first row's action
        # at (682, 190); this is tied to the current panel geometry, not the
        # stale pre-mode-row coordinate used by the prior UI.
        pointer.move(682, 190)
        pointer.click()
        until(lambda: any(layer["namespace"] == "noctalia-desktop-widgets-editor"
                          for output in inspect()[2].values()
                          for level in output["levels"].values() for layer in level),
              "The native widget editor did not open from the compact tools panel")
        pointer.key(1)
        until(lambda: not any(layer["namespace"] == "noctalia-desktop-widgets-editor"
                              for output in inspect()[2].values()
                              for level in output["levels"].values() for layer in level),
              "Escape did not close the native widget editor on the short output")
        session.panel("desktop_compositions")
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:desktop_compositions",
              "Compositions did not open on the short output")
        time.sleep(.35)
        capture(evidence / "03-compositions-931x511.png")
        check(session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:desktop_compositions",
              "The composition panel closed unexpectedly on the short output")
        pointer.scroll(450, 260, 120)
        time.sleep(.4)
        capture(evidence / "04-compositions-scrolled-931x511.png")
        logs = "\n".join(path.read_text(errors="replace") for path in (
            session.state / "noctalia.log", session.state / "cache/noctalia/noctalia.log"))
        check("plugin after-hours/ambient-instrument:desktop_tools_panel: call to 'chunk' failed" not in logs
              and "plugin after-hours/ambient-instrument:desktop_compositions: call to 'chunk' failed" not in logs,
              "A desktop tools panel failed to render on the short output")
        print("PASS Control Center open/close, Desktop tools, native editor via pointer/Escape and compositions on one 931x511 logical output")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
