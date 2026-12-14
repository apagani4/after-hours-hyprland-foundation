"""Verify daily entry points from a freshly seeded Viaduct desktop."""
from pathlib import Path
import os
import subprocess as sp
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    exe, binary, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    s = Session(exe)
    inp = Input(binary)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    s.start("--theme", "viaduct")
    guide_id = "after-hours/ambient-instrument:guide_panel"
    # Guide tabs use natural text widths. Keep pointer validation tied to the
    # rendered language instead of reusing English coordinates in Spanish.
    spanish = os.environ.get("LC_MESSAGES", "").lower().startswith("es")
    windows_tab_x = 588 if spanish else 538
    system_tab_x = 676 if spanish else 618
    # Viaduct's navigation group now contains launcher, workspaces and
    # overview; the system group is consequently narrower and Guide begins
    # at this stable interior point rather than the old right edge.
    guide_x = 1250

    def click(x, y):
        inp.move(x, y)
        inp.click()
        time.sleep(.36)

    def shown(panel_id):
        until(lambda: s.status()["activePanelId"] == panel_id, "Expected " + panel_id)

    def guide():
        click(guide_x, 31)
        shown(guide_id)

    def cancel():
        inp.key(1)
        until(lambda: not s.status()["panelOpen"], "Panel did not close with Escape")

    try:
        # Descriptions are read from the actual fixture compositor, including
        # modifiers and named actions. No key is sent to any other compositor.
        mutate("eval", 'hl.bind("ALT + F4", hl.dsp.window.close(), {description="Close the focused window"})')
        mutate("eval", 'hl.bind("SUPER + 2", hl.dsp.focus({workspace=2}), {description="Go to workspace 2"})')
        mutate("eval", 'hl.bind("SUPER + SHIFT + 2", hl.dsp.window.move({workspace=2}),'
               ' {description="Move window to workspace 2"})')
        capture(evidence / "01-desktop.png")
        guide()
        capture(evidence / "02-guide-apps.png")
        click(685, 242)
        capture(evidence / "03-guide-keys.png")
        click(468, 242)
        click(535, 319)
        shown("launcher")
        for code in (33, 23, 19, 18, 33, 24, 45):  # firefox
            inp.key(code)
        time.sleep(.47)
        capture(evidence / "04-launcher-search.png")
        inp.key(28)
        until(lambda: any(c["class"] == "firefox" for c in inspect()[1]), "Launcher did not open the isolated browser")
        guide()
        click(498, 378)
        until(lambda: any(c["class"] == "kitty" for c in inspect()[1]), "Guide did not open Terminal")
        guide()
        click(498, 437)
        until(lambda: any(c["class"] == "org.kde.dolphin" for c in inspect()[1]), "Guide did not open Files")
        capture(evidence / "05-applications.png")
        guide()
        click(system_tab_x, 242)
        capture(evidence / "06-guide-system.png")
        click(493, 319)
        shown("control-center")
        capture(evidence / "07-audio.png")
        cancel()
        guide()
        click(system_tab_x, 242)
        click(493, 378)
        shown("control-center")
        capture(evidence / "08-notifications.png")
        cancel()
        guide()
        click(system_tab_x, 242)
        click(493, 437)
        shown("clipboard")
        cancel()
        guide()
        click(system_tab_x, 242)
        click(493, 496)
        until(lambda: any(c["class"] == "dev.noctalia.Noctalia" for c in inspect()[1]), "Settings did not open")
        window = next(c for c in inspect()[1] if c["class"] == "dev.noctalia.Noctalia")
        capture(evidence / "09-settings.png")
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{window["address"]}"}})', client=window)
        until(lambda: len(inspect()[1]) == 3, "Settings did not close")
        guide()
        click(system_tab_x, 242)
        click(493, 555)
        shown("after-hours/ambient-instrument:theme_picker_panel")
        cancel()
        guide()
        click(windows_tab_x, 242)
        click(501, 319)
        shown("after-hours/ambient-instrument:spatial_overview")
        capture(evidence / "10-overview.png")
        cancel()
        check({c["class"] for c in inspect()[1]} == {"kitty", "firefox", "org.kde.dolphin"}, "Unexpected application")
        print("PASS Guide, shortcuts, launcher search, Terminal, Files, Audio, Notifications, Clipboard, Settings, Studio and Overview")
    finally:
        s.stop()


if __name__ == "__main__":
    main()
