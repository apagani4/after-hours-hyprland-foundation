"""Install, update and roll back real staged releases on the private display."""
from pathlib import Path
import fcntl
import json
import os
import select
import signal
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, inspect, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    old, new, revision, evidence, *input_tools = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    keys = Input(input_tools[0]) if input_tools else None
    old_revision_override = input_tools[1] if len(input_tools) > 1 else None
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    root = Path(os.environ["AH_REVIEW_RUNTIME"])
    pre = root / "data/after-hours/private-beta"
    profile = root / "state/after-hours/private-beta-session"

    def build_revision(build):
        manifest = json.loads((Path(build) / "after-hours-manifest.json").read_text())
        return manifest["after_hours"]

    def stage_cmd(*args, fail=False):
        inspect()
        p = sp.run([sys.executable, "scripts/after-hours.py", *args], text=True, capture_output=True, timeout=30)
        check((p.returncode != 0) == fail, f"{args}: {p.stdout} {p.stderr}")
        return p.stdout if not fail else p.stderr

    def stage(build, rev):
        return Path(stage_cmd("stage", "--build", build, "--revision", rev).splitlines()[-1])

    def bundled_manager(release, *args, fail=False):
        wrapper = release / "scripts/after-hours.py"
        implementation = release / "scripts/beta-stage.py"
        check(wrapper.is_file() and implementation.is_file(),
              "Staged release is missing its manager wrapper or implementation")
        p = sp.run([sys.executable, str(wrapper), *args, "--root", str(pre),
                    "--profile", str(profile)], text=True, capture_output=True, timeout=30)
        check((p.returncode != 0) == fail, f"bundled {args}: {p.stdout} {p.stderr}")
        return p.stdout if not fail else p.stderr

    def start(release, mode="everyday"):
        inspect()
        with (root / "stage-start.log").open("ab") as out:
            proc = sp.Popen(["./scripts/beta-stage.py", "start", "--mode", mode, "--foreground"],
                            stdout=out, stderr=sp.STDOUT)
        session = Session(release / "runtime/bin/noctalia", repo=release, profile=profile)
        session.process = proc
        until(lambda: proc.poll() is not None or (
            (profile / "noctalia.pid").exists() and session.settings.exists()
            and (root / ("noctalia-" + os.environ["WAYLAND_DISPLAY"] + ".sock")).is_socket()),
            "Staged runtime did not start")
        check(proc.poll() is None, (root / "stage-start.log").read_text())
        time.sleep(.65)
        check(session.status()["barVisible"], "Bar missing in staged release")
        return session

    def active_mode():
        inspect()
        record_path = profile / "noctalia.pid"
        if not record_path.is_file():
            return None
        record = json.loads(record_path.read_text()).get("runtime", {})
        pid = record.get("pid")
        if type(pid) is not int:
            return None
        proc = Path("/proc") / str(pid)
        try:
            env = dict(item.split(b"=", 1) for item in (proc / "environ").read_bytes().split(b"\0") if b"=" in item)
            mode = env.get(b"AFTER_HOURS_NOCTALIA_MODE", b"").decode()
            start_time = (proc / "stat").read_text().rsplit(")", 1)[1].split()[19]
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            return None
        return (mode, pid, start_time) if mode in ("everyday", "ambient", "gaming") else None

    def wait_mode(session, target):
        deadline = time.monotonic() + 15
        while time.monotonic() < deadline:
            current_mode = active_mode()
            if current_mode and current_mode[0] == target:
                try:
                    state = session.status()
                    # Gaming enables Noctalia's native smart auto-hide, so
                    # the bar may correctly be hidden when no pointer or
                    # client reveals it. The verified IPC response from the
                    # exact recorded PID is the readiness signal in that mode.
                    if (state.get("locked") is False and "panelOpen" in state
                            and (state.get("barVisible") or target == "gaming")):
                        return current_mode
                except (OSError, sp.SubprocessError, RuntimeError):
                    # The PID record is written before exec and before Noctalia
                    # publishes IPC. Keep waiting for the new surface.
                    pass
            time.sleep(.14)
        try:
            status = session.status()
        except (OSError, sp.SubprocessError, RuntimeError) as error:
            status = str(error)
        raise RuntimeError(f"Private session did not become ready in {target} mode: "
                           f"mode={active_mode()} status={status}")

    def check_caller_environment():
        ownership = json.loads((profile / "session-state.json").read_text())
        keys = ("XDG_CONFIG_HOME", "XDG_STATE_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_DATA_DIRS")
        expected = {key: os.environ[key] for key in keys if key in os.environ}
        actual = ownership.get("caller_environment")
        mismatch = [key for key in keys if (key in (actual or {})) != (key in expected)
                    or (key in expected and (actual or {}).get(key) != expected[key])]
        check(actual == expected,
              "Session recovery did not retain the caller's XDG environment: " + ", ".join(mismatch))

    def stop(session):
        stage_cmd("restore")
        check(session.process.wait(timeout=12) == 0, "Staged session exit")
        session.verify_shutdown()

    def crash_transition_after_restore(release, target):
        """Kill only the nested restart worker at its post-restore barrier."""
        hook_dir = root / "mode-restart-hook"
        hook_dir.mkdir(mode=0o700)
        barrier = root / "mode-restart-restored.pid"
        hook = '''import os, subprocess as _sp, time
from pathlib import Path
_original = _sp.run
def _review_run(args, *positional, **options):
    result = _original(args, *positional, **options)
    command = [str(value) for value in args]
    marker = os.environ.get("AH_REVIEW_MODE_RESTART_BARRIER")
    if marker and len(command) >= 3 and command[1].endswith("/beta-stage.py") and command[2] == "restore":
        Path(marker).write_text(str(os.getpid()))
        gate = Path(marker).with_name("mode-restart-continue")
        while not gate.exists():
            time.sleep(0.01)
    return result
_sp.run = _review_run
'''
        (hook_dir / "sitecustomize.py").write_text(hook)
        env = {**os.environ, "PYTHONPATH": str(hook_dir),
               "AH_REVIEW_MODE_RESTART_BARRIER": str(barrier)}
        command = [sys.executable, str(release / "scripts/after-hours.py"), "restart-mode", "--mode", target,
                   "--root", str(pre), "--profile", str(profile)]
        manager_process = sp.Popen(command, env=env, text=True, stdout=sp.PIPE, stderr=sp.PIPE,
                                   start_new_session=True)

        def cleanup_manager():
            if manager_process.poll() is not None:
                return
            try:
                os.killpg(manager_process.pid, signal.SIGTERM)
            except ProcessLookupError:
                pass
            try:
                manager_process.wait(timeout=4)
            except sp.TimeoutExpired:
                try:
                    os.killpg(manager_process.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
                manager_process.wait()

        try:
            until(barrier.is_file, "Mode restart did not reach the post-restore barrier")
            worker = int(barrier.read_text())
            proc = Path("/proc") / str(worker)
            check(proc.stat().st_uid == os.getuid(), "Mode restart worker owner changed")
            argv = [part.decode(errors="replace") for part in (proc / "cmdline").read_bytes().split(b"\0") if part]
            check(len(argv) >= 3 and Path(argv[1]).resolve() == (release / "scripts/beta-stage.py").resolve()
                  and "restart-mode" in argv and str(profile) in argv,
                  "Crash target was not the nested release manager worker")
            env_keys = {"AH_REVIEW_RUNTIME", "XDG_RUNTIME_DIR", "WAYLAND_DISPLAY",
                        "HYPRLAND_INSTANCE_SIGNATURE", "DBUS_SESSION_BUS_ADDRESS"}
            selected = {}
            for item in (proc / "environ").read_bytes().split(b"\0"):
                key, separator, value = item.partition(b"=")
                if separator and key.decode(errors="replace") in env_keys:
                    selected[key.decode()] = value.decode(errors="replace")
            check(all(selected.get(key) == os.environ.get(key) for key in env_keys),
                  "Crash target left the isolated compositor or private D-Bus")
            lock_path = profile / "mode-restart.lock"
            check(any(Path(f"/proc/{worker}/fd/{fd}").resolve() == lock_path.resolve()
                      for fd in os.listdir(proc / "fd")), "Crash target did not hold the mode-transition lock")
            start_time = (proc / "stat").read_text().rsplit(")", 1)[1].split()[19]
            pidfd = os.pidfd_open(worker)
            try:
                check(proc.stat().st_uid == os.getuid()
                      and (proc / "stat").read_text().rsplit(")", 1)[1].split()[19] == start_time,
                      "Mode restart worker identity changed before signal")
                signal.pidfd_send_signal(pidfd, signal.SIGKILL)
                poller = select.poll()
                poller.register(pidfd, select.POLLIN)
                check(bool(poller.poll(4000)), "The exact nested mode worker did not exit")
            finally:
                os.close(pidfd)
            stdout, stderr = manager_process.communicate(timeout=10)
            check(manager_process.returncode != 0 and "Isolated mode restart failed" in stderr,
                  f"The mode manager did not report the killed transition worker: {stdout} {stderr}")

            def same_restart(profile_path, entry):
                try:
                    argv = [part.decode(errors="replace") for part in
                            (entry / "cmdline").read_bytes().split(b"\0") if part]
                except (FileNotFoundError, ProcessLookupError, PermissionError):
                    return False
                return "restart-mode" in argv and str(profile_path) in argv

            check(not any(same_restart(profile, entry) for entry in Path("/proc").glob("[0-9]*")),
                  "A restart-mode supervisor remained after the killed nested transition")
            check(not (profile / "session-state.json").exists(),
                  "Crash after restore unexpectedly left active-session ownership")
            lock_fd = os.open(lock_path, os.O_RDONLY | os.O_CLOEXEC)
            try:
                fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                fcntl.flock(lock_fd, fcntl.LOCK_UN)
            finally:
                os.close(lock_fd)
            return worker
        finally:
            cleanup_manager()

    old_revision = old_revision_override or build_revision(old)
    stage_cmd("plan", "--build", old, "--revision", old_revision)
    check(not pre.exists() and not profile.exists(), "Dry-run wrote user files")
    stage_cmd("install", "--build", old, "--revision", old_revision, "--appearance", "viaduct")
    initial = (pre / "current").resolve()
    check(initial.is_dir(), "Consolidated install did not select the first release")
    # Older retained releases predate the stable manager wrapper. Preserve
    # their rollback usability without requiring files they never shipped.
    if (initial / "scripts/after-hours.py").is_file():
        check("Session: stopped" in bundled_manager(initial, "status"),
              "Bundled manager could not inspect the initial release")
    candidate = stage(new, revision)
    stage_cmd("activate", initial.name)
    s = start(initial)
    try:
        check("running session" in stage_cmd("activate", candidate.name, fail=True), "Activation ignored the session")
        s.msg("config-set", "dock.pinned", '["kitty", "org.kde.dolphin"]')
        s.msg("config-set", "dock.icon_size", "49")
        launch("kitty", "A first launch from the clean profile")
        until(lambda: any(c["class"] == "kitty" for c in inspect()[1]), "Client missing from staged session")
        previous_widget_order = tomllib.loads(s.settings.read_text())["desktop_widgets"]["widget_order"]
        capture(evidence / "01-staged-previous.png")
    finally:
        stop(s)

    stage_cmd("activate", candidate.name)
    s = start(candidate)
    try:
        settings = tomllib.loads(s.settings.read_text())
        check(settings["dock"]["icon_size"] == 49, "Update lost dock size")
        check(settings["dock"]["pinned"] == ["kitty", "org.kde.dolphin"], "Update lost favorites")
        check(settings["desktop_widgets"]["widget_order"] == previous_widget_order, "Update lost the widget list")
        check_caller_environment()
        same_mode = bundled_manager(candidate, "restart-mode", "--mode", "everyday", fail=True)
        check("already active" in same_mode, "An unchanged mode was not rejected")
        s.panel("desktop_tools_panel")
        time.sleep(.35)
        capture(evidence / "03-desktop-tools-mode-control.png")
        mode_via_ui = False
        if keys is not None:
            keys.move(530, 274)
            keys.click()
            time.sleep(.28)
            capture(evidence / "04-mode-selector-open.png")
            keys.key(1)
            until(lambda: s.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:desktop_tools_panel",
                  "Escape did not dismiss the mode selector while keeping Desktop Tools open")
            # Select Ambient, confirm the pending choice is visibly different,
            # then apply through the packaged UI route.
            keys.move(530, 274)
            keys.click()
            time.sleep(.2)
            keys.move(515, 352)
            keys.click()
            time.sleep(.3)
            capture(evidence / "05-mode-draft-ambient.png")
            before_mode = active_mode()
            keys.move(700, 274)
            keys.click()
            after_mode = wait_mode(s, "ambient")
            check(after_mode[1:] != before_mode[1:], "UI mode action reused the old runtime identity")
            check(tomllib.loads(s.settings.read_text())["dock"]["pinned"] ==
                  ["kitty", "org.kde.dolphin"], "UI mode action changed dock favourites")
            check(s.msg("config-get", "dock.icon_size") == "49",
                  "UI mode action changed dock size")
            check_caller_environment()
            mode_via_ui = True
            keys.move(1300, 700)
            capture(evidence / "02-staged-updated-desktop.png")
            # Use the center of the Guide control, away from the adjacent
            # power-action hit region at the right edge of the bar.
            keys.move(1240, 31)
            keys.click()
            until(lambda: (s.status().get("activePanelId") or "").endswith(":guide_panel"),
                  "Packaged Guide did not open")
            keys.key(1)
            until(lambda: not s.status()["panelOpen"], "Packaged Guide did not dismiss")
            keys.move(116, 31)
            keys.click()
            until(lambda: (s.status().get("activePanelId") or "").endswith(":quick_switcher"),
                  "Packaged Overview did not open")
            time.sleep(.48)
            capture(evidence / "02-staged-updated-overview.png")
            keys.key(1)
            until(lambda: not s.status()["panelOpen"], "Packaged Overview did not dismiss")
        else:
            s.panel("spatial_overview")
            capture(evidence / "02-staged-updated-overview.png")
            s.panel("spatial_overview")
        targets = ("gaming", "everyday") if mode_via_ui else ("ambient", "gaming", "everyday")
        for target in targets:
            before_mode = active_mode()
            check(before_mode is not None, "No verified runtime before mode restart")
            if target == before_mode[0]:
                result = bundled_manager(candidate, "restart-mode", "--mode", target, fail=True)
                check("already active" in result, "An unchanged mode was not rejected")
                continue
            result = bundled_manager(candidate, "restart-mode", "--mode", target)
            check("completed synchronously for isolated review" in result,
                  f"Nested mode restart did not finish and reap its worker: {result}")
            after_mode = wait_mode(s, target)
            check(after_mode[1:] != before_mode[1:], "Mode restart reused a stale runtime identity")
            check(s.msg("config-get", "dock.icon_size") == "49", "Mode restart lost the user's dock size")
            settings_after_mode = tomllib.loads(s.settings.read_text())
            check(settings_after_mode["dock"]["pinned"] == ["kitty", "org.kde.dolphin"],
                  "Mode restart lost the user's dock favourites")
            check_caller_environment()
            if target == "gaming":
                check(s.msg("config-get", "dock.reserve_space") == "false",
                      "Gaming mode did not release the dock's exclusive zone")
    finally:
        stop(s)
    s = start(candidate)
    try:
        current = active_mode()
        check(current is not None and current[0] == "everyday",
              "A clean Everyday session was not ready for the crash transition")
        crashed_worker = crash_transition_after_restore(candidate, "ambient")
        check(s.process.wait(timeout=12) == 0, "Old supervisor did not stop at the transition boundary")
        s.verify_shutdown()
    finally:
        if s.process.poll() is None:
            s.stop()
    s = start(candidate, "ambient")
    try:
        retried = active_mode()
        check(retried is not None and retried[0] == "ambient",
              "A retry after the mode-worker crash did not start Ambient")
    finally:
        stop(s)
    check("Session: stopped" in bundled_manager(candidate, "status"),
          "Bundled manager could not inspect the selected release")
    unavailable_plan = bundled_manager(candidate, "plan", "--build", new, fail=True)
    check("Plan/stage/install/update requires the After Hours source checkout" in unavailable_plan,
          "Packaged manager did not explain the source-checkout requirement")
    bundled_manager(candidate, "rollback")
    check((pre / "current").resolve() == initial, "Previous pointer was not restored")
    s = start(initial)
    try:
        check(s.msg("config-get", "dock.icon_size") == "49", "Rollback lost edits")
    finally:
        stop(s)
    check(len(list((profile / "backups").glob("release-*"))) == 2, "Release backups missing")
    # Explicit removal cannot destroy an active fallback.
    stage_cmd("remove", candidate.name, fail=True)
    (evidence / "revisions.json").write_text(json.dumps({
        "initial": initial.name, "candidate": candidate.name,
        "rollback_verified": True, "crashed_mode_worker": crashed_worker,
        "mode_retry": "ambient", "settings_preserved": ["dock.pinned", "dock.icon_size", "desktop_widgets.widget_order"],
    }, indent=2))
    print("PASS clean stage/start, locked running release, update, user state, rollback, restore and release guards")


if __name__ == "__main__":
    main()
