#!/usr/bin/env python3
"""Exercise the shared-release pointer guard without touching user state."""
import importlib.util
from pathlib import Path
import tempfile

module_path = Path(__file__).resolve().parents[1] / "scripts/beta-stage.py"
spec = importlib.util.spec_from_file_location("after_hours_beta_stage", module_path)
stage = importlib.util.module_from_spec(spec)
spec.loader.exec_module(stage)

with tempfile.TemporaryDirectory(prefix="ah-pointer-guard-") as temporary:
    root = Path(temporary) / "shared"
    isolated_root = Path(temporary) / "isolated-root"
    primary = Path(temporary) / "primary-profile"
    mission = Path(temporary) / "mission-profile"
    stage.DEFAULT_ROOT = root
    stage.DEFAULT_PROFILE = primary

    assert stage.selection_is_isolated(root, mission)
    assert not stage.selection_is_isolated(root, primary)
    assert not stage.selection_is_isolated(isolated_root, mission)
    try:
        stage.require_selection_root(root, mission)
    except RuntimeError as error:
        assert "separate --root" in str(error)
    else:
        raise AssertionError("An isolated profile was allowed to mutate shared release pointers")

print("PASS isolated profiles cannot change shared Current/Previous pointers")
