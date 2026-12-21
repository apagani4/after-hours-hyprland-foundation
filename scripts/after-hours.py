#!/usr/bin/env python3
"""Small stable entry point for the user-owned After Hours release manager.

The adjacent beta-stage.py remains the implementation authority. This wrapper
resolves it relative to either the source checkout or a staged release, so
session lifecycle commands do not depend on the caller's current directory.
"""
from pathlib import Path
import subprocess
import sys


SCRIPT = Path(__file__).resolve().with_name("beta-stage.py")
COMMANDS = {
    "install", "update", "plan", "stage", "activate", "start", "restart-mode", "restore", "recover",
    "recover-stale", "migrate", "rollback", "remove", "status", "doctor",
}


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in COMMANDS:
        commands = ", ".join(sorted(COMMANDS))
        print(f"Usage: {Path(sys.argv[0]).name} <command> [options]", file=sys.stderr)
        print(f"Commands: {commands}", file=sys.stderr)
        return 2
    result = subprocess.run([sys.executable, str(SCRIPT), *sys.argv[1:]], cwd=SCRIPT.parent.parent)
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
