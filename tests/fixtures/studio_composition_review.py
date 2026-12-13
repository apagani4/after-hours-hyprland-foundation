"""Apply a three-category composition without replacing user preferences."""
from pathlib import Path
import sys
import time
import tomllib

from review import Input, capture, inspect, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    s = Session(release)
    keys = Input(input_tool)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    s.start("--theme", "viaduct", "--app-colors")

    def click(x, y):
        keys.move(x, y)
        keys.click()
        time.sleep(.45)

    try:
        s.msg("config-set", "dock.pinned", '["kitty", "org.kde.dolphin", "firefox"]')
        initial = tomllib.loads(s.settings.read_text())
        s.panel("theme_picker_panel")
        click(484, 422)
        click(574, 275)
        click(505, 383)
        click(686, 275)
        click(503, 383)
        click(787, 275)
        capture(evidence / "01-review-draft.png")
        click(852, 600)

        def applied():
            settings = tomllib.loads(s.settings.read_text())
            return settings["theme"].get("custom_palette") == "Paper" and settings["dock"].get("position") == "left"

        until(applied, "Paper, Observatory and Left dock were not applied")
        time.sleep(1.0)
        settings = tomllib.loads(s.settings.read_text())
        assert settings["theme"]["mode"] == "light"
        assert settings["wallpaper"]["monitors"]["Review-A"]["path"].endswith("observatory-single.jpg")
        assert settings["dock"]["pinned"] == initial["dock"]["pinned"]
        assert settings["desktop_widgets"] == initial["desktop_widgets"]
        capture(evidence / "02-applied.png")
        keys.key(1)
        until(lambda: not s.status()["panelOpen"], "Studio did not close")
        capture(evidence / "03-custom-desktop.png")
        for n, app in enumerate(("firefox", "dolphin", "kate"), 1):
            launch(app)
            until(lambda: len(inspect()[1]) == n, "App missing in customized desktop")
        capture(evidence / "04-custom-applications.png")
        print("PASS composed palette, wallpaper and dock, user pins/widgets kept")
    finally:
        s.stop()


if __name__ == "__main__":
    main()
