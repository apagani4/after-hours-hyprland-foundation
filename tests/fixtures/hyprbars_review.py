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


def command(*args):
    verify()
    result = sp.run(["hyprctl", *args], text=True, capture_output=True, timeout=5)
    check(result.returncode == 0, result.stderr or result.stdout)
    return result.stdout.strip()


def lua(code):
    check(command("eval", code) == "ok", "Hyprland rejected Lua configuration")


def button_point(client, monitor, index):
    bar_padding = 7
    button_padding = 6
    size = 17
    offset = bar_padding + index * (button_padding + size)
    return (
        int(round(client["at"][0] - monitor["x"] + client["size"][0]
                  - size / 2 - offset)),
        # Hyprbars reserves its titlebar above the client geometry; its button
        # row is centered half a configured bar height before the client origin.
        int(round(client["at"][1] - monitor["y"] - 16)),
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
    cli.parent.mkdir(parents=True, mode=0o700)
    helper.parent.mkdir(parents=True, mode=0o700)
    shutil.copy2(runtime, cli)
    cli.chmod(0o700)
    helper.write_text(
        "import pathlib, subprocess, sys, time\n"
        f"with pathlib.Path({str(action_log)!r}).open('a') as stream: "
        "stream.write(' '.join(sys.argv[1:]) + '\\n')\n"
        "time.sleep(0.35)\n"
        f"result = subprocess.run([{sys.executable!r}, {str(repo / 'scripts/hyprbars-action.py')!r}, *sys.argv[1:]])\n"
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
            'hl.config({ plugin = { hyprbars = { enabled = true, bar_height = 32, '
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

        def click_action(target, index, keep_focused):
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
            mutate("dispatch", f'hl.dsp.focus({{window="address:{keep_focused["address"]}"}})',
                   client=keep_focused)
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
        capture(evidence / "02-owner-bound-maximize.png", monitor["name"])

        click_action(owner, 0, other)
        until(lambda: any(c["address"] == owner["address"] and c["pid"] == owner["pid"]
                          and c["fullscreen"] == 0 and tuple(c["size"]) == owner_original_size
                          for c in inspect()[1]), "Titlebar maximize control did not restore the owner")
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
        print("PASS patched Hyprbars pointer path, async owner identity, maximize/restore, minimize/recover and exact close")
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
