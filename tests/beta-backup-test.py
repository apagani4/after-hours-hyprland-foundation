"""A profile copy preserves regular data while omitting special inodes."""
import contextlib
import importlib.util
import io
import os
from pathlib import Path
import socket
import tempfile
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "stage", Path(__file__).resolve().parents[1] / "scripts/beta-stage.py")
stage = importlib.util.module_from_spec(spec)
spec.loader.exec_module(stage)

with tempfile.TemporaryDirectory(prefix="ah-backup-") as directory:
    profile = Path(directory)
    (profile / "config/app").mkdir(parents=True)
    (profile / "state").mkdir()
    (profile / "config/app/settings").write_bytes(b"synthetic configuration")
    (profile / "state/state").write_bytes(b"synthetic state")
    (profile / "config/link").symlink_to("app/ipc")
    os.mkfifo(profile / "state/pipe")
    with socket.socket(socket.AF_UNIX) as listener:
        listener.bind(str(profile / "config/app/ipc"))
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            stage.backup(profile)
        assert (profile / "config/app/ipc").exists()
    dest, = (profile / "backups").iterdir()
    assert (dest / "config/app/settings").read_bytes() == b"synthetic configuration"
    assert (dest / "state/state").read_bytes() == b"synthetic state"
    assert (dest / "config/link").readlink() == Path("app/ipc")
    assert not (dest / "config/app/ipc").exists()
    assert not (dest / "state/pipe").exists()
    assert '"config/app/ipc"' in output.getvalue() and '"state/pipe"' in output.getvalue()

    # A copy failure may remove only the fresh partial backup from this call.
    backups = profile / "backups"
    before = set(backups.iterdir())

    def fail_after_partial(source, destination, **_kwargs):
        partial = Path(destination)
        partial.mkdir(parents=True)
        (partial / "partial-copy").write_bytes(b"synthetic partial")
        raise OSError("synthetic copy failure")

    with patch.object(stage.shutil, "copytree", side_effect=fail_after_partial):
        try:
            stage.backup(profile)
        except OSError as error:
            assert "synthetic copy failure" in str(error)
        else:
            raise AssertionError("A simulated backup copy failure unexpectedly succeeded")
    assert set(backups.iterdir()) == before, "A partial backup remained or an earlier backup was removed"
    assert all((item / "config/app/settings").read_bytes() == b"synthetic configuration" for item in before)

    assert stage.session_status(profile) == "stopped"
    (profile / "service-recovery.pending").write_text("{}\n")
    assert stage.session_status(profile) == "recovery pending"
    (profile / "service-recovery.pending").unlink()

    with patch.dict(stage.os.environ, {"XDG_CONFIG_HOME": str(profile / "isolated-xdg")}, clear=True), \
            patch.object(stage.shutil, "which", return_value=None):
        doctor_output = io.StringIO()
        with contextlib.redirect_stdout(doctor_output):
            stage.doctor(profile / "private-root", profile)
    report = doctor_output.getvalue()
    assert "Entradas especiales detectadas en config/state" in report
    assert "FIFO=1" in report and "socket=1" in report
print("PASS profile backup skips special inodes, removes only a failed new copy, and diagnoses pending/special state")
