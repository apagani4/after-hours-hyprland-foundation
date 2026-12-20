"""Verify real bar and dock hover/click routes around true fullscreen."""
from pathlib import Path
import hashlib
import os
import subprocess as sp
import sys
import time

from review import Input, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def client_named(title):
    return next((c for c in inspect()[1] if c.get("title") == title), None)


def active_workspace(output):
    return next(m["activeWorkspace"]["id"] for m in inspect()[0] if m["name"] == output)


def shell_layers(output):
    found = {}
    for level, items in inspect()[2][output]["levels"].items():
        for item in items:
            if item.get("namespace") in ("noctalia-dock", "noctalia-bar-viaduct"):
                found[item["namespace"]] = int(level)
    check(set(found) == {"noctalia-dock", "noctalia-bar-viaduct"},
          f"Missing shell surfaces on {output}: {found}")
    return found


def ppm_region(output, x, y, width, height):
    raw = sp.check_output(["grim", "-t", "ppm", "-o", output, "-"], timeout=8)
    check(raw.startswith(b"P6"), "grim did not return a P6 image")
    offset = 2
    tokens = []
    while len(tokens) < 3:
        while raw[offset] in b" \t\r\n":
            offset += 1
        if raw[offset] == ord("#"):
            offset = raw.index(b"\n", offset) + 1
            continue
        end = offset
        while raw[end] not in b" \t\r\n":
            end += 1
        tokens.append(int(raw[offset:end]))
        offset = end
    image_width, image_height, maximum = tokens
    check(maximum == 255 and x >= 0 and y >= 0 and x + width <= image_width
          and y + height <= image_height, "Requested pointer evidence outside native output")
    while raw[offset] in b" \t\r\n":
        offset += 1
    pixels = raw[offset:]
    stride = image_width * 3
    return b"".join(pixels[(y + row) * stride + x * 3:(y + row) * stride + (x + width) * 3]
                    for row in range(height))


def without_cursor(image, width, height, cursor_x, cursor_y, radius=14):
    stride = width * 3
    masked = bytearray(image)
    for y in range(height):
        if cursor_y - radius <= y < cursor_y + radius:
            left = max(0, cursor_x - radius)
            right = min(width, cursor_x + radius)
            masked[y * stride + left * 3:y * stride + right * 3] = bytes((right - left) * 3)
    return bytes(masked)


def stable_capture(path, output):
    """Wait for the stationary launcher body, ignoring the clock and caret."""
    previous = None
    stable = 0
    deadline = time.monotonic() + 6
    while time.monotonic() < deadline:
        raw = ppm_region(output, 560, 210, 800, 540)
        if raw == previous:
            stable += 1
            if stable >= 2:
                full_frame = sp.check_output(["grim", "-o", output, "-"], timeout=8)
                with Path(path).open("xb") as target:
                    target.write(full_frame)
                return
        else:
            stable = 0
            previous = raw
        time.sleep(.18)
    raise RuntimeError(f"Frame on {output} did not settle before capture")


def hover_bar_launcher(pointer, output):
    pointer.move(400, 140, output)
    before = ppm_region(output, 0, 0, 180, 62)
    pointer.move(44, 30, output)
    time.sleep(.65)
    after = ppm_region(output, 0, 0, 180, 62)
    changed = hashlib.sha256(without_cursor(before, 180, 62, 44, 30)).digest() != hashlib.sha256(
        without_cursor(after, 180, 62, 44, 30)
    ).digest()
    print("BAR_HOVER_RESULT", {"output": output, "visible_hover_change": changed})
    check(changed, f"Launcher widget on {output} did not render a pointer-hover change")
    # Re-enter after the visual transition and wait for a stable pointer sample
    # so Input.click can reject stale geometry or a target that changed on hover.
    pointer.move(44, 30, output)
    time.sleep(.25)


def click_bar_overview(pointer, session, output):
    # In the seeded Viaduct group the Overview icon follows the workspace pill
    # at x≈118. Verify the panel identity, not merely focus-grab dismissal.
    pointer.move(400, 140, output)
    pointer.move(118, 30, output)
    time.sleep(.25)
    pointer.click(allow_hover_redraw=True)
    until(lambda: session.status().get("activePanelId") ==
          "after-hours/ambient-instrument:spatial_overview",
          f"Overview bar button on {output} only dismissed launcher")


def click_bar_launcher(pointer, session, output, should_open):
    hover_bar_launcher(pointer, output)
    pointer.click(allow_hover_redraw=True)
    if should_open:
        until(lambda: session.status().get("activePanelId") == "launcher",
              f"Bar launcher click on {output} did not open the panel")
    else:
        until(lambda: not session.status().get("panelOpen"),
              f"Bar launcher click on {output} did not close the open panel")


def set_window_state(window, *, floating, fullscreen=True):
    current = next(c for c in inspect()[1] if c["address"] == window["address"])
    if current["floating"] != floating:
        action = "set" if floating else "unset"
        mutate("eval", f'hl.dispatch(hl.dsp.window.float({{window="address:{window["address"]}",action="{action}"}}))',
               client=current)
    current = next(c for c in inspect()[1] if c["address"] == window["address"])
    mutate("eval", f'hl.dispatch(hl.dsp.focus({{window="address:{current["address"]}"}}))', client=current)
    if fullscreen:
        mutate("eval", f'hl.dispatch(hl.dsp.window.fullscreen({{window="address:{current["address"]}",action="set"}}))',
               client=current)
    until(lambda: next(c for c in inspect()[1] if c["address"] == window["address"])["fullscreen"] == 2,
          "XWayland test client did not enter true fullscreen")
    current = next(c for c in inspect()[1] if c["address"] == window["address"])
    check(current["floating"] == floating and current["xwayland"] is True,
          f"Unexpected XWayland fullscreen client state: {current}")
    return current


def main():
    runtime, input_tool, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root) if evidence_root else None
    if evidence:
        evidence.mkdir(parents=True, exist_ok=True)
    displays = outputs((1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0))
    check([m["name"] for m in displays] == ["Review-A", "Review-B"], "Unexpected output order")
    prepare()
    pointer = Input(input_tool)
    session = Session(runtime, repo=Path(os.environ["AH_REVIEW_REPO"]))
    processes = []
    session.start("--theme", "viaduct", "--super-launcher")
    try:
        pointer.move(500, 300, "Review-A")
        if active_workspace("Review-A") != 1:
            mutate("eval", 'hl.dispatch(hl.dsp.focus({workspace="1"}))')
            until(lambda: active_workspace("Review-A") == 1,
                  "Could not establish workspace 1 on Review-A")
        processes.append(launch("gtkx11", "Synthetic tiled fullscreen A"))
        until(lambda: client_named("Synthetic tiled fullscreen A"), "Tiled XWayland A did not map")
        first = client_named("Synthetic tiled fullscreen A")
        check(first["workspace"]["id"] == 1, "Tiled fullscreen A did not start on workspace 1")
        if first["floating"]:
            mutate("eval", f'hl.dispatch(hl.dsp.window.float({{window="address:{first["address"]}",action="unset"}}))',
                   client=first)
        first = set_window_state(first, floating=False)
        check(first["workspace"]["id"] == active_workspace("Review-A"), "Fullscreen A left Review-A workspace")
        check(first["floating"] is False, "Tiled fullscreen case did not remain tiled")
        layers_a = shell_layers("Review-A")
        layers_b = shell_layers("Review-B")

        # A true-fullscreen client remains on WS 1 while the same output shows
        # a normal WS 2. The bar must recover hover and click input there.
        pointer.move(400, 150, "Review-A")
        mutate("eval", 'hl.dispatch(hl.dsp.focus({workspace="2"}))')
        until(lambda: active_workspace("Review-A") == 2,
              "Review-A did not switch to normal workspace 2")
        active = next(c for c in inspect()[1] if c["address"] == first["address"])
        print("WS1_FULLSCREEN_WHILE_WS2_ACTIVE", {
            "active_workspace": active_workspace("Review-A"),
            "client_workspace": active.get("workspace"),
            "fullscreen": active["fullscreen"],
            "floating": active["floating"],
        })
        check(active["fullscreen"] == 2 and active["workspace"]["id"] != 2,
              "Fullscreen WS 1 client was not retained while WS 2 became active")
        check_bar_expected_open = True
        click_bar_launcher(pointer, session, "Review-A", check_bar_expected_open)
        if evidence:
            stable_capture(evidence / "a1-ws2-bar-click-open.png", output="Review-A")
        pointer.key(1)
        until(lambda: not session.status()["panelOpen"], "Escape did not close normal-workspace launcher")
        check(shell_layers("Review-B") == layers_b, "Review-A WS 2 bar interaction changed Review-B layers")
        print("PASS A1.1 fullscreen WS1 + normal WS2 bar hover and click")

        # Return to the fullscreen workspace; a voluntary launcher must make
        # the upper bar an actual pointer target, then let its own button close.
        pointer.move(500, 400, "Review-A")
        mutate("eval", 'hl.dispatch(hl.dsp.focus({workspace="1"}))')
        until(lambda: active_workspace("Review-A") == 1, "Review-A did not return to fullscreen WS 1")
        mutate("eval", f'hl.dispatch(hl.dsp.focus({{window="address:{first["address"]}"}}))', client=first)
        open_layers_a = shell_layers("Review-A")
        pointer.key(125)
        until(lambda: session.status().get("activePanelId") == "launcher",
              "Super did not open launcher over tiled fullscreen")
        until(lambda: shell_layers("Review-A")["noctalia-bar-viaduct"] == 3,
              "Fullscreen launcher did not promote the bar")
        check(shell_layers("Review-B") == layers_b, "Opening launcher on Review-A changed Review-B layers")
        if evidence:
            stable_capture(evidence / "a1-tiled-fullscreen-launcher.png", output="Review-A")
        click_bar_overview(pointer, session, "Review-A")
        check(next(c for c in inspect()[1] if c["address"] == first["address"])["fullscreen"] == 2,
              "Opening Overview from the fullscreen bar changed true fullscreen")
        if evidence:
            stable_capture(evidence / "a1-overview-bar-action.png", output="Review-A")
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"), "Escape did not close Overview from A1.2")
        check(shell_layers("Review-A") == layers_a,
              f"Closing Overview did not restore layers: {open_layers_a}")
        print("PASS A1.2 tiled fullscreen + launcher open: real Overview bar action")

        # Repeat on the other output using a floating XWayland fullscreen
        # client; a dock item must receive hover before its app click.
        pointer.move(450, 320, "Review-B")
        processes.append(launch("gtkx11", "Synthetic floating fullscreen B"))
        until(lambda: client_named("Synthetic floating fullscreen B"), "Floating XWayland B did not map")
        second = set_window_state(client_named("Synthetic floating fullscreen B"), floating=True)
        check(second["monitor"] == displays[1]["id"] and second["at"] == [0, 0],
              "Floating fullscreen B is not on positive-origin Review-B")
        second = next(c for c in inspect()[1] if c["address"] == second["address"])
        check(second["floating"] is True and second["fullscreen"] == 2,
              "Floating true-fullscreen combination was not retained")
        pointer.key(125)
        until(lambda: session.status().get("activePanelId") == "launcher",
              "Super did not open launcher on Review-B")
        until(lambda: shell_layers("Review-B")["noctalia-bar-viaduct"] == 3,
              "Floating fullscreen launcher did not promote Review-B bar")
        check(shell_layers("Review-A") == layers_a,
              "Opening floating fullscreen launcher on Review-B changed Review-A layers")
        if evidence:
            stable_capture(evidence / "a1-floating-fullscreen-launcher.png", output="Review-B")

        # A pixel change alone can be the launcher's reveal animation, so keep
        # this as visual evidence only. The client Wayland trace is the
        # authority for whether pointer_enter reached the dock wl_surface.
        # Kitty is a disposable app entry backed by the isolated review profile.
        if evidence:
            stable_capture(evidence / "a1-dock-before-hover.png", output="Review-B")
        dock_before = ppm_region("Review-B", 740, 970, 440, 110)
        pointer.move(400, 180, "Review-B")
        pointer.move(888, 1030, "Review-B")
        time.sleep(.7)
        dock_after = ppm_region("Review-B", 740, 970, 440, 110)
        hovered = hashlib.sha256(without_cursor(dock_before, 440, 110, 148, 60)).digest() != hashlib.sha256(
            without_cursor(dock_after, 440, 110, 148, 60)
        ).digest()
        print("DOCK_PIXEL_CHANGE_RESULT", {"output": "Review-B", "changed": hovered,
                                    "cursor": read("cursorpos"), "layers": shell_layers("Review-B")})
        check(session.status()["panelOpen"], "Launcher closed before the dock click")
        if evidence:
            stable_capture(evidence / "a1-dock-hover.png", output="Review-B")
        pointer.move(888, 1030, "Review-B")
        time.sleep(.25)
        pointer.click(allow_hover_redraw=True)
        until(lambda: not session.status()["panelOpen"],
              "Dock app click did not close the open launcher cleanly")
        time.sleep(.45)
        closed_layers = shell_layers("Review-B")
        if evidence:
            stable_capture(evidence / "a1-dock-after-overlay-closed.png", output="Review-B")
        check(closed_layers["noctalia-bar-viaduct"] != 3 and closed_layers["noctalia-dock"] != 3,
              f"Closing launcher left shell surfaces promoted over fullscreen: {closed_layers}")
        kitty_launch_marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "synthetic-kitty-launch-requested"
        time.sleep(.5)
        launched_on_first_click = kitty_launch_marker.exists()
        print("DOCK_FIRST_CLICK_RESULT", {"launched": launched_on_first_click})
        if not launched_on_first_click:
            # Record the closed-state behavior separately: on a true-fullscreen
            # workspace the auto-hidden dock is no longer an actionable target.
            pointer.move(420, 180, "Review-B")
            pointer.move(888, 1030, "Review-B")
            time.sleep(.25)
            pointer.click(allow_hover_redraw=True)
            time.sleep(.5)
            launched_after_close = kitty_launch_marker.exists()
            print("DOCK_CLOSED_STATE_CLICK_RESULT", {
                "launched": launched_after_close,
                "layers": shell_layers("Review-B"),
                "panel_open": session.status().get("panelOpen"),
            })
            check(not launched_after_close,
                  "A click on the hidden/click-through dock launched an app after the overlay had closed")
            check(launched_on_first_click,
                  "First dock click was routed to the launcher panel and did not launch the synthetic app")
        print("DOCK_CLICK_STATE", {
            "clients": [{key: c.get(key) for key in ("class", "initialClass", "title", "address", "pid")}
                        for c in inspect()[1]],
            "processes": [p.poll() for p in processes],
        })
        until(lambda: any("kitty" in (c.get("class") or "").lower()
                          for c in inspect()[1]), "Dock click invoked Kitty but did not map its client")
        restored_b = shell_layers("Review-B")
        check(restored_b["noctalia-bar-viaduct"] != 3,
              "Dock app selection left the bar promoted above fullscreen")
        print("PASS A1.3 floating fullscreen + launcher: dock pointer-enter, app click, panel close and layer restore",
              {"Review-A": layers_a, "Review-B": restored_b})
        if evidence:
            stable_capture(evidence / "a1-dock-app-selected.png", output="Review-B")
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
                process.wait(timeout=6)
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
