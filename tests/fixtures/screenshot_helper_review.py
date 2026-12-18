"""Verify POSIX screenshot helper status, cancellation and stopped-shell fallback."""
from pathlib import Path
import json
import os
import subprocess as sp
import sys
import time

from review import Input, check, inspect, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def layers_have(namespace):
    return any(layer["namespace"] == namespace
               for output in inspect()[2].values()
               for level in output["levels"].values() for layer in level)


def child_named(ancestor, name):
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if proc.stat().st_uid != os.getuid():
                continue
            exe = Path(os.readlink(proc / "exe")).name
            if exe != name:
                continue
            stat = (proc / "stat").read_text()
            parent = int(stat[stat.rfind(")") + 2:].split()[1])
            seen = set()
            while parent > 1 and parent not in seen:
                if parent == ancestor:
                    return True
                seen.add(parent)
                parent_stat = (Path("/proc") / str(parent) / "stat").read_text()
                parent = int(parent_stat[parent_stat.rfind(")") + 2:].split()[1])
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            continue
    return False


def clipboard_png():
    result = sp.run(["wl-paste", "--type", "image/png"], capture_output=True, timeout=8)
    return result.returncode == 0 and result.stdout.startswith(b"\x89PNG\r\n\x1a\n")


def main():
    runtime, input_tool, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    pointer = Input(input_tool)
    helper = Path(os.environ["AH_REVIEW_REPO"]) / "scripts/after-hours-screenshot.sh"
    session.start("--theme", "viaduct")
    try:
        os.environ["PATH"] = str(session.runtime.parent) + os.pathsep + os.environ.get("PATH", "")
        live = sp.run([session.runtime, "msg", "status"], text=True, capture_output=True, timeout=5)
        check(live.returncode == 0 and json.loads(live.stdout).get("barVisible") is True,
              "`noctalia msg status` did not verify the nested live process")

        accepted = sp.run([helper], text=True, capture_output=True, timeout=8)
        check(accepted.returncode == 0, f"Live helper request failed: {accepted.stderr}")
        until(lambda: layers_have("noctalia-screenshot-region"),
              "Live screenshot-region request did not open Noctalia's overlay")
        # The CLI only acknowledges the IPC request; it exits before selection.
        pointer.key(1)
        until(lambda: not layers_have("noctalia-screenshot-region"),
              "Escape did not cancel Noctalia's active region overlay")
        check(accepted.returncode == 0,
              "The already-accepted CLI request changed exit status after Escape")

        completed = sp.run([helper], text=True, capture_output=True, timeout=8)
        check(completed.returncode == 0, f"Live helper request failed: {completed.stderr}")
        until(lambda: layers_have("noctalia-screenshot-region"),
              "Second screenshot-region request did not open")
        pointer.send("region-drag", "left", 170, 150, 1366, 768, 500, 380)
        until(lambda: not layers_have("noctalia-screenshot-region"),
              "Synthetic region selection did not complete")
        until(clipboard_png, "Completed Noctalia selection did not copy a PNG")
        print("PASS live status probe; screenshot-region CLI returns 0 when accepted, before selection; Escape and completed region both leave that request code unchanged")

        session.stop()
        # A synthetic sentinel distinguishes Escape cancellation from a pasted empty image.
        sp.run(["wl-copy", "synthetic clipboard sentinel"], check=True, timeout=5)
        cancel_log = Path(os.environ["AH_REVIEW_RUNTIME"]) / "screenshot-fallback-cancel.log"
        with cancel_log.open("wb") as log:
            fallback_cancel = sp.Popen([helper], stdout=log, stderr=log)
        until(lambda: child_named(fallback_cancel.pid, "slurp"),
              "Stopped-shell fallback did not start its slurp child")
        pointer.key(1)
        fallback_cancel.wait(timeout=8)
        check(fallback_cancel.returncode == 0,
              f"slurp Escape should cancel cleanly: {cancel_log.read_text(errors='replace')}")
        check(sp.check_output(["wl-paste", "--no-newline"], text=True, timeout=5)
              == "synthetic clipboard sentinel",
              "Escape cancellation unexpectedly invoked grim/wl-copy")

        fallback_log = Path(os.environ["AH_REVIEW_RUNTIME"]) / "screenshot-fallback-complete.log"
        with fallback_log.open("wb") as log:
            fallback = sp.Popen([helper], stdout=log, stderr=log)
        until(lambda: child_named(fallback.pid, "slurp"),
              "Stopped-shell fallback did not launch its slurp child")
        pointer.send("region-drag", "left", 220, 180, 1366, 768, 540, 410)
        fallback.wait(timeout=12)
        check(fallback.returncode == 0,
              f"Stopped-shell grim/slurp fallback failed: {fallback_log.read_text(errors='replace')}")
        until(clipboard_png, "Fallback selection did not place a PNG on the isolated clipboard")
        print("PASS stopped-shell fallback uses slurp+grim+wl-copy; Escape is a clean cancel and does not run grim")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
