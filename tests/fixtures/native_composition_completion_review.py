"""Complete native-widget-guided composition setup in isolated Hyprland."""
from pathlib import Path
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_tool, evidence_root, *requested_size = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    width, height = (map(int, requested_size) if requested_size else (1366, 768))
    outputs((width, height, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    pointer = Input(input_tool)
    publisher = None

    def widgets():
        return tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]

    def editing():
        return any(layer["namespace"] == "noctalia-desktop-widgets-editor"
                   for output in inspect()[2].values()
                   for level in output["levels"].values() for layer in level)

    def click(x, y):
        pointer.move(x, y)
        pointer.click()
        time.sleep(.25)

    def layer_point(namespace, x_ratio, y_ratio):
        monitors, _, layers = inspect()
        monitor = next(item for item in monitors if item["name"] == "Review-A")
        matches = [layer for level in layers["Review-A"]["levels"].values() for layer in level
                   if layer.get("namespace") == namespace]
        check(len(matches) == 1, f"Expected one live {namespace} layer")
        layer = matches[0]
        check(layer["x"] >= 0 and layer["y"] >= 0
              and layer["x"] + layer["w"] <= monitor["width"]
              and layer["y"] + layer["h"] <= monitor["height"],
              f"Composition panel is clipped at {width}x{height}: {layer}")
        inset = 14  # Noctalia's panel layer includes its shadow margin.
        content_width = max(1, layer["w"] - inset * 2)
        content_height = max(1, layer["h"] - inset * 2)
        point = (int(layer["x"] + inset + content_width * x_ratio),
                 int(layer["y"] + inset + content_height * y_ratio))
        return point

    def panel_point(x_ratio, y_ratio):
        return layer_point("noctalia-panel", x_ratio, y_ratio)

    def panel_click(x_ratio, y_ratio):
        click(*panel_point(x_ratio, y_ratio))

    def recipe_click(recipe):
        layout = {"minimal": (0, 0), "everyday": (0, 1), "ambient": (1, 0),
                  "system": (1, 1), "study": (2, 0)}
        row, column = layout[recipe]
        extra_rows = max(0, len(widgets()) - 2)
        base = (.447, .587, .727)[row]
        growth = (.0794, .053, .054)[row]
        y_ratio = base + extra_rows * growth
        panel_click(.27 if column == 0 else .72, y_ratio)

    def scroll_to_top():
        sx, sy = panel_point(.55, .60)
        for _ in range(5):
            pointer.scroll(sx, sy, -900)

    def add_missing_via_editor(recipe, role):
        session.panel("desktop_compositions")
        scroll_to_top()
        recipe_click(recipe)
        capture(evidence / f"{role}-selected-draft.png")
        for _ in range(5):
            sx, sy = panel_point(.55, .66)
            pointer.scroll(sx, sy, 900)
            time.sleep(.12)
        time.sleep(.2)
        capture(evidence / f"{role}-missing-role-guidance.png")
        before = widgets()
        panel_click(.50, .78)  # Native editor guidance after scrolling the recipe list.
        until(editing, "Missing-widget route did not open the native editor")
        capture(evidence / f"{role}-native-editor.png")
        check(role == "clock", "This fixture only adds the default native Clock type")
        # The editor's documented new-widget type defaults to Clock.
        click(width // 2 - 83, 95)
        check(len(widgets()) == len(before),
              "Native editor wrote its draft before the user chose Done")
        capture(evidence / f"{role}-native-widget-draft.png")
        click(width // 2 + 464, 95)  # Native Done action persists the user's addition.
        until(lambda: not editing() and len(widgets()) == len(before) + 1,
              "Native editor did not save exactly one widget")
        after = widgets()
        added = set(after) - set(before)
        check(len(added) == 1, "Native editor changed more than one widget identity")
        added_id = added.pop()
        check(after[added_id]["type"] == "clock",
              f"Native editor added {after[added_id]['type']} for {role}")
        for widget_id, value in before.items():
            check(after[widget_id] == value,
                  f"Adding {role} modified existing widget {widget_id}")
        return added_id

    def apply_composition(label, expected):
        session.panel("desktop_compositions")
        scroll_to_top()
        before = widgets()
        recipe_click(label.lower())
        check(widgets() == before, f"Selecting {label} wrote before Apply")
        capture(evidence / f"{label.lower()}-draft.png")
        panel_click(.91, .92)
        until(lambda: all(widgets()[key].get("enabled", True) is value
                          for key, value in expected.items()),
              f"{label} composition did not apply enabled state")
        after = widgets()
        for key, value in expected.items():
            check(after[key].get("enabled", True) is value,
                  f"{label} has wrong visibility for {key}")
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"),
              f"Escape did not close the {label} composition panel")
        # Allow Noctalia's desktop-widget scene graph to consume its native
        # settings signals before treating the pixels as proof of visibility.
        time.sleep(1.0)
        capture(evidence / f"{label.lower()}-desktop.png")
        return after

    session.start("--theme", "atelier", "--mode", "everyday")
    try:
        initial = widgets()
        calendar_id = next(key for key, value in initial.items()
                           if value["type"] == "calendar")
        media_id = next(key for key, value in initial.items()
                        if value["type"] == "media_player")
        favorites = tomllib.loads(session.settings.read_text()).get("dock", {}).get("pinned", [])

        demo_art = session.repo / "assets/backgrounds/noctalia-creative/ambient-instrument-night-transit.svg"
        with (session.root / "mpris.log").open("ab") as log:
            publisher = sp.Popen([sys.executable, "tests/fixtures/mpris_demo_publisher.py",
                                  "--art", str(demo_art)], stdout=log, stderr=log)
        until(lambda: "after_hours_demo" in sp.run(
            ["playerctl", "-l"], text=True, capture_output=True, timeout=5).stdout.splitlines(),
            "Synthetic MPRIS fixture did not appear on the isolated bus")

        clock_id = add_missing_via_editor("minimal", "clock")
        after_ambient = apply_composition(
            "Ambient", {calendar_id: True, media_id: True, clock_id: True})
        check(after_ambient[media_id]["settings"] == initial[media_id]["settings"],
              "Ambient changed native media-player preferences")
        check(tomllib.loads(session.settings.read_text()).get("dock", {}).get("pinned", []) == favorites,
              "Ambient changed dock favorites")

        after_everyday = apply_composition(
            "Everyday", {calendar_id: True, clock_id: True, media_id: False})
        check(after_everyday[calendar_id]["settings"] == initial[calendar_id]["settings"],
              "Everyday changed native calendar preferences")

        before_system = apply_composition(
            "Minimal", {calendar_id: False, clock_id: True, media_id: False})
        after_system = apply_composition(
            "System", {calendar_id: True, clock_id: True, media_id: False})
        system_snapshot = widgets()
        check(len(system_snapshot) == 3 and not any(value["type"] == "sysmon"
                                                    for value in system_snapshot.values()),
              "System composition created a missing widget instead of routing to native Settings")
        for widget_id, value in initial.items():
            for legacy_field in ("placement_width", "placement_height"):
                check(system_snapshot[widget_id].get(legacy_field) == value.get(legacy_field),
                      f"Composition changed existing compatibility field {legacy_field} on {widget_id}")
        check(not any(path.name == "desktop-compositions.json" for path in session.state.rglob("desktop-compositions.json")),
              "Composition created a second persisted layout store")
        check(after_system[calendar_id]["settings"] == initial[calendar_id]["settings"]
              and after_system[media_id]["settings"] == initial[media_id]["settings"],
              "System composition changed existing widget settings")

        session.panel("desktop_compositions")
        scroll_to_top()
        pointer.move(*panel_point(.13, .92))
        pointer.click()
        until(lambda: widgets() == before_system,
              "Undo did not restore the pre-System native settings")
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"), "Escape did not close the undo panel")

        # Restart validates that native additions and the last composition
        # survive through Noctalia's ordinary settings persistence.
        expected = widgets()
        session.stop()
        session.start(register=False)
        check(widgets() == expected, "Widgets or selected composition did not persist across restart")
        print("PASS native editor added missing Clock only on Done; Ambient, Everyday, Minimal and partial System composed existing widgets, missing System stayed missing, Undo restored native settings, settings/favorites preserved, and restart persisted")
    finally:
        if publisher is not None and publisher.poll() is None:
            publisher.terminate()
            publisher.wait(timeout=5)
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
