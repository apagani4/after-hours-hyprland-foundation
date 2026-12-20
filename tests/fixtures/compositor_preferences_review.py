"""Exercise reversible compositor preferences only in the verified nested instance."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys
import time

from nested_session import verify
from review import check, inspect, mutate


def main():
    repo, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    root = verify()
    state = root / "state/after-hours/private-beta-session"
    state.mkdir(parents=True, mode=0o700)
    state.chmod(0o700)
    helper = Path(repo) / "scripts/compositor-preferences.py"
    env = {**os.environ, "AFTER_HOURS_NOCTALIA_HOME": str(state)}

    def call(action, document=None, fail=False):
        inspect()
        args = [sys.executable, str(helper), action]
        if document is not None:
            args.append(json.dumps(document, separators=(",", ":")))
        result = sp.run(args, env=env, text=True, capture_output=True, timeout=12)
        check((result.returncode != 0) == fail,
              f"{action}: stdout={result.stdout!r} stderr={result.stderr!r}")
        return json.loads(result.stdout) if result.returncode == 0 else result.stderr

    initial = call("status")
    baseline = initial["values"]
    check(isinstance(baseline["gaps_inner"], int) and isinstance(baseline["natural_scroll"], bool)
          and baseline["mouse_accel_profile"] in ("adaptive", "flat")
          and type(baseline["scroll_factor"]) in (int, float)
          and isinstance(baseline["keyboard_layout"], str)
          and isinstance(baseline["keyboard_variant"], str)
          and isinstance(baseline["keyboard_options"], str)
          and isinstance(baseline["numlock_by_default"], bool)
          and baseline["focus_under_fullscreen"] in (0, 1, 2)
          and isinstance(baseline["key_repeat_rate"], int)
          and isinstance(baseline["key_repeat_delay"], int)
          and all(type(baseline[key]) is bool for key in (
              "touchpad_natural_scroll", "touchpad_tap_to_click",
              "touchpad_disable_while_typing", "touchpad_clickfinger_behavior")),
          "Typed effective compositor values were not decoded")
    check(initial["bindings"] and isinstance(initial["binding_count"], int)
          and isinstance(initial["binding_conflicts"], list)
          and isinstance(initial["monitors"], list),
          "Read-only effective bind and monitor inventory is missing")
    call("begin")
    next_gap = baseline["gaps_inner"] + 1 if baseline["gaps_inner"] < 40 else baseline["gaps_inner"] - 1
    next_rate = baseline["key_repeat_rate"] + 1 if baseline["key_repeat_rate"] < 200 else baseline["key_repeat_rate"] - 1
    next_delay = baseline["key_repeat_delay"] + 25 if baseline["key_repeat_delay"] <= 1975 else baseline["key_repeat_delay"] - 25
    next_scroll = round(baseline["scroll_factor"] + 0.25, 2)
    if next_scroll > 100:
        next_scroll = round(baseline["scroll_factor"] - 0.25, 2)
    requested = {"gaps_inner": next_gap, "natural_scroll": not baseline["natural_scroll"],
                 "mouse_accel_profile": "flat" if baseline["mouse_accel_profile"] == "adaptive" else "adaptive",
                 "scroll_factor": next_scroll,
                 "key_repeat_rate": next_rate, "key_repeat_delay": next_delay,
                 "touchpad_natural_scroll": not baseline["touchpad_natural_scroll"],
                 "touchpad_tap_to_click": not baseline["touchpad_tap_to_click"],
                 "touchpad_disable_while_typing": not baseline["touchpad_disable_while_typing"],
                 "touchpad_clickfinger_behavior": not baseline["touchpad_clickfinger_behavior"]}
    call("apply", {"values": requested, "expected": baseline})
    current = call("status")
    check(current["values"]["gaps_inner"] == next_gap
          and current["values"]["natural_scroll"] is (not baseline["natural_scroll"])
          and current["values"]["mouse_accel_profile"] == requested["mouse_accel_profile"]
          and current["values"]["scroll_factor"] == next_scroll
          and current["values"]["key_repeat_rate"] == next_rate
          and current["values"]["key_repeat_delay"] == next_delay
          and all(current["values"][key] is value for key, value in requested.items()
                  if key.startswith("touchpad_")),
          "Apply did not update both typed preferences")
    check(current["saved"] == requested, "Applied choices were not persisted in the private profile")

    stale = call("apply", {"values": {"gaps_inner": baseline["gaps_inner"]},
                           "expected": {"gaps_inner": baseline["gaps_inner"]}}, fail=True)
    check("changed outside this panel" in stale, "Stale Apply token was not rejected")
    unchanged = call("status")
    check(unchanged["values"]["gaps_inner"] == next_gap, "A stale Apply changed the compositor")
    call("apply", {"values": {"mouse_accel_profile": "custom"},
                    "expected": {"mouse_accel_profile": requested["mouse_accel_profile"]}}, fail=True)
    risky_apply = call("apply", {"values": {"keyboard_layout": "es"},
                                 "expected": {"keyboard_layout": baseline["keyboard_layout"]}}, fail=True)
    check("15-second confirmation preview" in risky_apply,
          "A risky keyboard layout bypassed the 15-second confirmation route")

    trial_layout = "es" if baseline["keyboard_layout"] != "es" else "us"
    trial_numlock = not baseline["numlock_by_default"]
    layout_preview_values = {"keyboard_layout": trial_layout,
                             "keyboard_options": "caps:escape",
                             "numlock_by_default": trial_numlock}
    layout_preview_expected = {key: baseline[key] for key in layout_preview_values}
    layout_preview = call("preview", {"values": layout_preview_values,
                                      "expected": layout_preview_expected})
    check(layout_preview["values"]["keyboard_layout"] == trial_layout
          and layout_preview["values"]["keyboard_options"] == "caps:escape"
          and layout_preview["values"]["numlock_by_default"] is trial_numlock
          and layout_preview["preview"]["seconds_remaining"] == 15
          and layout_preview["saved"].get("keyboard_layout", baseline["keyboard_layout"])
          == baseline["keyboard_layout"],
          "Keyboard layout preview did not apply temporarily or persisted before Keep")
    preview_ref = layout_preview["preview"]["token"]
    kept = call("keep", {"token": preview_ref})
    check(kept["values"]["keyboard_layout"] == trial_layout
          and kept["values"]["keyboard_options"] == "caps:escape"
          and kept["values"]["numlock_by_default"] is trial_numlock
          and kept["saved"]["keyboard_layout"] == trial_layout
          and kept["saved"]["keyboard_options"] == "caps:escape"
          and kept["saved"]["numlock_by_default"] is trial_numlock
          and kept["preview"] is None,
          "Keep did not save the confirmed layout or clear its watchdog record")

    fullscreen_focus = 0 if baseline["focus_under_fullscreen"] != 0 else 1
    focus_preview = call("preview", {"values": {"focus_under_fullscreen": fullscreen_focus},
                                     "expected": {"focus_under_fullscreen": baseline["focus_under_fullscreen"]}})
    check(focus_preview["values"]["focus_under_fullscreen"] == fullscreen_focus,
          "Fullscreen focus policy did not preview in Hyprland")
    focus_revert = call("revert", {"token": focus_preview["preview"]["token"]})
    check(focus_revert["values"]["focus_under_fullscreen"] == baseline["focus_under_fullscreen"],
          "Fullscreen focus policy did not revert to its baseline")

    sensitivity_preview = call("preview", {"values": {"mouse_sensitivity": 0.8},
                                           "expected": {"mouse_sensitivity": baseline["mouse_sensitivity"]}})
    check(sensitivity_preview["values"]["mouse_sensitivity"] == 0.8,
          "Extreme mouse sensitivity was not temporarily applied")
    reverted = call("revert", {"token": sensitivity_preview["preview"]["token"]})
    check(reverted["values"]["mouse_sensitivity"] == baseline["mouse_sensitivity"]
          and reverted["preview"] is None,
          "Explicit Revert did not restore the pointer sensitivity")

    watchdog_layout = "gb" if trial_layout != "gb" else "de"
    watchdog_preview = call("preview", {"values": {"keyboard_layout": watchdog_layout},
                                         "expected": {"keyboard_layout": trial_layout}})
    check(watchdog_preview["preview"] is not None, "Watchdog preview did not start")
    deadline = time.monotonic() + 20
    while (state / "compositor-preferences.preview").exists() and time.monotonic() < deadline:
        time.sleep(0.1)
    watchdog_result = call("status")
    check(watchdog_result["preview"] is None
          and watchdog_result["values"]["keyboard_layout"] == trial_layout,
          "The 15-second watchdog did not revert the unconfirmed layout")

    # A later writer owns its value: session restore must return only the
    # settings that still equal this session's own last applied value.
    instance = os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
    external_border = 4 if baseline["border_size"] != 4 else 1
    code = f"hl.config({{ general = {{ border_size = {external_border} }} }})"
    mutate("eval", code)
    result = call("restore")
    check("border_size" in result["preserved_external"],
          "Session recovery did not recognize an external compositor edit")
    after_restore = call("status")
    check(after_restore["values"]["gaps_inner"] == baseline["gaps_inner"]
          and after_restore["values"]["natural_scroll"] is baseline["natural_scroll"]
          and after_restore["values"]["keyboard_layout"] == baseline["keyboard_layout"]
          and after_restore["values"]["keyboard_options"] == baseline["keyboard_options"]
          and after_restore["values"]["numlock_by_default"] is baseline["numlock_by_default"]
          and after_restore["values"]["focus_under_fullscreen"] == baseline["focus_under_fullscreen"]
          and after_restore["values"]["scroll_factor"] == baseline["scroll_factor"]
          and all(after_restore["values"][key] is baseline[key] for key in (
              "touchpad_natural_scroll", "touchpad_tap_to_click",
              "touchpad_disable_while_typing", "touchpad_clickfinger_behavior"))
          and after_restore["values"]["border_size"] == external_border,
          "Conditional restore overwrote the external edit or missed its baseline")
    check(not (state / "compositor-preferences.active").exists(), "Restore left an active session journal")

    # Re-enter the session and verify persistence, then clear only After Hours
    # choices and return to the new session baseline.
    call("begin")
    reapplied = call("status")
    check(reapplied["values"]["gaps_inner"] == next_gap
          and reapplied["values"]["natural_scroll"] is (not baseline["natural_scroll"]),
          "Saved compositor choices did not survive a fresh session")
    call("reset")
    cleared = call("status")
    check(not cleared["saved"], "Reset retained private-profile overrides")
    call("restore")
    final = call("status")
    check(final["values"]["gaps_inner"] == baseline["gaps_inner"]
          and final["values"]["natural_scroll"] is baseline["natural_scroll"]
          and final["values"]["keyboard_layout"] == baseline["keyboard_layout"]
          and final["values"]["keyboard_options"] == baseline["keyboard_options"]
          and final["values"]["numlock_by_default"] is baseline["numlock_by_default"]
          and final["values"]["focus_under_fullscreen"] == baseline["focus_under_fullscreen"]
          and final["values"]["scroll_factor"] == baseline["scroll_factor"]
          and all(final["values"][key] is baseline[key] for key in (
              "touchpad_natural_scroll", "touchpad_tap_to_click",
              "touchpad_disable_while_typing", "touchpad_clickfinger_behavior"))
          and final["values"]["border_size"] == external_border,
          "Reset and recovery did not preserve the current external baseline")

    (evidence / "compositor-preferences.json").write_text(json.dumps({
        "baseline": baseline, "applied": requested, "external_border": external_border,
        "restore": result, "private_preferences_cleared": not cleared["saved"],
    }, indent=2) + "\n")
    print("PASS compositor preferences: typed Apply, bind inventory, risky Keep/Revert/watchdog, external edit preservation, persistence, reset and recovery")


if __name__ == "__main__":
    main()
