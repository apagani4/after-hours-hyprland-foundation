"""Verify runtime-only behavior modes on the same saved profile."""
from pathlib import Path
import sys
import tomllib

from review import capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    release, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    primary, _ = outputs((1366, 768, 1, 0, 0, 0), (1440, 900, 1, 0, 1366, 0))
    prepare()
    session = Session(release)

    def calendar():
        return any(layer["namespace"].startswith("noctalia-desktop-widget-calendar")
                   for output in inspect()[2].values() for level in output["levels"].values()
                   for layer in level)

    def saved_preferences():
        settings = tomllib.loads(session.settings.read_text())
        return settings["desktop_widgets"], settings["dock"]["pinned"]

    def fullscreen(action):
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{client["address"]}",action="{action}"}})',
               client=client)
        until(lambda: any(w["address"] == client["address"] and w["fullscreen"] == (2 if action == "set" else 0)
                          for w in inspect()[1]), f"Fullscreen {action} did not complete")

    session.start("--theme", "viaduct")
    try:
        session.msg("config-set", "dock.pinned", '["kitty", "org.kde.dolphin"]')
        user_preferences = saved_preferences()
        until(calendar, "Calendar missing on empty workspace")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        launch("kitty", "Behavior review")
        until(lambda: len(inspect()[1]) == 1, "Terminal did not map")
        client = inspect()[1][0]
        check(client["monitor"] == primary["id"], "Terminal on unintended output")
        until(lambda: not calendar(), "Everyday left the calendar under a window")
        capture(evidence / "01-everyday-occupied.png")
    finally:
        session.stop()

    session.start("--mode", "ambient", register=False)
    try:
        until(calendar, "Ambient did not preserve the calendar on an occupied workspace")
        fullscreen("set")
        until(lambda: not calendar(), "Ambient left the calendar behind fullscreen")
        fullscreen("unset")
        until(calendar, "Calendar did not recover after fullscreen")
        capture(evidence / "02-ambient-after-fullscreen.png")
        check(saved_preferences() == user_preferences, "Ambient rewrote user preferences")
    finally:
        session.stop()

    session.start("--mode", "gaming", register=False)
    try:
        check(not calendar() and session.msg("config-get", "dock.reserve_space") == "false",
              "Gaming visibility settings were not applied")
        fullscreen("set")
        monitor = next(m for m in inspect()[0] if m["id"] == primary["id"])
        check(not any(monitor["reserved"]), "Gaming kept an exclusive zone")
        capture(evidence / "03-gaming-fullscreen.png")
        fullscreen("unset")
        check(saved_preferences() == user_preferences, "Gaming rewrote user preferences")
    finally:
        session.stop()
    print("PASS everyday occupancy, ambient fullscreen, gaming zones and unchanged preferences across restarts")


if __name__ == "__main__":
    main()
