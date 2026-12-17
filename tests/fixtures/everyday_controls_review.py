"""Exercise the daily Super, window and widget-editor journeys."""
from pathlib import Path
import hashlib
import os
import re
import socket
import struct
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, identity, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session, repo_for_runtime
from spatial_review import until


def launch_xwayland_client():
    """Use only the Xwayland server owned by this verified nested compositor."""
    nested_pid = int(os.environ["AH_REVIEW_PID"])
    runtime = os.environ["XDG_RUNTIME_DIR"]
    signature = os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
    display = os.environ["WAYLAND_DISPLAY"]
    candidates = []
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            pid = int(proc.name)
            if os.getpgid(pid) != nested_pid or (proc / "comm").read_text().strip() != "Xwayland":
                continue
            selected = {}
            for item in (proc / "environ").read_bytes().split(b"\0"):
                key, separator, value = item.partition(b"=")
                if separator and key in (b"DISPLAY", b"WAYLAND_DISPLAY", b"XDG_RUNTIME_DIR",
                                         b"HYPRLAND_INSTANCE_SIGNATURE"):
                    selected[key.decode()] = value.decode(errors="replace")
            if (selected.get("WAYLAND_DISPLAY") == display
                    and selected.get("XDG_RUNTIME_DIR") == runtime
                    and selected.get("HYPRLAND_INSTANCE_SIGNATURE") == signature):
                argv = [part.decode(errors="replace") for part in
                        (proc / "cmdline").read_bytes().split(b"\0") if part]
                auth = selected.get("XAUTHORITY")
                if not auth and "-auth" in argv:
                    index = argv.index("-auth")
                    if index + 1 < len(argv):
                        auth = argv[index + 1]
                candidates.append((pid, selected.get("DISPLAY", ""), auth))
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            continue
    check(len(candidates) == 1, "Could not identify one nested Xwayland process")
    pid, display_name, auth = candidates[0]
    match = re.fullmatch(r":([1-9][0-9]*)(?:\.[0-9]+)?", display_name)
    check(match is not None, "Nested Xwayland returned an unsafe display name")
    x_socket = Path("/tmp/.X11-unix") / ("X" + match.group(1))
    check(x_socket.is_socket() and x_socket.stat().st_uid == os.getuid(),
          "Nested Xwayland socket is missing or has an unexpected owner")
    with socket.socket(socket.AF_UNIX) as peer:
        peer.settimeout(1)
        peer.connect(str(x_socket))
        peer_pid, peer_uid, _ = struct.unpack("3i", peer.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
    check((peer_pid, peer_uid) == (pid, os.getuid()),
          "X11 socket peer did not match the verified nested Xwayland process")
    env = {**os.environ, "DISPLAY": display_name}
    if auth:
        auth_path = Path(auth).resolve(strict=True)
        check(auth_path.is_relative_to(Path(os.environ["AH_REVIEW_RUNTIME"]).resolve()),
              "Nested Xwayland authentication file escaped the review root")
        env["XAUTHORITY"] = str(auth_path)
    return sp.Popen(["/usr/bin/xmessage", "-geometry", "600x340+80+90", "-title",
                     "After Hours synthetic XWayland", "Synthetic fullscreen focus review"], env=env)


def main():
    release, input_tool, evidence, *options = sys.argv[1:]
    check(all(option == "--mission-controls" for option in options), "Unexpected everyday-controls option")
    mission_controls = "--mission-controls" in options
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    overview = "after-hours/ambient-instrument:spatial_overview"
    prepare()

    # Verify focus return on the nested compositor's single native output.
    # Its extra headless outputs can retain keyboard focus in the runner even
    # when the synthetic client lives on a separate review output.
    focus_session = Session(release, repo=repo_for_runtime(release))
    focus_keys = Input(input_tool)
    focus_session.start("--theme", "viaduct", "--super-launcher")
    try:
        focus_window = launch("kitty", "Overview focus return")
        until(lambda: len(inspect()[1]) == 1, "Expected the single-output focus fixture")
        focus_window = inspect()[1][0]
        mutate("dispatch", f'hl.dsp.focus({{window="address:{focus_window["address"]}"}})',
               client=focus_window)
        until(lambda: read("activewindow").get("address") == focus_window["address"],
              "Single-output client did not receive focus")
        focus_keys.send("keys", "d125", "d15", "u15", "u125")
        until(lambda: focus_session.status().get("activePanelId") == overview,
              "Super+Tab did not open Overview on the single output")
        time.sleep(.55)
        capture(evidence / "00-overview-focus-return.png", "WAYLAND-1")
        focus_keys.key(1)
        until(lambda: not focus_session.status()["panelOpen"]
              and read("activewindow").get("address") == focus_window["address"],
              "Escape from Overview did not return focus on the single output")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{focus_window["address"]}",action="set"}})',
               client=focus_window)
        until(lambda: next(c for c in inspect()[1] if c["address"] == focus_window["address"])["fullscreen"] == 2,
              "Single-output fullscreen fixture did not become true fullscreen")
        focus_keys.key(125)
        until(lambda: focus_session.status().get("activePanelId") == "launcher",
              "Super did not open the launcher over true fullscreen")
        check(next(c for c in inspect()[1] if c["address"] == focus_window["address"])["fullscreen"] == 2,
              "Opening the single-output launcher changed true fullscreen")
        time.sleep(.45)
        capture(evidence / "00b-single-output-fullscreen-launcher.png", "WAYLAND-1")
        focus_keys.key(125)
        until(lambda: not focus_session.status()["panelOpen"]
              and read("activewindow").get("address") == focus_window["address"],
              "Repeated Super did not close the launcher and restore fullscreen focus")
        focus_keys.key(125)
        until(lambda: focus_session.status().get("activePanelId") == "launcher",
              "Super did not reopen the fullscreen launcher")
        focus_keys.key(1)
        until(lambda: not focus_session.status()["panelOpen"]
              and read("activewindow").get("address") == focus_window["address"],
              "Escape did not close the fullscreen launcher and restore focus")
        check(next(c for c in inspect()[1] if c["address"] == focus_window["address"])["fullscreen"] == 2,
              "Closing the single-output launcher cleared true fullscreen")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{focus_window["address"]}",action="unset"}})',
               client=focus_window)
        until(lambda: next(c for c in inspect()[1] if c["address"] == focus_window["address"])["fullscreen"] == 0,
              "Single-output fullscreen fixture did not restore")
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{focus_window["address"]}"}})',
               client=focus_window)
        until(lambda: not inspect()[1], "Single-output focus client did not close")
        print("PASS Super+Tab focus return and Super/repeat/Escape over fullscreen on one output")
    finally:
        focus_session.stop()

    gaming_focus = Session(release, repo=repo_for_runtime(release))
    gaming_focus.start("--mode", "gaming", "--super-launcher", register=False)
    try:
        gaming_window = launch("kitty", "Gaming focus return")
        until(lambda: len(inspect()[1]) == 1, "Expected the single-output Gaming fixture")
        gaming_window = inspect()[1][0]
        mutate("dispatch", f'hl.dsp.focus({{window="address:{gaming_window["address"]}"}})',
               client=gaming_window)
        until(lambda: read("activewindow").get("address") == gaming_window["address"],
              "Gaming client did not receive focus")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{gaming_window["address"]}",action="set"}})',
               client=gaming_window)
        until(lambda: next(c for c in inspect()[1] if c["address"] == gaming_window["address"])["fullscreen"] == 2,
              "Single-output Gaming fixture did not become true fullscreen")
        focus_keys.key(125)
        until(lambda: gaming_focus.status().get("activePanelId") == "launcher",
              "Gaming Super did not open the launcher over true fullscreen")
        focus_keys.key(1)
        until(lambda: not gaming_focus.status()["panelOpen"]
              and read("activewindow").get("address") == gaming_window["address"],
              "Gaming Escape did not restore fullscreen focus")
        check(next(c for c in inspect()[1] if c["address"] == gaming_window["address"])["fullscreen"] == 2,
              "Gaming launcher changed true fullscreen")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{gaming_window["address"]}",action="unset"}})',
               client=gaming_window)
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{gaming_window["address"]}"}})',
               client=gaming_window)
        until(lambda: not inspect()[1], "Single-output Gaming client did not close")
        print("PASS Gaming Super tap and Escape preserve fullscreen focus on one output")
    finally:
        gaming_focus.stop()

    primary, _ = outputs((1366, 768, 1, 0, 0, 0), (1920, 1080, 1.25, 1, -864, 0))
    s = Session(release, repo=repo_for_runtime(release))
    keys = Input(input_tool)

    def shown(panel_id):
        until(lambda: s.status()["activePanelId"] == panel_id, "Expected panel " + str(panel_id))

    def click(x, y, window=None):
        keys.move(x, y)
        keys.click(client=window)

    def dock():
        inspect()
        return hashlib.sha256(sp.check_output(["grim", "-t", "ppm", "-g", "540,720 290x36", "-"], timeout=4)).digest()

    def window_current():
        current = inspect()[1]
        matches = [w for w in current if identity(w) == identity(window)]
        check(len(matches) == 1,
              f"The original terminal identity changed: expected={identity(window)} "
              f"clients={[identity(w) for w in current]}")
        return matches[0]

    def editor_outputs():
        return {name for name, output in inspect()[2].items() if any(
                layer["namespace"] == "noctalia-desktop-widgets-editor"
                for level in output["levels"].values() for layer in level)}

    s.start("--theme", "viaduct", "--super-launcher")
    try:
        check(len([b for b in read("binds") if b["description"] == "After Hours launcher"]) == 2,
              "Super bindings were not installed")
        tab_bindings = [b for b in read("binds") if b.get("modmask") == 64 and b.get("key") == "TAB"]
        check(len(tab_bindings) == 1 and tab_bindings[0]["description"] == "After Hours overview",
              "Super+Tab did not replace the legacy Atlas action for this session")
        binds = read("binds")
        check(any(b.get("modmask") == 8 and b.get("key") == "TAB"
                  and b.get("dispatcher") == "HL.Dispatcher(cycle_next)" for b in binds)
              and any(b.get("modmask") == 9 and b.get("key") == "TAB"
                      and b.get("dispatcher") == "HL.Dispatcher(cycle_next)" for b in binds),
              "Alt+Tab or Alt+Shift+Tab changed")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        launch("kitty", "Archive checklist")
        until(lambda: len(inspect()[1]) == 1, "Expected the test terminal")
        window = inspect()[1][0]
        check(window["monitor"] == primary["id"], "Terminal on unintended output")
        if window["fullscreen"] != 0:
            mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{window["address"]}",'
                   'mode="maximized",action="unset",layout_aware=false})', client=window)
            until(lambda: next(c for c in inspect()[1] if c["address"] == window["address"])["fullscreen"] == 0,
                  "The synthetic window did not leave its initial fullscreen state")
            window = next(c for c in inspect()[1] if c["address"] == window["address"])
        mutate("dispatch", f'hl.dsp.focus({{window="address:{window["address"]}"}})', client=window)
        until(lambda: read("activewindow").get("address") == window["address"] and any(
            monitor["id"] == window["monitor"] and monitor["focused"] for monitor in read("monitors")),
              "The synthetic client was not focused on its own output")
        keys.send("keys", "d125", "d15", "u15", "u125")
        shown(overview)
        time.sleep(.55)
        capture(evidence / "00-super-tab-overview.png")
        keys.send("keys", "d125", "d15", "u15", "u125")
        shown(None)
        mutate("reload")
        until(lambda: any(b.get("description") == "After Hours overview" and b.get("key") == "TAB"
                          for b in read("binds")), "Super+Tab was not restored after configreloaded")
        keys.send("keys", "d125", "d15", "u15", "u125")
        shown(overview)
        # Wait for the isolated compositor snapshot to bind the host output
        # before checking Escape focus restoration.
        time.sleep(.55)
        keys.key(1)
        shown(None)
        s.msg("config-set", "dock.auto_hide", "true")
        time.sleep(.55)
        hidden = dock()
        keys.key(125)
        shown("launcher")
        time.sleep(.55)
        # Launcher visibility is the guaranteed voluntary reveal. The native
        # dock remains auto-hidden in this path; the fullscreen review below
        # verifies the actual overlay without requiring a dock policy change.
        capture(evidence / "01-super-launcher-overlay.png")
        keys.key(126)
        shown(None)
        time.sleep(.55)
        check(dock() == hidden and s.msg("config-get", "dock.auto_hide") == "true", "The dock did not hide again")

        # Keep these bindings harmless while exercising realistic chords through
        # a virtual keyboard. The newer UI must not consume any of them.
        for chord in ("SUPER + Q", "SUPER + E", "SUPER + B", "SUPER + 1", "SUPER + left",
                      "SUPER + SHIFT + Q", "SUPER + ALT + Q", "SUPER + CTRL + Q"):
            mutate("eval", f'hl.bind("{chord}", function() ah_test_chords = (ah_test_chords or 0) + 1 end)')
        for key in (16, 18, 48, 2, 105):
            keys.send("keys", "d125", f"d{key}", f"u{key}", "u125")
            time.sleep(.15)
            check(not s.status()["panelOpen"], f"Super chord {key} opened the launcher")
        for modifier in (42, 56, 29):
            keys.send("keys", f"d{modifier}", "d126", "d16", "u16", "u126", f"u{modifier}")
            time.sleep(.15)
            check(not s.status()["panelOpen"], "A modified right Super chord opened the launcher")
        mutate("eval", 'assert(ah_test_chords == 8, "Unexpected chord count: " .. tostring(ah_test_chords))')
        keys.send("keys", "d125", "d46", "u125", "u46")
        check(not s.status()["panelOpen"], "An unbound chord opened the launcher")
        keys.send("keys", "d125", "w1200", "u125")
        shown("launcher")
        keys.key(1)
        shown(None)
        print("PASS Super left/right, long press, eight existing chords, unbound chord, Escape, dock restoration and focus")

        s.msg("config-set", "dock.auto_hide", "false")
        mutate("dispatch", f'hl.dsp.focus({{window="address:{window["address"]}"}})', client=window)
        until(lambda: read("activewindow").get("address") == window["address"] and any(
            monitor["id"] == window["monitor"] and monitor["focused"] for monitor in read("monitors")),
              "The Overview controls client lost output focus")
        s.panel("spatial_overview")
        shown(overview)
        keys.key(106)
        time.sleep(.45)
        original_geometry = window_current()
        capture(evidence / "02-controles-overview.png")
        click(780, 491, window)
        until(lambda: window_current()["fullscreen"] == 1, "Maximize did not request internal maximized state")
        monitor = next(m for m in inspect()[0] if m["id"] == primary["id"])
        maximized = window_current()
        left, top, right, bottom = monitor["reserved"]
        x, y = maximized["at"]
        w, h = maximized["size"]
        check(top > 0 and bottom > 0 and x >= monitor["x"] + left and y >= monitor["y"] + top
              and x + w <= monitor["x"] + monitor["width"] - right
              and y + h <= monitor["y"] + monitor["height"] - bottom,
              f"Maximized window overlaps a reservation: monitor={monitor} geometry={(x, y, w, h)}")
        time.sleep(.36)
        capture(evidence / "02b-restaurar-ventana.png")
        click(873, 491, window)
        until(lambda: window_current()["fullscreen"] == 0, "Restore did not leave the maximized state")
        until(lambda: all(window_current()[key] == original_geometry[key] for key in ("at", "size", "floating")),
              "Original synthetic tiled geometry did not return")
        keys.key(1)
        shown(None)

        if not mission_controls:
            saved = tomllib.loads(s.settings.read_text()).get("desktop_widgets")
            s.msg("desktop-widgets-edit")
            until(lambda: editor_outputs() == {"Review-A", "Review-B"}, "Editor did not open on two outputs")
            keys.key(1)
            until(lambda: not editor_outputs(), "Escape did not leave the editor")
            until(lambda: read("activewindow").get("address") == window["address"], "Widget editor kept focus")
            s.msg("desktop-widgets-edit")
            until(editor_outputs, "Editor did not reopen")
            s.msg("desktop-widgets-exit")
            until(lambda: not editor_outputs(), "Editor did not exit via IPC")
            check(saved == tomllib.loads(s.settings.read_text()).get("desktop_widgets"),
                  "Opening editor rewrote widgets")
            print("PASS two-output widget editor, Escape and unchanged preferences")
        print("PASS maximize/restore respecting reserved space")

        mutate("dispatch", f'hl.dsp.focus({{window="address:{window["address"]}"}})', client=window)
        until(lambda: read("activewindow").get("address") == window["address"],
              "Fullscreen fixture lost its client focus")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{window["address"]}",action="set"}})', client=window)
        until(lambda: window_current()["fullscreen"] == 2, "Expected true fullscreen")
        keys.key(125)
        shown("launcher")
        check(window_current()["fullscreen"] == 2, "Opening the launcher changed true fullscreen state")
        capture(evidence / "04-fullscreen-launcher.png")
        keys.key(125)
        until(lambda: not s.status()["panelOpen"], "A second Super did not close the launcher")
        check(window_current()["fullscreen"] == 2, "Closing the launcher cleared true fullscreen")
        keys.key(125)
        shown("launcher")
        keys.key(1)
        until(lambda: not s.status()["panelOpen"], "Escape did not close the fullscreen launcher")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-B"})')
        keys.key(125)
        shown("launcher")
        check(window_current()["fullscreen"] == 2, "Opening on another output changed the fullscreen client")
        time.sleep(.45)
        capture(evidence / "03-super-segunda-salida.png", "Review-B")
        keys.key(1)
        shown(None)
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{window["address"]}",action="unset"}})', client=window)
        until(lambda: window_current()["fullscreen"] == 0, "True fullscreen did not clear")
    finally:
        s.stop()
    check(not any(b["description"] == "After Hours launcher" for b in read("binds")), "Temporary binds survived restore")
    restored_tab = [b for b in read("binds") if b.get("modmask") == 64 and b.get("key") == "TAB"]
    check(len(restored_tab) == 1 and restored_tab[0]["description"] != "After Hours overview",
          "Session restore did not reinstate the baseline Super+Tab callback")
    s.start("--mode", "gaming", "--super-launcher", register=False)
    try:
        check(len([b for b in read("binds") if b["description"] == "After Hours launcher"]) == 2,
              "Gaming did not retain voluntary Super")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        launch("kitty", "Gaming fullscreen fixture")
        until(lambda: len(inspect()[1]) == 1, "Gaming fullscreen test window did not map")
        gaming_window = inspect()[1][0]
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{gaming_window["address"]}",action="set"}})',
               client=gaming_window)
        until(lambda: next(c for c in inspect()[1] if c["address"] == gaming_window["address"])["fullscreen"] == 2,
              "Gaming test window did not enter true fullscreen")
        keys.key(125)
        shown("launcher")
        check(next(c for c in inspect()[1] if c["address"] == gaming_window["address"])["fullscreen"] == 2,
              "Gaming launcher changed true fullscreen state")
        keys.key(1)
        until(lambda: not s.status()["panelOpen"], "Escape did not close the Gaming launcher")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{gaming_window["address"]}",action="unset"}})',
               client=gaming_window)
    finally:
        s.stop()
    s.start("--mode", "gaming", "--super-launcher", "--no-super-in-gaming", register=False)
    try:
        check(not any(b["description"] == "After Hours launcher" for b in read("binds")),
              "Gaming opt-out retained standalone Super")
        keys.key(125)
        time.sleep(.25)
        check(not s.status()["panelOpen"], "Gaming opt-out opened the launcher")
    finally:
        s.stop()

    if os.environ.get("AH_REVIEW_XWAYLAND") == "1":
        s.start("--theme", "viaduct", "--super-launcher", register=False)
        try:
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
            try:
                xmessage = launch_xwayland_client()
            except RuntimeError as error:
                if str(error) != "X11 socket peer did not match the verified nested Xwayland process":
                    raise
                print("BLOCKED XWayland synthetic review: X11 socket peer identity was ambiguous; "
                      "no XWayland input was sent.", flush=True)
                return
            until(lambda: next((c for c in inspect()[1]
                                if c.get("title") == "After Hours synthetic XWayland"), None),
                  "Synthetic XWayland client did not map")
            xclient = next(c for c in inspect()[1] if c.get("title") == "After Hours synthetic XWayland")
            check(xclient.get("xwayland") is True, "The focus fixture is not an XWayland client")
            mutate("dispatch", f'hl.dsp.focus({{window="address:{xclient["address"]}"}})', client=xclient)
            mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{xclient["address"]}",action="set"}})',
                   client=xclient)
            until(lambda: next(c for c in inspect()[1] if c["address"] == xclient["address"])["fullscreen"] == 2,
                  "The XWayland fixture did not enter true fullscreen")
            keys.key(125)
            shown("launcher")
            check(next(c for c in inspect()[1] if c["address"] == xclient["address"])["fullscreen"] == 2,
                  "The launcher changed XWayland true fullscreen")
            capture(evidence / "05-xwayland-fullscreen-launcher.png")
            keys.key(1)
            until(lambda: not s.status()["panelOpen"], "Escape did not dismiss the XWayland launcher")
            until(lambda: read("activewindow").get("address") == xclient["address"],
                  "XWayland fullscreen focus was not restored")
            mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{xclient["address"]}",action="unset"}})',
                   client=xclient)
            mutate("dispatch", f'hl.dsp.window.close({{window="address:{xclient["address"]}"}})', client=xclient)
            until(lambda: all(c["address"] != xclient["address"] for c in inspect()[1]),
                  "The synthetic XWayland client did not close")
            xmessage.wait(timeout=4)
        finally:
            s.stop()
        print("PASS launcher layer and focus return over a synthetic XWayland fullscreen client")
    print("PASS temporary Super+Tab, Alt cycling, Super tap/chord, fullscreen overlay focus, per-output use and Gaming opt-out")


if __name__ == "__main__":
    main()
