"""Launch one synthetic DesktopEntry through Noctalia's nested launcher."""
import os
from pathlib import Path
import subprocess
import sys
import time

from review import Input, check, inspect
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_tool = sys.argv[1:]
    review_root = Path(os.environ["AH_REVIEW_RUNTIME"])
    marker = review_root / "synthetic-kitty-launch-requested"
    prepare()
    doctor = subprocess.run(
        [sys.executable, "scripts/after-hours.py", "doctor", "--root", str(review_root / "release"),
         "--profile", str(review_root / "profile")], text=True, capture_output=True, check=False)
    check(doctor.returncode == 0 and "Doctor de After Hours · solo lectura" in doctor.stdout,
          f"Read-only doctor command failed inside the nested compositor: {doctor.stderr}")
    check("XDG: sin rutas que apunten dentro del perfil beta detectadas." in doctor.stdout,
          "Nested doctor incorrectly identified the isolated test XDG roots as a profile leak")
    session = Session(runtime)
    apps = session.state / "data/applications"
    apps.mkdir(parents=True, exist_ok=True)
    entry = apps / "after-hours-xdg-probe.desktop"
    entry.write_text(
        "[Desktop Entry]\nType=Application\nName=After Hours XDG Probe\n"
        f"Exec={review_root / 'bin/kitty'}\nIcon=utilities-terminal\nTerminal=false\n")
    keys = Input(input_tool)
    session.start("--theme", "viaduct")
    try:
        session.msg("panel-toggle", "launcher")
        until(lambda: session.status().get("activePanelId") == "launcher",
              "Noctalia launcher did not open for the environment probe")
        # Search the synthetic installed DesktopEntry through the same app
        # provider used by the normal launcher. Key events target only the
        # verified nested compositor.
        for keycode in (45, 32, 34, 57, 25, 19, 24, 48, 18):  # "xdg probe"
            keys.key(keycode)
        time.sleep(.35)
        # Select the actual matching row with pointer input and validate fresh
        # pixels and geometry before sending the click.
        keys.move(600, 160, inspect()[0][0]["name"])
        keys.click()
        until(marker.is_file, "The synthetic DesktopEntry did not launch from the Noctalia launcher")
        observed = marker.read_text().splitlines()
        expected = [f"XDG_CONFIG_HOME={os.environ['XDG_CONFIG_HOME']}",
                    f"XDG_STATE_HOME={os.environ['XDG_STATE_HOME']}",
                    f"XDG_DATA_HOME={os.environ['XDG_DATA_HOME']}",
                    f"XDG_CACHE_HOME={os.environ['XDG_CACHE_HOME']}",
                    f"XDG_DATA_DIRS={os.environ['XDG_DATA_DIRS']}",
                    "AFTER_HOURS_APP_XDG_CONFIG_HOME=<unset>"]
        check(observed == expected,
              f"Launched application inherited private XDG roots: observed {observed}")
        check(not any("noctalia-foundation" in value for value in observed),
              "The launched dummy retained a Noctalia-profile path")

        # Guide launches through noctalia-open.sh instead of the native
        # DesktopEntry helper. Emulate only Noctalia's child environment and
        # route its terminal role to a synthetic DesktopEntry in caller data.
        guide_marker = review_root / "guide-xdg-result.txt"
        guide_probe = review_root / "guide-xdg-probe.sh"
        guide_probe.write_text(
            '#!/bin/sh\n'
            'printf "%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n" "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" '
            '"$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_DIRS" "${AFTER_HOURS_APP_XDG_CONFIG_HOME-unset}" '
            f'> "{guide_marker}"\n')
        guide_probe.chmod(0o700)
        (review_root / "data/applications/kitty.desktop").write_text(
            "[Desktop Entry]\nType=Application\nName=Kitty XDG Guide Probe\nIcon=utilities-terminal\n"
            f"Exec=/bin/sh {guide_probe}\nTerminal=false\n")
        caller = {name: os.environ[name] for name in (
            "XDG_CONFIG_HOME", "XDG_STATE_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_DATA_DIRS")}
        profile_xdg = {**os.environ,
            "XDG_CONFIG_HOME": str(session.state / "config"),
            "XDG_STATE_HOME": str(session.state / "state/noctalia"),
            "XDG_DATA_HOME": str(session.state / "data"),
            "XDG_CACHE_HOME": str(session.state / "cache"),
            "XDG_DATA_DIRS": ":".join((str(session.state / "data"), caller["XDG_DATA_HOME"], caller["XDG_DATA_DIRS"])),
            "AFTER_HOURS_OPEN_ROLE": str(Path(__file__).resolve().parents[2] / "scripts/noctalia-open.sh"),
            "AFTER_HOURS_APP_COLORS": "0",
        }
        profile_xdg.update({f"AFTER_HOURS_APP_{name}": value for name, value in caller.items()})
        guide = subprocess.run([profile_xdg["AFTER_HOURS_OPEN_ROLE"], "terminal"], env=profile_xdg,
                               text=True, capture_output=True, timeout=8, check=False)
        check(guide.returncode == 0, f"Guide's DesktopEntry helper failed: {guide.stderr}")
        until(guide_marker.is_file, "Guide's synthetic DesktopEntry did not start")
        guide_values = guide_marker.read_text().splitlines()
        check(guide_values == [caller["XDG_CONFIG_HOME"], caller["XDG_STATE_HOME"],
                               caller["XDG_DATA_HOME"], caller["XDG_CACHE_HOME"],
                               caller["XDG_DATA_DIRS"], "unset"],
              f"Guide-launched application inherited private XDG roots: observed {guide_values}")
        inspect()
        print("PASS launcher and Guide DesktopEntries receive caller XDG roots without bridge variables")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
