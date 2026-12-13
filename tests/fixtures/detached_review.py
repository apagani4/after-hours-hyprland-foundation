"""Exercise a staged release from a real Fish controlling terminal."""
import json
import os
from pathlib import Path
import pty
import shlex
import signal
import subprocess as sp
import sys
import time

from review import check, inspect, outputs, read
from review_session import Session
from session_recovery import decoration
from spatial_review import until


def main():
    baseline, candidate, revision, evidence, *optional = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    before = decoration()
    root = Path(os.environ["AH_REVIEW_RUNTIME"])
    profile = root / "state/after-hours/private-beta-session"
    script = "./scripts/beta-stage.py"

    def build_revision(build):
        manifest = json.loads((Path(build) / "after-hours-manifest.json").read_text())
        return manifest["after_hours"]

    def stage(*args, fail=False):
        inspect()
        p = sp.run([script, *args], text=True, capture_output=True, timeout=40)
        check((p.returncode != 0) == fail, f"{args}: {p.stdout} {p.stderr}")
        return p.stdout

    def select_release(build, rev):
        release = Path(stage("stage", "--build", build, "--revision", rev).splitlines()[-1])
        stage("activate", release.name)
        return Session(release / "runtime/bin/noctalia", repo=release, profile=profile)

    def fish_terminal(*cmd):
        pid, master = pty.fork()
        if pid == 0:
            os.execvp("fish", ["fish", "--no-config", "--interactive", "-c",
                               shlex.join(cmd) + "; or exit $status; read ah_review_wait"])
        return pid, master

    def runtime_ready(s):
        until(lambda: s.settings.exists() and (profile / "noctalia.pid").exists() and
              (root / ("noctalia-" + os.environ["WAYLAND_DISPLAY"] + ".sock")).is_socket(), "No runtime")
        until(lambda: s.status()["barVisible"], "Noctalia bar not visible")

    def end_terminal(pid, fd):
        os.close(fd)
        until(lambda: os.waitpid(pid, os.WNOHANG)[0] == pid, "Fish did not exit after hangup")

    def kill_review_process(pid):
        inspect()
        unique = os.fsencode("AH_REVIEW_RUNTIME=" + str(root))
        with_pid = Path("/proc") / str(pid)
        with os.fdopen(os.pidfd_open(pid)) as target:
            check(unique in (with_pid / "environ").read_bytes().split(b"\0"), "Unverified process")
            signal.pidfd_send_signal(target.fileno(), signal.SIGKILL)

    def recovered(s, *, legacy=False):
        until(lambda: "Session: stopped" in stage("status"), "Recovery did not complete")
        if not legacy:
            s.verify_shutdown()
        check(decoration() == before, "Compositor treatment not restored")

    # Reproduce the original dependency using its actual archived launcher.
    old_revision = optional[0] if optional else build_revision(baseline)
    old = select_release(baseline, old_revision)
    pid, master = fish_terminal(script, "start", "--foreground")
    try:
        runtime_ready(old)
        old_pid = old.pid()
        time.sleep(1)
    finally:
        end_terminal(pid, master)
    until(lambda: not Path(f"/proc/{old_pid}/exe").exists(), "Foreground beta survived its terminal")
    recovered(old, legacy=True)
    print("PASS baseline: closing the controlling PTY stops the foreground beta")

    s = select_release(candidate, revision)
    pid, master = fish_terminal(script, "start", "--app-colors")
    try:
        os.set_blocking(master, False)
        receipt = bytearray()

        def ready_receipt():
            try:
                receipt.extend(os.read(master, 16384))
            except BlockingIOError:
                pass
            return b"After Hours is ready." in receipt

        until(ready_receipt, "Detached start did not return to Fish")
        runtime_ready(s)
    finally:
        end_terminal(pid, master)

    runtime = s.pid()
    try:
        stage("start", fail=True)
        stage("activate", s.repo.name, fail=True)
        # A detached restart must preserve an actual setting writer.
        s.msg("config-set", "dock.icon_size", "47")
        time.sleep(.25)
        check(s.pid() == runtime, "Runtime lost its launch terminal")
    finally:
        stage("restore")
    recovered(s)
    print("PASS detached Fish launch, ready receipt, hangup survival, duplicate and update guards, restore")

    stage("start", "--no-super")
    check(not any(b["description"] == "After Hours launcher" for b in read("binds")), "--no-super installed a bind")
    check(s.msg("config-get", "dock.icon_size") == "47", "Lost native settings")
    kill_review_process(s.pid())
    recovered(s)
    print("PASS runtime crash restores and clears its leases")

    receipt = stage("start")
    worker = int(receipt.split("PID ")[1].split(".")[0])
    supervisor, = map(int, Path(f"/proc/{worker}/task/{worker}/children").read_text().split())
    kill_review_process(supervisor)
    recovered(s)
    print("PASS detached parent recovers an abrupt inner supervisor exit")

    receipt = stage("start")
    worker = int(receipt.split("PID ")[1].split(".")[0])
    runtime = s.pid()
    kill_review_process(worker)
    try:
        check(s.pid() == runtime and s.status()["barVisible"], "Terminal-free wrapper loss stopped the inner supervisor")
    finally:
        stage("restore")
    recovered(s)
    print("PASS independent inner supervisor and manual restore after abrupt wrapper loss")

    stage("restore")
    (evidence / "lifecycle-supervisor.log").write_bytes((profile / "supervisor.log").read_bytes())
    (evidence / "lifecycle.json").write_text(json.dumps({"baseline": old.repo.name, "tested": s.repo.name,
        "fish_hangup": "survives", "runtime_killed": "recovered", "supervisor_killed": "recovered",
        "settings_survived": True, "decorations_restored": True}, indent=2))


if __name__ == "__main__":
    main()
