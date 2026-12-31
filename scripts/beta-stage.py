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
import time

REPO = Path(__file__).resolve().parents[1]
UPSTREAM = "a5444b9a2c2bc7c1aed5c59298a268e45de14055"
RUNTIME_APP = Path("runtime/share/noctalia/assets")
RUNTIME_BIN = Path("runtime/bin/noctalia")
REVISION_RE = re.compile(r"[0-9a-f]{12}-[0-9a-f]{12}")
XDG = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
XDG_STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
DEFAULT_ROOT = XDG / "after-hours/private-beta"
DEFAULT_PROFILE = XDG_STATE / "after-hours/private-beta-session"
CONTENTS = (
    "README.md", "assets/backgrounds", "components/quickshell", "config/personal/preferences.example.json",
    "docs/dependencies.md", "docs/development/noctalia-v5.6-runtime.md", "docs/development/beta-stage.md",
    "docs/development/hyprbars-controls.md", "docs/development/system-atlas.md",
    "integrations/noctalia", "patches/noctalia-v5.6", "prototypes/waybar",
    "scripts/background.sh", "scripts/capture.sh", "scripts/clipboard.sh", "scripts/application-profile.sh",
    "scripts/session-config.sh", "scripts/shell-mode.sh", "scripts/desktop-roles.sh",
    "scripts/noctalia-assets.sh", "scripts/noctalia-open.sh", "scripts/noctalia-settings-open.sh",
    "scripts/noctalia-session.sh", "scripts/noctalia-overview.sh",
    "scripts/session-guard.py", "scripts/session-keybindings.lua", "scripts/window-treatment.lua",
    "scripts/compositor-preferences.py",
    "scripts/after-hours.py", "scripts/beta-stage.py",
)
OPTIONAL_CONTENTS = ("scripts/noctalia-terminal.py", "scripts/super-launcher.lua", "scripts/monitor-layout.py",
                     "scripts/hyprbars-controls.lua", "scripts/hyprbars-window-action.py",
                     "scripts/hyprbars-action.py")
RECOVERY_RECORDS = ("noctalia.pid", "session-state.json", "window-treatment.active",
                    "super-launcher.active", "overview-binding.active", "compositor-preferences.active",
                    "window-switcher.active")
MIGRATION_FILES = ("state/noctalia/settings.toml", "state/noctalia/state.toml")
RELEASE_PATH_RE = re.compile(rb"(?P<prefix>[^\"'\s]+/releases/)(?P<tag>[0-9a-f]{12}-[0-9a-f]{12})(?P<suffix>/[^\"'\s]*)")
BEHAVIOR_MODES = {"everyday", "ambient", "gaming"}
CALLER_XDG = ("XDG_CONFIG_HOME", "XDG_STATE_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_DATA_DIRS")


def need(ok, message):
    if not ok:
        raise RuntimeError(message)


def sha(path):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


def command(*args):
    return sp.check_output(args, cwd=REPO, text=True, timeout=30).strip()


def preflight(args):
    checkout = sp.run(["git", "-C", str(REPO), "rev-parse", "--is-inside-work-tree"],
                      text=True, capture_output=True, check=False)
    need(checkout.returncode == 0 and checkout.stdout.strip() == "true",
         "Plan/stage/install/update requires the After Hours source checkout; use its audited runtime build")
    build = args.build.resolve(strict=True)
    metadata = json.loads((build / "after-hours-manifest.json").read_text())
    exe = build / "noctalia"
    revision = command("git", "rev-parse", "--verify", "--end-of-options", args.revision + "^{commit}")
    need(metadata["upstream"] == UPSTREAM and metadata["after_hours"] == revision
         and metadata["sha256"] == sha(exe),
         "Artifact provenance does not match the selected After Hours revision")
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


def archive_paths(revision):
    """Select only project paths present in the release's source revision.

    Release contents evolve over time. A current required path may not have
    existed in an older rollback revision, and passing that absent path to
    git-archive aborts the entire stage. Keep the allowlist, but resolve each
    entry against the exact immutable revision being staged.
    """
    selected = []
    for path in (*CONTENTS, *OPTIONAL_CONTENTS):
        result = sp.run(
            ["git", "cat-file", "-e", f"{revision}:{path}"], cwd=REPO,
            stdout=sp.DEVNULL, stderr=sp.DEVNULL, check=False,
        )
        if result.returncode == 0:
            selected.append(path)
    need(any(path == "scripts/noctalia-session.sh" for path in selected),
         "The selected project revision has no Noctalia session launcher")
    need(any(path == "integrations/noctalia" for path in selected),
         "The selected project revision has no Noctalia integration")
    if "scripts/after-hours.py" in selected:
        need("scripts/beta-stage.py" in selected,
             "The selected release has the manager wrapper but not its implementation")
    return selected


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
        contents = archive_paths(revision)
        archive = sp.check_output(["git", "archive", "--format=tar", revision, *contents], cwd=REPO)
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


def xdg_profile_warnings(profile, environment=None):
    """Detect XDG roots that point into the private session profile."""
    environment = os.environ if environment is None else environment
    candidates = {Path(profile).expanduser().resolve()}
    candidates.add((Path.home() / ".local/state/after-hours/private-beta-session").resolve())
    warnings = []
    for key in (*CALLER_XDG[:-1], "XDG_DATA_DIRS"):
        value = environment.get(key)
        if not value:
            continue
        values = value.split(":") if key == "XDG_DATA_DIRS" else [value]
        for item in values:
            if not item:
                continue
            path = Path(item).expanduser()
            if not path.is_absolute():
                continue
            path = path.resolve()
            in_profile = any(path == candidate or path.is_relative_to(candidate) for candidate in candidates)
            parts = path.parts
            named_profile = path.name == "private-beta-session" or any(
                parts[index:index + 2] == ("after-hours", "private-beta-session")
                for index in range(max(0, len(parts) - 1)))
            if in_profile or named_profile:
                warnings.append(key)
                break
    return sorted(set(warnings))


def _lock_state(path):
    if not path.exists():
        return "no hay archivo"
    try:
        info = path.stat()
        device = f"{os.major(info.st_dev):02x}:{os.minor(info.st_dev):02x}:"
        entries = Path("/proc/locks").read_text().splitlines()
        for line in entries:
            fields = line.split()
            for value in fields:
                if value.startswith(device):
                    try:
                        if int(value.rsplit(":", 1)[1]) == info.st_ino:
                            return "ocupado"
                    except ValueError:
                        pass
        return "libre"
    except OSError:
        return "indeterminado (no se pudo leer /proc/locks)"


def doctor(root, profile):
    """Print a bounded diagnostic without acquiring locks or mutating state."""
    print("Doctor de After Hours · solo lectura")
    print("No adquiere locks ni inicia, restaura o recupera la sesión.")
    warnings = xdg_profile_warnings(profile)
    if warnings:
        print("AVISO: " + ", ".join(warnings)
              + " apunta dentro del perfil privado de After Hours. Es probable que el CLI esté usando una raíz XDG duplicada.")
        print("Vuelve a ejecutar el comando desde el entorno original; no uses la carpeta del perfil como XDG_*_HOME.")
    else:
        print("XDG: sin rutas que apunten dentro del perfil beta detectadas.")
    roots = [os.environ.get(name) for name in ("XDG_CONFIG_HOME", "XDG_STATE_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME")]
    normalized = [Path(value).expanduser().resolve() for value in roots if value and Path(value).expanduser().is_absolute()]
    if len(normalized) != len(set(normalized)):
        print("AVISO: hay dos raíces XDG_HOME iguales.")
    for label, path in (("perfil", profile), ("stage", root)):
        print(f"Lock {label}: {_lock_state(path / ('session.lock' if label == 'perfil' else 'stage.lock'))}.")
    present = pending_records(profile)
    if present:
        print("Recuperación pendiente: " + ", ".join(present)
              + ". Conserva los archivos y ejecuta `after-hours.py recover` desde el entorno original.")
    else:
        print("Registros de recuperación: ninguno en el perfil consultado.")
    special = special_profile_entries(profile)
    if special:
        counts = ", ".join(f"{kind}={count}" for kind, count in sorted(special.items()))
        print("Entradas especiales detectadas en config/state: " + counts
              + ". Los backups omiten sockets, FIFOs y dispositivos.")
    else:
        print("Entradas especiales en config/state: ninguna.")
    ownership = profile / "session-state.json"
    if ownership.is_file() and not ownership.is_symlink():
        try:
            data = json.loads(ownership.read_text())
            caller = data.get("caller_environment")
            valid = isinstance(caller, dict) and not (set(caller) - set(CALLER_XDG)) and all(
                isinstance(value, str) and Path(value).is_absolute() and "\0" not in value
                for value in caller.values())
            print("Snapshot XDG del llamante: " + ("válido." if valid else "ausente o incompleto; restore conservador requerido."))
        except (OSError, ValueError, TypeError):
            print("Snapshot de sesión: JSON inválido; no se ha modificado.")

    config_root = Path(os.environ.get("AFTER_HOURS_CALLER_CONFIG") or
                       os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config").expanduser()
    config = config_root / "hypr/hyprland.lua"
    if config.is_file() and not config.is_symlink():
        try:
            content = config.read_text(errors="replace")
            findings = []
            checks = (("SUPER + B", r"SUPER\s*\+\s*B"), ("Super+Tab", r"SUPER\s*\+\s*TAB"),
                      ("after-hours-action", r"after-hours-action"), ("DP-1/DP-3", r"DP-[13]"),
                      ("Super+Shift+S", r"SUPER\s*\+\s*SHIFT\s*\+\s*S"))
            for name, pattern in checks:
                if re.search(pattern, content, re.IGNORECASE):
                    findings.append(name)
            print("hyprland.lua (lectura): " + (", ".join(findings) if findings else "sin patrones obsoletos conocidos") + ".")
        except OSError:
            print("hyprland.lua: no se pudo leer.")
    else:
        print("hyprland.lua: no disponible en la raíz XDG consultada.")

    if shutil.which("hyprctl"):
        try:
            bind_result = sp.run(["hyprctl", "-j", "binds"], text=True, capture_output=True, timeout=3, check=False)
            if bind_result.returncode == 0:
                binds = json.loads(bind_result.stdout)
                groups = {}
                for item in binds if isinstance(binds, list) else []:
                    if item.get("submap"):
                        continue
                    chord = (item.get("modmask"), item.get("key"), item.get("keycode"), item.get("mouse"))
                    groups[chord] = groups.get(chord, 0) + 1
                duplicate_count = sum(count > 1 for count in groups.values())
                print(f"Atajos efectivos: {len(binds)}; grupos duplicados: {duplicate_count} (sin mostrar comandos).")
            else:
                print("Atajos efectivos: Hyprland no respondió a la consulta de solo lectura.")
        except (OSError, ValueError, sp.TimeoutExpired):
            print("Atajos efectivos: no se pudo completar la consulta de solo lectura.")
        try:
            monitor_result = sp.run(["hyprctl", "-j", "monitors"], text=True, capture_output=True, timeout=3, check=False)
            monitors = json.loads(monitor_result.stdout) if monitor_result.returncode == 0 else None
            if isinstance(monitors, list):
                print(f"Pantallas detectadas: {len(monitors)}.")
                rects = []
                for item in monitors:
                    scale = float(item.get("scale") or 1)
                    width, height = float(item.get("width") or 0) / scale, float(item.get("height") or 0) / scale
                    if int(item.get("transform") or 0) % 2:
                        width, height = height, width
                    rects.append((float(item.get("x") or 0), float(item.get("y") or 0), width, height))
                overlaps = any(a[0] < b[0] + b[2] and b[0] < a[0] + a[2] and
                               a[1] < b[1] + b[3] and b[1] < a[1] + a[3]
                               for index, a in enumerate(rects) for b in rects[index + 1:])
                if overlaps:
                    print("AVISO: hay rectángulos lógicos de pantalla solapados; comprueba el espejo o la disposición.")
        except (OSError, ValueError, TypeError, sp.TimeoutExpired):
            print("Pantallas: no se pudo completar la consulta de solo lectura.")
    else:
        print("Hyprland: hyprctl no está disponible en PATH.")

    for unit in ("swaync.service", "pipewire.service", "xdg-desktop-portal.service",
                 "xdg-desktop-portal-hyprland.service"):
        if not shutil.which("systemctl"):
            break
        try:
            result = sp.run(["systemctl", "--user", "is-active", unit], text=True,
                            capture_output=True, timeout=3, check=False)
            state = result.stdout.strip() or "desconocido"
            print(f"{unit}: {state}.")
        except (OSError, sp.TimeoutExpired):
            print(f"{unit}: no se pudo consultar.")
    optional = {name: shutil.which(name) for name in
                ("grim", "slurp", "wl-copy", "tesseract", "cliphist", "playerctl")}
    print("Utilidades opcionales: " + ", ".join(
        f"{name}={'sí' if available else 'no'}" for name, available in optional.items()) + ".")
    missing_capture = [name for name in ("grim", "slurp", "wl-copy") if not optional[name]]
    if missing_capture:
        print("Captura de respaldo sin Noctalia: no disponible; falta " + ", ".join(missing_capture) + ".")
    if not optional["tesseract"]:
        print("OCR del helper de captura: no disponible.")
    if not optional["cliphist"]:
        print("Historial del portapapeles con cliphist: no disponible.")
    if not optional["playerctl"]:
        print("playerctl: auxiliar de diagnóstico; los widgets multimedia usan MPRIS nativo.")


def pending_records(profile):
    return [name for name in (*RECOVERY_RECORDS, "service-recovery.pending")
            if (profile / name).exists()]


def session_status(profile):
    """Return a clear read-only state, including orphaned recovery markers."""
    operation = profile / "session.lock"
    if operation.is_file():
        with operation.open("r") as profile_lock:
            try:
                fcntl.flock(profile_lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                return "supervised (starting, running or restoring)"
    return "recovery pending" if pending_records(profile) else "stopped"


def special_profile_entries(profile):
    """Count non-regular inodes in the live config/state trees without reading them."""
    counts = {}
    labels = ((stat.S_ISSOCK, "socket"), (stat.S_ISFIFO, "FIFO"),
              (stat.S_ISBLK, "block-device"), (stat.S_ISCHR, "char-device"))
    for folder in ("config", "state"):
        base = profile / folder
        if not base.is_dir() or base.is_symlink():
            continue
        for directory, subdirs, files in os.walk(base, followlinks=False):
            for name in (*subdirs, *files):
                path = Path(directory) / name
                try:
                    mode = path.lstat().st_mode
                except OSError:
                    continue
                for predicate, label in labels:
                    if predicate(mode):
                        counts[label] = counts.get(label, 0) + 1
                        break
    return counts


def idle(profile, operation="changing releases"):
    pending = pending_records(profile)
    if pending:
        labels = {"starting the session": "iniciar la sesión",
                  "installing or updating the release": "instalar o actualizar la release",
                  "activating a release": "activar una release", "changing releases": "cambiar releases"}
        action = labels.get(operation, operation)
        message = ("La recuperación de After Hours está pendiente; ejecuta `after-hours.py recover` "
                   f"antes de {action}")
        raise RuntimeError(message + ". Se conservan estos registros: " + ", ".join(pending))


def choose(root, release):
    current = ref(root, "current")
    if release != current:
        if current:
            setref(root, "previous", current)
        setref(root, "current", release)


def selection_is_isolated(root, profile):
    """Whether this profile can select a release without touching the owner profile.

    Current/Previous are shared by every profile under a release root. A
    caller-supplied profile must therefore use its own root before it may
    change those pointers.
    """
    return root.expanduser().resolve() == DEFAULT_ROOT.expanduser().resolve() \
        and profile.expanduser().resolve() != DEFAULT_PROFILE.expanduser().resolve()


def require_selection_root(root, profile):
    need(not selection_is_isolated(root, profile),
         "An isolated --profile cannot change Current/Previous in the shared private-beta root; use a separate --root")


def backup(profile):
    if not profile.exists():
        return
    owned(profile)
    home = profile / "backups"
    home.mkdir(exist_ok=True)
    owned(home)
    dest = Path(tempfile.mkdtemp(prefix="release-", dir=home))
    skipped = []

    def ignore_special(directory, names):
        ignored = []
        for name in names:
            path = Path(directory) / name
            mode = path.lstat().st_mode
            if stat.S_ISSOCK(mode) or stat.S_ISFIFO(mode) or stat.S_ISBLK(mode) or stat.S_ISCHR(mode):
                ignored.append(name)
                skipped.append(path.relative_to(profile).as_posix())
        return ignored

    try:
        for folder in ("config", "state"):
            if (profile / folder).is_dir():
                shutil.copytree(profile / folder, dest / folder, symlinks=True, ignore=ignore_special)
    except BaseException as error:
        try:
            shutil.rmtree(dest)
        except OSError as cleanup_error:
            raise RuntimeError(
                f"Backup copy failed ({error}); its new temporary directory could not be removed ({cleanup_error})"
            ) from error
        raise
    if skipped:
        print(f"Backup skipped {len(skipped)} special entries:",
              json.dumps(sorted(skipped)[:12]), "(first 12)" if len(skipped) > 12 else "")
    print("Saved profile copy in", dest)


def regular_user_file(path, label):
    need(path.is_file() and not path.is_symlink(), f"{label} must be a regular file")
    info = path.stat()
    need(info.st_uid == os.getuid(), f"{label} is not user-owned")
    need(info.st_size <= 8 * 1024 * 1024, f"{label} is unexpectedly large")


def rewrite_release_paths(data, source_root, target_release):
    """Move only paths belonging to a staged release to the target release.

    Native Settings may contain explicit wallpaper paths from an older staged
    release. Preferences outside the release tree are preserved byte-for-byte;
    only a release directory plus its unchanged relative asset path is
    rewritten, and only when that asset exists in the target release.
    """
    replacements = 0

    def replace(match):
        nonlocal replacements
        prefix = match.group("prefix")
        tag = match.group("tag").decode("ascii")
        suffix = match.group("suffix")
        # A release-like path is rewritten only when its prefix points into
        # the configured source staging root. This prevents unrelated user
        # paths containing a directory named releases from being touched.
        expected_prefix = (source_root / "releases").as_posix().encode("utf-8") + b"/"
        if prefix != expected_prefix:
            return match.group(0)
        old_root = source_root / "releases" / tag
        if not old_root.is_dir():
            return match.group(0)
        relative = suffix.decode("utf-8", "strict").lstrip("/")
        candidate = (target_release / relative).resolve()
        if not candidate.is_relative_to(target_release.resolve()) or not candidate.is_file():
            raise RuntimeError(f"Migration target is missing release asset {candidate.name}")
        replacements += 1
        replacement = str(candidate).encode("utf-8")
        return replacement

    rewritten = RELEASE_PATH_RE.sub(replace, data)
    return rewritten, replacements


def migrate_profile(root, profile, source_profile, source_root):
    """Copy explicit native preferences into a stopped staged profile.

    The release owns its generated overlay, palettes and plugin tree. Only
    native Noctalia state is migrated. Histories, caches, encrypted clipboard
    data and an in-flight Studio journal are deliberately not copied.
    """
    source_profile = source_profile.expanduser().resolve()
    source_root = source_root.expanduser().resolve()
    profile = profile.resolve()
    need(source_profile != profile, "Source and target profiles must differ")
    need(source_root != root.resolve(), "Source and target release prefixes must differ")
    need(source_profile.is_dir(), "The source profile does not exist")
    owned(source_profile)
    owned(source_root)
    idle(source_profile)
    idle(profile) if profile.exists() else None
    current = ref(root, "current")
    target_release = verify_release(current)
    source_releases = source_root / "releases"
    need(source_releases.is_dir(), "The source release prefix has no releases directory")

    if profile.exists():
        owned(profile)
        backup(profile)
    profile.mkdir(parents=True, exist_ok=True)
    owned(profile)
    stage_dir = Path(tempfile.mkdtemp(prefix=".migration-", dir=profile))
    copied = []
    rewritten = 0
    try:
        for relative in MIGRATION_FILES:
            source = source_profile / relative
            if not source.exists():
                continue
            regular_user_file(source, relative)
            data = source.read_bytes()
            if relative.endswith(".toml"):
                try:
                    import tomllib
                    tomllib.loads(data.decode("utf-8"))
                except (ImportError, UnicodeDecodeError, ValueError) as error:
                    raise RuntimeError(f"Invalid native preference file {relative}: {error}") from error
            data, count = rewrite_release_paths(data, source_root, target_release)
            rewritten += count
            destination = stage_dir / relative
            destination.parent.mkdir(parents=True, exist_ok=True)
            destination.write_bytes(data)
            os.chmod(destination, stat.S_IMODE(source.stat().st_mode))
            copied.append(relative)

        metadata = {
            "version": 1,
            "source": "native-noctalia-preferences",
            "target_release": target_release.name,
            "files": copied,
            "rewritten_release_paths": rewritten,
            "studio_journal": "not migrated; an in-flight transaction must not cross releases",
        }
        metadata_path = stage_dir / "migration.json"
        metadata_path.write_text(json.dumps(metadata, indent=2) + "\n")
        os.chmod(metadata_path, 0o600)
        for child in stage_dir.rglob("*"):
            if child.is_file():
                relative = child.relative_to(stage_dir)
                destination = profile / relative
                destination.parent.mkdir(parents=True, exist_ok=True)
                os.replace(child, destination)
        shutil.rmtree(stage_dir)
    except BaseException:
        shutil.rmtree(stage_dir, ignore_errors=True)
        raise
    print(f"Migrated {len(copied)} native preference file(s) into {profile}")
    print(f"Rewritten release asset paths: {rewritten}")
    print("Caches, histories, clipboard entries and Studio in-flight journal were not copied")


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
            ready_message = ready.read(6) if readable else b""
        if not readable or ready_message != b"ready\n":
            # The worker owns a fresh process group. Stop that verified group
            # before returning a timeout so it cannot outlive this isolated
            # review or remain as a detached supervisor.
            try:
                if os.getpgid(worker) == worker:
                    os.killpg(worker, 15)
                else:
                    os.kill(worker, 15)
            except ProcessLookupError:
                pass
            deadline = time.monotonic() + 4
            while time.monotonic() < deadline:
                try:
                    finished, _ = os.waitpid(worker, os.WNOHANG)
                except ChildProcessError:
                    finished = worker
                if finished:
                    break
                time.sleep(.05)
            else:
                try:
                    if os.getpgid(worker) == worker:
                        os.killpg(worker, 9)
                    else:
                        os.kill(worker, 9)
                except ProcessLookupError:
                    pass
                try:
                    os.waitpid(worker, 0)
                except ChildProcessError:
                    pass
            reason = "Still starting or recovering" if not readable else "Could not start After Hours"
            raise RuntimeError(f"{reason}; stopped the detached worker. Check status and {path}")
        print(f"After Hours is ready. Supervisor PID {worker}. Log: {path}")


def private_json(path):
    info = path.lstat()
    need(stat.S_ISREG(info.st_mode) and info.st_uid == os.getuid()
         and stat.S_IMODE(info.st_mode) & 0o077 == 0 and info.st_size <= 256 * 1024,
         f"Unsafe active-session record: {path.name}")
    return json.loads(path.read_text())


def running_mode(profile, release):
    """Bind a mode restart to the exact Noctalia process and compositor lease."""
    ownership = private_json(profile / "session-state.json")
    caller_environment = ownership.get("caller_environment")
    need(isinstance(caller_environment, dict) and not (set(caller_environment) - set(CALLER_XDG))
         and all(isinstance(value, str) and len(value) <= 8192 and "\0" not in value
                 for value in caller_environment.values()),
         "The session has no safe caller XDG environment; restore and start this release first")
    session_keys = ("XDG_RUNTIME_DIR", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE")
    session_values = [os.environ.get(key) for key in session_keys]
    need(all(session_values) and ownership.get("session") == session_values,
         "The active session record belongs to a different compositor")
    runtime = private_json(profile / "noctalia.pid").get("runtime")
    need(isinstance(runtime, dict) and type(runtime.get("pid")) is int,
         "No verified Noctalia process is recorded")
    proc = Path("/proc") / str(runtime["pid"])
    need(proc.stat().st_uid == os.getuid(), "Noctalia process owner changed")
    start_time = (proc / "stat").read_text().rsplit(")", 1)[1].split()[19]
    executable = (proc / "exe").stat()
    expected = (release / RUNTIME_BIN).stat()
    need(runtime.get("start") == start_time
         and runtime.get("device") == executable.st_dev
         and runtime.get("inode") == executable.st_ino
         and executable.st_dev == expected.st_dev and executable.st_ino == expected.st_ino,
         "The running runtime differs from the selected release")
    environment = {}
    for item in (proc / "environ").read_bytes().split(b"\0"):
        if b"=" in item:
            key, value = item.split(b"=", 1)
            environment[key.decode(errors="strict")] = value.decode(errors="strict")
    need(all(environment.get(key) == value for key, value in zip(session_keys, session_values)),
         "The runtime no longer belongs to the active compositor")
    need(environment.get("NOCTALIA_STATE_HOME") == str(profile / "state"),
         "The runtime uses a different private profile")
    mode = environment.get("AFTER_HOURS_NOCTALIA_MODE")
    need(mode in BEHAVIOR_MODES, "The active session mode is not recognized")
    return mode, environment, caller_environment


def schedule_mode_restart(root, release, profile, mode, active, env_values, caller_environment, release_lock_fd):
    need(mode in BEHAVIOR_MODES, "Choose everyday, ambient or gaming")
    need(mode != active, "That behavior mode is already active")
    owned(profile)
    lock_path = profile / "mode-restart.lock"
    lock_fd = os.open(lock_path, os.O_RDWR | os.O_CREAT | os.O_CLOEXEC | os.O_NOFOLLOW, 0o600)
    log_path = profile / "mode-restart.log"
    log_fd = None
    try:
        lock_info = os.fstat(lock_fd)
        need(stat.S_ISREG(lock_info.st_mode) and lock_info.st_uid == os.getuid()
             and stat.S_IMODE(lock_info.st_mode) & 0o077 == 0,
             "Unsafe mode-restart lock")
        try:
            fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as error:
            raise RuntimeError("A behavior-mode restart is already in progress") from error
        log_fd = os.open(log_path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC | os.O_CLOEXEC
                         | os.O_NOFOLLOW, 0o600)
        log_info = os.fstat(log_fd)
        need(stat.S_ISREG(log_info.st_mode) and log_info.st_uid == os.getuid()
             and stat.S_IMODE(log_info.st_mode) & 0o077 == 0,
             "Unsafe mode-restart log")
        review = "AH_REVIEW_RUNTIME" in os.environ
        try:
            worker = os.fork()
        except OSError:
            raise
        if worker == 0:
            result = 1
            try:
                # Production mode restarts intentionally outlive the UI IPC
                # caller. Nested reviews must remain in their parent process
                # session and a dedicated process group so the harness can
                # stop and reap the complete worker tree on timeout.
                if not review:
                    os.setsid()
                else:
                    os.setpgid(0, 0)
                try:
                    os.close(release_lock_fd)
                except OSError:
                    pass
                with open(os.devnull, "rb") as null:
                    os.dup2(null.fileno(), 0)
                os.dup2(log_fd, 1)
                os.dup2(log_fd, 2)
                print(f"Restarting behavior mode: {active} -> {mode}", flush=True)
                manager = str(Path(__file__).resolve())
                command_prefix = [sys.executable, manager]
                common = ["--root", str(root), "--profile", str(profile)]
                env = {**os.environ, "AFTER_HOURS_NOCTALIA_HOME": str(profile)}
                # The runtime intentionally replaces the XDG config/state/data
                # homes of its own process. Restore the caller's saved values
                # for recovery commands and the next shell start.
                for key in CALLER_XDG:
                    env.pop(key, None)
                env.update(caller_environment)
                env.pop("AFTER_HOURS_READY_FD", None)
                env.pop("AFTER_HOURS_LEASE", None)
                if "AH_REVIEW_RUNTIME" in env:
                    env.setdefault("AH_REVIEW_REPO", str(REPO))
                restored = sp.run([*command_prefix, "restore", *common], env=env,
                                  text=True, capture_output=True, timeout=60)
                print(restored.stdout, end="", flush=True)
                if restored.stderr:
                    print(restored.stderr, end="", file=sys.stderr, flush=True)
                need(restored.returncode == 0, "Could not restore the current session")
                deadline = time.monotonic() + 40
                while True:
                    status = sp.run([*command_prefix, "status", *common], env=env,
                                    text=True, capture_output=True, timeout=10)
                    if status.returncode == 0 and "Session: stopped" in status.stdout:
                        break
                    need(time.monotonic() < deadline,
                         "The previous supervisor did not release its session")
                    time.sleep(0.2)
                start = [*command_prefix, "start", *common, "--mode", mode]
                if env_values.get("AFTER_HOURS_APP_COLORS") == "1":
                    start.append("--app-colors")
                if env_values.get("AFTER_HOURS_SUPER_LAUNCHER") != "1":
                    start.append("--no-super")
                if env_values.get("AFTER_HOURS_SUPER_IN_GAMING") == "0":
                    start.append("--no-super-in-gaming")
                if env_values.get("AFTER_HOURS_NATIVE_WINDOW_SWITCHER") == "1":
                    start.append("--native-window-switcher")
                started = sp.run(start, env=env, text=True, capture_output=True, timeout=45)
                print(started.stdout, end="", flush=True)
                if started.stderr:
                    print(started.stderr, end="", file=sys.stderr, flush=True)
                need(started.returncode == 0, "The new mode did not become ready; the old shell was restored")
                result = 0
            except BaseException as error:
                print(f"Mode restart failed: {error}", file=sys.stderr, flush=True)
            finally:
                os._exit(result)
        if review:
            deadline = time.monotonic() + 170
            finished = 0
            status = 0
            while time.monotonic() < deadline:
                finished, status = os.waitpid(worker, os.WNOHANG)
                if finished:
                    break
                time.sleep(.1)
            if not finished:
                try:
                    os.killpg(worker, 15)
                except ProcessLookupError:
                    pass
                grace = time.monotonic() + 4
                while time.monotonic() < grace:
                    finished, status = os.waitpid(worker, os.WNOHANG)
                    if finished:
                        break
                    time.sleep(.05)
                if not finished:
                    try:
                        os.killpg(worker, 9)
                    except ProcessLookupError:
                        pass
                    finished, status = os.waitpid(worker, 0)
                need(False, f"Isolated mode restart timed out; its worker group was stopped. Inspect {log_path}")
            need(os.WIFEXITED(status) and os.WEXITSTATUS(status) == 0,
                 f"Isolated mode restart failed; inspect {log_path}")
            print(f"Mode restart completed synchronously for isolated review. Log: {log_path}")
        else:
            print(f"Mode restart scheduled: {active} → {mode}. Log: {log_path}")
    finally:
        if log_fd is not None:
            os.close(log_fd)
        os.close(lock_fd)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("plan", "stage", "install", "update", "activate", "start", "restart-mode", "restore", "recover", "recover-stale", "migrate", "rollback", "remove", "status", "doctor"))
    parser.add_argument("release", nargs="?")
    parser.add_argument("--root", type=Path, default=XDG / "after-hours/private-beta")
    parser.add_argument("--profile", type=Path, default=DEFAULT_PROFILE)
    parser.add_argument("--from-profile", type=Path, help="stopped source profile for migrate")
    parser.add_argument("--source-root", type=Path, default=XDG / "after-hours/private-beta",
                         help="source release prefix for migrate")
    parser.add_argument("--build", type=Path)
    parser.add_argument("--revision", default="HEAD")
    parser.add_argument("--appearance", choices=("viaduct", "observatory", "paper", "atelier", "tidal", "dusk"), default="viaduct")
    parser.add_argument("--mode", choices=sorted(BEHAVIOR_MODES))
    parser.add_argument("--app-colors", action="store_true")
    parser.add_argument("--foreground", action="store_true", help="keep start attached for diagnostics")
    parser.add_argument("--no-super", action="store_true", help="disable the opt-in standalone Super binding")
    parser.add_argument("--no-super-in-gaming", action="store_true",
                        help="disable standalone Super taps in Gaming mode")
    parser.add_argument("--native-window-switcher", action="store_true",
                        help="opt into Noctalia's native Alt+Tab window switcher for this session")
    args = parser.parse_args()
    command_name = args.command
    root = args.root.expanduser().absolute()
    profile = profile_root(args)
    need(not root.resolve().is_relative_to(REPO) and not profile.is_relative_to(REPO)
         and not profile.is_relative_to(root.resolve()),
         "Keep release and profile outside the checkout")
    xdg_warnings = xdg_profile_warnings(profile)
    for name in xdg_warnings:
        print(f"Aviso: {name} apunta dentro del perfil privado; status podría parecer detenido en una raíz duplicada.",
              file=sys.stderr)
    if xdg_warnings and command_name not in ("doctor", "status"):
        raise RuntimeError("Corrige el entorno XDG del llamante y consulta `after-hours.py doctor` antes de continuar")
    if command_name == "doctor":
        doctor(root, profile)
        return
    if "AH_REVIEW_RUNTIME" in os.environ:
        review = Path(os.environ["AH_REVIEW_RUNTIME"]).resolve()
        need(root.resolve().is_relative_to(review) and profile.is_relative_to(review), "Review staging paths must be private")
    if command_name in ("plan", "stage", "install", "update"):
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
        shared = command_name in ("start", "restart-mode", "restore", "recover", "recover-stale", "status")
        try:
            fcntl.flock(lock.fileno(), (fcntl.LOCK_SH if shared else fcntl.LOCK_EX) | fcntl.LOCK_NB)
        except BlockingIOError as error:
            raise RuntimeError("Restaura la sesión activa antes de cambiar la release") from error
        current = ref(root, "current")
        previous = ref(root, "previous")
        if args.release:
            need(REVISION_RE.fullmatch(args.release), "Invalid release name")
        release = root / "releases" / args.release if args.release else current
        if command_name == "stage":
            print(stage(root, plan, args.appearance))
            return
        if command_name in ("install", "update"):
            # Installation is the one user-facing transactional operation:
            # stage the audited artifact, back up the profile, then move the
            # current pointer. It never mutates a running session and is
            # idempotent when the same release is already present.
            idle(profile, "installing or updating the release")
            candidate = root / "releases" / plan[0]
            if candidate.exists():
                verify_release(candidate)
            else:
                candidate = stage(root, plan, args.appearance)
            if selection_is_isolated(root, profile):
                print(f"Staged without changing shared Current/Previous: {candidate.name}")
                print("This isolated profile needs a separate --root before activation.")
                return
            backup(profile)
            choose(root, candidate)
            print(f"Installed and selected release: {candidate.name}")
            print(f"Profile: {profile}")
            return
        if command_name == "status":
            print("Current:", current.name if current else "none")
            print("Previous:", previous.name if previous else "none")
            print("Profile:", profile)
            operation = profile / "session.lock"
            if operation.is_file():
                print("Session:", session_status(profile))
                if (profile / "supervisor.log").exists():
                    print("Supervisor log:", profile / "supervisor.log")
                if (profile / "mode-restart.log").exists():
                    print("Mode restart log:", profile / "mode-restart.log")
            else:
                print("Session:", session_status(profile))
            pending = pending_records(profile)
            if pending:
                print("Registros pendientes:", ", ".join(pending))
                print("Conserva los registros y ejecuta `after-hours.py recover` antes de iniciar o cambiar releases.")
            return
        if command_name == "restart-mode":
            need(args.mode in BEHAVIOR_MODES, "Provide --mode everyday, ambient or gaming")
            need(current, "No private release")
            verify_release(current)
            active, active_env, caller_environment = running_mode(profile, current)
            schedule_mode_restart(root, current, profile, args.mode, active, active_env,
                                  caller_environment, lock.fileno())
            return
        if command_name == "recover-stale":
            need(current, "No current release")
        if command_name == "recover":
            need(current, "No private release")
            verify_release(current)
            ownership = profile / "session-state.json"
            pending = profile / "service-recovery.pending"
            if ownership.exists():
                record = private_json(ownership)
                session_keys = ("XDG_RUNTIME_DIR", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE")
                action = "restore" if record.get("session") == [os.environ.get(key) for key in session_keys] \
                    else "recover-stale"
            elif pending.exists():
                action = "recover-stale"
            elif any((profile / name).exists() for name in RECOVERY_RECORDS):
                signature = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
                matches_current = False
                for name in RECOVERY_RECORDS:
                    marker = profile / name
                    if not marker.exists() or name in ("noctalia.pid", "session-state.json"):
                        continue
                    if name == "compositor-preferences.active":
                        try:
                            value = private_json(marker).get("instance")
                        except (OSError, ValueError, RuntimeError) as error:
                            raise RuntimeError(f"Invalid orphan compositor marker {name}: {error}") from error
                    else:
                        need(marker.is_file() and not marker.is_symlink(),
                             f"Unsafe orphan compositor marker: {name}")
                        value = marker.read_text().strip()
                    if value == signature:
                        matches_current = True
                    else:
                        matches_current = False
                        break
                action = "restore" if matches_current and signature else "recover-stale"
            else:
                raise RuntimeError("No After Hours recovery is pending")
            launcher = str(current / "scripts/noctalia-session.sh")
            env = {**os.environ, "AFTER_HOURS_NOCTALIA_HOME": str(profile),
                   "AFTER_HOURS_BETA_ROOT": str(root), "AFTER_HOURS_BETA_PROFILE": str(profile)}
            os.execve(launcher, [launcher, action], env)
        if command_name == "migrate":
            need(args.from_profile, "Provide --from-profile with the stopped source profile")
            migrate_profile(root, profile, args.from_profile, args.source_root)
            return
        if command_name == "activate":
            idle(profile, "activating a release")
            verify_release(release)
            if release != current:
                require_selection_root(root, profile)
                backup(profile)
                choose(root, release)
            return
        if command_name == "rollback":
            idle(profile)
            verify_release(previous)
            require_selection_root(root, profile)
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
            idle(profile, "starting the session")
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
    env["AFTER_HOURS_BETA_ROOT"] = str(root)
    env["AFTER_HOURS_BETA_PROFILE"] = str(profile)
    env.pop("AFTER_HOURS_READY_FD", None)
    env.pop("AFTER_HOURS_LEASE", None)
    if "AH_REVIEW_RUNTIME" in env:
        env.setdefault("AH_REVIEW_REPO", str(REPO))
    if command_name == "start":
        seed = json.loads((current / "release.json").read_text())["appearance"]
        argv = [launcher, "private-alpha", "--theme", seed, "--mode", args.mode or "everyday",
                "--runtime", str(current / RUNTIME_BIN)]
        if args.app_colors:
            argv.append("--app-colors")
        if not args.no_super and (current / "scripts/super-launcher.lua").is_file():
            argv.append("--super-launcher")
        if args.no_super_in_gaming:
            argv.append("--no-super-in-gaming")
        if args.native_window_switcher:
            argv.append("--native-window-switcher")
        if not args.foreground:
            detached_start(launcher, argv, env, profile)
            return
    elif command_name == "recover-stale":
        argv = [launcher, "recover-stale"]
    else:
        argv = [launcher, "restore"]
    os.execve(launcher, argv, env)


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, ValueError, KeyError, sp.SubprocessError) as error:
        print(f"After Hours staging: {error}", file=sys.stderr)
        sys.exit(1)
