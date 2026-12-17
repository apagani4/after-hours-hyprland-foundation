#!/usr/bin/env python3
"""Reversible, private-profile preferences for the identified Hyprland session."""
from __future__ import annotations

import fcntl
import json
import math
import os
from pathlib import Path
import re
import socket
import stat
import struct
import subprocess as sp
import sys


# Only these options can cross the helper boundary. UI input is data, never Lua.
OPTIONS = {
    "mouse_sensitivity": ("input:sensitivity", "float", -1.0, 1.0),
    "mouse_accel_profile": ("input:accel_profile", "enum", {"adaptive", "flat"}, None),
    "natural_scroll": ("input:natural_scroll", "bool", None, None),
    "focus_mode": ("input:follow_mouse", "int", 0, 3),
    "key_repeat_rate": ("input:repeat_rate", "int", 1, 200),
    "key_repeat_delay": ("input:repeat_delay", "int", 100, 2000),
    "touchpad_natural_scroll": ("input:touchpad:natural_scroll", "bool", None, None),
    "touchpad_tap_to_click": ("input:touchpad:tap_to_click", "bool", None, None),
    "touchpad_disable_while_typing": ("input:touchpad:disable_while_typing", "bool", None, None),
    "touchpad_clickfinger_behavior": ("input:touchpad:clickfinger_behavior", "bool", None, None),
    "gaps_inner": ("general:gaps_in", "css", 0, 40),
    "gaps_outer": ("general:gaps_out", "css", 0, 48),
    "border_size": ("general:border_size", "int", 0, 5),
    "corner_radius": ("decoration:rounding", "int", 0, 24),
    "shadows": ("decoration:shadow:enabled", "bool", None, None),
    "blur": ("decoration:blur:enabled", "bool", None, None),
    "animations": ("animations:enabled", "bool", None, None),
}
ADDRESS = re.compile(r"[A-Za-z0-9_-]+$")
DISPLAY = re.compile(r"wayland-[0-9]+$")
MAX_RECORD = 256 * 1024


class PreferenceError(RuntimeError):
    pass


def require(condition: bool, message: str) -> None:
    if not condition:
        raise PreferenceError(message)


def state_root() -> Path:
    value = os.environ.get("AFTER_HOURS_NOCTALIA_HOME", "")
    require(bool(value), "After Hours private profile is not identified")
    root = Path(value)
    require(root.is_absolute() and root.resolve() == root,
            "Private profile path must be absolute and canonical")
    info = root.lstat()
    require(stat.S_ISDIR(info.st_mode) and info.st_uid == os.getuid()
            and stat.S_IMODE(info.st_mode) & 0o077 == 0,
            "Private profile ownership or permissions are unsafe")
    return root


def verify_compositor(action: str = "status") -> tuple[str, int]:
    runtime = Path(os.environ.get("XDG_RUNTIME_DIR", ""))
    display = os.environ.get("WAYLAND_DISPLAY", "")
    instance = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    require(runtime.is_absolute() and DISPLAY.fullmatch(display) is not None
            and ADDRESS.fullmatch(instance) is not None,
            "Expected an identified Hyprland Wayland session")
    folder = runtime / "hypr" / instance
    require(folder.resolve() == folder, "Hyprland socket path is not canonical")
    unavailable = ("Cannot restore compositor preferences" if action == "restore"
                   else "Cannot access the recorded compositor preferences")
    try:
        lines = (folder / "hyprland.lock").read_text().splitlines()
    except FileNotFoundError as error:
        raise PreferenceError(f"{unavailable}: the Hyprland lock is missing; the preference journal was kept.") from error
    require(len(lines) == 2 and lines[1] == display and lines[0].isdigit(),
            "Hyprland lock does not match the current Wayland display")
    sock_path = folder / ".socket.sock"
    try:
        sock_info = sock_path.lstat()
    except FileNotFoundError as error:
        raise PreferenceError(f"{unavailable}: the Hyprland command socket is missing; the preference journal was kept.") from error
    require(stat.S_ISSOCK(sock_info.st_mode) and sock_info.st_uid == os.getuid(),
            "Hyprland command socket is not owned by this user")
    with socket.socket(socket.AF_UNIX) as sock:
        sock.settimeout(3)
        try:
            sock.connect(str(sock_path))
        except (ConnectionRefusedError, FileNotFoundError) as error:
            raise PreferenceError(f"{unavailable}: the Hyprland command socket is no longer listening; "
                                  "the preference journal was kept.") from error
        pid, uid, _ = struct.unpack(
            "3i", sock.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
    require(uid == os.getuid() and str(pid) == lines[0],
            "Hyprland socket peer differs from the compositor lock")
    require((Path("/proc") / str(pid)).stat().st_uid == os.getuid(),
            "Hyprland process owner changed")
    return instance, pid


def hyprctl(instance: str, *args: str, allow_failure: bool = False) -> str:
    result = sp.run(["hyprctl", "--instance", instance, *args], text=True,
                    capture_output=True, timeout=5)
    if result.returncode and not allow_failure:
        raise PreferenceError(result.stderr.strip() or result.stdout.strip()
                              or "Hyprland IPC command failed")
    return result.stdout.strip()


def refs(root: Path) -> tuple[Path, Path, Path]:
    return (root / "compositor-preferences.json",
            root / "compositor-preferences.active",
            root / "compositor-preferences.lock")


def raw_option(instance: str, key: str) -> dict:
    option = OPTIONS[key][0]
    try:
        result = json.loads(hyprctl(instance, "-j", "getoption", option))
    except (ValueError, PreferenceError) as error:
        raise PreferenceError(f"Hyprland does not expose {option}: {error}") from error
    require(isinstance(result, dict) and result.get("option") == option,
            f"Unexpected response for {option}")
    return result


def decode_value(key: str, item: dict):
    kind = OPTIONS[key][1]
    field = {"float": "float", "int": "int", "bool": "bool", "css": "css",
             "enum": "str"}[kind]
    value = item.get(field)
    require(value is not None, f"No effective value for {OPTIONS[key][0]}")
    if kind == "enum" and value == "[[EMPTY]]":
        # Hyprland reports the unset libinput default with this sentinel. Its
        # effective profile is adaptive; persist that explicit equivalent if
        # the user later changes and restores this setting.
        return "adaptive"
    if kind == "css":
        try:
            values = [int(x) for x in str(value).split()]
        except ValueError as error:
            raise PreferenceError(f"Invalid effective gaps for {key}") from error
        require(len(values) in (1, 2, 4), "Unexpected CSS gap representation")
        if len(values) == 1:
            values *= 4
        elif len(values) == 2:
            values = [values[0], values[1], values[0], values[1]]
        return values
    return value


def normalize(key: str, value):
    if OPTIONS[key][1] == "css" and type(value) is list and len(set(value)) == 1:
        return value[0]
    return value


def config_value(key: str, value):
    require(key in OPTIONS, f"Unsupported compositor preference: {key}")
    kind, low, high = OPTIONS[key][1:]
    if kind == "bool":
        require(type(value) is bool, f"{key} must be a boolean")
    elif kind == "float":
        require(type(value) in (int, float) and math.isfinite(float(value))
                and low <= float(value) <= high, f"{key} is outside its supported range")
        value = round(float(value), 2)
    elif kind == "int":
        require(type(value) is int and low <= value <= high,
                f"{key} is outside its supported range")
    elif kind == "enum":
        require(type(value) is str and value in low,
                f"{key} is not a supported choice")
    elif kind == "css":
        if type(value) is int:
            require(low <= value <= high, f"{key} is outside its supported range")
        else:
            require(type(value) is list and len(value) == 4
                    and all(type(x) is int and low <= x <= high for x in value),
                    f"{key} has invalid four-sided values")
    return value


def effective(instance: str, keys=None) -> tuple[dict, dict]:
    names = list(keys if keys is not None else OPTIONS)
    values, explicit = {}, {}
    for key in names:
        if key not in OPTIONS:
            continue
        raw = raw_option(instance, key)
        values[key] = normalize(key, decode_value(key, raw))
        explicit[key] = raw.get("set") is True
    return values, explicit


def persisted(path: Path, default):
    if not path.exists():
        return default
    info = path.lstat()
    require(stat.S_ISREG(info.st_mode) and info.st_uid == os.getuid()
            and stat.S_IMODE(info.st_mode) & 0o077 == 0
            and info.st_size <= MAX_RECORD,
            f"Unsafe preference record: {path.name}")
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError) as error:
        raise PreferenceError(f"Invalid {path.name}: {error}") from error


def write_json(path: Path, value) -> None:
    if path.exists() or path.is_symlink():
        info = path.lstat()
        require(stat.S_ISREG(info.st_mode) and info.st_uid == os.getuid()
                and stat.S_IMODE(info.st_mode) & 0o077 == 0,
                f"Refusing unsafe record: {path.name}")
    data = json.dumps(value, sort_keys=True, indent=2, allow_nan=False) + "\n"
    require(len(data.encode()) <= MAX_RECORD, "Preference record exceeds size limit")
    temp = path.with_name(path.name + f".tmp.{os.getpid()}")
    fd = os.open(temp, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600)
    try:
        with os.fdopen(fd, "w") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temp, path)
        directory = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY)
        try:
            os.fsync(directory)
        finally:
            os.close(directory)
    finally:
        temp.unlink(missing_ok=True)


def validate_preferences(value) -> dict:
    require(isinstance(value, dict) and value.get("version") == 1
            and isinstance(value.get("values"), dict), "Invalid saved compositor preferences")
    require(set(value["values"]).issubset(OPTIONS), "Unknown saved compositor preference")
    return {key: config_value(key, item) for key, item in value["values"].items()}


def lua_literal(key: str, value) -> str:
    kind = OPTIONS[key][1]
    value = config_value(key, value)
    if kind == "css":
        if type(value) is int:
            return str(value)
        names = ("top", "right", "bottom", "left")
        return "{ " + ", ".join(f"{name} = {number}" for name, number in zip(names, value)) + " }"
    if kind == "bool":
        return "true" if value else "false"
    if kind == "enum":
        return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'
    return str(value)


def nested_lua(values: dict) -> str:
    tree = {}
    for key, value in values.items():
        require(key in OPTIONS, f"Unsupported compositor preference: {key}")
        path = OPTIONS[key][0].split(":")
        node = tree
        for segment in path[:-1]:
            node = node.setdefault(segment, {})
        node[path[-1]] = (key, lua_literal(key, value))

    def render(node):
        fields = []
        for name, value in sorted(node.items()):
            if isinstance(value, dict):
                rendered = render(value)
            else:
                _, rendered = value
            fields.append(f"{name} = {rendered}")
        return "{ " + ", ".join(fields) + " }"

    return "hl.config(" + render(tree) + ")"


def raw_config_value(key: str, raw: dict):
    return config_value(key, decode_value(key, raw))


def apply_values(instance: str, values: dict) -> dict:
    if not values:
        return effective(instance)[0]
    requested = {key: config_value(key, value) for key, value in values.items()}
    before_raw = {key: raw_option(instance, key) for key in requested}
    before = {key: normalize(key, decode_value(key, item)) for key, item in before_raw.items()}
    try:
        response = hyprctl(instance, "eval", nested_lua(requested))
        require(response == "ok", "Hyprland rejected the compositor preferences")
        actual, _ = effective(instance, requested)
        expected = {key: normalize(key, value) for key, value in requested.items()}
        require(actual == expected, "Applied preferences differ from requested values")
        return actual
    except Exception as error:
        try:
            rollback = {key: raw_config_value(key, raw) for key, raw in before_raw.items()}
            hyprctl(instance, "eval", nested_lua(rollback), allow_failure=True)
            restored, _ = effective(instance, before)
            require(restored == before, "Preference rollback did not restore effective values")
        except Exception as rollback_error:
            raise PreferenceError(f"Apply failed ({error}); rollback also failed ({rollback_error})") from error
        raise


def read_preferences(path: Path) -> dict:
    return validate_preferences(persisted(path, {"version": 1, "values": {}}))


def read_journal(path: Path):
    journal = persisted(path, None)
    if journal is not None:
        require(isinstance(journal, dict) and journal.get("version") == 1
                and isinstance(journal.get("before_raw"), dict)
                and isinstance(journal.get("before"), dict)
                and isinstance(journal.get("last_applied"), dict), "Invalid active preference journal")
    return journal


def new_transaction(journal: dict, intended: dict, preferences_before: dict,
                    preferences_after: dict, before_raw: dict, before: dict) -> dict:
    tx = {"phase": "applying", "intended": intended, "before_raw": before_raw,
          "before": before, "preferences_before": preferences_before,
          "preferences_after": preferences_after}
    journal["transaction"] = tx
    return tx


def perform_change(root: Path, instance: str, journal: dict, intended: dict,
                   desired_preferences: dict, before_doc: dict) -> dict:
    prefs_path, journal_path, _ = refs(root)
    current, _ = effective(instance, intended)
    raw_before = {key: raw_option(instance, key) for key in intended}
    intended = {key: config_value(key, value) for key, value in intended.items()}
    desired_doc = {"version": 1, "values": desired_preferences}
    tx = new_transaction(journal, intended, before_doc, desired_doc,
                         raw_before, current)
    write_json(journal_path, journal)
    try:
        actual = apply_values(instance, intended) if intended else current
        tx["phase"] = "committing"
        tx["last_after"] = actual
        write_json(journal_path, journal)
        write_json(prefs_path, desired_doc)
        journal["last_applied"].update(actual)
        journal["transaction"] = None
        write_json(journal_path, journal)
        return actual
    except Exception:
        # apply_values attempts an immediate value-checked rollback. If it
        # failed, preserve the applying journal for explicit session recovery.
        now, _ = effective(instance, intended)
        if all(now.get(key) == current.get(key) for key in intended):
            journal["transaction"] = None
            write_json(journal_path, journal)
        raise


def recover_transaction(root: Path, instance: str, journal: dict) -> list[str]:
    tx = journal.get("transaction")
    if not tx:
        return []
    _, journal_path, _ = refs(root)
    require(isinstance(tx, dict) and tx.get("phase") in ("applying", "committing"),
            "Unknown interrupted preference transaction")
    if tx["phase"] == "committing":
        write_json(refs(root)[0], tx["preferences_after"])
        journal["last_applied"].update(tx.get("last_after", {}))
        journal["transaction"] = None
        write_json(journal_path, journal)
        return ["completed"]
    current, _ = effective(instance, tx["intended"])
    safe = {key: raw_config_value(key, tx["before_raw"][key])
            for key, value in tx["intended"].items()
            if current.get(key) == normalize(key, value)}
    if safe:
        apply_values(instance, safe)
    write_json(refs(root)[0], tx["preferences_before"])
    journal["transaction"] = None
    write_json(journal_path, journal)
    return sorted(safe)


def begin(root: Path, instance: str) -> dict:
    prefs_path, journal_path, _ = refs(root)
    require(not journal_path.exists(), "An After Hours compositor preference session is already recorded")
    saved_doc = persisted(prefs_path, {"version": 1, "values": {}})
    saved = validate_preferences(saved_doc)
    before_raw = {key: raw_option(instance, key) for key in OPTIONS}
    before = {key: normalize(key, decode_value(key, item)) for key, item in before_raw.items()}
    journal = {"version": 1, "instance": instance, "before_raw": before_raw,
               "before": before, "last_applied": dict(before), "transaction": None}
    write_json(journal_path, journal)
    try:
        if saved:
            perform_change(root, instance, journal, saved, saved, saved_doc)
    except Exception:
        # Keep the active record when a safe rollback could not be completed.
        # The enclosing session start then fails and `restore` can retry.
        raise
    return status(root, instance)


def status(root: Path, instance: str) -> dict:
    prefs_path, journal_path, _ = refs(root)
    journal = read_journal(journal_path)
    recovered = []
    if journal:
        require(journal.get("instance") == instance,
                "Preference journal belongs to another compositor instance")
        recovered = recover_transaction(root, instance, journal)
    values, explicit = effective(instance)
    journal = read_journal(journal_path)
    devices = json.loads(hyprctl(instance, "-j", "devices"))
    mice = devices.get("mice", [])
    touchpad = any("touchpad" in str(item.get("name", "")).lower() for item in mice)
    return {"values": values, "explicit": explicit,
            "saved": read_preferences(prefs_path),
            "baseline": journal.get("before", {}) if journal else {},
            "last_applied": journal.get("last_applied", {}) if journal else {},
            "touchpad_available": touchpad, "session_active": journal is not None,
            "recovered_transaction": recovered}


def apply_patch(root: Path, instance: str, document: dict) -> dict:
    prefs_path, journal_path, _ = refs(root)
    journal = read_journal(journal_path)
    require(isinstance(journal, dict) and journal.get("instance") == instance,
            "No matching After Hours compositor session is active")
    require(journal.get("transaction") is None, "Finish recovery before editing compositor preferences")
    require(isinstance(document, dict) and isinstance(document.get("values"), dict)
            and isinstance(document.get("expected"), dict), "Invalid Apply request")
    values = document["values"]
    expected = document["expected"]
    require(values and set(values).issubset(OPTIONS), "Apply request has no supported values")
    values = {key: config_value(key, value) for key, value in values.items()}
    current, _ = effective(instance, values)
    require(all(key in expected and expected[key] == current[key] for key in values),
            "Hyprland changed outside this panel. Refresh before applying.")
    old_doc = {"version": 1, "values": read_preferences(prefs_path)}
    desired = dict(old_doc["values"])
    for key, value in values.items():
        baseline = journal["before"].get(key)
        if normalize(key, value) == baseline:
            desired.pop(key, None)
        else:
            desired[key] = value
    perform_change(root, instance, journal, values, desired, old_doc)
    return status(root, instance)


def reset(root: Path, instance: str) -> dict:
    prefs_path, journal_path, _ = refs(root)
    journal = read_journal(journal_path)
    require(isinstance(journal, dict) and journal.get("instance") == instance,
            "No matching After Hours compositor session is active")
    saved = read_preferences(prefs_path)
    current, _ = effective(instance, saved)
    targets = {key: raw_config_value(key, journal["before_raw"][key])
               for key in saved if current.get(key) == journal["last_applied"].get(key)}
    skipped = sorted(set(saved) - set(targets))
    perform_change(root, instance, journal, targets, {},
                   {"version": 1, "values": saved})
    result = status(root, instance)
    result["reset_skipped_external"] = skipped
    return result


def restore(root: Path, instance: str) -> dict:
    _, journal_path, _ = refs(root)
    journal = read_journal(journal_path)
    if journal is None:
        return {"restored": [], "preserved_external": []}
    require(journal.get("instance") == instance,
            "Refusing to restore another compositor instance")
    recover_transaction(root, instance, journal)
    current, _ = effective(instance)
    restore_keys = [key for key, value in journal.get("last_applied", {}).items()
                    if key in journal.get("before_raw", {}) and current.get(key) == value]
    targets = {key: raw_config_value(key, journal["before_raw"][key]) for key in restore_keys}
    if targets:
        apply_values(instance, targets)
    preserved = sorted(set(journal.get("last_applied", {})) - set(restore_keys))
    journal_path.unlink()
    return {"restored": restore_keys, "preserved_external": preserved}


def main(argv: list[str]) -> int:
    require(len(argv) in (1, 2) and argv[0] in {"status", "begin", "apply", "reset", "restore"}
            and (argv[0] == "apply") == (len(argv) == 2),
            "Usage: compositor-preferences.py {status|begin|apply JSON|reset|restore}")
    root = state_root()
    _, _, lock_path = refs(root)
    fd = os.open(lock_path, os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW, 0o600)
    with os.fdopen(fd, "r+") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        action = argv[0]
        instance, _ = verify_compositor(action)
        if action == "status": result = status(root, instance)
        elif action == "begin": result = begin(root, instance)
        elif action == "reset": result = reset(root, instance)
        elif action == "restore": result = restore(root, instance)
        else:
            require(len(argv[1].encode()) <= 12000, "Apply request exceeds size limit")
            result = apply_patch(root, instance, json.loads(argv[1]))
        print(json.dumps(result, sort_keys=True))
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main(sys.argv[1:]))
    except PreferenceError as error:
        print(f"compositor-preferences: {error}", file=sys.stderr)
        raise SystemExit(1)
    except (OSError, ValueError, KeyError, TypeError, sp.SubprocessError) as error:
        print(f"compositor-preferences: operation failed: {error}", file=sys.stderr)
        raise SystemExit(1)
