"""Launch and inspect a real Private Alpha session in the nested compositor."""
import json
import os
from pathlib import Path
import subprocess as sp
import time

from nested_session import verify, peer
from review import check, inspect


def repo_for_runtime(runtime):
    binary = Path(runtime).resolve(strict=True)
    for candidate in binary.parents:
        packaged = candidate / "runtime/bin/noctalia"
        if (candidate / "scripts/noctalia-session.sh").is_file() and packaged.is_file():
            if packaged.resolve() == binary:
                return candidate
    return Path(os.environ["AH_REVIEW_REPO"])


class Session:
    def __init__(self, runtime, *, repo=None, profile=None):
        self.root = verify()
        self.repo = Path(repo or os.environ["AH_REVIEW_REPO"])
        self.runtime = Path(runtime).resolve(strict=True)
        self.state = Path(profile or self.root / "state/after-hours/noctalia-foundation")
        self.launcher = self.repo / "scripts/noctalia-session.sh"
        self.process = None
        self.settings = self.state / "state/noctalia/settings.toml"

    def run(self, *args, fail=False):
        inspect()
        result = sp.run([self.launcher, *args], env={**os.environ, "AFTER_HOURS_NOCTALIA_HOME": str(self.state)},
                        text=True, capture_output=True, timeout=30)
        check((result.returncode != 0) == fail, f"{args}: {result.stdout} {result.stderr}")
        return result

    def pid(self):
        record = json.loads((self.state / "noctalia.pid").read_text())["runtime"]
        pid = record["pid"]
        sock = verify() / ("noctalia-" + os.environ["WAYLAND_DISPLAY"] + ".sock")
        check(peer(sock) == (pid, os.getuid()) and Path(f"/proc/{pid}/exe").samefile(self.runtime),
              "Unverified Noctalia or wrong executable")
        return pid

    def msg(self, *args):
        inspect()
        self.pid()
        return sp.check_output([self.runtime, "msg", *args], text=True, timeout=6).strip()

    def panel(self, name):
        self.msg("panel-toggle", "after-hours/ambient-instrument:" + name)
        time.sleep(.48)
        return self.status().get("activePanelId")

    def status(self):
        return json.loads(self.msg("status"))

    def start(self, *options, register=True, official=False):
        if register:
            self.run("runtime" if official else "runtime-experimental", self.runtime)
        inspect()
        log = self.root / "launcher.log"
        child_env = {**os.environ, "AFTER_HOURS_NOCTALIA_HOME": str(self.state)}
        if os.environ.get("AH_REVIEW_WAYLAND_DEBUG") == "1":
            child_env["WAYLAND_DEBUG"] = "client"
        with log.open("ab") as out:
            self.process = sp.Popen([self.launcher, "start" if official else "private-alpha", *options],
                                    env=child_env, stdout=out, stderr=sp.STDOUT)
        until = time.monotonic() + 18
        while self.process.poll() is None and time.monotonic() < until:
            if ((self.state / "noctalia.pid").is_file() and not (self.state / "apply-background").exists()
                    and (self.root / ("noctalia-" + os.environ["WAYLAND_DISPLAY"] + ".sock")).is_socket()):
                time.sleep(.65)
                if self.process.poll() is None and self.status()["barVisible"]:
                    return self.pid()
            time.sleep(.12)
        raise RuntimeError(f"Shell unavailable. Check {log} and {self.state}/noctalia.log")

    def stop(self, command="restore"):
        self.run(command)
        check(self.process.wait(timeout=12) == 0, "Session supervisor failed")
        self.verify_shutdown()

    def verify_shutdown(self):
        for name in ("session-state.json", "window-treatment.active", "super-launcher.active",
                     "overview-binding.active", "window-switcher.active",
                     "compositor-preferences.active", "noctalia.pid"):
            check(not (self.state / name).exists(), "Pending recovery " + name)
        check(not (verify() / ("noctalia-" + os.environ["WAYLAND_DISPLAY"] + ".sock")).exists(),
              "Residual IPC socket")
        check(not any(layer["namespace"].startswith("noctalia")
                      for display in inspect()[2].values() for level in display["levels"].values()
                      for layer in level), "Residual Noctalia layers")
