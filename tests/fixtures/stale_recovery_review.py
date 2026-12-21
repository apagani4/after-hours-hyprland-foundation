"""Run the stale-marker recovery path inside the verified nested session."""
import json
import os
from pathlib import Path
import subprocess as sp

from nested_session import verify


def main():
    root = verify()
    state = root / "state/stale-recovery"
    state.mkdir(parents=True)
    old_signature = "deadbeef-stale-review"
    old_session = [os.environ["XDG_RUNTIME_DIR"], "wayland-old", old_signature]
    dead_identity = {"pid": 2147483000, "start": "not-running", "device": 1, "inode": 1}
    (state / "session-state.json").write_text(json.dumps({
        "session": old_session, "services": {}, "compositor": dead_identity,
    }))
    (state / "window-treatment.active").write_text(old_signature + "\n")
    (state / "super-launcher.active").write_text(old_signature + "\n")
    (state / "compositor-preferences.active").write_text(json.dumps({
        "version": 1, "instance": old_signature, "before": {}, "before_raw": {},
        "last_applied": {}, "transaction": None,
    }))
    env = {**os.environ, "AFTER_HOURS_NOCTALIA_HOME": str(state)}
    result = sp.run([str(Path(__file__).parents[2] / "scripts/noctalia-session.sh"), "recover-stale"],
                    env=env, text=True, capture_output=True, timeout=12)
    if result.returncode:
        raise RuntimeError(result.stdout + result.stderr)
    if any((state / name).exists() for name in
           ("session-state.json", "window-treatment.active", "super-launcher.active",
            "compositor-preferences.active", "noctalia.pid")):
        raise RuntimeError("Stale recovery left a marker behind")
    (state / "session-state.json").write_text(json.dumps({
        "session": old_session, "services": {}, "compositor": dead_identity,
    }))
    (state / "window-treatment.active").write_text("unexpected-signature\n")
    (state / "compositor-preferences.active").write_text(json.dumps({
        "version": 1, "instance": "unexpected-signature", "before": {}, "before_raw": {},
        "last_applied": {}, "transaction": None,
    }))
    rejected = sp.run([str(Path(__file__).parents[2] / "scripts/noctalia-session.sh"), "recover-stale"],
                      env=env, text=True, capture_output=True, timeout=12)
    if rejected.returncode == 0 or not (state / "session-state.json").exists():
        raise RuntimeError("Stale recovery was not atomic for an unexpected marker")
    print("PASS stale recovery removed only a verified dead-session record without service actions")


if __name__ == "__main__":
    main()
