"""Review composition state and geometry on isolated synthetic output sizes."""
import json
from pathlib import Path
import sys
import time
import tomllib

from review import Input, capture, check, inspect, outputs
from review_session import Session
from spatial_review import until


def main():
    runtime, input_tool, evidence_root, width, height, *theme_arg = sys.argv[1:]
    width, height = int(width), int(height)
    theme = theme_arg[0] if theme_arg else "dusk"
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((width, height, 1, 0, 0, 0))
    session = Session(runtime)
    pointer = Input(input_tool)

    def widgets():
        return tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]

    def effective_widgets(value):
        return {key: {**{field: item for field, item in row.items() if field != "enabled"},
                      "enabled": row.get("enabled", True)}
                for key, row in value.items()}

    def panel():
        monitors, _, layers = inspect()
        monitor = next(item for item in monitors if item["name"] == "Review-A")
        matches = [item for level in layers["Review-A"]["levels"].values() for item in level
                   if item.get("namespace") == "noctalia-panel"]
        check(len(matches) == 1, "Expected one live composition panel")
        layer = matches[0]
        inset = 14  # The Wayland layer includes Noctalia's shadow margin.
        visible = (layer["x"] + inset, layer["y"] + inset,
                   layer["w"] - 2 * inset, layer["h"] - 2 * inset)
        check(visible[0] >= 0 and visible[1] >= 0
              and visible[0] + visible[2] <= monitor["width"]
              and visible[1] + visible[3] <= monitor["height"],
              f"Composition layer is outside {width}x{height}: {layer}")
        return layer

    def click_panel(x_ratio, y_ratio):
        layer = panel()
        inset = 14
        x = int(layer["x"] + inset + max(1, layer["w"] - 2 * inset) * x_ratio)
        y = int(layer["y"] + inset + max(1, layer["h"] - 2 * inset) * y_ratio)
        pointer.move(x, y)
        pointer.click()
        time.sleep(.2)

    def click_minimal():
        layer = panel()
        inset = 14
        x = int(layer["x"] + inset + max(1, layer["w"] - 2 * inset) * .27)
        y = int(layer["y"] + inset + 304)
        pointer.move(x, y)
        pointer.click()
        time.sleep(.2)

    session.start("--theme", theme, "--mode", "everyday")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        original = widgets()
        session.panel("desktop_compositions")
        panel()
        capture(evidence / f"{width}x{height}-applied-no-draft.png")
        click_minimal()
        check(widgets() == original, "Selecting Minimal changed native settings before Apply")
        capture(evidence / f"{width}x{height}-draft-minimal.png")
        click_panel(.91, .92)
        until(lambda: all(widgets()[key].get("enabled", True) is False
                          for key, value in original.items()
                          if value["type"] in ("calendar", "media_player")),
              "Minimal did not apply to existing calendar and media widgets")
        check(len(widgets()) == len(original), "Applying a preset created a widget")
        check(not any(path.name == "desktop-compositions.json"
                      for path in session.state.rglob("desktop-compositions.json")),
              "Composition created a second persisted layout store")
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"), "Escape did not close applied composition")
        time.sleep(.7)
        capture(evidence / f"{width}x{height}-applied-minimal.png")

        session.panel("desktop_compositions")
        click_panel(.13, .92)
        until(lambda: effective_widgets(widgets()) == effective_widgets(original),
              "Undo did not restore effective native settings")
        capture(evidence / f"{width}x{height}-undo-restored.png")
        if (width, height) == (931, 511):
            pointer.key(1)
            until(lambda: not session.status().get("panelOpen"), "Composition panel did not close")
            widget_id = next(key for key, value in original.items() if value["type"] == "calendar")
            setting = f"desktop_widgets.widget.{widget_id}.enabled"
            session.msg("config-set", setting, "false")
            journal = (session.state / "state/noctalia/plugins/data/after-hours/ambient-instrument"
                       / "desktop-composition-transaction.json")
            transaction = {"version": 1, "phase": "applying", "steps": [
                {"path": setting, "before": True, "after": False},
            ]}
            # Valid JSON at a size the writer accepts and the old reader rejected.
            journal.write_text(json.dumps(transaction).ljust(40 * 1024))
            session.panel("desktop_compositions")
            until(lambda: widgets()[widget_id].get("enabled", True) and not journal.exists(),
                  "An interrupted composition with a 40 KiB journal did not recover")
            capture(evidence / "931x511-interrupted-journal-recovered.png")
        print(f"PASS compositions {width}x{height}: panel within output, applied/draft/missing/undo states verified")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
