"""Exercise session recovery identity and partial auxiliary-service failures."""
import importlib.util
import json
import os
from pathlib import Path
import signal
import socket
import struct
import subprocess as sp
import sys
import tempfile
import time
from types import SimpleNamespace
from unittest.mock import patch


SOURCE = Path(__file__).resolve().parents[2]
RELEASE = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else SOURCE


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    sys.modules[name] = module
    spec.loader.exec_module(module)
    return module


def check(ok, message):
    if not ok:
        raise RuntimeError(message)


def fake_process(proc_root, pid, executable, values):
    proc = proc_root / str(pid)
    proc.mkdir(parents=True)
    (proc / "exe").symlink_to(executable)
    (proc / "environ").write_bytes(b"\0".join(
        os.fsencode(key + "=" + value) for key, value in values.items()) + b"\0")
    return proc


def second_compositor(guard, original_values, original_identity):
    """Start a second isolated compositor on the first review compositor."""
    root = Path(os.environ["AH_REVIEW_RUNTIME"])
    repo = Path(os.environ["AH_REVIEW_REPO"])
    second = root / "second-compositor"
    second.mkdir(mode=0o700)
    runtime = root / "2"
    runtime.mkdir(mode=0o700)
    for name in ("config", "state", "data", "cache"):
        (second / name).mkdir(mode=0o700)
    parent_socket = Path(os.environ["XDG_RUNTIME_DIR"]) / os.environ["WAYLAND_DISPLAY"]
    check(parent_socket.is_socket() and parent_socket.stat().st_uid == os.getuid(),
          "The second compositor parent was not the verified nested Wayland socket")
    base_env = {
        "PATH": os.environ["PATH"], "HOME": os.environ["HOME"], "LANG": "C.UTF-8",
        # A short private sibling keeps the signature-based AF_UNIX socket
        # path within the kernel limit and avoids the first compositor's
        # wayland-N lock.
        "XDG_RUNTIME_DIR": str(runtime), "XDG_CONFIG_HOME": str(second / "config"),
        "XDG_STATE_HOME": str(second / "state"), "XDG_DATA_HOME": str(second / "data"),
        "XDG_CACHE_HOME": str(second / "cache"), "XDG_DATA_DIRS": "/usr/local/share:/usr/share",
        "DBUS_SYSTEM_BUS_ADDRESS": f"unix:path={second}/no-system-bus",
        "XDG_CURRENT_DESKTOP": "Hyprland", "XDG_SESSION_TYPE": "wayland",
        "HYPRLAND_NO_RT": "1", "HYPRLAND_NO_SD_NOTIFY": "1", "HYPRLAND_NO_SD_VARS": "1",
        "AQ_NO_MODIFIERS": "1", "GSETTINGS_BACKEND": "memory",
    }
    log_path = second / "hyprland.log"
    command = ["dbus-run-session", f"--config-file={repo / 'tests/fixtures/review-bus.conf'}", "--",
               "env", f"WAYLAND_DISPLAY={parent_socket}", "AH_REVIEW_XWAYLAND=0",
               "Hyprland", "--config", str(repo / "tests/fixtures/review-hyprland.lua")]
    with log_path.open("xb") as log:
        process = sp.Popen(command, env=base_env, cwd=second, start_new_session=True,
                           stdout=log, stderr=sp.STDOUT)
    try:
        deadline = time.monotonic() + 15
        lock_path = None
        while time.monotonic() < deadline and process.poll() is None:
            candidates = []
            for candidate in (runtime / "hypr").glob("*/hyprland.lock"):
                try:
                    candidate_pid = int(candidate.read_text().splitlines()[0])
                    if os.getpgid(candidate_pid) == process.pid:
                        candidates.append(candidate)
                except (OSError, ValueError, ProcessLookupError, PermissionError):
                    continue
            if len(candidates) == 1 and (candidates[0].parent / ".socket.sock").is_socket():
                lock_path = candidates[0]
                break
            time.sleep(.05)
        check(lock_path is not None, "A second nested compositor did not publish its private IPC socket")
        values = {"XDG_RUNTIME_DIR": str(runtime), "WAYLAND_DISPLAY": "", "HYPRLAND_INSTANCE_SIGNATURE": ""}
        lines = lock_path.read_text().splitlines()
        check(len(lines) == 2 and lines[0].isdecimal(), "Unexpected second compositor lock identity")
        values["WAYLAND_DISPLAY"], values["HYPRLAND_INSTANCE_SIGNATURE"] = lines[1], lock_path.parent.name
        pid = int(lines[0])
        proc = Path("/proc") / str(pid)
        check(proc.stat().st_uid == os.getuid() and guard.compositor_executable(proc)
              and os.getpgid(pid) == process.pid, "The second compositor process identity was not isolated")
        for endpoint in (runtime / values["WAYLAND_DISPLAY"], lock_path.parent / ".socket.sock",
                        lock_path.parent / ".socket2.sock"):
            check(endpoint.is_socket() and endpoint.stat().st_uid == os.getuid(),
                  "A second-compositor socket was not private")
            with socket.socket(socket.AF_UNIX) as peer:
                peer.settimeout(1)
                peer.connect(str(endpoint))
                peer_pid, peer_uid, _ = struct.unpack(
                    "3i", peer.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
            check((peer_pid, peer_uid) == (pid, os.getuid()),
                  "A second-compositor socket peer did not match its verified lock")
        second_identity = guard.compositor_identity(values)
        check(second_identity["pid"] == pid, "The second IPC peer did not match its compositor lock")
        check(guard.compositor_liveness(original_values, original_identity) == "alive",
              "The first review compositor stopped while the second instance was running")
        check(guard.compositor_liveness(values, original_identity) == "ambiguous",
              "A different live Hyprland instance was confused with the recorded compositor")
        check(guard.compositor_liveness(values, second_identity) == "alive",
              "The second instance did not validate against its own identity")
    finally:
        if process.poll() is None:
            check(os.getpgid(process.pid) == process.pid, "Second compositor process group changed")
            os.killpg(process.pid, signal.SIGTERM)
            try:
                process.wait(timeout=5)
            except sp.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait(timeout=3)


def main():
    guard = load("session_guard_review", RELEASE / "scripts/session-guard.py")
    values = dict(zip(guard.SESSION, guard.session()))
    actual = guard.compositor_identity(values)
    check(guard.compositor_liveness(values, actual) == "alive",
          "The real nested compositor socket and process identity were not recognized")
    check(guard.compositor_liveness(values, {**actual, "start": "reused-pid"}) == "ambiguous",
          "A live socket with a mismatched PID fingerprint was not treated as ambiguous")
    other = {**values, "HYPRLAND_INSTANCE_SIGNATURE": values["HYPRLAND_INSTANCE_SIGNATURE"] + "-other"}
    check(guard.compositor_liveness(other) == "ambiguous",
          "A socketless compositor identity without a saved process fingerprint was treated as proven dead")
    second_compositor(guard, values, actual)

    with tempfile.TemporaryDirectory(prefix="ah-recovery-review-") as temp:
        scratch = Path(temp)
        proc_root = scratch / "proc"
        proc_root.mkdir()
        with patch.object(guard, "PROC_ROOT", proc_root), \
             patch.object(guard, "compositor_socket", return_value=scratch / "missing.sock"):
            # An unrelated process carrying all three inherited values is not
            # evidence that Hyprland still owns the old session. Without a
            # persisted compositor PID fingerprint, however, no listener is
            # not enough to prove the recorded instance dead.
            fake_process(proc_root, 41201, "/usr/bin/bash", values)
            check(guard.compositor_liveness(values) == "ambiguous",
                  "A legacy identity without a saved compositor fingerprint was called dead")

        stale = scratch / "stale.sock"
        listener = socket.socket(socket.AF_UNIX)
        listener.bind(str(stale))
        listener.close()
        fake_process(proc_root, actual["pid"], "/usr/bin/bash", values)
        with patch.object(guard, "PROC_ROOT", proc_root), patch.object(guard, "compositor_socket", return_value=stale):
            check(guard.compositor_liveness(values, actual) == "dead",
                  "A dead socket and recycled PID were not distinguished from a live compositor")

        profile = scratch / "legacy-profile"
        profile.mkdir()
        guard.root = profile
        guard.ownership = profile / "session-state.json"
        guard.runtime_pid = profile / "noctalia.pid"
        guard.review = False
        old_session = [values["XDG_RUNTIME_DIR"], values["WAYLAND_DISPLAY"],
                       values["HYPRLAND_INSTANCE_SIGNATURE"] + "-old"]
        guard.ownership.write_text(json.dumps({"session": old_session, "services": {}, "review": False}))
        with patch.object(guard, "PROC_ROOT", proc_root), \
             patch.object(guard, "compositor_socket", return_value=scratch / "missing-old.sock"):
            try:
                guard.recover_stale()
            except SystemExit as error:
                check("ambiguous" in str(error), "Legacy recovery did not explain its ambiguity")
            else:
                raise RuntimeError("An unverifiable legacy record was removed")
        check(guard.ownership.exists(), "An unverifiable legacy stale record was not retained")

        dead_profile = scratch / "dead-current-profile"
        dead_profile.mkdir()
        guard.root = dead_profile
        guard.ownership = dead_profile / "session-state.json"
        guard.runtime_pid = dead_profile / "noctalia.pid"
        guard.ownership.write_text(json.dumps({
            "session": guard.session(), "services": {"swaync": {"managed": True}}, "review": False,
        }))
        with patch.object(guard, "PROC_ROOT", proc_root), \
             patch.object(guard, "compositor_liveness", return_value="dead"):
            guard.recover_current_dead()
        check(not guard.ownership.exists() and (dead_profile / "service-recovery.pending").is_file(),
              "A dead compositor left active-session markers that block the next start")

        orphan_profile = scratch / "orphan-overview-profile"
        orphan_profile.mkdir()
        guard.root = orphan_profile
        guard.ownership = orphan_profile / "session-state.json"
        guard.runtime_pid = orphan_profile / "noctalia.pid"
        orphan = orphan_profile / "overview-binding.active"
        orphan.write_text(values["HYPRLAND_INSTANCE_SIGNATURE"])
        check(guard.orphan_compositor_liveness(values) == "alive",
              "A matching orphan marker did not validate against the current live compositor")
        from contextlib import redirect_stderr
        from io import StringIO
        diagnostics = StringIO()
        with redirect_stderr(diagnostics):
            guard.restore()
        check(orphan.exists() and "ownership record is missing" in diagnostics.getvalue(),
              "Restore removed or crashed on an orphan marker without session-state.json")
        try:
            guard.recover_stale()
        except SystemExit as error:
            check("session-state.json is missing" in str(error),
                  "Stale recovery did not explain why orphan identity is unverifiable")
        else:
            raise RuntimeError("Stale recovery accepted an orphan marker without ownership data")
        with patch.object(guard, "compositor_liveness", return_value="dead"):
            guard.recover_current_dead()
        check(not orphan.exists(), "Dead current compositor left a matching orphan marker behind")

        retained = scratch / "retained-ownership-profile"
        retained.mkdir()
        guard.root = retained
        guard.ownership = retained / "session-state.json"
        guard.runtime_pid = retained / "noctalia.pid"
        guard.ownership.write_text(json.dumps({"session": guard.session(), "services": {}, "review": False}))
        (retained / "overview-binding.active").write_text(values["HYPRLAND_INSTANCE_SIGNATURE"])
        diagnostics = StringIO()
        with redirect_stderr(diagnostics):
            guard.restore()
        check(guard.ownership.exists() and "session-state.json was retained" in diagnostics.getvalue(),
              "Restore removed the ownership record while a compositor marker remained")

        live_profile = scratch / "live-profile"
        live_profile.mkdir()
        guard.root = live_profile
        guard.ownership = live_profile / "session-state.json"
        guard.runtime_pid = live_profile / "noctalia.pid"
        custom = {key: str(scratch / ("custom-" + key.lower())) for key in guard.CALLER_XDG}
        record = {"session": guard.session(), "services": {"swaync": {"managed": True}},
                  "review": False, "caller_environment": custom}
        guard.ownership.write_text(json.dumps(record))
        with patch.object(guard, "processes", return_value=iter(())), \
             patch.object(guard, "unit_is_active", side_effect=[False, False]), \
             patch.object(guard, "systemctl", side_effect=RuntimeError(
                 "systemctl --user start swaync.service failed (exit 1): Failed to connect to bus: Connection refused")):
            guard.restore()
        pending = live_profile / "service-recovery.pending"
        check(not guard.ownership.exists() and pending.is_file(),
              "A partial unit failure blocked session cleanup instead of becoming retryable")
        saved = json.loads(pending.read_text())
        check(saved["caller_environment"] == custom and set(saved["services"]) == {"swaync"},
              "The pending record lost the caller's custom XDG environment")

        manager = load("beta_stage_recovery_review", RELEASE / "scripts/beta-stage.py")
        try:
            manager.idle(live_profile)
        except RuntimeError as error:
            check("service-recovery.pending" in str(error),
                  "A pending auxiliary-service recovery did not produce an explicit start guard")
        else:
            raise RuntimeError("A staged mutation proceeded while service recovery was pending")
        check(pending.exists(), "The start guard removed pending auxiliary-service recovery state")
        captured = {}
        calls = 0

        def fake_processes():
            nonlocal calls
            calls += 1
            return iter(()) if calls == 1 else iter((("waybar", None, []),))

        def fake_popen(command, **kwargs):
            captured.update(kwargs["env"])
            return SimpleNamespace()

        with patch.object(guard, "processes", side_effect=fake_processes), \
             patch.object(guard.sp, "Popen", side_effect=fake_popen):
            failed = guard.try_restore_services({"waybar": {"managed": False}}, custom)
        check(not failed and all(captured.get(key) == value for key, value in custom.items()),
              "A custom XDG snapshot was not applied to an unmanaged service restart")
        check(captured.get("DBUS_SESSION_BUS_ADDRESS") == os.environ.get("DBUS_SESSION_BUS_ADDRESS"),
              "Recovery replaced the current private D-Bus address")

        with patch.object(guard, "processes", return_value=iter(())), \
             patch.object(guard, "unit_is_active", return_value=True):
            guard.restore_pending_services()
        check(not pending.exists(), "An idempotent service retry did not clear the resolved record")

        with patch.object(guard.sp, "run", return_value=SimpleNamespace(
                returncode=1, stderr="systemctl stderr stays visible", stdout="")):
            try:
                guard.systemctl("start", "swaync.service")
            except RuntimeError as error:
                check("systemctl stderr stays visible" in str(error), "systemctl stderr was not propagated")
            else:
                raise RuntimeError("A mocked systemctl failure was accepted")

    print("PASS verified compositor IPC identity; residual env and PID reuse; legacy recovery; custom XDG; partial systemctl retry")


if __name__ == "__main__":
    main()
