"""A profile copy preserves regular data while omitting special inodes."""
import contextlib
import importlib.util
import io
import os
from pathlib import Path
import socket
import tempfile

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
print("PASS profile backup with Unix socket, FIFO, regular files and symlink")
