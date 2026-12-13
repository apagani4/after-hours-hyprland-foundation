"""Verify that a terminated review supervisor cannot leave a compositor running."""
import os
from pathlib import Path
import re
import select
import signal
import subprocess as sp

from nested_session import peer


def main():
    repo = Path(__file__).resolve().parents[2]
    with sp.Popen([repo / "scripts/nested-review.sh", "--", "/usr/bin/sleep", "20"],
                  stdout=sp.PIPE, text=True) as review:
        root = Path(review.stdout.readline().strip().removeprefix("Nested review logs: "))
        match = re.fullmatch(r"Verified child (\d+) · (wayland-\d+) · ([\w.]+)",
                             review.stdout.readline().strip())
        if not match or not re.fullmatch(r"/tmp/ah-review\.[\w]{6}", str(root)):
            raise RuntimeError("Review did not produce verified identities")
        pid, display, signature = int(match[1]), match[2], match[3]
        supervisor = int((Path("/proc") / str(pid) / "stat").read_text().rsplit(")", 1)[1].split()[1])
        target = Path("/proc") / str(supervisor)
        sockets = [root / display, root / "hypr" / signature / ".socket.sock"]
        if not all(peer(path) == (pid, os.getuid()) for path in sockets):
            raise RuntimeError("Unexpected compositor identity")
        pidfds = (os.pidfd_open(supervisor), os.pidfd_open(pid))
        try:
            argv = (target / "cmdline").read_bytes().split(b"\0")
            private = os.fsencode("AH_REVIEW_RUNTIME=" + str(root))
            runner = repo / "tests/fixtures/nested_session.py"
            if (target.stat().st_uid != os.getuid() or os.fsencode(runner) not in argv
                    or private not in (target / "environ").read_bytes().split(b"\0")):
                raise RuntimeError("Unexpected supervisor identity")
            signal.pidfd_send_signal(pidfds[0], signal.SIGKILL)
            ended = select.poll()
            ended.register(pidfds[1], select.POLLIN)
            if not ended.poll(5000):
                raise RuntimeError("Nested compositor survived its review supervisor")
            if review.wait(timeout=5) == 0:
                raise RuntimeError("Supervisor interruption reported success")
        finally:
            for descriptor in pidfds:
                os.close(descriptor)
    print("PASS abrupt review supervisor exit also stopped its verified compositor")


if __name__ == "__main__":
    main()
