"""Exercise private-beta native preference migration using disposable prefixes."""
import importlib.util
import json
from pathlib import Path
import os
import subprocess as sp
import tempfile


def load_stage():
    path = Path(__file__).parents[2] / "scripts/beta-stage.py"
    spec = importlib.util.spec_from_file_location("after_hours_beta_stage", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def run(repo, *args):
    return sp.run(["python3", "scripts/beta-stage.py", *map(str, args)], cwd=repo,
                  text=True, capture_output=True, timeout=30)


def main():
    repo = Path(__file__).parents[2]
    stage = load_stage()
    with tempfile.TemporaryDirectory(prefix="after-hours-migration-") as temporary:
        root = Path(temporary)
        source_root = root / "source-prefix"
        target_root = root / "target-prefix"
        source_profile = root / "source-profile"
        target_profile = root / "target-profile"
        old_tag = "aaaaaaaaaaaa-bbbbbbbbbbbb"
        new_tag = "cccccccccccc-dddddddddddd"
        old_release = source_root / "releases" / old_tag
        target_release = target_root / "releases" / new_tag
        old_release.mkdir(parents=True)
        asset = target_release / "runtime/share/noctalia/assets/demo.png"
        asset.parent.mkdir(parents=True)
        asset.write_bytes(b"synthetic licensed test asset\n")
        target_release.joinpath("release.json").write_text(json.dumps({"test": True}) + "\n")
        target_release.joinpath("files.json").write_text(
            json.dumps(stage.file_manifest(target_release), sort_keys=True) + "\n"
        )
        target_root.mkdir(exist_ok=True)
        target_root.joinpath("current").symlink_to("releases/" + new_tag)
        source_profile.joinpath("state/noctalia").mkdir(parents=True)
        source_profile.joinpath("cache").mkdir()
        source_profile.joinpath("cache/should-not-copy").write_text("no")
        source_profile.joinpath("state/noctalia/settings.toml").write_text(
            'theme = "paper"\n'
            f'wallpaper = "{old_release}/runtime/share/noctalia/assets/demo.png"\n'
            f'unrelated = "/somewhere/releases/{old_tag}/runtime/share/noctalia/assets/demo.png"\n'
        )
        source_profile.joinpath("state/noctalia/state.toml").write_text('schema_version = 1\n')
        target_profile.joinpath("state/noctalia").mkdir(parents=True)
        target_profile.joinpath("state/noctalia/settings.toml").write_text('theme = "before"\n')
        target_profile.joinpath("state/noctalia/state.toml").write_text('schema_version = 0\n')

        result = run(repo, "migrate", "--root", target_root, "--profile", target_profile,
                     "--from-profile", source_profile, "--source-root", source_root)
        if result.returncode:
            raise RuntimeError(result.stdout + result.stderr)
        settings = target_profile.joinpath("state/noctalia/settings.toml").read_text()
        expected = str(target_release / "runtime/share/noctalia/assets/demo.png")
        if settings.count(expected) != 1 or f"{source_root}/releases/{old_tag}" in settings:
            raise RuntimeError(f"Staged release asset migration was not exact: {settings!r} expected={expected!r}")
        if f"/somewhere/releases/{old_tag}" not in settings:
            raise RuntimeError("Unrelated release-like path was rewritten")
        if not list(target_profile.joinpath("backups").glob("release-*")):
            raise RuntimeError("Existing target state was not backed up")
        if target_profile.joinpath("cache/should-not-copy").exists():
            raise RuntimeError("Cache data crossed the migration boundary")
        metadata = json.loads(target_profile.joinpath("migration.json").read_text())
        if metadata["files"] != ["state/noctalia/settings.toml", "state/noctalia/state.toml"]:
            raise RuntimeError("Unexpected migrated file set")
        if metadata["rewritten_release_paths"] != 1:
            raise RuntimeError("Unexpected release-path rewrite count")

        source_profile.joinpath("session-state.json").write_text("{}\n")
        rejected = run(repo, "migrate", "--root", target_root, "--profile", target_profile,
                       "--from-profile", source_profile, "--source-root", source_root)
        if rejected.returncode == 0 or "Restore the running session" not in rejected.stderr:
            raise RuntimeError("Active source profile was not rejected")
    print("PASS native preference migration, exact release paths, backup, exclusions and active-source guard")


if __name__ == "__main__":
    main()
