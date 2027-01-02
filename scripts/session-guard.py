"""One-shot process ownership checks for noctalia-session.sh (Linux)."""
import json
import os
from pathlib import Path
import re
import select
import signal
import socket
import stat
import struct
import subprocess as sp
import sys
import time

REPO = Path(__file__).resolve().parents[1]
UNITS = {"swaync": "swaync.service", "quickshell": "after-hours-quickshell.service",
         "hyprpaper": "after-hours-hyprpaper.service"}
ROLES = {*UNITS, "waybar"}
SESSION = ("XDG_RUNTIME_DIR", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE")
CALLER_XDG = ("XDG_CONFIG_HOME", "XDG_STATE_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_DATA_DIRS")
COMPOSITOR_MARKERS = ("window-treatment.active", "super-launcher.active",
                      "overview-binding.active", "compositor-preferences.active",
                      "window-switcher.active")
PROC_ROOT = Path("/proc")


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def session():
    return [os.environ[key] for key in SESSION]


def save(path, data):
    tmp = path.with_suffix(".new")
    with tmp.open("w") as file:
        json.dump({"session": session(), **data}, file)
        file.flush()
        os.fsync(file.fileno())
    tmp.replace(path)


def load(path):
    data = json.loads(path.read_text())
    require(isinstance(data, dict) and data.get("session") == session(),
            "Record belongs to a different compositor. No action taken; run after-hours.py recover for compositor-aware recovery.")
    return data


def matches(proc):
    return matches_values(proc, {key: os.environ[key] for key in SESSION})


def matches_values(proc, values):
    if not isinstance(values, dict) or any(not isinstance(values.get(key), str) or "\0" in values[key]
                                           for key in SESSION):
        return False
    env = (proc / "environ").read_bytes().split(b"\0")
    return all(os.fsencode(key + "=" + values[key]) in env for key in SESSION)


def stamp(proc):
    # Field 22, after the last ')' of the command name.
    return (proc / "stat").read_text().rsplit(")", 1)[1].split()[19]


def identity(proc):
    exe = (proc / "exe").stat()
    return dict(pid=int(proc.name), start=stamp(proc), device=exe.st_dev, inode=exe.st_ino)


def compositor_socket(values=None):
    values = values or dict(zip(SESSION, session()))
    runtime = values["XDG_RUNTIME_DIR"]
    signature = values["HYPRLAND_INSTANCE_SIGNATURE"]
    require(isinstance(runtime, str) and Path(runtime).is_absolute() and "\0" not in runtime
            and isinstance(signature, str) and re.fullmatch(r"[A-Za-z0-9._-]{1,128}", signature),
            "Invalid compositor socket identity")
    return Path(runtime) / "hypr" / signature / ".socket.sock"


def compositor_executable(proc):
    try:
        target = os.readlink(proc / "exe").removesuffix(" (deleted)")
        return Path(target).name.casefold() == "hyprland"
    except (FileNotFoundError, ProcessLookupError, PermissionError):
        return False


def compositor_identity(values=None):
    values = values or dict(zip(SESSION, session()))
    path = compositor_socket(values)
    with socket.socket(socket.AF_UNIX) as sock:
        sock.settimeout(1)
        sock.connect(str(path))
        pid, uid, _ = struct.unpack("3i", sock.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
    require(uid == os.getuid() and pid > 1, "Unexpected Hyprland IPC owner")
    proc = Path("/proc") / str(pid)
    require(proc.stat().st_uid == os.getuid() and compositor_executable(proc),
            "Hyprland IPC owner does not match this session")
    return identity(proc)


def terminate(record, *, runtime=False):
    pid = record["pid"]
    require(type(pid) is int and pid > 1, "Invalid process id")
    proc = Path("/proc") / str(pid)
    try:
        fd = os.pidfd_open(pid)
    except ProcessLookupError:
        return
    try:
        require(proc.stat().st_uid == os.getuid() and identity(proc) == record,
                "Process identity changed. Refusing to send a signal.")
        if review:
            require(runtime and ipc_owner() == pid,
                    "Nested review may signal only its Noctalia socket owner")
        else:
            require(matches(proc), "Process no longer belongs to this compositor")
            if runtime:
                # The recorded executable identity and compositor-scoped IPC
                # peer are sufficient here; do not read /proc/<pid>/environ.
                require(ipc_owner() == pid, "Unverified Noctalia profile or IPC owner")
        signal.pidfd_send_signal(fd, signal.SIGTERM)
        done = select.poll()
        done.register(fd, select.POLLIN)
        require(done.poll(5000), "Process did not stop. Kept recovery records.")
    except (FileNotFoundError, ProcessLookupError):
        require(not proc.exists(), "Process changed during validation")
    finally:
        os.close(fd)


def processes():
    # A nested review has its own compositor and must not inspect processes
    # from the host session. Services are already forbidden in review mode.
    if review:
        return
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if proc.stat().st_uid != os.getuid():
                continue
            name = (proc / "comm").read_text().strip()
            if name == "qs":
                name = "quickshell"
            if name not in ROLES | {"noctalia"} or not matches(proc):
                continue
            # Command-line probes are not competing shell instances.
            args = (proc / "cmdline").read_bytes().split(b"\0")
            if name == "noctalia" and args[1:2] in ([b"msg"], [b"config"], [b"--version"]):
                continue
            yield name, proc, args
        except (FileNotFoundError, ProcessLookupError):
            continue


def systemctl(*args, check=True):
    require(not review, "Service control forbidden in a review")
    result = sp.run(["systemctl", "--user", *args], check=False, text=True,
                    capture_output=True, timeout=12)
    if check and result.returncode:
        detail = result.stderr.strip() or result.stdout.strip() or "no diagnostic"
        raise RuntimeError(f"systemctl --user {' '.join(args)} failed (exit {result.returncode}): {detail}")
    return result.stdout.strip()


def unit_is_active(role):
    require(not review, "Service control forbidden in a review")
    result = sp.run(["systemctl", "--user", "is-active", "--quiet", UNITS[role]],
                    check=False, text=True, capture_output=True, timeout=12)
    if result.returncode > 3:
        detail = result.stderr.strip() or result.stdout.strip() or "no diagnostic"
        raise RuntimeError(f"systemctl --user is-active {UNITS[role]} failed (exit {result.returncode}): {detail}")
    return result.returncode == 0


def unit_pid(role):
    return systemctl("show", "-p", "MainPID", "--value", UNITS[role], check=False)


def socket_path(kind):
    require(kind in ("noctalia", "noctalia-dmenu"), "Unexpected socket type")
    return Path(os.environ["XDG_RUNTIME_DIR"]) / (kind + "-" + os.environ["WAYLAND_DISPLAY"] + ".sock")


def ipc_owner(kind="noctalia"):
    path = socket_path(kind)
    if not path.exists():
        return None
    with socket.socket(socket.AF_UNIX) as sock:
        sock.settimeout(1)
        try:
            sock.connect(str(path))
        except (ConnectionRefusedError, FileNotFoundError):
            return None
        pid, uid, _ = struct.unpack("3i", sock.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
        require(uid == os.getuid(), "Unexpected IPC owner")
        return pid


def socket_stamp(path):
    try:
        info = path.lstat()
    except FileNotFoundError:
        return None
    require(stat.S_ISSOCK(info.st_mode) and info.st_uid == os.getuid(), "Unexpected socket path")
    return [info.st_dev, info.st_ino]


def capture():
    require(ipc_owner() is None, "A Noctalia socket is already in use on this display.")
    compositor = compositor_identity()
    services = {}
    paths = {"quickshell": REPO / "components/quickshell",
             "waybar": REPO / "prototypes/waybar/config.jsonc",
             "hyprpaper": Path(os.environ["XDG_RUNTIME_DIR"]) / "after-hours-hyprpaper.conf"}
    for role, proc, args in processes():
        require(role != "noctalia", "A Noctalia instance is already active on this compositor.")
        require(not review and role not in services, f"Unexpected or duplicate service {role}")
        managed = role in UNITS and unit_pid(role) == proc.name
        require(managed or (role in paths and os.fsencode(paths[role]) in args),
                f"Unmanaged {role} on this display. Leaving it running.")
        services[role] = {"managed": managed, "identity": identity(proc)}
    require(not (services.get("quickshell", {}).get("managed") and "hyprpaper" not in services),
            "Quickshell service would start an unowned wallpaper process.")
    caller_environment = {key: os.environ[key] for key in CALLER_XDG if key in os.environ}
    save(ownership, {"services": services, "review": review, "compositor": compositor,
                     "lease": os.environ.get("AFTER_HOURS_LEASE"),
                     "caller_environment": caller_environment})
    for role, item in services.items():
        if item["managed"]:
            require(unit_pid(role) == str(item["identity"]["pid"]), "Service owner changed")
            systemctl("stop", UNITS[role])
        else:
            terminate(item["identity"])


def validated_caller_environment(data):
    caller_environment = data.get("caller_environment")
    if caller_environment is not None:
        require(isinstance(caller_environment, dict) and not (set(caller_environment) - set(CALLER_XDG))
                and all(isinstance(value, str) and len(value) <= 8192 and "\0" not in value
                        for value in caller_environment.values()),
                "Unsafe caller XDG environment in recovery record")
    return caller_environment


def read_pending_services():
    pending = root / "service-recovery.pending"
    if not pending.exists():
        return {}, {}
    try:
        data = json.loads(pending.read_text())
    except (OSError, ValueError) as error:
        raise SystemExit(f"Invalid service recovery record; refusing to remove it: {error}")
    services = data.get("services")
    caller_environment = data.get("caller_environment")
    require(isinstance(services, dict) and not (set(services) - ROLES)
            and all(isinstance(item, dict) and type(item.get("managed")) is bool
                    for item in services.values()), "Unsafe service recovery record")
    require(caller_environment is None or (isinstance(caller_environment, dict)
            and not (set(caller_environment) - set(CALLER_XDG))
            and all(isinstance(value, str) and len(value) <= 8192 and "\0" not in value
                    for value in caller_environment.values())),
            "Unsafe caller XDG environment in service recovery record")
    return services, caller_environment


def write_pending_services(services, caller_environment, *, merge=True):
    if not services:
        return
    pending = root / "service-recovery.pending"
    old_services, old_environment = read_pending_services() if merge else ({}, None)
    old_services.update(services)
    if caller_environment is not None:
        old_environment = old_environment or {}
        old_environment.update(caller_environment)
    tmp = pending.with_suffix(".pending.new")
    with tmp.open("w") as file:
        json.dump({"services": old_services, "caller_environment": old_environment}, file)
        file.flush()
        os.fsync(file.fileno())
    tmp.replace(pending)


def try_restore_services(services, caller_environment):
    """Restore known peers where possible and keep only failed roles retryable."""
    if not services:
        return {}
    require(not (review and services), "Service control forbidden in a review")
    recovery_environment = {**os.environ, "AFTER_HOURS_RESUME_ONLY": "1"}
    if caller_environment is not None:
        for key in CALLER_XDG:
            recovery_environment.pop(key, None)
        recovery_environment.update(caller_environment)
    failed = {}
    spawned = set()
    for role in ("swaync", "hyprpaper", "quickshell", "waybar"):
        if role not in services or any(name == role for name, *_ in processes()):
            continue
        try:
            if services[role].get("managed") and role != "hyprpaper":
                # The unit manager may already have restarted the service for
                # this compositor. Never start a second copy.
                if not unit_is_active(role):
                    systemctl("start", UNITS[role])
                if not unit_is_active(role):
                    raise RuntimeError(f"{UNITS[role]} is still inactive after start")
            else:
                command = [REPO / "scripts/background.sh", "start"] if role == "hyprpaper" else [
                    REPO / "scripts/shell-mode.sh", role]
                with (root / "recovery.log").open("ab") as log:
                    sp.Popen(command, start_new_session=True, stdin=sp.DEVNULL, stdout=log, stderr=log,
                             env=recovery_environment)
                spawned.add(role)
        except (OSError, RuntimeError, sp.SubprocessError) as error:
            failed[role] = services[role]
            print(f"Recovery pending for {role}: {error}", file=sys.stderr)
    if spawned:
        until = time.monotonic() + 6
        while not spawned.issubset({name for name, *_ in processes()}):
            if time.monotonic() >= until:
                active = {name for name, *_ in processes()}
                for role in spawned - active:
                    failed[role] = services[role]
                    print(f"Recovery pending for {role}: process did not appear; see recovery.log", file=sys.stderr)
                break
            time.sleep(.15)
    return failed


def restore_pending_services():
    services, caller_environment = read_pending_services()
    if not services:
        print("No auxiliary service recovery is pending")
        return
    failed = try_restore_services(services, caller_environment)
    pending = root / "service-recovery.pending"
    if failed:
        write_pending_services(failed, caller_environment, merge=False)
        print("Some auxiliary services remain pending; this does not block a new After Hours start.")
    else:
        pending.unlink(missing_ok=True)
        print("Auxiliary services restored")


def restore():
    if not ownership.exists():
        markers = [name for name in COMPOSITOR_MARKERS if (root / name).exists()]
        if markers:
            print("Session ownership record is missing; preserved recovery markers: "
                  + ", ".join(markers) + ". Run compositor-aware recovery.", file=sys.stderr)
            return
        restore_pending_services()
        return
    data = load(ownership)
    services, caller_environment = recovery_services(data)
    require(data["review"] == review, "Session type differs from its recovery record")
    pending_services, pending_environment = read_pending_services()
    pending_services.update(services)
    if caller_environment is None:
        caller_environment = pending_environment
    elif pending_environment:
        caller_environment = {**pending_environment, **caller_environment}
    failed = try_restore_services(pending_services, caller_environment)
    if failed:
        write_pending_services(failed, caller_environment, merge=False)
        print("Some auxiliary services remain pending; this does not block a new After Hours start.", file=sys.stderr)
    else:
        (root / "service-recovery.pending").unlink(missing_ok=True)
    markers = [name for name in COMPOSITOR_MARKERS if (root / name).exists()]
    if markers:
        print("Restore left compositor markers active; session-state.json was retained: "
              + ", ".join(markers), file=sys.stderr)
        return
    ownership.unlink()


def verified_runtime_alive(record):
    if not isinstance(record, dict) or type(record.get("pid")) is not int:
        return False
    proc = Path("/proc") / str(record["pid"])
    try:
        return proc.stat().st_uid == os.getuid() and identity(proc) == record and ipc_owner() == record["pid"]
    except (FileNotFoundError, ProcessLookupError, PermissionError):
        return False


def compositor_liveness(values, recorded_identity=None):
    """Return alive/dead/ambiguous using the instance IPC owner, not env inheritance."""
    path = compositor_socket(values)
    try:
        info = path.lstat()
        if not stat.S_ISSOCK(info.st_mode) or info.st_uid != os.getuid():
            return "ambiguous"
    except FileNotFoundError:
        info = None
    except OSError:
        return "ambiguous"
    if info is not None:
        with socket.socket(socket.AF_UNIX) as sock:
            sock.settimeout(1)
            try:
                sock.connect(str(path))
                pid, uid, _ = struct.unpack("3i", sock.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
            except (ConnectionRefusedError, FileNotFoundError):
                pass
            except OSError:
                return "ambiguous"
            else:
                if uid != os.getuid() or pid <= 1:
                    return "ambiguous"
                proc = PROC_ROOT / str(pid)
                try:
                    if proc.stat().st_uid != os.getuid() or not compositor_executable(proc):
                        return "ambiguous"
                    actual = identity(proc)
                except (FileNotFoundError, ProcessLookupError, PermissionError, OSError):
                    return "ambiguous"
                if recorded_identity is not None and actual != recorded_identity:
                    return "ambiguous"
                return "alive"
    # A compositor process whose IPC listener is unavailable could be starting,
    # stopping, or wedged. Its identity is ambiguous, so keep every marker.
    if recorded_identity is not None:
        proc = PROC_ROOT / str(recorded_identity["pid"])
        try:
            if proc.stat().st_uid == os.getuid() and compositor_executable(proc) \
                    and identity(proc) == recorded_identity:
                return "ambiguous"
        except (FileNotFoundError, ProcessLookupError, PermissionError, OSError):
            pass
    # With no listener, only a persisted PID/start/executable identity can
    # distinguish a dead compositor from a wedged process. Legacy records
    # without that identity remain untouched rather than scanning process
    # environments (which are inherited, mutable session data).
    return "dead" if recorded_identity is not None else "ambiguous"


def orphan_compositor_liveness(values=None):
    values = values or dict(zip(SESSION, session()))
    signature = values.get("HYPRLAND_INSTANCE_SIGNATURE")
    for marker in COMPOSITOR_MARKERS:
        path = root / marker
        if not path.exists():
            continue
        if not path.is_file() or path.is_symlink():
            return "ambiguous"
        try:
            marker_signature = json.loads(path.read_text()).get("instance") \
                if marker == "compositor-preferences.active" else path.read_text().strip()
        except (OSError, ValueError, TypeError):
            return "ambiguous"
        if marker_signature != signature:
            return "ambiguous"
    return compositor_liveness(values)


def recovery_services(data):
    services = data.get("services")
    require(isinstance(services, dict) and not (set(services) - ROLES)
            and all(isinstance(item, dict) and type(item.get("managed")) is bool for item in services.values()),
            "Invalid service recovery data; refusing cleanup")
    caller_environment = validated_caller_environment(data)
    require(not (review and services), "Service control forbidden in a review")
    return services, caller_environment


def cleanup_recovery_record(data, old_values, *, retry_services):
    services, caller_environment = recovery_services(data)
    compositor_markers = []
    for marker in COMPOSITOR_MARKERS:
        path = root / marker
        if not path.exists():
            continue
        require(path.is_file() and not path.is_symlink(), f"Unexpected {marker}; refusing stale cleanup")
        if marker == "compositor-preferences.active":
            try:
                preferences = json.loads(path.read_text())
            except (OSError, ValueError) as error:
                raise SystemExit(f"Invalid {marker}; refusing stale cleanup: {error}")
            require(preferences.get("instance") == old_values["HYPRLAND_INSTANCE_SIGNATURE"],
                    f"Unexpected {marker}; refusing stale cleanup")
        else:
            require(path.read_text().strip() == old_values["HYPRLAND_INSTANCE_SIGNATURE"],
                    f"Unexpected {marker}; refusing stale cleanup")
        compositor_markers.append(path)
    if runtime_pid.exists():
        try:
            runtime_data = json.loads(runtime_pid.read_text())
        except (OSError, ValueError) as error:
            raise SystemExit(f"Invalid runtime record; refusing to remove it: {error}")
        require(not verified_runtime_alive(runtime_data.get("runtime")),
                "The recorded Noctalia process is still alive; refusing cleanup")
    if services:
        write_pending_services(services, caller_environment)
    runtime_pid.unlink(missing_ok=True)
    for path in compositor_markers:
        path.unlink()
    ownership.unlink()
    if retry_services:
        restore_pending_services()


def recover_current_dead():
    if not ownership.exists():
        markers = []
        current = dict(zip(SESSION, session()))
        for marker in COMPOSITOR_MARKERS:
            path = root / marker
            if not path.exists():
                continue
            require(path.is_file() and not path.is_symlink(),
                    f"Unexpected {marker}; refusing orphan recovery")
            try:
                value = json.loads(path.read_text()).get("instance") if marker == "compositor-preferences.active" \
                    else path.read_text().strip()
            except (OSError, ValueError, TypeError) as error:
                raise SystemExit(f"Invalid {marker}; refusing orphan recovery: {error}")
            require(value == current["HYPRLAND_INSTANCE_SIGNATURE"],
                    f"{marker} does not identify the current compositor; marker kept")
            markers.append(path)
        require(markers, "No session recovery record or compositor markers exist")
        require(not runtime_pid.exists(), "Ownership is missing while noctalia.pid remains; marker kept")
        require(orphan_compositor_liveness(current) == "dead",
                "The compositor is live or its identity is ambiguous; orphan markers were kept")
        for marker in markers:
            marker.unlink()
        print("Removed orphan compositor markers after verifying the current compositor is dead")
        return
    data = load(ownership)
    old_values = dict(zip(SESSION, session()))
    compositor = data.get("compositor")
    if compositor is not None:
        require(isinstance(compositor, dict) and type(compositor.get("pid")) is int
                and isinstance(compositor.get("start"), str)
                and type(compositor.get("device")) is int and type(compositor.get("inode")) is int,
                "Invalid recorded compositor identity; refusing cleanup")
    state = compositor_liveness(old_values, compositor)
    require(state == "dead", "The compositor is live or its identity is ambiguous; recovery records were kept")
    cleanup_recovery_record(data, old_values, retry_services=False)
    print("Recovered dead-compositor state. Retry auxiliary services from the next session with after-hours recover.")


def recover_stale():
    require(ownership.exists(),
            "session-state.json is missing; remaining compositor markers were kept because the original runtime identity cannot be verified")
    try:
        data = json.loads(ownership.read_text())
    except (OSError, ValueError) as error:
        raise SystemExit(f"Invalid recovery record; refusing to remove it: {error}")
    old_session = data.get("session")
    require(isinstance(old_session, list) and len(old_session) == len(SESSION)
            and all(isinstance(value, str) and "\0" not in value for value in old_session),
            "Invalid recovery session identity")
    current = session()
    require(old_session != current, "The recovery record belongs to the current session; use restore")
    old_values = dict(zip(SESSION, old_session))
    compositor = data.get("compositor")
    if compositor is not None:
        require(isinstance(compositor, dict) and type(compositor.get("pid")) is int
                and isinstance(compositor.get("start"), str)
                and type(compositor.get("device")) is int and type(compositor.get("inode")) is int,
                "Invalid recorded compositor identity; refusing stale cleanup")
    liveness = compositor_liveness(old_values, compositor)
    require(liveness == "dead", "The recorded compositor is live or its identity is ambiguous; refusing stale cleanup")
    cleanup_recovery_record(data, old_values, retry_services=True)
    print("Removed stale After Hours compositor markers")


def verify_context():
    if review:
        sys.path.insert(0, str(Path(os.environ["AH_REVIEW_REPO"]) / "tests/fixtures"))
        from nested_session import verify
        private = verify()
        require(root.is_relative_to(private), "Review profile outside disposable tree")
        from review import inspect
        inspect()
    else:
        require(not os.environ.get("XDG_RUNTIME_DIR", "").startswith("/tmp/ah-review."),
                "Missing review marker")
    require(all(session()), "Expected a Wayland Hyprland session")


if __name__ == "__main__":
    action, state, *rest = sys.argv[1:]
    root = Path(state).resolve()
    ownership = root / "session-state.json"
    runtime_pid = root / "noctalia.pid"
    review = "AH_REVIEW_RUNTIME" in os.environ
    os.umask(0o077)
    verify_context()
    if action == "begin":
        require(not ownership.exists() and not runtime_pid.exists(), "Previous session needs restore")
        capture()
    elif action == "run":
        require(load(ownership)["review"] == review, "Incorrect session type")
        exe = Path(rest[0]).resolve(strict=True)
        record = identity(Path("/proc") / str(os.getpid()))
        record.update(device=exe.stat().st_dev, inode=exe.stat().st_ino)
        save(runtime_pid, {"runtime": record})
        # Isolate application-template outputs as well as native Settings.
        # These overrides belong only to the child, never the restorer.
        for key in ("CONFIG", "STATE", "DATA", "CACHE"):
            os.environ["XDG_" + key + "_HOME"] = os.environ["NOCTALIA_" + key + "_HOME"]
        os.execv(exe, [str(exe)])
    elif action == "stop":
        if runtime_pid.exists():
            data = load(runtime_pid)
            terminate(data["runtime"], runtime=True)
            for kind, stamp_at_start in data.get("sockets", {}).items():
                path = socket_path(kind)
                if ipc_owner(kind) is None and socket_stamp(path) == stamp_at_start:
                    path.unlink(missing_ok=True)
            runtime_pid.unlink(missing_ok=True)
    elif action == "restore":
        restore()
    elif action == "compositor-state":
        values = dict(zip(SESSION, session()))
        if ownership.exists():
            data = load(ownership)
            print(compositor_liveness(values, data.get("compositor")))
        else:
            print(orphan_compositor_liveness(values))
    elif action == "recover-current-dead":
        recover_current_dead()
    elif action == "recover-stale":
        recover_stale()
    elif action == "restore-pending":
        restore_pending_services()
    elif action == "check":
        if ownership.exists():
            require(load(ownership)["review"] == review, "Incorrect session type")
    elif action == "ready":
        record = load(runtime_pid)["runtime"]
        require(ipc_owner() == record["pid"] and identity(Path("/proc") / str(record["pid"])) == record,
                "IPC is not owned by the launched runtime")
        sockets = {}
        for kind in ("noctalia", "noctalia-dmenu"):
            fingerprint = socket_stamp(socket_path(kind))
            if fingerprint and ipc_owner(kind) == record["pid"]:
                sockets[kind] = fingerprint
        save(runtime_pid, {"runtime": record, "sockets": sockets})
    else:
        raise SystemExit("Unknown session operation")
