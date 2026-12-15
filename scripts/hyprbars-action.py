#!/usr/bin/env python3
"""Route a Hyprbars action to the selected private-release Noctalia CLI."""
from __future__ import annotations

import os
from pathlib import Path
import re
import stat
import subprocess as sp
import sys


ADDRESS = re.compile(r"0x[0-9a-f]+$")
RELEASE = re.compile(r"[0-9a-f]{12}-[0-9a-f]{12}$")
ALLOWED = {"maximize", "minimize", "close"}


def fail(message: str) -> "NoReturn":
    print(f"after-hours hyprbars: {message}", file=sys.stderr)
    raise SystemExit(1)


def runtime_executable() -> Path:
    data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    if not data.is_absolute() or data.resolve() != data:
        fail("XDG data directory is not canonical")
    root = data / "after-hours/private-beta"
    link = root / "current"
    if not link.is_symlink():
        fail("No current private After Hours release is selected")
    target = os.readlink(link)
    if not target.startswith("releases/") or not RELEASE.fullmatch(target.removeprefix("releases/")):
        fail("Unexpected private release pointer")
    release = root / target
    if release.resolve() != release or not release.is_dir():
        fail("Current release path is not a real release directory")
    executable = release / "runtime/bin/noctalia"
    try:
        info = executable.lstat()
    except OSError as error:
        fail(f"Noctalia CLI is unavailable: {error}")
    if not stat.S_ISREG(info.st_mode) or info.st_uid != os.getuid() or not os.access(executable, os.X_OK):
        fail("Noctalia CLI is not a user-owned executable")
    return executable


def main(argv: list[str]) -> int:
    if len(argv) != 3 or argv[0] not in ALLOWED or not ADDRESS.fullmatch(argv[1]):
        print("Usage: hyprbars-action.py <maximize|minimize|close> 0xADDRESS PID", file=sys.stderr)
        return 2
    try:
        pid = int(argv[2], 10)
    except ValueError:
        fail("Invalid window PID")
    if not 1 <= pid <= 2**31 - 1:
        fail("Invalid window PID")
    exe = runtime_executable()
    command = [str(exe), "msg", "plugin", "after-hours/window-tools:minimize",
               "all", argv[0], "identity", argv[1], str(pid)]
    try:
        result = sp.run(command, text=True, capture_output=True, timeout=6)
    except (OSError, sp.TimeoutExpired) as error:
        fail(f"Noctalia IPC could not be reached: {error}")
    if result.returncode != 0:
        fail(result.stderr.strip() or result.stdout.strip() or "Noctalia rejected the window action")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
