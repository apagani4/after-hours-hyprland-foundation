"""Exercise patched Hyprbars through the real isolated Noctalia service."""
import json
import os
from pathlib import Path
import shutil
import subprocess as sp
import sys
import time

from nested_session import verify
from review import Input, capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until

BAR_HEIGHT = 36
BUTTON_SIZE = 24
BUTTON_PADDING = 6
BAR_PADDING = 7


def command(*args):
    verify()
    result = sp.run(["hyprctl", *args], text=True, capture_output=True, timeout=5)
    check(result.returncode == 0, result.stderr or result.stdout)
    return result.stdout.strip()


def lua(code):
    check(command("eval", code) == "ok", "Hyprland rejected Lua configuration")


def button_point(client, monitor, index):
    offset = BAR_PADDING + index * (BUTTON_PADDING + BUTTON_SIZE)
    return (
        int(round(client["at"][0] - monitor["x"] + client["size"][0]
                  - BUTTON_SIZE / 2 - offset)),
        # Hyprbars reserves its titlebar above the client geometry; its button
        # row is centered half a configured bar height before the client origin.
        int(round(client["at"][1] - monitor["y"] - BAR_HEIGHT / 2)),
    )


def main():
    plugin, runtime, input_tool, evidence = sys.argv[1:]
    plugin = Path(plugin).resolve(strict=True)
    runtime = Path(runtime).resolve(strict=True)
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    verify()
    repo = Path(os.environ["AH_REVIEW_REPO"]).resolve(strict=True)
    root = Path(os.environ["AH_REVIEW_RUNTIME"])

    # Create a minimal, disposable release pointer in this test's XDG data
    # tree. It exposes the same release-relative CLI path as a real install;
    # the test wrapper only delays dispatch to force the focus race.
    data = Path(os.environ["XDG_DATA_HOME"])
    release_root = data / "after-hours/private-beta"
    release = release_root / "releases/111111111111-222222222222"
    cli = release / "runtime/bin/noctalia"
    helper = release / "scripts/hyprbars-action.py"
    action_log = release_root / "actions.log"
    completed_log = release_root / "actions.done"
    result_log = release_root / "actions.results"
    cli.parent.mkdir(parents=True, mode=0o700)
    helper.parent.mkdir(parents=True, mode=0o700)
    shutil.copy2(runtime, cli)
    cli.chmod(0o700)
    helper.write_text(
        "import pathlib, subprocess, sys, time\n"
        f"with pathlib.Path({str(action_log)!r}).open('a') as stream: "
        "stream.write(' '.join(sys.argv[1:]) + '\\n')\n"
        "time.sleep(0.35)\n"
        f"result = subprocess.run([{sys.executable!r}, {str(repo / 'scripts/hyprbars-action.py')!r}, *sys.argv[1:]], text=True, capture_output=True)\n"
        f"with pathlib.Path({str(result_log)!r}).open('a') as stream: "
        "stream.write(repr((sys.argv[1:], result.returncode, result.stdout, result.stderr)) + '\\n')\n"
        f"with pathlib.Path({str(completed_log)!r}).open('a') as stream: "
        "stream.write(' '.join(sys.argv[1:]) + '\\n')\n"
        "raise SystemExit(result.returncode)\n"
    )
    helper.chmod(0o700)
    release_root.mkdir(parents=True, exist_ok=True)
    (release_root / "current").symlink_to("releases/111111111111-222222222222")

    session = Session(runtime, repo=repo, profile=root / "state/after-hours/hyprbars-controls")
    session.start("--theme", "paper", "--mode", "everyday")
    keys = Input(input_tool)
    plugin_loaded = False
    clients = []
    try:
        executor_env = root / "executor-xdg.txt"
        probe = f'printf "%s\\n" "$XDG_DATA_HOME" > "{executor_env}"'
        check(command("eval", f"hl.exec_cmd({json.dumps(probe)})") == "ok",
              "Hyprland refused the isolated executor probe")
        until(executor_env.exists, "Hyprland executor did not create its isolated environment probe")
        check(executor_env.read_text().strip() == str(data),
              "Hyprland executor did not retain the isolated XDG data root")
        invalid_action = 'python3 "${XDG_DATA_HOME:-$HOME/.local/share}/after-hours/private-beta/current/scripts/hyprbars-action.py" invalid'
        check(command("eval", f"hl.exec_cmd({json.dumps(invalid_action)})") == "ok",
              "Hyprland refused the isolated action-helper probe")
        until(action_log.exists, "The isolated executor could not resolve the release-relative helper")
        check("invalid" in action_log.read_text(), "The isolated helper probe did not reach its wrapper")
        action_log.unlink()
        check(command("plugin", "load", str(plugin)) == "ok", "Patched Hyprbars failed to load")
        plugin_loaded = True
        config = (
            'hl.config({ plugin = { hyprbars = { enabled = true, bar_height = 36, '
            'bar_title_enabled = true, bar_text_size = 12, bar_text_font = "Sans", '
            'bar_part_of_window = true, bar_precedence_over_border = true, '
            'bar_buttons_alignment = "right", bar_button_padding = 6, buttons_on_hover = true } } })'
        )
        lua(config)
        controls = "\n".join(
            line for line in (repo / "scripts/hyprbars-controls.lua").read_text().splitlines()
            if not line.lstrip().startswith("--")
        )
        lua(controls)

        owner_process = launch("alacritty", "Hyprbars owner client")
        other_process = launch("kitty", "Hyprbars focused client")
        clients.extend((owner_process, other_process))
        until(lambda: len(inspect()[1]) == 2, "Two synthetic clients did not map")
        initial = {client["title"]: client for client in inspect()[1]}
        owner = initial["Hyprbars owner client"]
        other = initial["Hyprbars focused client"]
        check(owner["initialClass"] == "Alacritty" and other["initialClass"] == "kitty",
              "Synthetic client identities were not the expected applications")
        check(owner["address"] != other["address"] and owner["pid"] != other["pid"],
              "Synthetic clients do not have distinct identities")
        monitor = next(m for m in inspect()[0] if m["id"] == owner["monitor"])
        check(monitor["name"].startswith(("Review-", "WAYLAND-")),
              "Owner is not on a verified nested output: " + json.dumps(monitor))
        check(monitor["scale"] == 1, "Unit-scale owner output was not retained")
        (evidence / "geometry.json").write_text(json.dumps({
            "owner": owner, "other": other, "monitor": monitor,
        }, indent=2) + "\n")
        check("Hyprbar" in command("decorations", "address:" + owner["address"]),
              "Hyprbars decoration was not attached to the owner client")
        capture(evidence / "01-hyprbars-controls.png", monitor["name"])
        (evidence / "identities.json").write_text(json.dumps({
            "owner": {key: owner[key] for key in ("address", "pid", "title", "initialClass")},
            "other": {key: other[key] for key in ("address", "pid", "title", "initialClass")},
            "runtime_sha256": __import__("hashlib").sha256(plugin.read_bytes()).hexdigest(),
        }, indent=2) + "\n")

        # Zenity is a real GTK CSD dialog launched with a disposable profile.
        # Verify the default bar and then demonstrate the pinned plugin's
        # supported per-class `hyprbars:no_bar` exemption. This is isolated
        # evidence, not a rule imposed on the user's applications.
        csd_process = launch("zenity")
        clients.append(csd_process)
        until(lambda: any(c["title"] == "Reading notes" for c in inspect()[1]),
              "Synthetic GTK dialog did not map")
        csd = next(c for c in inspect()[1] if c["title"] == "Reading notes")
        check(csd["initialClass"].lower() in ("zenity", "review-gtk"),
              "GTK dialog identity was not the expected synthetic client: " + json.dumps(csd))
        check("Hyprbar" in command("decorations", "address:" + csd["address"]),
              "Pinned Hyprbars behavior changed: the CSD client did not receive a bar")
        default_csd_geometry = {key: list(csd[key]) for key in ("at", "size")}
        capture(evidence / "04-csd-default-plugin-bar.png", monitor["name"])
        csd_process.terminate()
        csd_process.wait(timeout=5)
        until(lambda: not any(c["address"] == csd["address"] for c in inspect()[1]),
              "Synthetic GTK client did not close before the exemption test")

        lua('hl.window_rule({name="review-csd-exemption",match={class="^(zenity|review-gtk)$"},["hyprbars:no_bar"]=true})')
        csd_process = launch("zenity")
        clients.append(csd_process)
        until(lambda: any(c["title"] == "Reading notes" for c in inspect()[1]),
              "Synthetic GTK dialog did not remap after adding its no-bar rule")
        csd = next(c for c in inspect()[1] if c["title"] == "Reading notes")
        # `hyprbars:no_bar` hides the attached decoration instead of removing
        # it from the window's decoration list. Validate its observable
        # effect: the CSD client's top edge moves up and its client area grows
        # by the released bar extent, while its identity and width remain intact.
        check("Hyprbar" in command("decorations", "address:" + csd["address"]),
              "The CSD client's Hyprbar decoration object disappeared unexpectedly")
        released = default_csd_geometry["at"][1] - csd["at"][1]
        check(released >= 16 and csd["at"][0] == default_csd_geometry["at"][0]
              and csd["size"][0] == default_csd_geometry["size"][0]
              and csd["size"][1] - default_csd_geometry["size"][1] == released,
              "The per-application CSD no-bar rule did not release its reserved top extent: "
              + json.dumps({"default": default_csd_geometry, "exempt": {key: csd[key] for key in ("at", "size")},
                            "class": csd["initialClass"]}))
        (evidence / "csd-no-bar-geometry.json").write_text(json.dumps({
            "class": csd["initialClass"], "default": default_csd_geometry,
            "exempt": {key: list(csd[key]) for key in ("at", "size")},
            "decoration_object_retained_but_hidden": True,
        }, indent=2) + "\n")
        capture(evidence / "05-csd-rule-exemption.png", monitor["name"])
        csd_process.terminate()
        csd_process.wait(timeout=5)
        until(lambda: not any(c["address"] == csd["address"] for c in inspect()[1]),
              "Synthetic GTK client did not close after the exemption test")

        lua('hl.config({ input = { follow_mouse = 0 } })')

        def click_action(target, index, keep_focused, *, switch_focus=True):
            completed_before = len(completed_log.read_text().splitlines()) if completed_log.exists() else 0
            live = {c["address"]: c for c in inspect()[1]}
            target = live.get(target["address"])
            other_live = live.get(keep_focused["address"])
            check(target is not None and other_live is not None,
                  "A synthetic target disappeared before its button press")
            mutate("dispatch", f'hl.dsp.focus({{window="address:{target["address"]}"}})',
                   client=target)
            focused = json.loads(command("-j", "activewindow"))
            check(focused.get("address") == target["address"] and focused.get("pid") == target["pid"],
                  "Could not focus the exact synthetic titlebar owner")
            target_monitor = next(m for m in inspect()[0] if m["id"] == target["monitor"])
            x, y = button_point(target, target_monitor, index)
            keys.move(x, y, target_monitor["name"])
            if index == 0 and not action_log.exists():
                capture(evidence / "01b-hover-owner-control.png", target_monitor["name"])
                # The hover appearance legitimately changes the pixels. Re-read
                # the live client geometry, then move to the freshly derived
                # same control to establish a new guarded pointer target.
                refreshed = {c["address"]: c for c in inspect()[1]}.get(target["address"])
                check(refreshed is not None and refreshed["pid"] == target["pid"],
                      "Owner identity changed while capturing the hover state")
                target_monitor = next(m for m in inspect()[0] if m["id"] == refreshed["monitor"])
                x, y = button_point(refreshed, target_monitor, index)
                keys.move(x, y, target_monitor["name"])
                target = refreshed
            current = {c["address"]: c for c in inspect()[1]}
            check(current[target["address"]]["pid"] == target["pid"]
                  and current[keep_focused["address"]]["pid"] == keep_focused["pid"],
                  "Window identity changed after moving to the titlebar")
            keys.click(client=target)
            if index == 0 and not action_log.exists():
                after_press = {
                    "cursor": command("-j", "cursorpos"),
                    "activewindow": json.loads(command("-j", "activewindow")),
                    "decorations": command("decorations", "address:" + target["address"]),
                    "coordinates": {"x": x, "y": y},
                }
                (evidence / "after-owner-button-press.json").write_text(
                    json.dumps(after_press, indent=2) + "\n")
                capture(evidence / "01c-after-owner-button-press.png", target_monitor["name"])
            # The fixture wrapper delays the production helper. Switch focus
            # before it runs; the action must remain bound to the clicked bar.
            if switch_focus:
                mutate("dispatch", f'hl.dsp.focus({{window="address:{keep_focused["address"]}"}})',
                       client=keep_focused)
            until(lambda: completed_log.exists()
                  and len(completed_log.read_text().splitlines()) > completed_before,
                  "The isolated titlebar helper did not finish its exact-target action")
            return target, other_live

        owner_original_size = tuple(owner["size"])
        other_original = {key: other[key] for key in ("address", "pid", "workspace", "fullscreen")}
        click_action(owner, 0, other)
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["fullscreen"] == 1 for c in inspect()[1]),
              "Maximize titlebar action did not affect the decoration owner")
        check(any(c["address"] == other["address"] and c["pid"] == other["pid"]
                  and c["fullscreen"] == other_original["fullscreen"] for c in inspect()[1]),
              "The focused non-owner window was changed by maximize")
        until(lambda: action_log.exists() and "maximize " + owner["address"] + " " + str(owner["pid"])
              in action_log.read_text(), "Owner identity was not passed through the production helper")
        maximize_intent = f'maximize {owner["address"]} {owner["pid"]} 0'
        until(lambda: action_log.exists() and maximize_intent in action_log.read_text(),
              "The normal-window click did not preserve its press-time state")
        capture(evidence / "02-owner-bound-maximize.png", monitor["name"])

        # Intentionally defocus the owner while its restore action is delayed.
        # Hyprland clears maximized mode on defocus; the pressed state token
        # must preserve the intended idempotent "unset" instead of toggling it
        # back to maximized when the service receives the request.
        click_action(owner, 0, other, switch_focus=True)
        restore_intent = f'maximize {owner["address"]} {owner["pid"]} 1'
        until(lambda: action_log.exists() and restore_intent in action_log.read_text(),
              "The restore click did not preserve its press-time maximized state")
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["fullscreen"] == 0 and tuple(c["size"]) == owner_original_size
                          for c in inspect()[1]),
              "Defocusing the owner during restore re-maximized it or lost its geometry")
        (evidence / "maximize-restore-defocus.json").write_text(json.dumps({
            "owner": {key: owner[key] for key in ("address", "pid")},
            "press_time_state": "maximized",
            "dispatch_intent": "unset",
            "restore_intent_logged": True,
            "after_defocus": {key: next(c for c in inspect()[1]
                                         if c["address"] == owner["address"])[key]
                              for key in ("fullscreen", "at", "size")},
        }, indent=2) + "\n")
        capture(evidence / "03-maximize-restored-after-defocus.png", monitor["name"])

        # Floating windows use the same owner-bound control. Preserve their
        # actual geometry across maximize/restore, then put the test window
        # back in its tiled state before exercising minimize and close.
        floating_expr = f'hl.dispatch(hl.dsp.window.float({{window="address:{owner["address"]}",action="set"}}))'
        mutate("eval", floating_expr, client=owner)
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["floating"] for c in inspect()[1]),
              "Synthetic owner did not enter floating state")
        # A tiled client can retain its previous area after becoming floating.
        # Resize the synthetic client to a bounded, reviewable geometry before
        # testing the owner-bound service action.
        mutate("dispatch", f'hl.dsp.window.resize({{window="address:{owner["address"]}",x=640,y=440,relative=false}})',
               client=owner)
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["floating"] and c["size"] == [640, 440] for c in inspect()[1]),
              "Could not size the synthetic floating client for review")
        floating_before = next(c for c in inspect()[1] if c["address"] == owner["address"])
        floating_geometry = {key: list(floating_before[key]) for key in ("at", "size")}
        capture(evidence / "06-floating-before-maximize.png", monitor["name"])
        session.msg("plugin", "after-hours/window-tools:minimize", "all", "maximize",
                    "identity", owner["address"], str(owner["pid"]))
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["fullscreen"] != 0 for c in inspect()[1]),
              "Window Tools maximize action did not change the floating client")
        floating_maximized = next(c for c in inspect()[1] if c["address"] == owner["address"])
        (evidence / "floating-maximize-state.json").write_text(json.dumps({
            "before": {key: floating_before[key] for key in ("address", "pid", "floating", "fullscreen", "at", "size")},
            "maximized": {key: floating_maximized[key] for key in ("address", "pid", "floating", "fullscreen", "at", "size")},
            "action_log": action_log.read_text(),
        }, indent=2) + "\n")
        check(floating_maximized["fullscreen"] == 1,
              "The floating client's maximize control did not enter maximized mode: "
              + json.dumps({key: floating_maximized[key] for key in ("floating", "fullscreen", "at", "size")}))
        check(floating_maximized["floating"],
              "Maximize changed the floating client's tiled/floating mode")
        session.msg("plugin", "after-hours/window-tools:minimize", "all", "maximize",
                    "identity", owner["address"], str(owner["pid"]))
        restore_trace = []
        restore_deadline = time.monotonic() + 4
        restored = False
        while time.monotonic() < restore_deadline:
            current = next(c for c in inspect()[1]
                           if c["address"] == owner["address"] and c["pid"] == owner["pid"])
            restore_trace.append({key: current[key] for key in
                                  ("floating", "fullscreen", "at", "size")})
            if (current["floating"] and current["fullscreen"] == 0
                    and current["at"] == floating_geometry["at"]
                    and current["size"] == floating_geometry["size"]):
                restored = True
                break
            time.sleep(.12)
        (evidence / "floating-restore-trace.json").write_text(json.dumps({
            "expected": floating_geometry,
            "samples": restore_trace,
            "production_restore_succeeded": restored,
            "action_log": action_log.read_text(),
        }, indent=2) + "\n")
        check(restored, "Floating maximize/restore did not recover its original position and size: "
              + json.dumps(restore_trace[-5:]))
        capture(evidence / "07-floating-restored.png", monitor["name"])
        mutate("eval", f'hl.dispatch(hl.dsp.window.float({{window="address:{owner["address"]}",action="unset"}}))',
               client=owner)
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and not c["floating"] for c in inspect()[1]),
              "Synthetic owner did not return to tiled state")

        # Hyprland reports its three window states as 0=normal,
        # 1=maximized, 2=true fullscreen. The real titlebar is covered in
        # true fullscreen, so validate the exact production IPC route's
        # refusal instead of clicking a hidden/stale screen coordinate.
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{owner["address"]}",action="set"}})',
               client=owner)
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["fullscreen"] == 2 for c in inspect()[1]),
              "Synthetic owner did not enter true fullscreen")
        fullscreen_snapshot = next(c for c in inspect()[1] if c["address"] == owner["address"])
        capture(evidence / "08-true-fullscreen.png", monitor["name"])
        session.msg("plugin", "after-hours/window-tools:minimize", "all", "maximize",
                    "identity", owner["address"], str(owner["pid"]))
        time.sleep(.35)
        after_blocked_action = next(c for c in inspect()[1] if c["address"] == owner["address"])
        check(after_blocked_action["pid"] == owner["pid"]
              and after_blocked_action["fullscreen"] == 2
              and after_blocked_action["at"] == fullscreen_snapshot["at"]
              and after_blocked_action["size"] == fullscreen_snapshot["size"],
              "The production window-tools route changed a true-fullscreen target")
        (evidence / "fullscreen-maximize-refusal.json").write_text(json.dumps({
            "target": {key: fullscreen_snapshot[key] for key in ("address", "pid", "fullscreen", "at", "size")},
            "after_maximize_request": {key: after_blocked_action[key] for key in ("address", "pid", "fullscreen", "at", "size")},
            "unchanged": True,
        }, indent=2) + "\n")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{owner["address"]}",action="unset"}})',
               client=owner)
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["fullscreen"] == 0 for c in inspect()[1]),
              "True fullscreen did not clear after the guard test")

        click_action(owner, 1, other)
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["workspace"]["name"] == "special:after-hours-minimized"
                          for c in inspect()[1]), "Titlebar minimize did not hide the owner client")
        check(any(c["address"] == other["address"] and c["pid"] == other["pid"]
                  and c["workspace"]["id"] == other["workspace"]["id"] for c in inspect()[1]),
              "Minimizing the owner affected the other client")
        session.msg("plugin", "after-hours/window-tools:minimize", "all", "restore", owner["address"])
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["workspace"].get("id") == owner["workspace"]["id"]
                          for c in inspect()[1]),
              "Window Tools failed to recover the minimized titlebar target")

        click_action(owner, 2, other)
        until(lambda: not any(c["address"] == owner["address"] for c in inspect()[1]),
              "Titlebar close did not close the decoration owner")
        check(any(c["address"] == other["address"] and c["pid"] == other["pid"] for c in inspect()[1]),
              "Titlebar close affected the non-owner window")
        capture(evidence / "03-owner-closed-other-preserved.png", monitor["name"])

        # Exercise disabling and re-enabling the optional plugin against an
        # already mapped synthetic client. This catches stale decorations and
        # verifies that a deliberate reload reattaches the controls.
        live_other = next(c for c in inspect()[1] if c["address"] == other["address"])
        check("Hyprbar" in command("decorations", "address:" + live_other["address"]),
              "The remaining synthetic client lost its Hyprbars decoration before unload")
        check(command("plugin", "unload", str(plugin)) == "ok", "Hyprbars failed to unload in the nested compositor")
        plugin_loaded = False
        check("Hyprbar" not in command("decorations", "address:" + live_other["address"]),
              "Unloading Hyprbars left its decoration attached")
        check(command("plugin", "load", str(plugin)) == "ok", "Hyprbars failed to reload in the nested compositor")
        plugin_loaded = True
        lua(config)
        lua(controls)
        until(lambda: "Hyprbar" in command("decorations", "address:" + other["address"]),
              "Reloading Hyprbars did not attach controls to the mapped synthetic window")
        capture(evidence / "09-plugin-reloaded.png", monitor["name"])
        print("PASS patched Hyprbars pointer path, focus race, tiled/floating maximize and restore, true-fullscreen refusal, minimize/recovery, exact close, plugin unload/reload")
    finally:
        if plugin_loaded:
            try:
                command("plugin", "unload", str(plugin))
            except Exception:
                pass
        for process in clients:
            if process.poll() is None:
                process.terminate()
            try:
                process.wait(timeout=5)
            except sp.TimeoutExpired:
                process.kill()
                process.wait()
        session.stop()


if __name__ == "__main__":
    main()
