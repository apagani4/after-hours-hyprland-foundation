"""Exercise the dock click route over normal and true-fullscreen clients."""
from pathlib import Path
import os
import re
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def titled(title):
    return next((client for client in inspect()[1] if client.get("title") == title), None)


def active_workspace(output):
    return next(m["activeWorkspace"]["id"] for m in inspect()[0] if m["name"] == output)


def layers(output):
    result = {}
    for level, items in inspect()[2][output]["levels"].items():
        for item in items:
            if item.get("namespace") in ("noctalia-dock", "noctalia-bar-viaduct"):
                result[item["namespace"]] = int(level)
    check(set(result) == {"noctalia-dock", "noctalia-bar-viaduct"},
          f"Shell layers missing on {output}: {result}")
    return result


def trace_target(log_path, start, output):
    text = log_path.read_text(errors="replace")[start:]
    output_match = re.search(rf'wl_output#(\d+)\.name\("{re.escape(output)}"\)',
                             log_path.read_text(errors="replace"))
    if output_match is None:
        return {"dock_surface": None, "press_surface": None}
    output_id = output_match.group(1)
    dock_surfaces = re.findall(
        rf'get_layer_surface\(new id zwlr_layer_surface_v1#\d+, wl_surface#(\d+), '
        rf'wl_output#{output_id}, [0-3], "noctalia-dock"\)',
        log_path.read_text(errors="replace"),
    )
    events = re.finditer(r'wl_pointer#\d+\.(enter|leave|button)\(([^)]*)\)', text)
    current = None
    press_surface = None
    for event in events:
        kind, arguments = event.groups()
        if kind == "enter":
            match = re.search(r'wl_surface#(\d+)', arguments)
            current = match.group(1) if match else None
        elif kind == "leave":
            current = None
        elif kind == "button" and re.search(r',\s*272,\s*1$', arguments):
            press_surface = current
            break
    return {"dock_surface": dock_surfaces[-1] if dock_surfaces else None,
            "press_surface": press_surface}


def fullscreen_client(client, floating):
    current = next(c for c in inspect()[1] if c["address"] == client["address"])
    if current["floating"] != floating:
        action = "set" if floating else "unset"
        mutate("eval", f'hl.dispatch(hl.dsp.window.float({{window="address:{current["address"]}",action="{action}"}}))',
               client=current)
    current = next(c for c in inspect()[1] if c["address"] == client["address"])
    mutate("eval", f'hl.dispatch(hl.dsp.focus({{window="address:{current["address"]}"}}))', client=current)
    mutate("eval", f'hl.dispatch(hl.dsp.window.fullscreen({{window="address:{current["address"]}",action="set"}}))',
           client=current)
    until(lambda: next(c for c in inspect()[1] if c["address"] == client["address"])["fullscreen"] == 2,
          "Synthetic client did not enter true fullscreen")
    current = next(c for c in inspect()[1] if c["address"] == client["address"])
    check(current["monitor"] == next(m["id"] for m in inspect()[0] if m["name"] == "Review-A"),
          f"Fullscreen client moved off negative-origin Review-A: {current}")
    check(current["floating"] == floating, f"Unexpected floating state: {current}")
    return current


def exercise_case(name, app, floating, pointer, session, evidence):
    process = launch(app, name) if app == "gtkx11" else launch(app)
    until(lambda: titled(name if app == "gtkx11" else "GTK 3 theme probe"), f"{name} did not map")
    client = titled(name if app == "gtkx11" else "GTK 3 theme probe")
    if app == "gtkx11":
        check(client["xwayland"] is True, f"{name} is not XWayland: {client}")
    else:
        check(client["xwayland"] is False, f"{name} is not native Wayland: {client}")
    client = fullscreen_client(client, floating)
    original = (client["address"], client["pid"])
    original_workspace = client["workspace"]["id"]
    print("A13_CLIENT", {"case": name, "address": client["address"], "pid": client["pid"],
                        "xwayland": client["xwayland"], "floating": client["floating"],
                        "fullscreen": client["fullscreen"], "at": client["at"]})

    marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "synthetic-kitty-launch-requested"
    marker.unlink(missing_ok=True)
    pointer.move(500, 300, "Review-A")
    pointer.key(125)
    until(lambda: session.status().get("activePanelId") == "launcher", f"Super did not open for {name}")
    until(lambda: layers("Review-A")["noctalia-dock"] == 3 and
          layers("Review-A")["noctalia-bar-viaduct"] == 3, f"Overlay layers did not promote for {name}")
    raw_layers = inspect()[2]["Review-A"]
    print("A13_HYPRLAND_LAYERS", {"case": name, "layers": raw_layers})
    check(layers("Review-B") == {"noctalia-dock": 2, "noctalia-bar-viaduct": 2},
          f"Review-B was affected by Review-A overlay: {layers('Review-B')}")
    if evidence:
        capture(evidence / f"{name}-launcher.png", "Review-A")

    log_path = session.state / "noctalia.log"
    trace_start = len(log_path.read_text(errors="replace"))
    pointer.move(500, 300, "Review-A")
    pointer.move(888, 1030, "Review-A")
    time.sleep(.45)
    pointer.click(allow_hover_redraw=True)
    print("A13_POINTER_ROUTE", {"case": name, **trace_target(log_path, trace_start, "Review-A")})
    until(marker.exists, f"First dock click did not launch Kitty for {name}")
    until(lambda: not session.status().get("panelOpen"), f"Dock click did not close launcher for {name}")
    until(lambda: layers("Review-A")["noctalia-dock"] != 3 and
          layers("Review-A")["noctalia-bar-viaduct"] != 3, f"Shell remained promoted after {name}")
    client = next(c for c in inspect()[1] if (c["address"], c["pid"]) == original)
    fullscreen_after_app_launch = client["fullscreen"]
    print("A13_AFTER_LAUNCH_FULLSCREEN", {"case": name, "fullscreen": fullscreen_after_app_launch,
                                         "workspace": client["workspace"]["id"]})
    until(lambda: next((c for c in inspect()[1] if (c.get("class") or "").lower() == "kitty"), None),
          f"Kitty did not map after dock click for {name}")
    kitty = next(c for c in inspect()[1] if (c.get("class") or "").lower() == "kitty")
    mutate("eval", f'hl.dispatch(hl.dsp.window.close({{window="address:{kitty["address"]}"}}))', client=kitty)
    until(lambda: all((c.get("class") or "").lower() != "kitty" for c in inspect()[1]),
          f"Could not close the synthetic Kitty after {name}")
    client = next(c for c in inspect()[1] if (c["address"], c["pid"]) == original)
    if client["workspace"]["id"] != original_workspace:
        mutate("dispatch", f'hl.dsp.window.move({{window="address:{client["address"]}",'
               f'workspace={original_workspace},follow=true}})', client=client)
        until(lambda: next(c for c in inspect()[1] if (c["address"], c["pid"]) == original)
              ["workspace"]["id"] == original_workspace,
              f"Could not return {name} to its original workspace")
        client = next(c for c in inspect()[1] if (c["address"], c["pid"]) == original)
    if client["fullscreen"] != 2:
        mutate("eval", f'hl.dispatch(hl.dsp.focus({{window="address:{client["address"]}"}}))', client=client)
        mutate("eval", f'hl.dispatch(hl.dsp.window.fullscreen({{window="address:{client["address"]}",action="set"}}))',
               client=client)
        until(lambda: next(c for c in inspect()[1] if (c["address"], c["pid"]) == original)["fullscreen"] == 2,
              f"Could not restore true fullscreen before click-through for {name}")
        client = next(c for c in inspect()[1] if (c["address"], c["pid"]) == original)
    check(client["fullscreen"] == 2, f"Could not re-establish fullscreen after app launch for {name}: {client}")
    mutate("eval", f'hl.dispatch(hl.dsp.focus({{window="address:{client["address"]}"}}))', client=client)
    print("A13_FIRST_CLICK", {"case": name, "kitty_marker": marker.exists(), "layers": layers("Review-A"),
                             "fullscreen": client["fullscreen"]})
    if evidence:
        capture(evidence / f"{name}-after-click.png", "Review-A")

    # The second click is made with the overlay closed. Its hidden dock region
    # must pass through to the fullscreen client rather than launch Kitty again.
    marker.unlink()
    pointer.move(430, 280, "Review-A")
    pointer.move(888, 1030, "Review-A")
    time.sleep(.4)
    pointer.click(allow_hover_redraw=True)
    time.sleep(.45)
    check(not marker.exists(), f"Closed overlay click re-launched Kitty for {name}")
    check(not session.status().get("panelOpen"), f"Closed overlay click reopened launcher for {name}")
    check(layers("Review-A")["noctalia-dock"] != 3 and layers("Review-A")["noctalia-bar-viaduct"] != 3,
          f"Closed overlay click left a shell surface above fullscreen for {name}")
    client = next(c for c in inspect()[1] if (c["address"], c["pid"]) == original)
    check(client["fullscreen"] == 2, f"Second click changed fullscreen for {name}")
    print("A13_CLICK_THROUGH", {"case": name, "marker": marker.exists(), "layers": layers("Review-A"),
                               "fullscreen": client["fullscreen"]})
    if evidence:
        capture(evidence / f"{name}-closed-click-through.png", "Review-A")

    # Explicit closure routes remain independent of the dock launch action.
    pointer.move(500, 300, "Review-A")
    pointer.key(125)
    until(lambda: session.status().get("activePanelId") == "launcher", f"Second Super did not open for {name}")
    pointer.key(1)
    until(lambda: not session.status().get("panelOpen"), f"Escape did not close launcher for {name}")
    pointer.move(500, 300, "Review-A")
    pointer.key(125)
    until(lambda: session.status().get("activePanelId") == "launcher", f"Third Super did not open for {name}")
    pointer.move(40, 900, "Review-A")
    pointer.click(allow_hover_redraw=True)
    until(lambda: not session.status().get("panelOpen"), f"Outside click did not close launcher for {name}")

    pointer.move(500, 300, "Review-A")
    pointer.key(125)
    until(lambda: session.status().get("activePanelId") == "launcher",
          f"Launcher did not reopen before workspace-switch check for {name}")
    mutate("eval", 'hl.dispatch(hl.dsp.focus({workspace="2"}))')
    until(lambda: active_workspace("Review-A") == 2, f"Review-A did not switch workspace after launcher for {name}")
    panel_remained_open = session.status().get("panelOpen")
    print("A13_WORKSPACE_SWITCH", {"case": name, "active_workspace": active_workspace("Review-A"),
                                   "panel_open": panel_remained_open})
    if panel_remained_open:
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"),
              f"Could not close launcher after workspace switch for {name}")
    mutate("eval", 'hl.dispatch(hl.dsp.focus({workspace="1"}))')
    until(lambda: active_workspace("Review-A") == 1, f"Review-A did not return to workspace 1 for {name}")

    current = next(c for c in inspect()[1] if (c["address"], c["pid"]) == original)
    mutate("eval", f'hl.dispatch(hl.dsp.window.close({{window="address:{current["address"]}"}}))', client=current)
    until(lambda: all((c["address"], c["pid"]) != original for c in inspect()[1]), f"Could not close {name}")
    if process.poll() is None:
        process.terminate()
        process.wait(timeout=5)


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
    session.start("--theme", "viaduct", "--super-launcher")
    try:
        exercise_case("xwayland-floating", "gtkx11", True, pointer, session, evidence)
        exercise_case("xwayland-tiled", "gtkx11", False, pointer, session, evidence)
        exercise_case("wayland-native", "gtk3", False, pointer, session, evidence)
        print("PASS A1.3 all fullscreen variants on negative-origin output")
    finally:
        for client in list(inspect()[1]):
            try:
                mutate("eval", f'hl.dispatch(hl.dsp.window.close({{window="address:{client["address"]}"}}))',
                       client=client)
            except Exception:
                pass
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
