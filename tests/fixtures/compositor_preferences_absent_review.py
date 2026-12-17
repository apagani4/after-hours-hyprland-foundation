"""Exercise missing Hyprland lock/socket diagnostics in the nested tree."""
import os
from pathlib import Path
import socket
import subprocess as sp
import sys

from nested_session import verify
from review import check


def main():
    check(len(sys.argv) == 1, "Unexpected compositor-preferences review arguments")
    root = verify()
    helper = Path(os.environ["AH_REVIEW_REPO"]) / "scripts/compositor-preferences.py"
    for label in ("missing-lock", "missing-socket", "refused-socket"):
        scratch = root / ("pref-" + label)
        scratch.mkdir(mode=0o700)
        profile = scratch / "profile"
        profile.mkdir(mode=0o700)
        runtime = scratch / "runtime"
        folder = runtime / "hypr" / "reviewdead"
        folder.mkdir(parents=True, mode=0o700)
        display = "wayland-901"
        env = {**os.environ, "AFTER_HOURS_NOCTALIA_HOME": str(profile),
               "XDG_RUNTIME_DIR": str(runtime), "WAYLAND_DISPLAY": display,
               "HYPRLAND_INSTANCE_SIGNATURE": "reviewdead"}
        if label != "missing-lock":
            (folder / "hyprland.lock").write_text("999999\n" + display + "\n")
        if label == "refused-socket":
            stale = socket.socket(socket.AF_UNIX)
            stale.bind(str(folder / ".socket.sock"))
            stale.close()
        result = sp.run([sys.executable, str(helper), "restore"], env=env,
                        text=True, capture_output=True, timeout=5)
        check(result.returncode == 1, f"{label}: restore accepted an absent compositor")
        check("compositor-preferences: Cannot restore compositor preferences" in result.stderr
              and "preference journal was kept" in result.stderr and not result.stderr.startswith("{"),
              f"{label}: missing-compositor diagnostic was raw or unclear: {result.stderr}")
    print("PASS restore diagnostics for missing Hyprland lock, missing socket and refused socket")


if __name__ == "__main__":
    main()
