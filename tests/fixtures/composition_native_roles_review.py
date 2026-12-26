"""Verify native media_player widgets participate in After Hours composition roles."""
from pathlib import Path
import sys
import time
import tomllib

from review import Input, capture, check, inspect, outputs
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    session = Session(runtime)
    pointer = Input(input_binary)
    session.start("--theme", "atelier", "--mode", "everyday")
    try:
        before = tomllib.loads(session.settings.read_text())
        widgets = before["desktop_widgets"]["widget"]
        media = widgets["atelier_media"]
        calendar = widgets["atelier_calendar"]
        check(media["type"] == "media_player", "Atelier did not load the native media_player widget")
        widget_order = before["desktop_widgets"]["widget_order"]
        favorites = before.get("dock", {}).get("pinned", [])
        session.panel("desktop_compositions")
        time.sleep(.25)
        capture(evidence / "01-native-media-role-current.png")

        # Ambient requires a clock, calendar, and media role. This profile
        # contains a native media_player and calendar, but no clock.
        pointer.move(538, 485)
        pointer.click()
        check(tomllib.loads(session.settings.read_text()) == before,
              "Selecting Ambient changed settings before Apply")
        capture(evidence / "02-native-media-role-draft.png")
        for _ in range(4):
            pointer.scroll(700, 470, 900)
            time.sleep(.12)
        time.sleep(.2)
        capture(evidence / "02b-missing-widget-guidance.png")

        panels = [layer for output in inspect()[2].values()
                  for level in output["levels"].values() for layer in level
                  if layer.get("namespace") == "noctalia-panel"]
        check(len(panels) == 1, "Expected one live composition panel before opening native editor")
        panel = panels[0]
        inset = 14  # Noctalia's layer includes its shadow margin.
        pointer.move(panel["x"] + panel["w"] // 2,
                     panel["y"] + inset + int((panel["h"] - 2 * inset) * .83))
        pointer.click()
        until(lambda: any(layer["namespace"] == "noctalia-desktop-widgets-editor"
                          for output in inspect()[2].values()
                          for level in output["levels"].values() for layer in level),
              "Missing-widget guidance did not open Noctalia's native editor")
        pointer.key(1)
        until(lambda: not any(layer["namespace"] == "noctalia-desktop-widgets-editor"
                              for output in inspect()[2].values()
                              for level in output["levels"].values() for layer in level),
              "Escape did not leave the native widget editor")
        check(tomllib.loads(session.settings.read_text()) == before,
              "Opening and cancelling the native widget editor changed settings")
        session.panel("desktop_compositions")
        panels = [layer for output in inspect()[2].values()
                  for level in output["levels"].values() for layer in level
                  if layer.get("namespace") == "noctalia-panel"]
        check(len(panels) == 1, "Expected one live composition panel after returning from native editor")
        panel = panels[0]
        capture(evidence / "03-returned-from-native-editor.png")
        pointer.move(panel["x"] + int(panel["w"] * .27), panel["y"] + 400)
        pointer.click()
        time.sleep(.2)
        capture(evidence / "04-ambient-draft.png")
        pointer.move(panel["x"] + int(panel["w"] * .91), panel["y"] + panel["h"] - 58)
        pointer.click()
        time.sleep(.2)
        capture(evidence / "05-apply-attempt.png")

        def applied():
            state = tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
            current = state["atelier_media"]
            return current.get("cx") != media.get("cx") or current.get("cy") != media.get("cy")

        until(applied, "Ambient did not place the native media_player widget")
        state = tomllib.loads(session.settings.read_text())
        after = state["desktop_widgets"]["widget"]
        check(after["atelier_media"]["cx"] == 843 and after["atelier_media"]["cy"] == 156,
              "Native media_player did not receive the Ambient placement")
        check(after["atelier_media"]["box_width"] == 304 and after["atelier_media"]["box_height"] == 240,
              "Native media_player did not receive the shared grid size")
        check(after["atelier_media"]["settings"] == media["settings"],
              "Applying a composition changed native media settings")
        check(after["atelier_calendar"]["settings"] == calendar["settings"],
              "Applying a composition changed native calendar settings")
        check(state["desktop_widgets"]["widget_order"] == widget_order,
              "Applying a composition changed widget order")
        check(state.get("dock", {}).get("pinned", []) == favorites,
              "Applying a composition changed dock favourites")
        capture(evidence / "03-native-media-role-applied.png")

        panels = [layer for output in inspect()[2].values()
                  for level in output["levels"].values() for layer in level
                  if layer.get("namespace") == "noctalia-panel"]
        check(len(panels) == 1, "Expected one live composition panel before Undo")
        panel = panels[0]
        pointer.move(panel["x"] + int(panel["w"] * .18), panel["y"] + panel["h"] - 58)
        pointer.click()
        until(lambda: tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]
              == widgets, "Undo did not restore native widget placement")
        check(tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget_order"] == widget_order,
              "Undo changed widget order")
        logs = "\n".join(path.read_text(errors="replace") for path in (
            session.state / "noctalia.log", session.state / "cache/noctalia/noctalia.log"))
        check("plugin after-hours/ambient-instrument:desktop_compositions: call to 'chunk' failed" not in logs,
              "Native-widget composition review produced a Luau runtime error")
        check("plugin translation key 'compositions." not in logs,
              "Native-widget composition review used a missing translation")
        print("PASS native media_player participates in Ambient layout, absent clock remains a partial-apply condition, settings/order/favourites preserved, undo restored")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
