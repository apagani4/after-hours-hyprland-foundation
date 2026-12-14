#!/usr/bin/env python3
"""Perform one optional Hyprbars action on the currently focused window.

Hyprbars focuses the titlebar owner before invoking its command. This helper
re-reads that client immediately, validates its identity fields and sends a
window-scoped Lua dispatch rather than relying on a stale coordinate or focus
snapshot. It is an opt-in experiment and is never installed or invoked by the
normal After Hours session.
"""
from __future__ import annotations

import json
import os
from pathlib import Path
import re
import subprocess
import sys


ADDRESS = re.compile(r"0x[0-9a-f]+$")
ALLOWED = {"maximize", "close"}


def fail(message: str) -> "NoReturn":
    print(f"after-hours hyprbars: {message}", file=sys.stderr)
    raise SystemExit(1)


def hyprctl(*args: str) -> str:
    command = ["hyprctl"]
    instance = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    if instance:
        command.extend(("--instance", instance))
    command.extend(args)
    try:
        result = subprocess.run(command, check=True, text=True,
                                capture_output=True, timeout=5)
    except (OSError, subprocess.CalledProcessError, subprocess.TimeoutExpired) as error:
        fail(f"Hyprland command failed: {error}")
    return result.stdout.strip()


def active_window() -> dict:
    try:
        client = json.loads(hyprctl("-j", "activewindow"))
    except json.JSONDecodeError as error:
        fail(f"active-window response was not JSON: {error}")
    if (not client.get("mapped") or not client.get("acceptsInput") or
            not ADDRESS.fullmatch(str(client.get("address", ""))) or
            not isinstance(client.get("pid"), int) or client["pid"] <= 0 or
            not isinstance(client.get("initialClass"), str) or
            not client["initialClass"]):
        fail("focused client identity is unavailable or unstable")
    return client


def dispatch(client: dict, action: str) -> None:
    selector = f'address:{client["address"]}'
    if action == "close":
        code = ("hl.dispatch(hl.dsp.window.close({window=\"" + selector +
                "\"}))")
    elif action == "maximize":
        state = client.get("fullscreen", 0)
        if state not in (0, 1):
            fail("true fullscreen or an unknown window state blocks maximize")
        operation = "unset" if state == 1 else "set"
        code = ("hl.dispatch(hl.dsp.window.fullscreen({window=\"" + selector +
                f'\",mode="maximized",action="{operation}",layout_aware=false}}))')
    else:
        fail(f"unsupported action {action!r}")
    if hyprctl("eval", code) != "ok":
        fail("Hyprland rejected the window action")


def main() -> int:
    if len(sys.argv) != 2 or sys.argv[1] not in ALLOWED:
        print(f"Usage: {Path(sys.argv[0]).name} <{'|'.join(sorted(ALLOWED))}>",
              file=sys.stderr)
        return 2
    client = active_window()
    dispatch(client, sys.argv[1])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
