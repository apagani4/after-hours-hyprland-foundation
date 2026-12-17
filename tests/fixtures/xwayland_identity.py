"""Identify the nested Xwayland child and its inherited listener socket."""
import os
from pathlib import Path
import re
import socket
import struct

from nested_session import verify
from review import check


def parent_pid(pid):
    stat = (Path("/proc") / str(pid) / "stat").read_text()
    return int(stat[stat.rfind(")") + 2:].split()[1])


def verified_nested_xwayland():
    nested_pid = int(os.environ["AH_REVIEW_PID"])
    runtime = os.environ["XDG_RUNTIME_DIR"]
    signature = os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
    wayland = os.environ["WAYLAND_DISPLAY"]
    candidates = []

    def belongs_to_nested(pid):
        seen, current = set(), pid
        while current > 1 and current not in seen:
            if current == nested_pid:
                return True
            seen.add(current)
            current = parent_pid(current)
        return False

    for proc in Path("/proc").glob("[0-9]*"):
        try:
            pid = int(proc.name)
            if (proc.stat().st_uid != os.getuid()
                    or (proc / "comm").read_text().strip() != "Xwayland"
                    or Path(os.readlink(proc / "exe")).name != "Xwayland"
                    or not belongs_to_nested(pid)):
                continue
            selected = {}
            for item in (proc / "environ").read_bytes().split(b"\0"):
                key, separator, value = item.partition(b"=")
                if separator and key in (b"DISPLAY", b"WAYLAND_DISPLAY", b"XDG_RUNTIME_DIR",
                                         b"HYPRLAND_INSTANCE_SIGNATURE", b"XAUTHORITY"):
                    selected[key.decode()] = value.decode(errors="replace")
            argv = [part.decode(errors="replace") for part in
                    (proc / "cmdline").read_bytes().split(b"\0") if part]
            if (selected.get("WAYLAND_DISPLAY") != wayland
                    or selected.get("XDG_RUNTIME_DIR") != runtime
                    or selected.get("HYPRLAND_INSTANCE_SIGNATURE") != signature
                    or not all(flag in argv for flag in ("-rootless", "-displayfd", "-listenfd"))):
                continue
            candidates.append((pid, argv, selected))
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            continue
    check(len(candidates) == 1, "Could not identify one nested Xwayland child")
    pid, argv, selected = candidates[0]
    match = re.fullmatch(r":([1-9][0-9]*)(?:\.[0-9]+)?", selected.get("DISPLAY", ""))
    check(match is not None, "Nested Xwayland returned an unsafe display name")
    display = selected["DISPLAY"]
    x_socket = Path("/tmp/.X11-unix") / ("X" + match.group(1))
    check(x_socket.is_socket() and x_socket.stat().st_uid == os.getuid(),
          "Nested Xwayland socket is missing or has an unexpected owner")
    with socket.socket(socket.AF_UNIX) as peer:
        peer.settimeout(1)
        peer.connect(str(x_socket))
        peer_pid, peer_uid, _ = struct.unpack("3i", peer.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
    # Hyprland owns the listening socket and passes its open fd to the
    # Xwayland child. Linux SO_PEERCRED reports the listener creator, therefore
    # the PID is Hyprland while the separately checked child serves the fd.
    check((peer_pid, peer_uid) == (nested_pid, os.getuid()),
          "X11 listener peer is not the verified nested compositor owner")
    auth = selected.get("XAUTHORITY")
    if not auth and "-auth" in argv:
        index = argv.index("-auth")
        if index + 1 < len(argv): auth = argv[index + 1]
    if auth:
        auth_path = Path(auth).resolve(strict=True)
        check(auth_path.is_relative_to(verify().resolve()), "Nested Xauthority escaped the review root")
        auth = str(auth_path)
    return display, x_socket, auth, pid
