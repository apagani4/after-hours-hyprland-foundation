"""Put sound-service tests behind a dummy PipeWire graph and private bus."""
import os
from pathlib import Path
import re
import subprocess as sp
import time

from nested_session import verify, peer
from review import check

PIPEWIRE = """context.properties = { module.rt = false }
context.objects = [
 { factory = adapter args = {
    factory.name = support.null-audio-sink
    node.name = review-speakers
    node.description = "Review Speakers"
    media.class = Audio/Sink
    audio.position = [ FL FR ]
    object.linger = true
 } }
 { factory = adapter args = {
    factory.name = support.null-audio-sink
    node.name = review-headphones
    node.description = "Review Headphones"
    media.class = Audio/Sink
    audio.position = [ FL FR ]
    object.linger = true
 } }
]
"""

WIREPLUMBER = """wireplumber.profiles = { main = {
 hardware.audio = disabled
 hardware.bluetooth = disabled
 hardware.video-capture = disabled
 support.reserve-device = disabled
 support.logind = disabled
 support.portal-permissionstore = disabled
} }
"""


class Audio:
    def __init__(self):
        self.root = verify()
        self.processes = []

    def start_process(self, program):
        verify()
        bus = os.environ["DBUS_SESSION_BUS_ADDRESS"].split(",", 1)[0].removeprefix("unix:path=")
        check(Path(bus).is_socket(), "Private DBus missing")
        args = ["bwrap", "--unshare-net", "--unshare-uts", "--hostname", "review", "--die-with-parent",
                "--proc", "/proc", "--dev", "/dev", "--ro-bind", "/usr", "/usr",
                "--symlink", "usr/bin", "/bin", "--symlink", "usr/lib", "/lib", "--symlink", "usr/lib", "/lib64",
                "--ro-bind-try", "/etc/ld.so.cache", "/etc/ld.so.cache", "--bind", self.root, self.root,
                "--bind", bus, bus, "/usr/bin/" + program]
        with (self.root / (program + ".log")).open("wb") as file:
            item = sp.Popen(args, stdout=file, stderr=sp.STDOUT)
        self.processes.append(item)

    def start(self):
        for name, content in (("pipewire", PIPEWIRE), ("wireplumber", WIREPLUMBER)):
            subdir = self.root / "config" / name / (name + ".conf.d")
            subdir.mkdir(parents=True, exist_ok=True)
            (subdir / "90-review.conf").write_text(content)
        try:
            self.start_process("pipewire")
            for _ in range(25):
                if (self.root / "pipewire-0").is_socket():
                    break
                time.sleep(.10)
            else:
                raise RuntimeError("Private PipeWire did not start")
            self.pipewire_pid = peer(self.root / "pipewire-0")[0]
            self.start_process("wireplumber")
            for _ in range(30):
                devices = self.wp("status")
                # The dummy nodes come from PipeWire itself. Seeing them before
                # WirePlumber has published a default sink is not readiness.
                default = sp.run(["wpctl", "inspect", "@DEFAULT_AUDIO_SINK@"],
                                 stdout=sp.DEVNULL, stderr=sp.DEVNULL, timeout=5)
                if default.returncode == 0 and "Review Speakers" in devices and "Review Headphones" in devices:
                    return
                time.sleep(.10)
            raise RuntimeError("Private dummy audio graph did not appear")
        except Exception:
            self.close()
            raise

    def wp(self, *args):
        verify()
        check(peer(self.root / "pipewire-0")[0] == self.pipewire_pid, "Audio server changed")
        return sp.check_output(["wpctl", *args], text=True, timeout=5)

    def close(self):
        for process in reversed(self.processes):
            if process.poll() is None:
                process.terminate()
            process.wait(timeout=5)

    def __enter__(self):
        self.start()
        return self

    def __exit__(self, *_):
        self.close()


def sink_id(status, title):
    pattern = r"(\d+)\.\s+" + re.escape(title) + r"\s+\[vol:"
    hit = re.search(pattern, status)
    check(hit, "Missing " + title)
    return hit[1]
