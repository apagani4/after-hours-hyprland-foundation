#!/usr/bin/env python3
"""Replay and audit the pinned Noctalia fork without touching installed runtimes."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess as sp
import tempfile

REPO = Path(__file__).resolve().parents[1]
SERIES = REPO / "patches/noctalia-v5.6"
TAG = "a5444b9a2c2bc7c1aed5c59298a268e45de14055"
STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "after-hours"
HEADERS = {
    "nlohmann-json/include/nlohmann/json.hpp": "aaf127c04cb31c406e5b04a63f1ae89369fccde6d8fa7cdda1ed4f32dfc5de63",
    "nlohmann-json/include/nlohmann/json_fwd.hpp": "fb6aa70cbece087f37ab4685c182b287c53be54f785f981b9db9d30d2d028b37",
    "stb/include/stb/stb_image.h": "dfc2aadda6295f67f677587773f25e5bf8c8ad427ed0db7c518525c91e72e020",
    "stb/include/stb/stb_image_resize2.h": "771c1eb7193fe0682f7cadd6040e906ce625d32cba311e2274c6b09a2875179e",
    "stb/include/stb/stb_image_write.h": "5d89edc8bffd848f3e138b2a1dbec67aadbed591894bde16ade7c83dc233af9b",
}


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def git(path, *args):
    return sp.check_output(["git", "-C", path, *args])


def replay(base, dest, patches, temporary=False):
    require(git(base, "rev-parse", "HEAD").decode().strip() == TAG, "Wrong upstream revision")
    require(not dest.exists(), "Source destination must be new")
    sp.run(["git", "clone", "--quiet", "--shared" if temporary else "--no-hardlinks",
            "--no-checkout", "--", base, dest], check=True)
    git(dest, "checkout", "--quiet", "--detach", TAG)
    require(sha(dest / "LICENSE") == sha(SERIES / "LICENSE.upstream"), "License mismatch")
    for patch in patches:
        git(dest, "apply", "--index", "--check", "--whitespace=error-all", patch)
        git(dest, "apply", "--index", "--whitespace=error-all", patch)
    git(dest, "diff", "--check", "HEAD")
    return git(dest, "diff", "--no-ext-diff", "--binary", "HEAD")


def manifest(source, build, dev, patches, expected):
    info = build / "meson-info"
    meson = json.loads((info / "meson-info.json").read_text())
    dirs = meson["directories"]
    require(Path(dirs["source"]).resolve() == source and Path(dirs["build"]).resolve() == build,
            "Meson directories do not match")
    actual = git(source, "diff", "--no-ext-diff", "--binary", "HEAD")
    require(actual == expected and not git(source, "ls-files", "--others", "--exclude-standard"),
            "Build source differs from the patch replay")
    opts = {k["name"]: k["value"] for k in json.loads((info / "intro-buildoptions.json").read_text())}
    deps = {d["name"]: d for d in json.loads((info / "intro-dependencies.json").read_text())}
    require(opts["buildtype"] == "release" and not opts["native_optimizations"]
            and opts["tests"] == "enabled", "Expected release, generic CPU, tests enabled")
    require(all("-I" + str(dev / "deps/stb/include") in opts[k] for k in ("c_args", "cpp_args")),
            "Wrong STB include directory")
    require(any(a.startswith("-I") and Path(a[2:]).resolve() == dev / "deps/nlohmann-json/include"
                for a in deps["nlohmann_json"]["compile_args"]), "Wrong JSON include directory")
    exe = build / "noctalia"
    asset_files = sorted(p for tree in ("assets", "lib/assets") for p in (source / tree).rglob("*") if p.is_file())
    resources = {str(f.relative_to(source)): sha(f) for f in asset_files}
    require({"assets/translations/en.json", "lib/assets/fonts/noctalia-tabler.ttf",
             "lib/assets/fonts/tabler.json"} <= resources.keys(), "Incomplete resources")
    require(not git(source, "ls-files", "--others", "--", "assets", "lib/assets"),
            "Unexpected files in assets")
    note = sp.check_output(["readelf", "-n", exe], text=True, env={**os.environ, "LC_ALL": "C"})
    return {
        "upstream": TAG, "after_hours": git(REPO, "rev-parse", "HEAD").decode().strip(),
        "patches": {p.name: sha(p) for p in patches},
        "source_diff_sha256": hashlib.sha256(actual).hexdigest(),
        "headers": HEADERS, "assets": resources,
        "meson": meson["meson_version"]["full"],
        "options": {k: opts[k] for k in ("buildtype", "tests", "native_optimizations", "jemalloc", "wrap_mode")},
        "dependencies": {name: d.get("version") for name, d in deps.items()},
        "sha256": sha(exe), "build_id": re.search(r"Build ID: ([a-f0-9]+)", note)[1],
    }


def write_manifest(path: Path, result: dict) -> None:
    """Atomically keep provenance beside the executable the release manager stages."""
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = path.with_name(f".{path.name}.{os.getpid()}.tmp")
    payload = json.dumps(result, indent=2, sort_keys=True) + "\n"
    try:
        fd = os.open(temp, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o644)
        with os.fdopen(fd, "w") as stream:
            stream.write(payload)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temp, path)
    finally:
        temp.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("replay", "build", "audit"))
    parser.add_argument("name", help="New source/build name or existing name for an audit")
    parser.add_argument("--dev", type=Path, default=STATE / "runtime-development/noctalia-v5.6.0")
    parser.add_argument("--tools", type=Path, default=STATE / "build-tools/noctalia-v5.6/bin")
    parser.add_argument("-j", "--jobs", type=int, default=3)
    parser.add_argument("--write-manifest", type=Path,
                        help="write the audited identity JSON outside the checkout")
    parser.add_argument("--read-only", action="store_true",
                        help="audit without writing a companion manifest")
    args = parser.parse_args()
    require(not args.read_only or (args.action == "audit" and not args.write_manifest),
            "--read-only requires audit without --write-manifest")
    if args.read_only:
        os.environ["GIT_OPTIONAL_LOCKS"] = "0"
    require(re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]*", args.name) and args.jobs > 0, "Invalid name or jobs")
    dev = args.dev.resolve()
    require(not dev.is_relative_to(REPO), "Keep builds outside After Hours")
    src, build = dev / "source" / args.name, dev / "build" / args.name
    base = dev / "source/upstream"
    patches = sorted(SERIES.glob("*.patch"))
    require(patches and all(p.name.startswith(f"{i:04d}-") for i, p in enumerate(patches, 1)),
            "Patch gap or duplicate number")
    if args.action == "audit":
        require(git(src, "rev-parse", "HEAD").decode().strip() == TAG, "Unexpected source revision")
        with tempfile.TemporaryDirectory(dir=None if args.read_only else dev) as tmp:
            expected = replay(base, Path(tmp) / "control", patches, temporary=True)
    else:
        require(not build.exists(), "Existing build directory")
        expected = replay(base, src, patches)
        if args.action == "replay":
            print(hashlib.sha256(expected).hexdigest())
            return
    for name, fingerprint in HEADERS.items():
        require(sha(dev / "deps" / name) == fingerprint, f"Unexpected development header {name}")
    if args.action == "build":
        tools = args.tools.resolve()
        env = {**os.environ, "PATH": str(tools) + os.pathsep + os.environ["PATH"],
               "PKG_CONFIG_PATH": str(dev / "deps/nlohmann-json/share/pkgconfig")}
        flags = "-I" + str(dev / "deps/stb/include")
        sp.run([tools / "meson", "setup", build, src, "--buildtype=release", "--wrap-mode=nodownload",
                "-Dtests=enabled", "-Dnative_optimizations=false", "-Djemalloc=auto",
                "-Dprefix=" + str(build / "install"), "-Dc_args=" + flags, "-Dcpp_args=" + flags],
               env=env, check=True)
        sp.run([tools / "ninja", "-C", build, "-j", str(args.jobs)], env=env, check=True)
    result = manifest(src, build, dev, patches, expected)
    # `scripts/after-hours.py stage` consumes this exact companion file. Keep
    # the audited provenance with the build so staging never depends on a
    # separately remembered --write-manifest path or a manual copy.
    if not args.read_only:
        write_manifest(build / "after-hours-manifest.json", result)
    if args.write_manifest:
        destination = args.write_manifest.expanduser().resolve()
        require(not destination.is_relative_to(REPO), "Keep generated manifests outside After Hours")
        write_manifest(destination, result)
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
