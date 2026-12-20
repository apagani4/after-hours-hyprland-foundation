"""Check recovery diagnostics with synthetic profile records only."""
import importlib.util
import json
import os
from pathlib import Path
import tempfile


REPO = Path(__file__).resolve().parents[1]


def load_module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


manager = load_module("after_hours_beta_stage", REPO / "scripts/beta-stage.py")
guard = load_module("after_hours_session_guard", REPO / "scripts/session-guard.py")

with tempfile.TemporaryDirectory(prefix="after-hours-recovery-message-") as temporary:
    profile = Path(temporary) / "profile"
    profile.mkdir()
    manager.idle(profile)

    (profile / "session-state.json").write_text("{}\n")
    try:
        manager.idle(profile, "starting the session")
    except RuntimeError as error:
        message = str(error)
        assert "after-hours.py recover" in message
        assert "before starting the session" in message
        assert "changing releases" not in message
    else:
        raise AssertionError("Start unexpectedly ignored pending recovery")

    try:
        manager.idle(profile, "installing or updating the release")
    except RuntimeError as error:
        assert "before installing or updating the release" in str(error)
    else:
        raise AssertionError("Release update unexpectedly ignored pending recovery")

    try:
        manager.idle(profile, "activating a release")
    except RuntimeError as error:
        assert "before activating a release" in str(error)
    else:
        raise AssertionError("Activation unexpectedly ignored pending recovery")

    (profile / "session-state.json").unlink()
    (profile / "service-recovery.pending").write_text("{}\n")
    try:
        manager.idle(profile, "starting the session")
    except RuntimeError as error:
        assert "service-recovery.pending" in str(error)
    else:
        raise AssertionError("Start unexpectedly ignored auxiliary recovery")

    record = Path(temporary) / "session-state.json"
    record.write_text(json.dumps({"session": ["/tmp/old", "wayland-old", "old-signature"]}))
    os.environ.update({
        "XDG_RUNTIME_DIR": "/tmp/current",
        "WAYLAND_DISPLAY": "wayland-current",
        "HYPRLAND_INSTANCE_SIGNATURE": "current-signature",
    })
    try:
        guard.load(record)
    except SystemExit as error:
        assert "different compositor" in str(error)
        assert "after-hours.py recover" in str(error)
    else:
        raise AssertionError("A foreign compositor record was accepted")

print("PASS start/update recovery messages and foreign-compositor recovery hint")
