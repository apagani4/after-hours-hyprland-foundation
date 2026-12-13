"""Review basic and advanced Settings while the real window is tiled."""
from pathlib import Path
import sys
import time
import tomllib

from review import Input, capture, check, inspect, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence, variant = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    s = Session(release)
    keys = Input(input_tool)
    s.start("--theme", "paper")

    def click(x, y, window):
        keys.move(x, y)
        keys.click(client=window)

    def advanced():
        return s.msg("config-get", "shell.settings_show_advanced")

    try:
        s.msg("config-set", "shell.lang", '"es"')
        launch("kitty", "Archive")
        until(lambda: len(inspect()[1]) == 1, "The isolated terminal did not open")
        s.msg("settings-open", "bar")
        until(lambda: any(w["class"] == "dev.noctalia.Noctalia" for w in inspect()[1]), "Settings did not open")
        window = next(w for w in inspect()[1] if w["class"] == "dev.noctalia.Noctalia")
        check(window["size"][0] < 720, "Settings must be tiled for this review")
        time.sleep(.65)
        if variant == "baseline":
            check(advanced() == "true", "Expected advanced options in upstream baseline")
            capture(evidence / "01-ajustes-v10.png")
            return
        check(advanced() == "false", "Basic Settings is not the default")
        capture(evidence / "02-ajustes-basicos.png")
        # Narrow toolbar on the right tile. Use a fresh region at each state.
        click(1091, 150, window)
        until(lambda: advanced() == "true", "Advanced setting did not change")
        time.sleep(.4)
        capture(evidence / "03-ajustes-avanzados.png")
        s.msg("settings-close")
        until(lambda: len(inspect()[1]) == 1, "Settings window did not close")
    finally:
        s.stop()
    s.start(register=False)
    try:
        check(advanced() == "true", "Explicit advanced preference was lost on restart")
        check(tomllib.loads(s.settings.read_text())["shell"]["settings_show_advanced"], "Override was not persisted")
    finally:
        s.stop()
    print("PASS basic by default, advanced switch via pointer, saved preference survives restart")


if __name__ == "__main__":
    main()
