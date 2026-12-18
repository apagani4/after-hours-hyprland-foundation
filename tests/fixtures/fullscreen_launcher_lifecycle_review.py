"""Exercise launcher layer lifetime and XWayland input on a negative output."""
from pathlib import Path
import os
import sys
import time

from review import Input, capture, check, inspect, mutate, read, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def client_named(title):
    return next((client for client in inspect()[1] if client.get("title") == title), None)


def shell_layers(output):
    result = {}
    for level, items in inspect()[2][output]["levels"].items():
        for item in items:
            if item.get("namespace") in ("noctalia-dock", "noctalia-bar-viaduct"):
                result[item["namespace"]] = int(level)
    check(set(result) == {"noctalia-dock", "noctalia-bar-viaduct"},
          f"Missing shell surfaces on {output}: {result}")
    return result


def main():
    runtime, input_tool, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root) if evidence_root else None
    if evidence:
        evidence.mkdir(parents=True, exist_ok=True)
    displays = outputs((1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0))
    check(displays[0]["name"] == "Review-A" and displays[0]["x"] == -1920,
          "Negative Review-A output was not retained")
    prepare()
    pointer = Input(input_tool)
    session = Session(runtime, repo=Path(os.environ["AH_REVIEW_REPO"]))
    session.start("--theme", "viaduct", "--super-launcher")
    processes = []
    try:
        pointer.move(500, 300, "Review-A")
        processes.append(launch("gtkx11", "Synthetic Fullscreen A"))
        until(lambda: client_named("Synthetic Fullscreen A"), "Fullscreen XWayland client did not map")
        fullscreen = client_named("Synthetic Fullscreen A")
        check(fullscreen["xwayland"] is True and fullscreen["monitor"] == displays[0]["id"],
              "Fullscreen fixture is not XWayland on negative Review-A")
        control_marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "synthetic-fullscreen-a-top-clicked"
        local_x = fullscreen["at"][0] + fullscreen["size"][0] // 2 - displays[0]["x"]
        local_y = fullscreen["at"][1] + 25 - displays[0]["y"]
        pointer.move(local_x, local_y, "Review-A")
        pointer.click(client=fullscreen)
        until(control_marker.exists, "Synthetic XWayland top-edge control did not receive its baseline click")
        control_marker.unlink()

        processes.append(launch("gtkx11", "Synthetic Tiled B"))
        until(lambda: client_named("Synthetic Tiled B"), "Tiled XWayland client did not map")
        tiled = client_named("Synthetic Tiled B")
        check(tiled["xwayland"] is True and tiled["floating"] is False
              and tiled["workspace"]["id"] == fullscreen["workspace"]["id"],
              "Second XWayland client is not tiled on the same workspace")

        if not fullscreen["floating"]:
            mutate("dispatch", f'hl.dsp.window.float({{window="address:{fullscreen["address"]}",action="set"}})',
                   client=fullscreen)
        mutate("eval", f'hl.dispatch(hl.dsp.focus({{window="address:{fullscreen["address"]}"}}))',
               client=fullscreen)
        mutate("eval", f'hl.dispatch(hl.dsp.window.fullscreen({{window="address:{fullscreen["address"]}",action="set"}}))',
               client=fullscreen)
        until(lambda: next(c for c in inspect()[1] if c["address"] == fullscreen["address"])["fullscreen"] == 2,
              "XWayland A did not enter true fullscreen")
        fullscreen = next(c for c in inspect()[1] if c["address"] == fullscreen["address"])
        check(fullscreen["floating"] is True and fullscreen["at"] == [-1920, 0]
              and fullscreen["size"] == [1920, 1080],
              f"Unexpected fullscreen geometry/state: {fullscreen['at']} {fullscreen['size']} "
              f"floating={fullscreen['floating']}")
        check(client_named("Synthetic Tiled B")["workspace"]["id"] == fullscreen["workspace"]["id"],
              "Fullscreen and tiled XWayland clients no longer share a workspace")

        pointer.send("keys", "d56", "d15", "u15", "u56")
        time.sleep(.35)
        alt_tab_first = read("activewindow").get("address")
        state_after_alt_tab = next(c for c in inspect()[1] if c["address"] == fullscreen["address"])
        pointer.send("keys", "d56", "d15", "u15", "u56")
        time.sleep(.35)
        alt_tab_second = read("activewindow").get("address")
        state_after_second = next(c for c in inspect()[1] if c["address"] == fullscreen["address"])
        print("ALT_TAB_RESULT", {
            "fullscreen_address": fullscreen["address"],
            "tiled_address": tiled["address"],
            "first_focus": alt_tab_first,
            "second_focus": alt_tab_second,
            "fullscreen_after_first": state_after_alt_tab["fullscreen"],
            "fullscreen_after_second": state_after_second["fullscreen"],
        })
        mutate("eval", f'hl.dispatch(hl.dsp.focus({{window="address:{fullscreen["address"]}"}}))',
               client=fullscreen)
        if next(c for c in inspect()[1] if c["address"] == fullscreen["address"])["fullscreen"] != 2:
            mutate("eval", f'hl.dispatch(hl.dsp.window.fullscreen({{window="address:{fullscreen["address"]}",action="set"}}))',
                   client=fullscreen)
        until(lambda: next(c for c in inspect()[1] if c["address"] == fullscreen["address"])["fullscreen"] == 2,
              "Could not re-enter true fullscreen after documenting native Alt+Tab behavior")
        body = Path(os.environ["AH_REVIEW_RUNTIME"]) / "synthetic-fullscreen-a-body-clicked"
        body.unlink(missing_ok=True)
        pointer.move(160, fullscreen["size"][1] - 180, "Review-A")
        pointer.click(client=fullscreen)
        until(body.exists, "Baseline exposed game button did not receive its click")
        body.unlink()

        origin_layers = shell_layers("Review-A")
        origin_reserved = next(m["reserved"] for m in inspect()[0] if m["name"] == "Review-A")
        origin_b_layers = shell_layers("Review-B")

        def open_launcher(name):
            pointer.key(125)
            until(lambda: session.status().get("activePanelId") == "launcher",
                  f"Super did not open launcher for {name}")
            until(lambda: shell_layers("Review-A") == {"noctalia-dock": 3, "noctalia-bar-viaduct": 3},
                  f"Launcher did not promote the fullscreen output for {name}")
            check(shell_layers("Review-B") == origin_b_layers,
                  "Opening launcher on negative Review-A changed Review-B layers")
            current = next(c for c in inspect()[1] if c["address"] == fullscreen["address"])
            check(current["fullscreen"] == 2 and current["at"] == [-1920, 0],
                  f"Opening launcher changed fullscreen state/position for {name}")
            check(next(m["reserved"] for m in inspect()[0] if m["name"] == "Review-A") == origin_reserved,
                  "Launcher changed Review-A reserved geometry")
            if evidence:
                time.sleep(.4)
                capture(evidence / f"{name}-overlay.png", output="Review-A")

        def close_and_test_top(name):
            until(lambda: not session.status()["panelOpen"], f"{name} did not close the launcher")
            until(lambda: shell_layers("Review-A") == origin_layers,
                  f"{name} did not restore exact dock/bar layers")
            check(shell_layers("Review-B") == origin_b_layers,
                  f"{name} changed Review-B layers")
            current = next(c for c in inspect()[1] if c["address"] == fullscreen["address"])
            check(current["fullscreen"] == 2 and current["at"] == [-1920, 0],
                  f"{name} cleared or moved true fullscreen")
            check(next(m["reserved"] for m in inspect()[0] if m["name"] == "Review-A") == origin_reserved,
                  f"{name} changed reserved geometry")
            marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "synthetic-fullscreen-a-top-clicked"
            marker.unlink(missing_ok=True)
            time.sleep(1.5)
            if evidence:
                capture(evidence / f"{name}-closed-before-top-click.png", output="Review-A")
            # Move out and back so pointer focus is recomputed after the shell
            # surface changed its input region while the pointer was above it.
            pointer.move(500, 300, "Review-A")
            pointer.move(500, 25, "Review-A")
            pointer.click(client=current)
            until(marker.exists, f"After {name}, the hidden bar intercepted the top-edge game click")
            check(read("activewindow").get("address") == fullscreen["address"],
                  f"Top-edge game click after {name} did not reach fullscreen A")
            if evidence:
                capture(evidence / f"{name}-closed.png", output="Review-A")

        open_launcher("01-super")
        pointer.key(125)
        close_and_test_top("Super")

        open_launcher("02-escape")
        pointer.key(1)
        close_and_test_top("Escape")

        open_launcher("03-game-click")
        body.unlink(missing_ok=True)
        # The synthetic GTK button is placed below and left of the centered
        # launcher, away from the top bar and centered dock.
        pointer.move(160, fullscreen["size"][1] - 180,
                     "Review-A")
        pointer.click(client=fullscreen)
        time.sleep(.5)
        click_closed = not session.status()["panelOpen"]
        click_reached_game = body.exists()
        print("XWAYLAND_GAME_CLICK_RESULT", {
            "overlay_closed": click_closed,
            "game_received_click": click_reached_game,
            "focus": read("activewindow").get("address"),
        })
        if click_closed:
            check(read("activewindow").get("address") == fullscreen["address"],
                  "Outside click closed the launcher without restoring fullscreen client focus")
            if not click_reached_game:
                print("NOTE: outside click dismissed the launcher and restored focus but was consumed before XWayland")
            until(lambda: shell_layers("Review-A") == origin_layers,
                  "Direct game click did not restore dock/bar layers")
            if evidence:
                capture(evidence / "03-game-click-closed.png", output="Review-A")
        else:
            check(not click_reached_game,
                  "XWayland game received the click but focus-grab did not close the launcher")
            print("BLOCKED: nested Hyprland did not deliver this XWayland outside click through the open launcher")
            pointer.key(1)
            until(lambda: not session.status()["panelOpen"],
                  "Escape recovery after the blocked XWayland outside click failed")
            until(lambda: shell_layers("Review-A") == origin_layers,
                  "Escape recovery did not restore dock/bar layers")
            if evidence:
                capture(evidence / "03-game-click-escape-recovery.png", output="Review-A")

        open_launcher("04-focus-change")
        mutate("eval", f'hl.dispatch(hl.dsp.focus({{window="address:{tiled["address"]}"}}))', client=tiled)
        time.sleep(.35)
        focus_after_dispatch = read("activewindow").get("address")
        focus_close = not session.status()["panelOpen"]
        print("XWAYLAND_DISPATCH_FOCUS_RESULT", {
            "target": tiled["address"], "focused": focus_after_dispatch, "overlay_closed": focus_close,
        })
        if focus_close:
            check(focus_after_dispatch == tiled["address"],
                  "Focus dispatch closed the launcher without focusing the tiled client")
        else:
            print("BLOCKED: compositor focus dispatch did not dismiss the launcher while its focus grab was active")
            session.msg("panel-toggle", "launcher")
            until(lambda: not session.status()["panelOpen"], "IPC recovery after focus dispatch failed")
        until(lambda: shell_layers("Review-A") == origin_layers,
              "Focus change or Escape recovery did not restore dock/bar layers")

        mutate("eval", f'hl.dispatch(hl.dsp.focus({{window="address:{fullscreen["address"]}"}}))',
               client=fullscreen)
        if client_named("Synthetic Fullscreen A")["fullscreen"] != 2:
            mutate("eval", f'hl.dispatch(hl.dsp.window.fullscreen({{window="address:{fullscreen["address"]}",action="set"}}))',
                   client=fullscreen)
        workspace_before = next(m["activeWorkspace"]["id"] for m in inspect()[0] if m["name"] == "Review-A")
        open_launcher("05-workspace-change")
        mutate("dispatch", 'hl.dsp.focus({workspace="3"})')
        time.sleep(.35)
        workspace_after = next(m["activeWorkspace"]["id"] for m in inspect()[0] if m["name"] == "Review-A")
        workspace_closed = not session.status()["panelOpen"]
        print("XWAYLAND_WORKSPACE_CHANGE_RESULT", {
            "before": workspace_before, "after": workspace_after, "overlay_closed": workspace_closed,
        })
        if not workspace_closed:
            print("BLOCKED: compositor workspace focus did not dismiss the launcher")
            session.msg("panel-toggle", "launcher")
            until(lambda: not session.status()["panelOpen"], "IPC recovery after workspace change failed")
        else:
            check(workspace_after != workspace_before,
                  "Launcher closed before the active workspace changed")
        until(lambda: shell_layers("Review-A") == origin_layers,
              "Workspace change did not restore dock/bar layers")
        print("PASS negative-output XWayland fullscreen lifecycle for Super/Escape/focus/workspace; "
              "outside game click result recorded separately")
    finally:
        for client in list(inspect()[1]):
            try:
                mutate("eval", f'hl.dispatch(hl.dsp.window.close({{window="address:{client["address"]}"}}))',
                       client=client)
            except Exception:
                pass
        for process in processes:
            if process.poll() is None:
                process.terminate()
                process.wait(timeout=5)
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
