"""Identify the nested Xwayland child that serves its compositor listener."""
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


def command_line(proc):
    return [part.decode(errors="replace") for part in
            (proc / "cmdline").read_bytes().split(b"\0") if part]


def socket_inode(proc, fd):
    target = os.readlink(proc / "fd" / str(fd))
    match = re.fullmatch(r"socket:\[(\d+)\]", target)
    return match.group(1) if match else None


def listener_path(inode):
    for line in Path("/proc/net/unix").read_text().splitlines()[1:]:
        fields = line.split()
        if len(fields) >= 8 and fields[6] == inode and re.fullmatch(r"/tmp/\.X11-unix/X[1-9][0-9]*", fields[7]):
            return Path(fields[7])
    return None


def verified_nested_xwayland():
    nested_pid = int(os.environ["AH_REVIEW_PID"])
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
            argv = command_line(proc)
            if not all(flag in argv for flag in ("-rootless", "-displayfd", "-listenfd")):
                continue
            paths = set()
            for position, flag in enumerate(argv[:-1]):
                if flag != "-listenfd" or not argv[position + 1].isdecimal():
                    continue
                inode = socket_inode(proc, argv[position + 1])
                path = listener_path(inode) if inode else None
                if path is not None:
                    paths.add(path)
            if len(paths) == 1:
                candidates.append((pid, argv, paths.pop()))
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            continue
    check(len(candidates) == 1, "Could not identify one nested Xwayland child")
    pid, argv, x_socket = candidates[0]
    match = re.fullmatch(r"X([1-9][0-9]*)", x_socket.name)
    check(match is not None, "Nested Xwayland listener has an unsafe display name")
    display = ":" + match.group(1)
    check(len(argv) > 1 and argv[1] == display,
          "Xwayland command line and inherited listener disagree on DISPLAY")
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
    auth = None
    if "-auth" in argv:
        index = argv.index("-auth")
        if index + 1 < len(argv): auth = argv[index + 1]
    if auth:
        auth_path = Path(auth).resolve(strict=True)
        check(auth_path.is_relative_to(verify().resolve()), "Nested Xauthority escaped the review root")
        auth = str(auth_path)
    return display, x_socket, auth, pid
