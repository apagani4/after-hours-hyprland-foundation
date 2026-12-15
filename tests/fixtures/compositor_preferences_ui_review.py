"""Exercise the compositor-preferences panel in the isolated Noctalia session."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys
import time

from nested_session import verify
from review import Input, capture, check, inspect, outputs
from review_session import Session
from spatial_review import until


def visible(namespace):
    return any(layer["namespace"] == namespace
               for display in inspect()[2].values()
               for level in display["levels"].values() for layer in level)


def effective(key):
    root = verify()
    result = json.loads(sp.check_output(["hyprctl", "-j", "getoption", key], text=True, timeout=4))
    return result


def main():
    runtime, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    root = verify()
    profile = root / "state/after-hours/compositor-preferences-ui"
    session = Session(runtime, profile=profile)
    keys = Input(input_tool)
    session.start("--theme", "paper", "--mode", "everyday")
    try:
        session.msg("panel-toggle", "after-hours/ambient-instrument:compositor_preferences")
        # Native Noctalia PanelManager owns a single layer namespace for regular
        # and plugin panels; the active route is verified through the IPC and
        # the panel's private helper state below.
        until(lambda: visible("noctalia-panel"),
              "Compositor preferences panel did not open")
        check(session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:compositor_preferences",
              "A different panel opened")
        time.sleep(.35)
        keys.move(1290, 700)
        capture(evidence / "01-compositor-preferences-panel.png")
        state_file = profile / "compositor-preferences.json"
        before = json.loads(state_file.read_text()) if state_file.exists() else {
            "version": 1, "values": {}
        }
        check(before.get("version") == 1 and isinstance(before.get("values"), dict),
              "Private compositor-preferences state has an invalid shape")
        check(not before["values"], "A fresh review profile unexpectedly contains saved preferences")
        baseline_accel = effective("input:accel_profile")
        baseline_rate = effective("input:repeat_rate")
        baseline_delay = effective("input:repeat_delay")
        baseline_accel_value = baseline_accel.get("str")
        if baseline_accel_value == "[[EMPTY]]":
            baseline_accel_value = "adaptive"
        baseline_rate_value = baseline_rate.get("int")
        baseline_delay_value = baseline_delay.get("int")

        # These coordinates come from the inspected 1366x768 rendered panel.
        # Input.move revalidates the nested compositor, clients, layers,
        # cursor region and current geometry before every click.
        keys.move(912, 397)
        keys.click()
        keys.move(850, 298)
        keys.click()
        keys.key(108)  # Down selects Flat in the open acceleration menu.
        keys.key(28)
        keys.move(900, 550)
        keys.click()
        keys.move(870, 616)
        keys.click()
        time.sleep(.25)
        keys.move(1290, 700)
        capture(evidence / "02-compositor-preferences-draft.png")
        keys.move(906, 663)
        keys.click()
        until(lambda: state_file.exists() and json.loads(state_file.read_text())
              .get("values", {}).get("natural_scroll") is True
              and json.loads(state_file.read_text()).get("values", {}).get("mouse_accel_profile") == "flat"
              and isinstance(json.loads(state_file.read_text()).get("values", {}).get("key_repeat_rate"), int)
              and isinstance(json.loads(state_file.read_text()).get("values", {}).get("key_repeat_delay"), int),
              "Visible input controls did not persist their applied values")
        check(effective("input:natural_scroll").get("bool") is True,
              "The visible Apply action did not change the nested compositor")
        check(effective("input:accel_profile").get("str") == "flat",
              "The pointer-acceleration selector did not change Hyprland")
        rate = effective("input:repeat_rate").get("int")
        delay = effective("input:repeat_delay").get("int")
        check(isinstance(rate, int) and rate > baseline_rate_value,
              "The repeat-rate slider did not change Hyprland")
        check(isinstance(delay, int) and delay > baseline_delay_value,
              "The repeat-delay slider did not change Hyprland")
        keys.move(1290, 700)
        capture(evidence / "03-compositor-preferences-applied.png")
        keys.move(932, 113)
        keys.click()
        until(lambda: not session.status().get("panelOpen"), "Close control did not close the panel")
    finally:
        session.stop()

    # Session exit restores the original compositor baseline while retaining
    # the user's private profile preference; a new session reapplies it.
    session.start("--theme", "paper", "--mode", "everyday", register=False)
    try:
        check(effective("input:natural_scroll").get("bool") is True
              and effective("input:accel_profile").get("str") == "flat"
              and effective("input:repeat_rate").get("int") == rate
              and effective("input:repeat_delay").get("int") == delay,
              "Saved graphical preferences were not applied after runtime restart")
        time.sleep(.9)  # Let wallpaper and shell transitions settle before capture.
        session.msg("panel-toggle", "after-hours/ambient-instrument:compositor_preferences")
        until(lambda: visible("noctalia-panel"), "Preferences panel did not reopen")
        time.sleep(.55)
        keys.move(1290, 700)
        capture(evidence / "04-compositor-preferences-persisted.png")
        keys.move(646, 663)
        keys.click()
        time.sleep(.2)
        keys.move(906, 663)
        keys.click()
        until(lambda: "natural_scroll" not in json.loads(state_file.read_text()).get("values", {}),
              "Applying the session baseline did not remove the saved override")
        check(effective("input:natural_scroll").get("bool") is False,
              "Reset did not restore the nested compositor baseline")
        reset_accel = effective("input:accel_profile").get("str")
        check((reset_accel == baseline_accel_value or reset_accel == "[[EMPTY]]")
              and effective("input:repeat_rate").get("int") == baseline_rate_value
              and effective("input:repeat_delay").get("int") == baseline_delay_value,
              "Reset did not restore the initial pointer and keyboard settings")
        keys.move(932, 113)
        keys.click()
        until(lambda: not session.status().get("panelOpen"), "Close control did not close the reset panel")
    finally:
        session.stop()

    print("PASS pointer acceleration and repeat controls, draft/apply/reset, exact Hyprland values, and profile persistence across restart")


if __name__ == "__main__":
    main()
