"""Complete native-widget-guided composition setup in isolated Hyprland."""
from pathlib import Path
import json
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_tool, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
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

    def add_missing_via_editor(preset_x, preset_y, role):
        session.panel("desktop_compositions")
        click(preset_x, preset_y)
        for _ in range(4):
            pointer.scroll(700, 470, 900)
            time.sleep(.12)
        time.sleep(.2)
        capture(evidence / f"{role}-missing-role-guidance.png")
        before = widgets()
        click(677, 394)  # Native widget editor guidance action.
        until(editing, "Missing-widget route did not open the native editor")
        if role == "clock":
            # The editor's documented add-widget type defaults to Clock.
            click(595, 95)
        else:
            # The patched registry also exposes After Hours widgets. Select
            # the native entry from the end of the actual list: Weather,
            # Volume, System Monitor. Do not rely on an absolute index.
            click(460, 95)
            pointer.key(107)  # End -> Weather.
            for _ in range(2):
                pointer.key(103)  # Up -> Volume, then System Monitor.
                time.sleep(.06)
            capture(evidence / "system-monitor-type-selected.png")
            pointer.key(28)  # Commit the visibly selected native entry.
            time.sleep(.2)
            click(595, 95)
        check(len(widgets()) == len(before),
              "Native editor wrote its draft before the user chose Done")
        capture(evidence / f"{role}-native-widget-draft.png")
        click(1126, 95)  # Native Done action persists the user's addition.
        until(lambda: not editing() and len(widgets()) == len(before) + 1,
              "Native editor did not save exactly one widget")
        after = widgets()
        added = set(after) - set(before)
        check(len(added) == 1, "Native editor changed more than one widget identity")
        added_id = added.pop()
        check(after[added_id]["type"] == ("clock" if role == "clock" else "sysmon"),
              f"Native editor added {after[added_id]['type']} for {role}")
        for widget_id, value in before.items():
            check(after[widget_id] == value,
                  f"Adding {role} modified existing widget {widget_id}")
        return added_id

    def apply_composition(x, y, label, expected):
        session.panel("desktop_compositions")
        before = widgets()
        click(x, y)
        check(widgets() == before, f"Selecting {label} wrote before Apply")
        click(895, 580)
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

        clock_id = add_missing_via_editor(538, 485, "clock")
        after_ambient = apply_composition(
            538, 485, "Ambient", {calendar_id: True, media_id: True, clock_id: True})
        check(after_ambient[media_id]["settings"] == initial[media_id]["settings"],
              "Ambient changed native media-player preferences")
        check(tomllib.loads(session.settings.read_text()).get("dock", {}).get("pinned", []) == favorites,
              "Ambient changed dock favorites")

        after_everyday = apply_composition(
            800, 408, "Everyday", {calendar_id: True, clock_id: True, media_id: False})
        check(after_everyday[calendar_id]["settings"] == initial[calendar_id]["settings"],
              "Everyday changed native calendar preferences")

        sysmon_id = add_missing_via_editor(830, 485, "sysmon")
        after_system = apply_composition(
            830, 485, "System", {calendar_id: True, clock_id: True,
                                   media_id: False, sysmon_id: True})
        system_snapshot = widgets()
        (evidence / "system-widget-state.json").write_text(json.dumps(
            {key: {field: system_snapshot[key].get(field) for field in
                   ("type", "enabled", "output", "cx", "cy", "placement_width", "placement_height")}
             for key in (calendar_id, clock_id, sysmon_id)}, indent=2) + "\n")
        check(after_system[sysmon_id]["settings"].get("stat") == "cpu_usage",
              "New system widget did not retain Noctalia's native default metric")
        check(after_system[calendar_id]["settings"] == initial[calendar_id]["settings"]
              and after_system[media_id]["settings"] == initial[media_id]["settings"],
              "System composition changed existing widget settings")

        # Restart validates that native additions and the last composition
        # survive through Noctalia's ordinary settings persistence.
        expected = widgets()
        session.stop()
        session.start(register=False)
        check(widgets() == expected, "Widgets or selected composition did not persist across restart")
        print("PASS native editor added missing Clock and System Monitor only on Done; Ambient, Everyday and System applied with real widgets, existing settings/favorites preserved, desktop captured and restart persisted")
    finally:
        if publisher is not None and publisher.poll() is None:
            publisher.terminate()
            publisher.wait(timeout=5)
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
