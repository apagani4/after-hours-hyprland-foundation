"""Identify the private Hyprland instance by its lock and listening sockets."""
import ctypes
import json
import os
from pathlib import Path
import re
import signal
import socket
import stat
import struct
import subprocess as sp
import sys
import time

PR_SET_PDEATHSIG = 1


def spawn(command, **kwargs):
    # Fork only from this single-threaded supervisor. Set a death signal
    # after setsid so an interrupted supervisor cannot orphan a compositor.
    parent = os.getpid()
    libc = ctypes.CDLL(None, use_errno=True)
    prctl = libc.prctl
    prctl.argtypes = [ctypes.c_int, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_ulong]

    def bind_lifetime():
        if prctl(PR_SET_PDEATHSIG, signal.SIGKILL, 0, 0, 0) != 0 or os.getppid() != parent:
            os._exit(125)

    return sp.Popen(command, start_new_session=True, preexec_fn=bind_lifetime, **kwargs)


def private_root():
    root = Path(os.environ["AH_REVIEW_RUNTIME"])
    if (re.fullmatch(r"/tmp/ah-review\.[A-Za-z0-9]{6}", str(root)) is None
            or root.resolve() != root or os.environ["XDG_RUNTIME_DIR"] != str(root)
            or root.stat().st_uid != os.getuid() or stat.S_IMODE(root.stat().st_mode) != 0o700):
        raise RuntimeError("Not a private review root")
    for role in ("config", "cache", "state", "data"):
        if Path(os.environ[f"XDG_{role.upper()}_HOME"]).resolve() != root / role:
            raise RuntimeError("Unverified XDG path")
    return root


def peer(path):
    if not stat.S_ISSOCK(path.lstat().st_mode) or path.stat().st_uid != os.getuid():
        raise RuntimeError("Unverified socket")
    with socket.socket(socket.AF_UNIX) as sock:
        sock.settimeout(1)
        sock.connect(str(path))
        return struct.unpack("3i", sock.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))[:2]


def verify():
    root = private_root()
    pid = int(os.environ["AH_REVIEW_PID"])
    display = os.environ["WAYLAND_DISPLAY"]
    folder = root / "hypr" / os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
    if (folder.resolve() != folder or folder.parent != root / "hypr"
            or str(folder) != os.environ["HYPRLAND_IPC_DIR"]
            or not re.fullmatch(r"wayland-\d+", display)
            or "WAYLAND_SOCKET" in os.environ or "DISPLAY" in os.environ
            or (folder / "hyprland.lock").read_text().splitlines() != [str(pid), display]
            or os.environ["DBUS_SESSION_BUS_ADDRESS"] != (root / "review.bus").read_text()
            or peer(root / display) != (pid, os.getuid())
            or peer(folder / ".socket.sock") != (pid, os.getuid())
            or peer(folder / ".socket2.sock") != (pid, os.getuid())):
        raise RuntimeError("Nested session identity changed")
    return root


def run(parent, command):
    root = private_root()
    repo = Path(os.environ["AH_REVIEW_REPO"])
    if not os.environ["DBUS_SESSION_BUS_ADDRESS"].startswith("unix:"):
        raise RuntimeError("Expected dbus-run-session")
    (root / "review.bus").write_text(os.environ["DBUS_SESSION_BUS_ADDRESS"])
    fixture = "review-hyprland-conflict.lua" if os.environ.get("AH_REVIEW_NEGATIVE_SUPER_TAB") == "1" \
        else "review-hyprland.lua"
    compositor_env = {**os.environ, "WAYLAND_DISPLAY": parent}
    if os.environ.get("AH_REVIEW_OWNER_SUPER_TAB_BRIDGE") == "1":
        candidate = Path(command[2]).resolve(strict=True) if len(command) >= 3 else None
        if candidate is None or candidate.name != "noctalia" or not re.fullmatch(r"/[A-Za-z0-9._/-]+", str(candidate)):
            raise RuntimeError("Owner Super+Tab bridge review requires the exact staged Noctalia binary")
        compositor_env["AH_REVIEW_TEST_NOCTALIA"] = str(candidate)
    with (root / "hyprland.log").open("xb") as log:
        proc = spawn(["Hyprland", "--config", repo / "tests/fixtures" / fixture],
                     env=compositor_env, cwd=root, stdout=log, stderr=sp.STDOUT)
    child = None
    def interrupt(*_):
        raise SystemExit(130)
    signal.signal(signal.SIGTERM, interrupt)
    try:
        until = time.monotonic() + 15
        while proc.poll() is None and time.monotonic() < until:
            locks = list(root.glob("hypr/*/hyprland.lock"))
            if len(locks) == 1 and (locks[0].parent / ".socket.sock").is_socket():
                folder = locks[0].parent
                values = locks[0].read_text().splitlines()
                if len(values) == 2:
                    os.environ.update(AH_REVIEW_PID=str(proc.pid), WAYLAND_DISPLAY=values[1],
                                      HYPRLAND_INSTANCE_SIGNATURE=folder.name, HYPRLAND_IPC_DIR=str(folder))
                    verify()
                    outputs = json.loads(sp.check_output(["hyprctl", "-j", "monitors"], timeout=3))
                    if not outputs or any(not o["name"].startswith("WAYLAND-") for o in outputs):
                        raise RuntimeError("Unexpected output outside Wayland backend")
                    if os.environ.get("AH_REVIEW_XWAYLAND") == "1":
                        # Aquamarine needs the absolute parent socket during
                        # backend startup. Set child Wayland identity after the
                        # nested socket is live, then reload this disposable
                        # config with Xwayland enabled so its client inherits
                        # only the child socket.
                        sp.check_output(
                            ["hyprctl", "eval",
                             'hl.env("WAYLAND_DISPLAY", "wayland-1"); '
                             'hl.env("AH_REVIEW_XWAYLAND", "2")'],
                            text=True, timeout=3
                        )
                        sp.check_output(["hyprctl", "reload"], text=True, timeout=5)
                    break
            time.sleep(.08)
        else:
            raise RuntimeError(f"No verified child IPC. Check {root}/hyprland.log and hypr/*/hyprland.log")
        print(f"Verified child {proc.pid} · {values[1]} · {folder.name}", flush=True)
        child = spawn(command)
        return child.wait()
    finally:
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        for group in (child, proc):
            if group is None:
                continue
            try:
                os.killpg(group.pid, signal.SIGTERM)
                group.wait(timeout=4)
            except sp.TimeoutExpired:
                os.killpg(group.pid, signal.SIGKILL)
                group.wait()
            except ProcessLookupError:
                group.wait()


if __name__ == "__main__":
    if sys.argv[1:] == ["--verify"]:
        verify()
    else:
        sys.exit(run(sys.argv[1], sys.argv[2:]))
