"""One-shot process ownership checks for noctalia-session.sh (Linux)."""
import json
import os
from pathlib import Path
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
            "Record belongs to a different compositor. No action taken.")
    return data


def matches(proc):
    return matches_values(proc, {key: os.environ[key] for key in SESSION})


def matches_values(proc, values):
    env = (proc / "environ").read_bytes().split(b"\0")
    return all(os.fsencode(key + "=" + values[key]) in env for key in SESSION)


def stamp(proc):
    # Field 22, after the last ')' of the command name.
    return (proc / "stat").read_text().rsplit(")", 1)[1].split()[19]


def identity(proc):
    exe = (proc / "exe").stat()
    return dict(pid=int(proc.name), start=stamp(proc), device=exe.st_dev, inode=exe.st_ino)


def terminate(record, *, runtime=False):
    pid = record["pid"]
    require(type(pid) is int and pid > 1, "Invalid process id")
    proc = Path("/proc") / str(pid)
    try:
        fd = os.pidfd_open(pid)
    except ProcessLookupError:
        return
    try:
        require(proc.stat().st_uid == os.getuid() and matches(proc) and identity(proc) == record,
                "Process identity changed. Refusing to send a signal.")
        if runtime:
            env = (proc / "environ").read_bytes().split(b"\0")
            require(os.fsencode("NOCTALIA_STATE_HOME=" + str(root / "state")) in env,
                    "Unverified Noctalia profile")
        signal.pidfd_send_signal(fd, signal.SIGTERM)
        done = select.poll()
        done.register(fd, select.POLLIN)
        require(done.poll(5000), "Process did not stop. Kept recovery records.")
    except (FileNotFoundError, ProcessLookupError):
        require(not proc.exists(), "Process changed during validation")
    finally:
        os.close(fd)


def processes():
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
    return sp.run(["systemctl", "--user", *args], check=check, text=True,
                  capture_output=True, timeout=12).stdout.strip()


def unit_is_active(role):
    require(not review, "Service control forbidden in a review")
    result = sp.run(["systemctl", "--user", "is-active", "--quiet", UNITS[role]],
                    check=False, text=True, capture_output=True, timeout=12)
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
    save(ownership, {"services": services, "review": review,
                     "lease": os.environ.get("AFTER_HOURS_LEASE"),
                     "caller_environment": caller_environment})
    for role, item in services.items():
        if item["managed"]:
            require(unit_pid(role) == str(item["identity"]["pid"]), "Service owner changed")
            systemctl("stop", UNITS[role])
        else:
            terminate(item["identity"])


def restore():
    if not ownership.exists():
        return
    data = load(ownership)
    services = data["services"]
    require(data["review"] == review and not (set(services) - ROLES) and not (review and services),
            "Unsafe service recovery record")
    caller_environment = data.get("caller_environment")
    if caller_environment is not None:
        require(isinstance(caller_environment, dict) and not (set(caller_environment) - set(CALLER_XDG))
                and all(isinstance(value, str) and len(value) <= 8192 and "\0" not in value
                        for value in caller_environment.values()),
                "Unsafe caller XDG environment in recovery record")
    recovery_environment = {**os.environ, "AFTER_HOURS_RESUME_ONLY": "1"}
    if caller_environment is not None:
        for key in CALLER_XDG:
            recovery_environment.pop(key, None)
        recovery_environment.update(caller_environment)
    for role in ("swaync", "hyprpaper", "quickshell", "waybar"):
        if role not in services or any(name == role for name, *_ in processes()):
            continue
        if services[role]["managed"] and role != "hyprpaper":
            # A compositor restart can leave a managed unit already running
            # under the new session. Starting it again is unnecessary and can
            # fail for a disabled/transitioning user unit, leaving all
            # recovery markers behind even though the service is healthy.
            if not unit_is_active(role):
                systemctl("start", UNITS[role])
        else:
            # The transient wallpaper service is collected after stop.
            command = [REPO / "scripts/background.sh", "start"] if role == "hyprpaper" else [
                REPO / "scripts/shell-mode.sh", role]
            with (root / "recovery.log").open("ab") as log:
                sp.Popen(command, start_new_session=True, stdin=sp.DEVNULL, stdout=log, stderr=log,
                         env=recovery_environment)
    if services:
        until = time.monotonic() + 6
        while not set(services).issubset({name for name, *_ in processes()}):
            require(time.monotonic() < until, "Services did not recover. Check recovery.log and retry restore.")
            time.sleep(.15)
    ownership.unlink()


def session_process_alive(values):
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if proc.stat().st_uid == os.getuid() and matches_values(proc, values):
                return True
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            continue
    return False


def verified_runtime_alive(record):
    if not isinstance(record, dict) or type(record.get("pid")) is not int:
        return False
    proc = Path("/proc") / str(record["pid"])
    try:
        return proc.stat().st_uid == os.getuid() and identity(proc) == record and \
            os.fsencode("NOCTALIA_STATE_HOME=" + str(root / "state")) in (proc / "environ").read_bytes().split(b"\0")
    except (FileNotFoundError, ProcessLookupError, PermissionError):
        return False


def recover_stale():
    require(ownership.exists(), "No session recovery record exists")
    try:
        data = json.loads(ownership.read_text())
    except (OSError, ValueError) as error:
        raise SystemExit(f"Invalid recovery record; refusing to remove it: {error}")
    old_session = data.get("session")
    require(isinstance(old_session, list) and len(old_session) == len(SESSION),
            "Invalid recovery session identity")
    current = session()
    require(old_session != current, "The recovery record belongs to the current session; use restore")
    old_values = dict(zip(SESSION, old_session))
    require(not session_process_alive(old_values),
            "The recorded compositor still appears alive; refusing stale cleanup")
    if runtime_pid.exists():
        try:
            runtime_data = json.loads(runtime_pid.read_text())
        except (OSError, ValueError) as error:
            raise SystemExit(f"Invalid runtime record; refusing to remove it: {error}")
        require(not verified_runtime_alive(runtime_data.get("runtime")),
                "The recorded Noctalia process still appears alive; refusing stale cleanup")
    markers = []
    for marker in ("window-treatment.active", "super-launcher.active",
                   "compositor-preferences.active"):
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
        markers.append(path)
    if runtime_pid.exists():
        runtime_pid.unlink()
    for path in markers:
        path.unlink()
    ownership.unlink()
    print("Removed stale After Hours recovery markers; no service was restarted")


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
    elif action == "recover-stale":
        recover_stale()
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
