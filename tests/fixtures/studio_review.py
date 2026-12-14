"""Verify the compact Studio layout and a real interrupted Apply."""
import os
from pathlib import Path
import signal
import sys
import time
import tomllib

from review import Input, capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    s = Session(release)
    inp = Input(input_tool)
    outputs((931, 511, 1, 0, 0, 0))
    prepare()
    # Pause the second atomic intent write, after the first native setting is
    # already committed. This interceptor is inherited only by isolated apps.
    marker = s.root / "studio-before-second-step"
    gate = s.root / "studio-test-gate"
    gate.write_text("armed\n")
    wrapper = s.root / "bin/mv"
    wrapper.write_text("""#!/bin/sh
case "$*" in
    *studio-transaction.json.new*)
        if test -f "$AH_REVIEW_RUNTIME/studio-test-gate" &&
            /usr/bin/jq -e '.phase == "applying" and .count == 2' "$3" >/dev/null 2>&1; then
            touch "$AH_REVIEW_RUNTIME/studio-before-second-step"
            sleep 8
            exit 1
        fi
        ;;
esac
exec /usr/bin/mv "$@"
""")
    wrapper.chmod(0o700)

    def click(x, y):
        inp.move(x, y)
        inp.click()
        time.sleep(.39)

    def pair():
        return (s.msg("config-get", "theme.mode"), s.msg("config-get", "theme.custom_palette"))

    def open_studio():
        check(s.panel("theme_picker_panel") == "after-hours/ambient-instrument:theme_picker_panel", "Studio did not open")

    s.start("--theme", "viaduct")
    original = tomllib.loads(s.settings.read_text())
    try:
        baseline = pair()
        s.msg("config-set", "dock.pinned", '["kitty", "org.kde.dolphin"]')
        open_studio()
        capture(evidence / "01-studio-compact.png")
        # The visual tile is intentionally taller than the old text row; keep
        # the pointer target on the centre of Paper rather than reusing the
        # pre-polish coordinate for Observatory.
        click(280, 394)  # Paper card on the Colors page.
        capture(evidence / "02-studio-draft.png")
        click(626, 456)
        until(marker.exists, "Did not reach the interruption point")
        check(pair() == ("'light'", "'Viaduct'"), "Expected the first change only")
        inspect()
        os.kill(s.pid(), signal.SIGKILL)
        check(s.process.wait(timeout=15) != 0, "Runtime interruption not detected")
        gate.unlink()
        s.start(register=False)
        check(pair() == ("'light'", "'Viaduct'"), "Partial state not persisted")
        open_studio()
        capture(evidence / "03-studio-recovery.png")
        # Dispatch a documented plugin IPC button equivalent. The new
        # appearance chooser and Apply above are actual pointer input.
        s.msg("plugin", "after-hours/ambient-instrument:theme_picker_panel", "all", "undo")
        until(lambda: pair() == baseline, "Recovery did not restore the previous palette and mode")
        check(tomllib.loads(s.settings.read_text())["dock"]["pinned"] == ["kitty", "org.kde.dolphin"], "Favorites changed")
        check(tomllib.loads(s.settings.read_text())["desktop_widgets"] == original["desktop_widgets"], "Widgets changed")
        time.sleep(.65)
        capture(evidence / "04-studio-restored.png")
        print("PASS Studio at 931×511, pointer draft/apply, interrupted second step, restart, recovery, pins and widgets")
    finally:
        if s.process and s.process.poll() is None:
            s.stop()


if __name__ == "__main__":
    main()
