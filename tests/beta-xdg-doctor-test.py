"""Exercise XDG duplication detection and read-only lock reporting on fixtures."""
from contextlib import redirect_stdout
import importlib.util
from io import StringIO
from pathlib import Path
import os
import subprocess
import sys
import tempfile
from unittest.mock import patch


module_path = Path(__file__).resolve().parents[1] / "scripts/beta-stage.py"
spec = importlib.util.spec_from_file_location("after_hours_beta_stage", module_path)
stage = importlib.util.module_from_spec(spec)
spec.loader.exec_module(stage)

with tempfile.TemporaryDirectory(prefix="ah-doctor-") as temporary:
    base = Path(temporary).resolve()
    profile = base / "state/after-hours/private-beta-session"
    clean = {
        "XDG_CONFIG_HOME": str(base / "config"),
        "XDG_STATE_HOME": str(base / "state"),
        "XDG_DATA_HOME": str(base / "data"),
        "XDG_CACHE_HOME": str(base / "cache"),
        "XDG_DATA_DIRS": "/usr/local/share:/usr/share",
    }
    assert stage.xdg_profile_warnings(profile, clean) == []
    duplicate = {**clean, "XDG_STATE_HOME": str(profile)}
    assert stage.xdg_profile_warnings(profile, duplicate) == ["XDG_STATE_HOME"]
    nested_data = {**clean, "XDG_DATA_HOME": str(profile / "data")}
    assert stage.xdg_profile_warnings(profile, nested_data) == ["XDG_DATA_HOME"]
    duplicate_search = {**clean, "XDG_DATA_DIRS": f"{profile}/data:/usr/share"}
    assert stage.xdg_profile_warnings(profile, duplicate_search) == ["XDG_DATA_DIRS"]
    custom_profile_root = {**clean, "XDG_STATE_HOME": str(base / "state/after-hours/private-beta-session")}
    assert stage.xdg_profile_warnings(profile, custom_profile_root) == ["XDG_STATE_HOME"]

    lock_path = base / "profile/session.lock"
    lock_path.parent.mkdir(parents=True)
    lock_path.touch()
    assert stage._lock_state(lock_path) == "libre"
    child = subprocess.Popen(["flock", str(lock_path), "sleep", "1"])
    try:
        for _ in range(50):
            if stage._lock_state(lock_path) == "ocupado":
                break
            __import__("time").sleep(.01)
        assert stage._lock_state(lock_path) == "ocupado"
    finally:
        child.terminate()
        child.wait(timeout=2)

    result = StringIO()
    with patch.dict(os.environ, clean, clear=True), patch.object(
            stage.shutil, "which", side_effect=lambda name: "/fixture/" + name if name == "grim" else None
    ), redirect_stdout(result):
        stage.doctor(base / "releases", profile)
    output = result.getvalue()
    assert "grim=sí" in output and "wl-copy=no" in output
    assert "Captura de respaldo sin Noctalia: no disponible; falta slurp, wl-copy." in output
    assert "OCR del helper de captura: no disponible." in output
    assert "Historial del portapapeles con cliphist: no disponible." in output
    assert "los widgets multimedia usan MPRIS nativo." in output
    assert not profile.exists()

print("PASS XDG duplication warnings and read-only profile-lock inspection")
