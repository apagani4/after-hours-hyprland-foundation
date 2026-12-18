"""Capture the native Control Center with the After Hours tools shortcut."""
import json
from pathlib import Path
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, inspect, outputs
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    session = Session(runtime)
    pointer = Input(input_binary)
    session.start("--theme", "paper", "--mode", "everyday")
    try:
        # Exercise the explicit false value: Lua's `a and false or true`
        # idiom silently turns it back into true.
        session.msg("config-set", "desktop_widgets.widget.paper_calendar.enabled", "false")
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"].get("enabled") is False,
              "Could not establish the disabled-widget regression baseline")
        before = tomllib.loads(session.settings.read_text())
        favorites = before.get("dock", {}).get("pinned", [])
        widgets_before = before.get("desktop_widgets", {}).get("widget", {})
        calendar_before = widgets_before.get("paper_calendar")
        if not calendar_before:
            raise RuntimeError("The Paper review profile did not provide its calendar widget")
        session.msg("panel-toggle", "control-center")
        until(lambda: session.status().get("activePanelId") == "control-center",
              "Native Control Center did not open")
        time.sleep(.45)
        inspect()
        # The Home page contains account data from the host system service.
        # Do not capture it; use the actual, freshly inspected bottom-right
        # After Hours shortcut tile and only preserve the destination surface.
        pointer.move(922, 513)
        pointer.click()
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:desktop_tools_panel",
              "Control Center desktop-tools shortcut did not open its panel")
        time.sleep(.3)
        inspect()
        capture(evidence / "01-desktop-tools-from-control-center.png")
        pointer.move(899, 410)
        pointer.click()
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:desktop_compositions",
              "Widget-compositions tool did not open its panel")
        time.sleep(.25)
        inspect()
        capture(evidence / "02-widget-compositions-from-control-center.png")
        pointer.move(816, 408)
        pointer.click()
        time.sleep(.3)
        check(session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:desktop_compositions",
              "Selecting a composition closed or replaced its panel")
        check(tomllib.loads(session.settings.read_text()) == before,
              "Selecting a composition changed configuration before Apply")
        capture(evidence / "03-composition-draft.png")
        pointer.move(899, 580)
        pointer.click()

        def ambient_applied():
            settings = tomllib.loads(session.settings.read_text())
            current = settings["desktop_widgets"]["widget"]["paper_calendar"]
            return current.get("cx") != calendar_before.get("cx") or current.get("cy") != calendar_before.get("cy")

        until(ambient_applied, "Apply did not update the selected widget composition")
        applied = tomllib.loads(session.settings.read_text())
        calendar_after = applied["desktop_widgets"]["widget"]["paper_calendar"]
        check(calendar_after.get("enabled") is True,
              "A built-in composition did not re-enable a disabled managed widget")
        check(calendar_after["settings"] == calendar_before["settings"],
              "Applying a composition changed native widget settings")
        check(applied["desktop_widgets"]["widget_order"] == before["desktop_widgets"]["widget_order"],
              "Applying a composition changed widget order")
        check(applied.get("dock", {}).get("pinned", []) == favorites,
              "Applying a widget composition changed dock favourites")
        capture(evidence / "04-composition-applied.png")

        pointer.move(455, 580)
        pointer.click()
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"] == calendar_before,
              "Undo did not restore the previous widget placement")
        check(tomllib.loads(session.settings.read_text()).get("dock", {}).get("pinned", []) == favorites,
              "Undo changed dock favourites")
        capture(evidence / "05-composition-undone.png")

        # Save/export/import are exercised using the isolated Wayland
        # clipboard; no host clipboard or file path is touched.
        # The save controls are intentionally below the preset list. Scroll
        # the panel itself to its end; each bounded event rechecks the current
        # child geometry and pointer target in the isolated compositor.
        for _ in range(4):
            pointer.scroll(700, 470, 900)
            time.sleep(.12)
        time.sleep(.25)
        capture(evidence / "05b-composition-actions-scrolled.png")
        sp.run(["wl-copy", "Disabled layout"], check=True, timeout=5)
        pointer.move(520, 503)
        pointer.click()
        pointer.send("keys", "d29", "d47", "u47", "u29")  # Ctrl+V
        pointer.move(730, 503)
        pointer.click()
        until(lambda: any(p.name == "desktop-compositions.json" for p in session.root.rglob("*")),
              "Saved composition library did not persist")
        library_path = next(p for p in session.root.rglob("desktop-compositions.json") if p.is_file())
        library = json.loads(library_path.read_text())
        check([item["name"] for item in library["items"]] == ["Disabled layout"],
              "The saved composition name or contents were not persisted")
        saved_calendar = next(row for row in library["items"][0]["widgets"]
                              if row["type"] == "calendar")
        check(saved_calendar["enabled"] is False,
              "Saving a disabled widget recorded it as enabled")

        # Save a second layout with the widget enabled, then disable it and
        # apply the saved layout. This checks the reverse false->true path.
        session.msg("config-set", "desktop_widgets.widget.paper_calendar.enabled", "true")
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"].get("enabled") is True,
              "Could not enable the widget for the saved-layout test")
        sp.run(["wl-copy", "Enabled layout"], check=True, timeout=5)
        for _ in range(4):
            pointer.scroll(700, 470, 900)
            time.sleep(.12)
        time.sleep(.25)
        capture(evidence / "05c-second-save-position.png")
        pointer.move(520, 482)
        pointer.click()
        pointer.send("keys", "d29", "d47", "u47", "u29")
        capture(evidence / "05d-second-save-name.png")
        pointer.move(730, 482)
        pointer.click()
        until(lambda: any(p.name == "desktop-compositions.json" for p in session.root.rglob("*")),
              "Saved composition library disappeared")
        library = json.loads(library_path.read_text())
        check([item["name"] for item in library["items"]] == ["Disabled layout", "Enabled layout"],
              "The enabled composition did not append to the saved library")
        check(next(row for row in library["items"][1]["widgets"] if row["type"] == "calendar")
              ["enabled"] is True, "Saving an enabled widget recorded it as disabled")
        session.msg("config-set", "desktop_widgets.widget.paper_calendar.enabled", "false")
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"].get("enabled") is False,
              "Could not disable the widget before applying the saved layout")
        pointer.move(895, 580)
        pointer.click()
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"].get("enabled") is True,
              "Applying a saved layout did not restore its enabled widget")
        pointer.move(482, 580)
        pointer.click()
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"].get("enabled") is False,
              "Undo did not restore the disabled-widget state")

        sp.run(["wl-copy", "not json"], check=True, timeout=5)
        pointer.move(855, 463)
        pointer.click()
        time.sleep(.2)
        capture(evidence / "05e-invalid-import-feedback.png")
        check(json.loads(library_path.read_text()) == library,
              "Invalid clipboard data changed the saved composition library")
        sp.run(["wl-copy", json.dumps({"version": 1, "name": "Imported layout", "widgets": [
            {"type": "calendar", "role": 1, "index": 1, "x": 0.25, "y": 0.33, "enabled": True}
        ]})], check=True, timeout=5)
        pointer.move(855, 463)
        pointer.click()
        until(lambda: len(json.loads(library_path.read_text())["items"]) == 3,
              "A valid portable composition was not imported")
        library = json.loads(library_path.read_text())
        time.sleep(.45)  # Let the declarative panel paint its imported Draft state.
        capture(evidence / "06-composition-imported.png")
        pointer.move(895, 580)
        pointer.click()
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"].get("cx") != calendar_before.get("cx"),
              "Imported composition did not apply")
        imported = tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]["paper_calendar"]
        check(imported.get("cx") == round(1366 * 0.25)
              and imported.get("cy") == round(768 * 0.33),
              "Imported normalized coordinates did not map to the current logical output")
        pointer.move(482, 580)
        pointer.click()
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"] == calendar_before,
              "Undo did not reverse the imported composition")
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"), "Composition panel did not cancel")

        # Recreate an interrupted two-field transaction in the disposable
        # profile. One field is still After Hours' target; the other has a
        # later external value and must survive recovery.
        cx_before, cy_before = calendar_before["cx"], calendar_before["cy"]
        cx_after, cy_after, cy_external = cx_before + 40, cy_before + 20, cy_before + 35
        cx_path = "desktop_widgets.widget.paper_calendar.cx"
        cy_path = "desktop_widgets.widget.paper_calendar.cy"
        session.msg("config-set", cx_path, str(cx_after))
        session.msg("config-set", cy_path, str(cy_external))
        journal_path = library_path.parent / "desktop-composition-transaction.json"
        journal_path.write_text(json.dumps({"version": 1, "phase": "applying", "steps": [
            {"path": cx_path, "before": cx_before, "after": cx_after},
            {"path": cy_path, "before": cy_before, "after": cy_after},
        ]}))
        journal_path.chmod(0o600)
        session.stop()

        session.start("--theme", "paper", "--mode", "everyday", register=False)
        check(json.loads(library_path.read_text()) == library,
              "Saved compositions did not survive a Noctalia restart")
        session.panel("desktop_compositions")
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"].get("cx") == cx_before
              and tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              ["paper_calendar"].get("cy") == cy_external,
              "Interrupted transaction did not roll back safely after runtime restart")
        check(not journal_path.exists(), "Recovered composition journal was not cleared")
        capture(evidence / "07-compositions-after-runtime-restart.png")
        logs = "\n".join(path.read_text(errors="replace") for path in (
            session.state / "noctalia.log", session.state / "cache/noctalia/noctalia.log"))
        check("desktop-compositions.json" not in logs,
              "Noctalia reported an error reading the saved composition library")
        check("plugin after-hours/ambient-instrument:desktop_compositions: call to 'chunk' failed" not in logs,
              "Desktop compositions reported a Luau runtime error")
        check("plugin translation key 'compositions." not in logs,
              "A desktop-composition action is missing a translation")
        print("PASS Control Center route, disabled-widget composition save/apply/undo, favourites and widget preservation, import, runtime persistence, interrupted rollback and external-edit preservation")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
