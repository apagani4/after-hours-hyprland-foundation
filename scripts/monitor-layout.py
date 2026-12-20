#!/usr/bin/env python3
"""Safely preview and persist reversible Hyprland output arrangements.

Position-only changes use the Wayland output-management protocol.  Changes to
mode, scale or transform use the host Lua configuration API exposed by the
experimental session.  Neither path edits the user's Hyprland configuration
file or applies a layout automatically at login.
"""
from contextlib import contextmanager
import fcntl
import hashlib
import json
import math
import os
from pathlib import Path
import re
import secrets
import select
import socket
import stat
import struct
import subprocess as sp
import sys
import time

PROTOCOL = b"zwlr_output_manager_v1"
SECONDS = 15


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def peer(sock):
    pid, uid, _ = struct.unpack("3i", sock.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
    require(uid == os.getuid() and pid > 1, "Different compositor socket owner")
    return pid


def context():
    runtime = Path(os.environ["XDG_RUNTIME_DIR"])
    display = os.environ["WAYLAND_DISPLAY"]
    instance = os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
    require(runtime.is_absolute() and re.fullmatch(r"wayland-\d+", display)
            and re.fullmatch(r"[a-zA-Z0-9_-]+", instance), "Expected a local Hyprland Wayland session")
    review = os.environ.get("AH_REVIEW_RUNTIME")
    if review or str(runtime).startswith("/tmp/ah-review."):
        require(review and Path(review) == runtime, "Invalid review runtime")
        # The session guard puts Noctalia and its plugin helpers in a second
        # XDG profile beneath the same private root. Verify containment before
        # using the fixture's original discovery environment.
        original = {f"XDG_{key.upper()}_HOME": os.environ[f"XDG_{key.upper()}_HOME"]
                    for key in ("config", "cache", "state", "data")}
        require(all(Path(path).resolve().is_relative_to(runtime) for path in original.values()),
                "Display helper received external XDG paths")
        sys.path.insert(0, str(Path(os.environ["AH_REVIEW_REPO"]) / "tests/fixtures"))
        from review import inspect
        try:
            os.environ.update({key: str(runtime / key.split("_")[1].lower()) for key in original})
            inspect()
        finally:
            os.environ.update(original)
    folder = runtime / "hypr" / instance
    lock = (folder / "hyprland.lock").read_text().splitlines()
    require(len(lock) == 2 and lock[1] == display, "Display and Hyprland instance do not match")
    with socket.socket(socket.AF_UNIX) as ctl:
        ctl.settimeout(3)
        ctl.connect(str(folder / ".socket.sock"))
        pid = peer(ctl)
    require(str(pid) == lock[0], "Hyprland socket and lock do not match")
    return runtime, display, instance, pid


MODE_RE = re.compile(r"^(\d+)x(\d+)@([0-9]+(?:\.[0-9]+)?)Hz$")


def mode_values(mode):
    match = MODE_RE.fullmatch(str(mode))
    require(match is not None, "Invalid monitor mode")
    width, height, refresh = int(match.group(1)), int(match.group(2)), float(match.group(3))
    require(320 <= width <= 16384 and 320 <= height <= 16384
            and math.isfinite(refresh) and 1 <= refresh <= 1000,
            "Invalid monitor mode")
    return width, height, refresh


def canonical_mode(mode):
    width, height, refresh = mode_values(mode)
    return f"{width}x{height}@{refresh:g}Hz"


def current_mode(monitor):
    modes = monitor.get("availableModes") or []
    for mode in modes:
        try:
            width, height, refresh = mode_values(mode)
        except RuntimeError:
            continue
        if width == monitor["width"] and height == monitor["height"] \
                and abs(refresh - monitor["refreshRate"]) < 0.02:
            return canonical_mode(mode)
    return f'{monitor["width"]}x{monitor["height"]}@{monitor["refreshRate"]:g}Hz'


def mode_for_hyprland(mode):
    # hl.monitor follows Hyprland's monitor-rule spelling and does not use
    # the "Hz" suffix returned by `monitors -j`.
    width, height, refresh = mode_values(mode)
    return f"{width}x{height}@{refresh:g}"


def monitors():
    result = json.loads(sp.check_output(["hyprctl", "-j", "monitors"], timeout=4))
    snapshot = {}
    for monitor in result:
        values = {key: monitor[key] for key in ("id", "x", "y", "width", "height",
                   "scale", "transform", "refreshRate", "mirrorOf")}
        modes = monitor.get("availableModes") or []
        require(isinstance(modes, list) and all(isinstance(mode, str) for mode in modes),
                "Invalid monitor capabilities")
        values["availableModes"] = modes
        values["mode"] = current_mode(monitor)
        snapshot[monitor["name"]] = values
    return snapshot


def logical_size(monitor):
    width, height = monitor["width"], monitor["height"]
    if monitor["transform"] % 2:
        width, height = height, width
    return round(width / monitor["scale"]), round(height / monitor["scale"])


class OutputManager:
    """Small position-only subset of the wlr-output-management-v1 wire protocol."""

    def __init__(self, transport):
        self.transport = transport
        self.heads = {}
        self.manager = 4
        self.serial = None

    def request(self, obj, opcode, *args, extra=b""):
        body = struct.pack(f"={len(args)}I", *(arg & 0xFFFFFFFF for arg in args)) + extra
        self.transport.sendall(struct.pack("=II", obj, ((8 + len(body)) << 16) | opcode) + body)

    def receive(self, size):
        data = bytearray()
        while len(data) < size:
            block = self.transport.recv(size - len(data))
            require(block, "Wayland disconnected")
            data.extend(block)
        return data

    def event(self):
        obj, header = struct.unpack("=II", self.receive(8))
        size, opcode = header >> 16, header & 0xFFFF
        require(size >= 8 and size % 4 == 0, "Invalid Wayland event size")
        body = self.receive(size - 8)
        if obj == 1 and opcode == 0:  # wl_display.error
            raise RuntimeError("The compositor rejected the output protocol request")
        return obj, opcode, body

    def registry(self):
        self.request(1, 1, 2)  # wl_display.get_registry
        self.request(1, 0, 3)  # wl_display.sync
        global_name = None
        while True:
            obj, opcode, body = self.event()
            if obj == 3:
                break
            if obj == 2 and opcode == 0:  # wl_registry.global
                number, length = struct.unpack_from("=II", body)
                if bytes(body[8:8 + length - 1]) == PROTOCOL:
                    version = struct.unpack_from("=I", body, (8 + length + 3) & ~3)[0]
                    if version >= 3:
                        global_name = number
        require(global_name is not None, "The compositor did not offer Wayland output management")
        name = PROTOCOL + b"\0"
        self.request(2, 0, extra=struct.pack("=II", global_name, len(name)) +
                     name.ljust((len(name) + 3) & ~3, b"\0") + struct.pack("=II", 3, self.manager))

    def event_state(self, obj, opcode, body):
        if obj == self.manager:
            if opcode == 0:  # zwlr_output_manager_v1.head
                self.heads[struct.unpack("=I", body)[0]] = {}
            elif opcode == 1:  # done
                self.serial, = struct.unpack("=I", body)
            elif opcode == 2:  # finished
                raise RuntimeError("The compositor withdrew output management")
        elif obj in self.heads:
            head = self.heads[obj]
            if opcode == 0:  # zwlr_output_head_v1.name
                length, = struct.unpack_from("=I", body)
                head["name"] = bytes(body[4:4 + length - 1]).decode()
            elif opcode == 4:  # enabled
                head["enabled"] = bool(struct.unpack("=i", body)[0])
            elif opcode == 6:  # position
                head["position"] = list(struct.unpack("=ii", body))
            elif opcode == 9:  # finished
                del self.heads[obj]

    def apply(self, before, after, targets):
        self.registry()
        while self.serial is None:
            self.event_state(*self.event())
        enabled = {head["name"]: (obj, head["position"]) for obj, head in self.heads.items() if head.get("enabled")}
        require({name: position for name, (_, position) in enabled.items()} == positions(before),
                "Outputs changed before the Wayland request")
        conf = 5
        self.request(self.manager, 0, conf, self.serial)  # create_configuration
        # Hyprland applies only the supplied heads. Avoid introducing an
        # enable-state override on unrelated monitors or touching disabled heads.
        for child, name in enumerate(sorted(targets), 6):
            obj, _ = enabled[name]
            self.request(conf, 0, child, obj)  # enable_head, only for heads already enabled
            self.request(child, 2, after[name]["x"], after[name]["y"])  # set_position
        self.request(conf, 2)  # apply. Hyprland 0.57.2 implements 'test' as a success stub.
        woke_compositor = False
        while True:
            # Hyprland commits pending monitor state from render prechecks.
            # If everything is idle (including after a shell crash), request
            # a compositor-owned notification to schedule a frame.
            ready, _, _ = select.select([self.transport], [], [], 2)
            if not ready:
                if woke_compositor:
                    raise RuntimeError("The compositor did not acknowledge the display layout")
                sp.run(["hyprctl", "notify", "1", "800", "0", "After Hours · Display layout"],
                       check=True, stdout=sp.DEVNULL, timeout=3)
                woke_compositor = True
                continue
            obj, opcode, body = self.event()
            if obj == conf:
                require(opcode == 0, "The output configuration failed or was cancelled")
                return
            self.event_state(obj, opcode, body)


def positions(snapshot):
    return {key: [out["x"], out["y"]] for key, out in snapshot.items()}


def saved_file():
    root = Path(os.environ["XDG_STATE_HOME"])
    require(root.is_absolute() and root.resolve() == root, "Invalid persistent state root")
    directory = root / "after-hours"
    directory.mkdir(mode=0o700, exist_ok=True)
    metadata = directory.lstat()
    require(metadata.st_uid == os.getuid() and stat.S_IMODE(metadata.st_mode) & 0o077 == 0,
            "Unverified persistent display state")
    return directory / "display-layout.json"


def save_layout(snapshot):
    file = saved_file()
    record = {"version": 2, "monitors": snapshot}
    write(file, record)
    file.chmod(0o600)


def load_layout():
    file = saved_file()
    if not file.exists():
        return None
    metadata = file.lstat()
    require(metadata.st_uid == os.getuid() and stat.S_IMODE(metadata.st_mode) & 0o077 == 0,
            "Unverified persistent display state")
    record = json.loads(file.read_text())
    require(record.get("version") in (1, 2) and isinstance(record.get("monitors"), dict),
            "Invalid saved display layout")
    monitors_saved = record["monitors"]
    require(monitors_saved and all(isinstance(name, str) and isinstance(value, dict)
                                   for name, value in monitors_saved.items()),
            "Invalid saved display layout")
    require(all(isinstance(value.get("x"), int) and not isinstance(value.get("x"), bool)
                and isinstance(value.get("y"), int) and not isinstance(value.get("y"), bool)
                and -10000000 <= value["x"] <= 10000000
                and -10000000 <= value["y"] <= 10000000
                for value in monitors_saved.values()), "Invalid saved display coordinates")
    if record["version"] == 2:
        for value in monitors_saved.values():
            mode = value.get("mode")
            require(isinstance(mode, str), "Invalid saved display mode")
            mode_values(mode)
            scale = value.get("scale")
            require(isinstance(scale, (int, float)) and not isinstance(scale, bool)
                    and math.isfinite(float(scale)) and .5 <= float(scale) <= 4,
                    "Invalid saved display scale")
            transform = value.get("transform")
            require(isinstance(transform, int) and not isinstance(transform, bool)
                    and 0 <= transform <= 7, "Invalid saved display transform")
    return monitors_saved


def compatible_layout(current, saved):
    if set(current) != set(saved):
        return False
    old_immutable = ("width", "height", "scale", "transform", "refreshRate", "mirrorOf")
    for name in current:
        present = saved[name]
        if "mode" not in present:
            if not all(current[name].get(key) == present.get(key) for key in old_immutable):
                return False
            continue
        try:
            wanted_mode = canonical_mode(present["mode"])
            available = {canonical_mode(mode) for mode in current[name].get("availableModes", [])}
            if wanted_mode not in available and wanted_mode != canonical_mode(current[name]["mode"]):
                return False
            scale = float(present["scale"])
            if not math.isfinite(scale) or not .5 <= scale <= 4:
                return False
            transform = present["transform"]
            if not isinstance(transform, int) or not 0 <= transform <= 7:
                return False
            if present.get("mirrorOf", current[name].get("mirrorOf")) != current[name].get("mirrorOf"):
                return False
        except (RuntimeError, TypeError, ValueError, KeyError):
            return False
    return True


def layout_matches(current, saved):
    if not compatible_layout(current, saved):
        return False
    for name, present in saved.items():
        current_monitor = current[name]
        if (current_monitor["x"], current_monitor["y"]) != (present["x"], present["y"]):
            return False
        if "mode" not in present:
            continue
        try:
            if canonical_mode(current_monitor["mode"]) != canonical_mode(present["mode"]):
                return False
            if abs(float(current_monitor["scale"]) - float(present["scale"])) > .001:
                return False
            if current_monitor["transform"] != present["transform"]:
                return False
        except (RuntimeError, TypeError, ValueError, KeyError):
            return False
    return True


def saved_target(current, saved):
    after = {name: {**current[name], "x": saved[name]["x"], "y": saved[name]["y"]}
             for name in current}
    native = False
    for name, present in saved.items():
        if "mode" not in present:
            continue
        native = True
        width, height, refresh = mode_values(present["mode"])
        after[name].update({"mode": canonical_mode(present["mode"]), "width": width,
                            "height": height, "refreshRate": refresh,
                            "scale": float(present["scale"]),
                            "transform": present["transform"]})
    return after, native


def non_overlapping(snapshot):
    entries = [(name, *logical_size(monitor)) for name, monitor in snapshot.items()]
    for index, (name, width, height) in enumerate(entries):
        left, top = snapshot[name]["x"], snapshot[name]["y"]
        for other, other_width, other_height in entries[index + 1:]:
            other_left, other_top = snapshot[other]["x"], snapshot[other]["y"]
            require(left + width <= other_left or other_left + other_width <= left
                    or top + height <= other_top or other_top + other_height <= top,
                    "The requested screen settings overlap another screen")


def native_monitor_rule(name, monitor):
    require(re.fullmatch(r"[A-Za-z0-9_.:-]{1,128}", name) is not None,
            "Invalid monitor name")
    mode = mode_for_hyprland(monitor["mode"])
    position = f'{monitor["x"]}x{monitor["y"]}'
    scale = f'{float(monitor["scale"]):g}'
    transform = str(monitor["transform"])
    # The payload is passed as one argv item to hyprctl; JSON quoting is safe
    # Lua string quoting for the validated output name and numeric fields.
    return ("hl.monitor({output=" + json.dumps(name) + ",mode=" + json.dumps(mode)
            + ",position=" + json.dumps(position) + ",scale=" + scale
            + ",transform=" + transform + "})")


def apply_native(context_id, before, after, targets):
    require(context() == context_id and monitors() == before, "Outputs changed before applying")
    changed = [name for name in targets if before[name] != after[name]]
    try:
        for name in changed:
            result = sp.run(["hyprctl", "eval", native_monitor_rule(name, after[name])],
                            text=True, capture_output=True, timeout=5)
            require(result.returncode == 0 and result.stdout.strip() == "ok",
                    result.stderr.strip() or result.stdout.strip() or "Monitor settings rejected")
        require(monitors() == after, "Compositor result differs from the preview")
    except Exception:
        # A mode/scale/transform update is not a transactional compositor
        # primitive. Try to restore the complete verified snapshot before
        # surfacing the failure; never silently leave a partial update.
        try:
            current = monitors()
            for name in changed:
                if current.get(name) != before.get(name):
                    result = sp.run(["hyprctl", "eval", native_monitor_rule(name, before[name])],
                                    text=True, capture_output=True, timeout=5)
                    require(result.returncode == 0 and result.stdout.strip() == "ok",
                            "Monitor rollback was rejected")
            require(monitors() == before, "Monitor rollback did not restore the verified state")
        except Exception as rollback_error:
            raise RuntimeError(f"Monitor settings failed and rollback failed: {rollback_error}")
        raise


def apply(context_id, before, after, targets):
    runtime, display, _, pid = context_id
    require(context() == context_id and monitors() == before, "Outputs changed before applying")
    with socket.socket(socket.AF_UNIX) as conn:
        conn.settimeout(4)
        conn.connect(str(runtime / display))
        require(peer(conn) == pid, "Wayland socket changed")
        OutputManager(conn).apply(before, after, targets)
    require(monitors() == after, "Compositor result differs from the preview")


def relative(snapshot, target, anchor, direction, offset):
    require(target in snapshot and anchor in snapshot and target != anchor, "Choose two different screens")
    require(all(m["mirrorOf"] == "none" for m in snapshot.values()), "Mirrored layouts must be changed in Hyprland")
    require(re.fullmatch(r"-?\d{1,5}", offset) is not None,
            "Enter a whole number for the offset")
    offset = int(offset)
    fixed, moving = snapshot[anchor], snapshot[target]
    fw, fh = logical_size(fixed)
    mw, mh = logical_size(moving)
    require(direction in ("left", "right", "above", "below"), "Unknown direction")
    if direction in ("left", "right"):
        require(-mh < offset < fh, "The two screens must share an edge")
        x = fixed["x"] + (fw if direction == "right" else -mw)
        y = fixed["y"] + offset
    else:
        require(-mw < offset < fw, "The two screens must share an edge")
        x = fixed["x"] + offset
        y = fixed["y"] + (fh if direction == "below" else -mh)
    after = {**snapshot, target: {**moving, "x": x, "y": y}}
    for name, other in snapshot.items():
        w, h = logical_size(other)
        if name != target:
            require(x + mw <= other["x"] or x >= other["x"] + w
                    or y + mh <= other["y"] or y >= other["y"] + h, "The layout overlaps another screen")
    require(after != snapshot, "The screen is already in that position")
    return after


def clock():
    return time.clock_gettime(time.CLOCK_BOOTTIME)


@contextmanager
def transaction(directory):
    directory.mkdir(mode=0o700, exist_ok=True)
    metadata = directory.lstat()
    require(stat.S_ISDIR(metadata.st_mode) and metadata.st_uid == os.getuid()
            and metadata.st_mode & 0o077 == 0, "Unverified display journal")
    file = directory / "layout.json"
    with (directory / "lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield file, json.loads(file.read_text()) if file.exists() else None


def write(file, record):
    pending = file.with_suffix(".new")
    with pending.open("w") as out:
        json.dump(record, out)
        out.flush()
        os.fsync(out.fileno())
    pending.replace(file)


def execute(op, args):
    context_id = context()
    runtime, _, instance, _ = context_id
    directory = runtime / "hypr" / instance / "after-hours-displays"
    if op == "expire":
        # Separate session and independent of Noctalia. Stop when confirmed
        # or reverted, including when a new transaction replaces this one.
        while True:
            with transaction(directory) as (_, record):
                if not record or record["token"] != args[0] or record["kept"]:
                    return
                remaining = record["deadline"] - clock()
            if remaining <= 0:
                break
            time.sleep(min(remaining, 1))
    with transaction(directory) as (file, record):
        current = monitors()
        if op == "status":
            saved = load_layout()
            compatible = bool(saved and compatible_layout(current, saved))
            return {"monitors": current, "saved": compatible,
                    "saved_active": bool(compatible and layout_matches(current, saved)),
                    "pending": bool(record and not record["kept"]),
                    "remaining": max(0, int(record["deadline"] - clock() + .99)) if record else 0,
                    "undo": bool(record and current == record["after"])}
        if op == "preview":
            require(not record or record["kept"], "Confirm or revert the current preview first")
            require(args[0] == layout_token(current), "Outputs changed. Reopen Displays and try again")
            after = relative(current, *args[1:])
            record = {"token": secrets.token_hex(16), "deadline": clock() + SECONDS,
                      "before": current, "after": after, "kept": False, "method": "position",
                      "targets": [args[1]]}
            write(file, record)
            with (directory / "recovery.log").open("ab") as log:
                try:
                    sp.Popen([sys.executable, __file__, "expire", record["token"]], start_new_session=True,
                             stdin=sp.DEVNULL, stdout=log, stderr=log)
                except OSError:
                    file.unlink()
                    raise
            apply(context_id, current, after, record["targets"])
        elif op == "swap":
            require(not record or record["kept"], "Confirm or revert the current preview first")
            require(args[0] == layout_token(current), "Outputs changed. Reopen Displays and try again")
            target, anchor = args[1:]
            require(target in current and anchor in current and target != anchor,
                    "Choose two different screens")
            require(all(m["mirrorOf"] == "none" for m in current.values()),
                    "Mirrored layouts must be changed in Hyprland")
            after = {
                **current,
                target: {**current[target], "x": current[anchor]["x"], "y": current[anchor]["y"]},
                anchor: {**current[anchor], "x": current[target]["x"], "y": current[target]["y"]},
            }
            non_overlapping(after)
            require(after != current, "The screens are already in that arrangement")
            record = {"token": secrets.token_hex(16), "deadline": clock() + SECONDS,
                      "before": current, "after": after, "kept": False,
                      "method": "position", "targets": [target, anchor]}
            write(file, record)
            with (directory / "recovery.log").open("ab") as log:
                try:
                    sp.Popen([sys.executable, __file__, "expire", record["token"]], start_new_session=True,
                             stdin=sp.DEVNULL, stdout=log, stderr=log)
                except OSError:
                    file.unlink()
                    raise
            apply(context_id, current, after, record["targets"])
        elif op == "preview_settings":
            require(not record or record["kept"], "Confirm or revert the current preview first")
            require(args[0] == layout_token(current), "Outputs changed. Reopen Displays and try again")
            target, mode, scale_text, transform_text = args[1:]
            require(target in current, "Unknown screen")
            require(mode in current[target].get("availableModes", [])
                    or canonical_mode(mode) == canonical_mode(current[target]["mode"]),
                    "This mode is not available on the selected screen")
            width, height, refresh = mode_values(mode)
            try:
                scale = float(scale_text)
            except (TypeError, ValueError):
                raise RuntimeError("Invalid screen scale")
            require(math.isfinite(scale) and .5 <= scale <= 4, "Invalid screen scale")
            try:
                transform = int(transform_text)
            except (TypeError, ValueError):
                raise RuntimeError("Invalid screen orientation")
            require(0 <= transform <= 7 and str(transform) == str(transform_text),
                    "Invalid screen orientation")
            after = {**current, target: {**current[target], "mode": canonical_mode(mode),
                    "width": width, "height": height, "refreshRate": refresh,
                    "scale": scale, "transform": transform}}
            require(after != current, "The selected screen settings are already active")
            non_overlapping(after)
            record = {"token": secrets.token_hex(16), "deadline": clock() + SECONDS,
                      "before": current, "after": after, "kept": False, "method": "native",
                      "targets": [target]}
            write(file, record)
            with (directory / "recovery.log").open("ab") as log:
                try:
                    sp.Popen([sys.executable, __file__, "expire", record["token"]], start_new_session=True,
                             stdin=sp.DEVNULL, stdout=log, stderr=log)
                except OSError:
                    file.unlink()
                    raise
            apply_native(context_id, current, after, record["targets"])
        elif op == "keep":
            require(record and not record["kept"] and clock() < record["deadline"], "Preview expired")
            require(current == record["after"], "A screen changed outside this preview")
            write(file, {**record, "kept": True})
        elif op == "save":
            require(not record or record["kept"], "Confirm or revert the current preview first")
            save_layout(current)
        elif op == "restore_saved":
            require(not record or record["kept"], "Confirm or revert the current preview first")
            saved = load_layout()
            require(saved and compatible_layout(current, saved),
                    "No compatible saved display layout is available")
            after, native = saved_target(current, saved)
            non_overlapping(after)
            require(after != current, "The saved display layout is already active")
            record = {"token": secrets.token_hex(16), "deadline": clock() + SECONDS,
                      "before": current, "after": after, "kept": False,
                      "method": "native" if native else "position", "targets": list(after)}
            write(file, record)
            with (directory / "recovery.log").open("ab") as log:
                try:
                    sp.Popen([sys.executable, __file__, "expire", record["token"]], start_new_session=True,
                             stdin=sp.DEVNULL, stdout=log, stderr=log)
                except OSError:
                    file.unlink()
                    raise
            if record["method"] == "native":
                apply_native(context_id, current, after, record["targets"])
            else:
                apply(context_id, current, after, record["targets"])
        elif op in ("revert", "expire"):
            if not record or (op == "expire" and (record["token"] != args[0] or record["kept"])):
                return
            if current in (record["after"], record["before"]):
                # Reassert the old position even when no frame acknowledged
                # the preview. This also supersedes a queued preview.
                if record.get("method") == "native":
                    apply_native(context_id, current, record["before"], record["targets"])
                else:
                    apply(context_id, current, record["before"], record["targets"])
            else:
                # Do not impose a stale layout after a hotplug or another
                # configurator changed the outputs. A failed revert is visible.
                file.unlink()
                raise RuntimeError("Screens changed outside this preview. Current layout retained")
            file.unlink()
        else:
            raise RuntimeError("Unknown display action")
    return execute("status", [])


def layout_token(snapshot):
    # This is confirmation of a fresh preview, not a secret.
    return hashlib.sha256(json.dumps(snapshot, sort_keys=True).encode()).hexdigest()


if __name__ == "__main__":
    os.umask(0o077)
    try:
        operation, *arguments = sys.argv[1:]
        data = execute(operation, arguments)
        if data is not None:
            data["layout"] = layout_token(data["monitors"])
            print(json.dumps(data))
    except (OSError, RuntimeError, ValueError, KeyError, TypeError, IndexError, sp.SubprocessError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(1)
