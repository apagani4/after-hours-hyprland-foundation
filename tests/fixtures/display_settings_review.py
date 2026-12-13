"""Exercise native mode/scale/transform previews in the isolated compositor."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys

from review import check, inspect, mutate, outputs


def main():
    repo, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0), (1920, 1080, 1, 0, 1366, 0))
    helper = Path(repo) / "scripts/monitor-layout.py"

    def run(*args, fail=False):
        inspect()
        result = sp.run([helper, *args], text=True, capture_output=True, timeout=18)
        check((result.returncode != 0) == fail, f"{args}: {result.stderr}")
        return result.stderr if fail else json.loads(result.stdout)

    baseline = run("status")
    # Save the baseline once to exercise the old arrangement, then verify the
    # native settings themselves can be kept and persisted as the new state.
    run("save")
    saved_file = Path(os.environ["XDG_STATE_HOME"]) / "after-hours/display-layout.json"
    record = json.loads(saved_file.read_text())
    check(record["version"] == 2, "Persistent display state did not use the native schema")
    check(all("mode" in item and "scale" in item and "transform" in item
              for item in record["monitors"].values()), "Native settings were not persisted")

    target = baseline["monitors"]["Review-B"]
    preview = run("preview_settings", baseline["layout"], "Review-B", target["mode"], "1.25", "1")
    check(preview["pending"], "Native screen settings did not open a confirmation preview")
    changed = preview["monitors"]["Review-B"]
    check(abs(changed["scale"] - 1.25) < .001 and changed["transform"] == 1,
          "Native scale and orientation were not applied")
    check(changed["width"] == target["width"] and changed["height"] == target["height"],
          "The selected mode changed unexpectedly")
    run("keep")
    kept = run("status")
    check(not kept["pending"] and kept["monitors"]["Review-B"]["transform"] == 1,
          f"Kept native display settings were not persistent: {kept}")
    run("save")
    saved_active = run("status")
    check(saved_active["saved_active"], "Native display settings were not saved")

    mutate("eval", 'hl.monitor({output="Review-B",mode="1920x1080@60",position="1366x0",scale=1,transform=0})')
    moved = run("status")
    check(moved["saved"] and not moved["saved_active"], "External native change was not detected")
    restored = run("restore_saved")
    check(restored["pending"] and restored["monitors"]["Review-B"]["transform"] == 1,
          "Saved native settings were not previewed")
    run("keep")
    final = run("status")
    check(final["saved_active"] and final["monitors"] == saved_active["monitors"],
          "Saved native settings did not restore exactly")

    check("not available" in run("preview_settings", final["layout"], "Review-B",
                                  "9999x9999@60Hz", "1", "0", fail=True),
          "Unsupported mode was accepted")
    check("Invalid screen scale" in run("preview_settings", final["layout"], "Review-B",
                                        target["mode"], "9", "0", fail=True),
          "Invalid scale was accepted")

    (evidence / "native-display-state.json").write_text(saved_file.read_text())
    print("PASS native mode validation, fractional scale, transform, confirmation, persistence and fail-closed input")


if __name__ == "__main__":
    main()
