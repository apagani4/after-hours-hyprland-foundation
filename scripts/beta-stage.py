#!/usr/bin/env python3
"""Stage and select a private After Hours release in a user-owned prefix."""
import argparse
import fcntl
import hashlib
import io
import json
import os
from pathlib import Path
import platform
import re
import secrets
import select
import shutil
import stat
import subprocess as sp
import sys
import tarfile
import tempfile

REPO = Path(__file__).resolve().parents[1]
UPSTREAM = "a5444b9a2c2bc7c1aed5c59298a268e45de14055"
RUNTIME_APP = Path("runtime/share/noctalia/assets")
RUNTIME_BIN = Path("runtime/bin/noctalia")
REVISION_RE = re.compile(r"[0-9a-f]{12}-[0-9a-f]{12}")
XDG = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
CONTENTS = (
    "README.md", "assets/backgrounds", "components/quickshell", "config/personal/preferences.example.json",
    "docs/dependencies.md", "docs/development/noctalia-v5.6-runtime.md", "docs/development/beta-stage.md",
    "integrations/noctalia", "patches/noctalia-v5.6", "prototypes/waybar",
    "scripts/background.sh", "scripts/capture.sh", "scripts/clipboard.sh", "scripts/application-profile.sh",
    "scripts/session-config.sh", "scripts/shell-mode.sh", "scripts/desktop-roles.sh",
    "scripts/noctalia-assets.sh", "scripts/noctalia-open.sh", "scripts/noctalia-session.sh",
    "scripts/session-guard.py", "scripts/window-treatment.lua",
)
OPTIONAL_CONTENTS = ("scripts/noctalia-terminal.py", "scripts/super-launcher.lua", "scripts/monitor-layout.py")
RECOVERY_RECORDS = ("noctalia.pid", "session-state.json", "window-treatment.active", "super-launcher.active")


def need(ok, message):
    if not ok:
        raise RuntimeError(message)


def sha(path):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


def command(*args):
    return sp.check_output(args, cwd=REPO, text=True, timeout=30).strip()


def preflight(args):
    build = args.build.resolve(strict=True)
    metadata = json.loads((build / "after-hours-manifest.json").read_text())
    exe = build / "noctalia"
    revision = command("git", "rev-parse", "--verify", "--end-of-options", args.revision + "^{commit}")
    need(metadata["upstream"] == UPSTREAM and metadata["sha256"] == sha(exe), "Artifact does not match the recorded build")
    build_dirs = json.loads((build / "meson-info/meson-info.json").read_text())["directories"]
    source = Path(build_dirs["source"]).resolve(strict=True)
    need(Path(build_dirs["build"]).resolve() == build, "Artifact is outside its original build")
    need(command("git", "-C", source, "rev-parse", "HEAD") == UPSTREAM, "Wrong Noctalia source")
    diff = sp.check_output(["git", "-C", source, "diff", "--no-ext-diff", "--binary", "HEAD"])
    need(hashlib.sha256(diff).hexdigest() == metadata["source_diff_sha256"], "Build source changed")
    for patch, digest in metadata["patches"].items():
        need(re.fullmatch(r"\d{4}-[\w.-]+\.patch", patch), "Invalid patch name")
        blob = sp.check_output(["git", "show", f"{revision}:patches/noctalia-v5.6/{patch}"], cwd=REPO)
        need(hashlib.sha256(blob).hexdigest() == digest, f"Patch mismatch {patch}")
    listed = command("git", "ls-tree", "--name-only", revision, "patches/noctalia-v5.6/")
    need({Path(x).name for x in listed.splitlines() if x.endswith(".patch")} == metadata["patches"].keys(),
         "The selected revision and build have different patch series")
    for key, digest in metadata["assets"].items():
        relative = Path(key)
        need(relative.parts[:1] == ("assets",) or relative.parts[:2] == ("lib", "assets"), "Unexpected asset path")
        candidate = (source / relative).resolve(strict=True)
        need(candidate.is_relative_to(source) and sha(candidate) == digest, f"Asset changed: {relative}")
    need(metadata["options"]["buildtype"] == "release" and not metadata["options"]["native_optimizations"],
         "Expected a portable release configuration")
    need(all(shutil.which(x) for x in ("git", "bash", "flock", "jq", "hyprctl", "Hyprland", "gio", "readelf", "ldd")),
         "Missing a required tool. See docs/dependencies.md")
    machine = command("readelf", "-h", exe)
    arch = platform.machine()
    supported = {"x86_64": "Advanced Micro Devices X86-64", "aarch64": "AArch64"}
    need(arch in supported and supported[arch] in machine, "ELF platform differs from this host")
    need("not found" not in command("ldd", exe), "Missing runtime libraries. Inspect ldd for names")
    version = command(exe, "--version")
    need(re.search(r"\bv5\.6\.\d+\b", version), "Unsupported Noctalia version")
    hyprland = command("Hyprland", "--version")
    need(re.search(r"\b0\.57\.\d+\b", hyprland), "The current release is tested with Hyprland 0.57")
    tag = revision[:12] + "-" + metadata["sha256"][:12]
    return tag, revision, exe, source, metadata, hyprland.splitlines()[0]


def owned(path):
    info = path.lstat()
    need(stat.S_ISDIR(info.st_mode) and info.st_uid == os.getuid(), "Use a real user-owned staging directory")


def ref(root, name):
    pointer = root / name
    if not pointer.is_symlink():
        need(not pointer.exists(), f"Unexpected path {pointer}")
        return None
    target = os.readlink(pointer)
    need(target.startswith("releases/") and REVISION_RE.fullmatch(target.removeprefix("releases/")),
         "Unexpected target for " + name)
    result = root / target
    owned(result)
    return result


def setref(root, name, release):
    link = root / (name + ".new")
    link.unlink(missing_ok=True)
    link.symlink_to("releases/" + release.name)
    link.replace(root / name)


def file_manifest(path):
    result = {}
    for entry in path.rglob("*"):
        need(not entry.is_symlink(), f"Unexpected symbolic link: {entry.name}")
        if entry.is_file() and entry != path / "files.json":
            result[str(entry.relative_to(path))] = {
                "sha256": sha(entry), "mode": stat.S_IMODE(entry.stat().st_mode),
            }
    return result


def verify_release(path):
    need(path and path.is_dir(), "Stage a release first")
    owned(path)
    expected = json.loads((path / "files.json").read_text())
    need(expected == file_manifest(path), "Files differ from the staged release. Local changes were kept")
    return path


def stage(root, plan, appearance):
    tag, revision, exe, source, runtime, _ = plan
    dest = root / "releases" / tag
    need(not dest.exists(), "Release already staged")
    with tempfile.TemporaryDirectory(prefix=".prepare-", dir=root / "releases") as scratch:
        tmp = Path(scratch) / tag
        tmp.mkdir()
        tracked_optional = [path for path in OPTIONAL_CONTENTS if command("git", "ls-tree", "--name-only", revision, path)]
        archive = sp.check_output(["git", "archive", "--format=tar", revision, *CONTENTS, *tracked_optional], cwd=REPO)
        with tarfile.open(fileobj=io.BytesIO(archive)) as bundle:
            need(not any(m.issym() or m.islnk() for m in bundle.getmembers()), "Unexpected link in project archive")
            bundle.extractall(tmp, filter="data")
        (tmp / RUNTIME_BIN).parent.mkdir(parents=True)
        shutil.copy2(exe, tmp / RUNTIME_BIN)
        for key in runtime["assets"]:
            path = Path(key)
            asset = path.relative_to("lib/assets") if key.startswith("lib/assets/") else path.relative_to("assets")
            target = tmp / RUNTIME_APP / asset
            need(not target.exists(), f"Duplicate runtime asset: {asset}")
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source / path, target)
        shutil.copyfile(source / "LICENSE", tmp / "runtime/LICENSE.Noctalia")
        for notice in ("lib/third_party/wuffs/LICENSE-APACHE", "lib/third_party/wuffs/LICENSE-MIT",
                       "third_party/fzy/LICENSE", "third_party/luau/LICENSE.txt", "third_party/luau/lua_LICENSE.txt",
                       "third_party/material_color_utilities/LICENSE"):
            target = tmp / "runtime/notices" / notice
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source / notice, target)
        (tmp / "release.json").write_text(json.dumps({"revision": revision, "appearance": appearance,
            "upstream": UPSTREAM, "runtime_sha256": runtime["sha256"], "patches": runtime["patches"]}, indent=2) + "\n")
        (tmp / "files.json").write_text(json.dumps(file_manifest(tmp), indent=2, sort_keys=True) + "\n")
        tmp.rename(dest)
    return dest


def profile_root(args):
    return Path(args.profile).resolve()


def idle(profile):
    for name in RECOVERY_RECORDS:
        need(not (profile / name).exists(), "Restore the running session before changing releases")


def choose(root, release):
    current = ref(root, "current")
    if release != current:
        if current:
            setref(root, "previous", current)
        setref(root, "current", release)


def backup(profile):
    if not profile.exists():
        return
    owned(profile)
    home = profile / "backups"
    home.mkdir(exist_ok=True)
    owned(home)
    dest = Path(tempfile.mkdtemp(prefix="release-", dir=home))
    for folder in ("config", "state"):
        if (profile / folder).is_dir():
            shutil.copytree(profile / folder, dest / folder, symlinks=True)
    print("Saved profile copy in", dest)


def references_release(profile, release):
    # Studio and Settings store explicit asset paths. Removing a staged
    # revision can otherwise leave an active wallpaper file missing.
    prefix = os.fsencode(str(release) + "/")
    tracked = list((profile / "config/noctalia").glob("*.toml"))
    tracked += [profile / "state/noctalia/settings.toml",
                profile / "state/noctalia/plugins/data/after-hours/ambient-instrument/studio-transaction.json"]
    return any(path.is_file() and prefix in path.read_bytes() for path in tracked)


def detached_start(launcher, argv, env, profile):
    """Keep the original supervisor and lease under a terminal-free parent."""
    need("AFTER_HOURS_READY_FD" in Path(launcher).read_text(),
         "This staged release needs an update or start --foreground")
    profile.mkdir(parents=True, exist_ok=True)
    owned(profile)
    path = profile / "supervisor.log"
    with open(path, "ab", opener=lambda name, flags: os.open(name, flags | os.O_NOFOLLOW | os.O_NONBLOCK, 0o600)) as log:
        need(stat.S_ISREG(os.fstat(log.fileno()).st_mode), "Expected a regular supervisor log")
        os.set_blocking(log.fileno(), True)
        read_fd, write_fd = os.pipe()
        try:
            ready_fd = fcntl.fcntl(write_fd, fcntl.F_DUPFD_CLOEXEC, 10)
        finally:
            os.close(write_fd)
        try:
            worker = os.fork()
        except OSError:
            os.close(read_fd)
            os.close(ready_fd)
            raise
        if worker == 0:
            result = 1
            os.close(read_fd)
            try:
                # A session leader has no controlling terminal. Keep stdout
                # and stderr open only on the private log, including errors.
                os.setsid()
                with open(os.devnull, "rb") as null:
                    os.dup2(null.fileno(), 0)
                os.dup2(log.fileno(), 1)
                os.dup2(log.fileno(), 2)
                env["AFTER_HOURS_READY_FD"] = str(ready_fd)
                lease = secrets.token_hex(16)
                env["AFTER_HOURS_LEASE"] = lease
                print(f"Starting detached supervisor (PID {os.getpid()})", flush=True)
                with sp.Popen(argv, env=env, pass_fds=(7, ready_fd)) as supervisor:
                    os.close(ready_fd)
                    result = supervisor.wait()
                record = profile / "session-state.json"
                try:
                    own_session = json.loads(record.read_text()).get("lease") == lease
                except FileNotFoundError:
                    own_session = False
                if result and own_session:
                    print(f"Supervisor exited with status {result}; attempting recovery", flush=True)
                    env.pop("AFTER_HOURS_READY_FD")
                    recovery = sp.run([launcher, "restore"], env=env, timeout=30)
                    if recovery.returncode:
                        print("Recovery needs an explicit restore from the original session", flush=True)
            except BaseException as error:
                print(f"Detached supervisor: {error}", file=sys.stderr, flush=True)
            finally:
                os._exit(result if result >= 0 else 128 - result)
        os.close(ready_fd)
        with os.fdopen(read_fd, "rb", buffering=0) as ready:
            readable, _, _ = select.select([ready], [], [], 30)
            need(readable, f"Still starting or recovering. Check status and {path}")
            need(ready.read(6) == b"ready\n", f"Could not start After Hours. See {path}")
        print(f"After Hours is ready. Supervisor PID {worker}. Log: {path}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("plan", "stage", "activate", "start", "restore", "rollback", "remove", "status"))
    parser.add_argument("release", nargs="?")
    parser.add_argument("--root", type=Path, default=XDG / "after-hours/private-beta")
    state = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
    parser.add_argument("--profile", type=Path, default=state / "after-hours/private-beta-session")
    parser.add_argument("--build", type=Path)
    parser.add_argument("--revision", default="HEAD")
    parser.add_argument("--appearance", choices=("viaduct", "observatory", "paper", "atelier", "tidal"), default="viaduct")
    parser.add_argument("--mode", choices=("everyday", "ambient", "gaming"), default="everyday")
    parser.add_argument("--app-colors", action="store_true")
    parser.add_argument("--foreground", action="store_true", help="keep start attached for diagnostics")
    parser.add_argument("--no-super", action="store_true", help="leave standalone Super untouched")
    args = parser.parse_args()
    command_name = args.command
    root = args.root.expanduser().absolute()
    profile = profile_root(args)
    need(not root.resolve().is_relative_to(REPO) and not profile.is_relative_to(REPO)
         and not profile.is_relative_to(root.resolve()),
         "Keep release and profile outside the checkout")
    if "AH_REVIEW_RUNTIME" in os.environ:
        review = Path(os.environ["AH_REVIEW_RUNTIME"]).resolve()
        need(root.resolve().is_relative_to(review) and profile.is_relative_to(review), "Review staging paths must be private")
    if command_name in ("plan", "stage"):
        need(args.build, "Provide --build with an audited Noctalia release")
        plan = preflight(args)
        print(f"{plan[-1]}\nRelease {plan[0]}\nApplication assets and runtime → {root}/releases/{plan[0]}")
        print(f"Profile on first start → {profile}\nInitial appearance → {args.appearance}")
        if command_name == "plan":
            return
    if command_name == "status" and not root.exists():
        print("No private release prefix")
        return
    os.umask(0o077)
    root.mkdir(exist_ok=True, parents=True)
    owned(root)
    (root / "releases").mkdir(exist_ok=True)
    owned(root / "releases")
    with (root / "stage.lock").open("a") as lock:
        shared = command_name in ("start", "restore", "status")
        try:
            fcntl.flock(lock.fileno(), (fcntl.LOCK_SH if shared else fcntl.LOCK_EX) | fcntl.LOCK_NB)
        except BlockingIOError as error:
            raise RuntimeError("Restore the running session before changing releases") from error
        current = ref(root, "current")
        previous = ref(root, "previous")
        if args.release:
            need(REVISION_RE.fullmatch(args.release), "Invalid release name")
        release = root / "releases" / args.release if args.release else current
        if command_name == "stage":
            print(stage(root, plan, args.appearance))
            return
        if command_name == "status":
            print("Current:", current.name if current else "none")
            print("Previous:", previous.name if previous else "none")
            print("Profile:", profile)
            operation = profile / "session.lock"
            if operation.is_file():
                with operation.open("r") as profile_lock:
                    try:
                        fcntl.flock(profile_lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    except BlockingIOError:
                        print("Session: supervised (starting, running or restoring)")
                    else:
                        if any((profile / name).exists() for name in RECOVERY_RECORDS):
                            print("Session: recovery pending")
                        else:
                            print("Session: stopped")
                if (profile / "supervisor.log").exists():
                    print("Supervisor log:", profile / "supervisor.log")
            else:
                print("Session: stopped")
            return
        if command_name == "activate":
            idle(profile)
            verify_release(release)
            if release != current:
                backup(profile)
                choose(root, release)
            return
        if command_name == "rollback":
            idle(profile)
            verify_release(previous)
            backup(profile)
            choose(root, previous)
            return
        if command_name == "remove":
            idle(profile)
            need(args.release and release != current and release != previous,
                 "Specify an inactive release other than current or previous")
            need(not references_release(profile, release),
                 "This release supplies an asset referenced by the profile. Re-select the asset before removal")
            shutil.rmtree(verify_release(release))
            print("Release removed. Profile:", profile)
            return
        if command_name == "start":
            verify_release(current)
            idle(profile)
            # Keep a shared release lock in the foreground supervisor. The
            # runtime closes fd 7 along with its session-operation lock.
            if lock.fileno() != 7:
                os.dup2(lock.fileno(), 7, inheritable=True)
            else:
                os.set_inheritable(7, True)
        elif command_name == "restore":
            need(current, "No current release")
    # The foreground launcher has its own profile lock. For start, fd 7
    # keeps the shared release lock across exec until the launcher exits.
    launcher = str(current / "scripts/noctalia-session.sh")
    env = {**os.environ, "AFTER_HOURS_NOCTALIA_HOME": str(profile)}
    env.pop("AFTER_HOURS_READY_FD", None)
    env.pop("AFTER_HOURS_LEASE", None)
    if "AH_REVIEW_RUNTIME" in env:
        env["AH_REVIEW_REPO"] = str(REPO)
    if command_name == "start":
        seed = json.loads((current / "release.json").read_text())["appearance"]
        argv = [launcher, "private-alpha", "--theme", seed, "--mode", args.mode,
                "--runtime", str(current / RUNTIME_BIN)]
        if args.app_colors:
            argv.append("--app-colors")
        if not args.no_super and (current / "scripts/super-launcher.lua").is_file():
            argv.append("--super-launcher")
        if not args.foreground:
            detached_start(launcher, argv, env, profile)
            return
    else:
        argv = [launcher, "restore"]
    os.execve(launcher, argv, env)


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, ValueError, KeyError, sp.SubprocessError) as error:
        print(f"After Hours staging: {error}", file=sys.stderr)
        sys.exit(1)
