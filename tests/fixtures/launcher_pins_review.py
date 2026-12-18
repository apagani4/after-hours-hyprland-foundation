"""Capture the first-run pinned launcher with an empty query."""
import json
import os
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
    runtime, input_binary, evidence_root, *options = sys.argv[1:]
    theme = options[0] if options else "viaduct"
    locale = options[1] if len(options) > 1 else None
    if theme not in ("viaduct", "paper"):
        raise RuntimeError("Unexpected theme")
    if locale:
        os.environ["LANG"] = locale
        os.environ["LC_ALL"] = locale
        os.environ["LC_MESSAGES"] = locale
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    keys = Input(input_binary)
    session.start("--theme", theme)
    try:
        overlay_path = session.state / "config/noctalia/95-after-hours-foundation.toml"
        overlay = tomllib.loads(overlay_path.read_text())
        pins = overlay.get("shell", {}).get("launcher", {}).get("pinned", [])
        check(pins and len(pins) == len(set(pins)), "First-run launcher pins are absent or duplicated")
        for desktop_id in pins:
            candidates = [session.state / "data/applications" / f"{desktop_id}.desktop"]
            candidates.extend(Path(folder) / "applications" / f"{desktop_id}.desktop"
                              for folder in __import__("os").environ.get("XDG_DATA_DIRS", "").split(":"))
            check(any(path.is_file() for path in candidates),
                  f"Launcher pin has no installed DesktopEntry: {desktop_id}")
        check("after-hours-settings" in pins and "after-hours-studio" in pins,
              "Settings and STUDIO must remain discoverable on a fresh install")
        role_source = session.repo / "scripts/desktop-roles.sh"
        result = sp.run(["bash", "-c", 'source "$1"; desktop_role_id system-monitor', "review",
                         str(role_source)], text=True, capture_output=True, timeout=5,
                        env={**__import__("os").environ, "AFTER_HOURS_DATA_HOME": str(session.root / "data")})
        check(result.returncode == 0 and result.stdout.strip() in pins,
              "Installed System Monitor DesktopEntry was not included in the initial pins")
        # Recent remains the normal default. The isolated review explicitly
        # selects Pinned to inspect the empty-query state and never changes the
        # owner's configuration.
        profile_path = session.state / "config/noctalia/90-after-hours-profile.toml"
        profile = tomllib.loads(profile_path.read_text())
        default_view = profile.get("shell", {}).get("launcher", {}).get("default_view", "recent")
        check(default_view == "recent",
              "Pinned apps were mixed into Recent or changed the native/profile Recent default")
        session.msg("config-set", "shell.launcher.default_view", '"pinned"')
        session.msg("panel-toggle", "launcher")
        until(lambda: session.status().get("activePanelId") == "launcher",
              "Launcher did not open on its isolated Pinned view")
        time.sleep(.45)
        capture(evidence / "launcher-pinned-empty-search.png")
        check(not inspect()[1], "Launcher review unexpectedly opened an application")
        check((session.state / "data/applications/after-hours-displays.desktop").is_file(),
              "Arrange displays is not installed as a searchable DesktopEntry")
        # Search the actual local app action, then invoke its result. It is not
        # mixed into the initial pins or Recent history.
        for keycode in (30, 19, 19, 30, 49, 34, 18, 57, 32, 23, 31, 25, 38, 30, 21, 31):
            keys.key(keycode)
        time.sleep(.35)
        keys.key(28)
        until(lambda: session.status().get("activePanelId") == "after-hours/ambient-instrument:displays",
              "Launcher search did not open Arrange displays")
        print("PASS first-run pins, clean Pinned view, Recent default, installed System Monitor entry, and launcher search for Arrange displays")
    finally:
        if session.process and session.process.poll() is None:
            keys.key(1)
            until(lambda: not session.status().get("panelOpen"), "Escape did not close the launcher")
            session.stop()


if __name__ == "__main__":
    main()
