"""Exercise the daily Super, window and widget-editor journeys."""
from pathlib import Path
import hashlib
import os
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, dimensions, identity, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session, repo_for_runtime
from spatial_review import until


def noctalia_layer_levels(output):
    _, _, layers = inspect()
    display = layers.get(output, {})
    result = {}
    for level, items in display.get("levels", {}).items():
        for item in items:
            if item.get("namespace") in ("noctalia-dock", "noctalia-bar-viaduct"):
                result[item["namespace"]] = int(level)
    check(set(result) == {"noctalia-dock", "noctalia-bar-viaduct"},
          f"Expected the dock and Viaduct bar on {output}, got {result}")
    return result


def check_workspace_bindings():
    binds = read("binds")
    for workspace in range(1, 11):
        key = str(workspace % 10)
        check(any(b.get("modmask") == 64 and b.get("key") == key
                  and b.get("dispatcher") == "HL.Dispatcher(focus)" for b in binds),
              f"Super+{key} does not focus its global workspace id")
        check(any(b.get("modmask") == 65 and b.get("key") == key
                  and b.get("dispatcher") == "HL.Dispatcher(move)" for b in binds),
              f"Super+Shift+{key} does not move to its global workspace id")
    for key in ("left", "right", "up", "down"):
        check(any(b.get("modmask") == 64 and b.get("key") == key
                  and b.get("dispatcher") == "HL.Dispatcher(focus)" for b in binds),
              f"Super+{key} is missing the baseline focus dispatcher")
    for key, dispatcher in (("mouse:272", "HL.Dispatcher(drag)"),
                            ("mouse:273", "HL.Dispatcher(resize)")):
        check(any(b.get("modmask") == 64 and b.get("key") == key
                  and b.get("dispatcher") == dispatcher for b in binds),
              f"Super+{key} has no native move/resize binding")


def main():
    release, input_tool, evidence, *options = sys.argv[1:]
    check(all(option == "--mission-controls" for option in options), "Unexpected everyday-controls option")
    mission_controls = "--mission-controls" in options
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    overview = "after-hours/ambient-instrument:quick_switcher"
    prepare()

    # Verify focus return on the nested compositor's single native output.
    # Its extra headless outputs can retain keyboard focus in the runner even
    # when the synthetic client lives on a separate review output.
    focus_session = Session(release, repo=repo_for_runtime(release))
    focus_keys = Input(input_tool)
    focus_session.start("--theme", "viaduct", "--super-launcher")
    try:
        check(len(inspect()[0]) == 1, "Expected one output in the single-output fixture")
        check_workspace_bindings()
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
        sp.run([sys.executable, str(Path(__file__).with_name("compositor_preferences_absent_review.py"))],
               check=True, timeout=20)
        check_workspace_bindings()
        overlay_path = s.state / "config/noctalia/95-after-hours-foundation.toml"
        overlay = tomllib.loads(overlay_path.read_text())
        profile = tomllib.loads((s.state / "config/noctalia/90-after-hours-profile.toml").read_text())
        launcher_pins = overlay.get("shell", {}).get("launcher", {}).get("pinned", [])
        check("after-hours-settings" in launcher_pins and "after-hours-studio" in launcher_pins,
              "First-run launcher seed omitted the Settings or STUDIO action")
        check(len(launcher_pins) == len(set(launcher_pins)), "Launcher pins contain duplicates")
        for desktop_id in launcher_pins:
            candidates = [s.state / "data/applications" / f"{desktop_id}.desktop"]
            candidates.extend(Path(directory) / "applications" / f"{desktop_id}.desktop"
                              for directory in os.environ.get("XDG_DATA_DIRS", "").split(os.pathsep) if directory)
            check(any(path.is_file() for path in candidates),
                  f"Launcher pin {desktop_id} has no installed DesktopEntry")
        check(profile.get("shell", {}).get("launcher", {}).get("default_view") == "recent",
              "Pinned apps were mixed into Recent or changed the existing default view")
        check(len([b for b in read("binds") if b["description"] == "After Hours launcher"]) == 2,
              "Super bindings were not installed")
        tab_bindings = [b for b in read("binds") if b.get("modmask") == 64 and b.get("key") == "TAB"]
        check(len(tab_bindings) == 1 and tab_bindings[0]["description"] == "After Hours overview",
              "Super+Tab did not replace the legacy Atlas action for this session")
        marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "base-super-tab-ran"
        check(not marker.exists(), "The preloaded baseline Super+Tab callback ran during After Hours")
        binds = read("binds")
        check(any(b.get("modmask") == 8 and b.get("key") == "TAB"
                  and b.get("dispatcher") == "HL.Dispatcher(cycle_next)" for b in binds)
              and any(b.get("modmask") == 9 and b.get("key") == "TAB"
                      and b.get("dispatcher") == "HL.Dispatcher(cycle_next)" for b in binds),
              "Alt+Tab or Alt+Shift+Tab changed")
        capture_binds = [b for b in read("binds") if b.get("modmask") == 65 and b.get("key") == "S"]
        check(any(b.get("dispatcher") == "HL.Dispatcher(exec_cmd)" for b in capture_binds)
              and any(b.get("dispatcher") == "HL.Dispatcher(move)" for b in capture_binds),
              "The synthetic screenshot/move conflict was not preloaded")
        keys.move(440, 300, "Review-A")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-B"})')
        target_monitor = next(m for m in read("monitors") if m["name"] == "Review-B")
        target_workspace = target_monitor["activeWorkspace"]["id"]
        settings_helper = Path(repo_for_runtime(release)) / "scripts/noctalia-settings-open.sh"
        helper_env = os.environ.copy()
        helper_env["PATH"] = str(Path(release).resolve().parent) + os.pathsep + helper_env["PATH"]
        sp.run([str(settings_helper)], check=True, timeout=10, env=helper_env)
        until(lambda: next((c for c in inspect()[1]
                            if c.get("class") == "dev.noctalia.Noctalia"
                            or c.get("initialClass") == "dev.noctalia.Noctalia"), None),
              "Noctalia Settings window did not appear")
        settings_window = next(c for c in inspect()[1]
                               if c.get("class") == "dev.noctalia.Noctalia"
                               or c.get("initialClass") == "dev.noctalia.Noctalia")
        check(settings_window["monitor"] == target_monitor["id"]
              and settings_window["workspace"]["id"] == target_workspace,
              f"Settings placement was {settings_window['monitor']}/{settings_window['workspace']['id']}; "
              f"expected {target_monitor['id']}/{target_workspace}")
        s.msg("settings-close")
        until(lambda: all(c["address"] != settings_window["address"] for c in inspect()[1]),
              "The synthetic Settings window did not close")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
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
        until(lambda: len([b for b in read("binds") if b.get("modmask") == 64
                           and b.get("key") == "TAB" and (b.get("submap") or "") == ""]) == 1,
              "Super+Tab was duplicated after configreloaded")
        until(lambda: any(b.get("modmask") == 64 and b.get("key") == "TAB"
                          and b.get("description") == "After Hours overview"
                          for b in read("binds")),
              "After Hours did not reapply its owned Super+Tab callback after configreloaded")
        check(not marker.exists(), "The baseline callback survived configreloaded reconciliation")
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
        check(any(b.get("dispatcher") == "HL.Dispatcher(exec_cmd)" for b in capture_binds)
              and any(b.get("dispatcher") == "HL.Dispatcher(move)" for b in capture_binds),
              "The synthetic Super+Shift+S collision was not loaded as expected")
        # Do not send this chord: the legacy move callback intentionally models
        # the owner's special-workspace action and can move the review client.
        # The bind table proves the conflict; its exec route is checked against
        # Noctalia's capture IPC source below without firing the move callback.
        capture_source = Path(__file__).parents[2] / "config/hypr/hyprland.lua"
        check('noctalia msg screenshot-region' in capture_source.read_text(),
              "The project capture route does not use Noctalia's screenshot IPC")
        mutate("dispatch", f'hl.dsp.window.float({{window="address:{window["address"]}",action="set"}})',
               client=window)
        until(lambda: window_current()["floating"], "Pointer fixture did not become floating")
        pointer_window = window_current()
        pointer_monitor = next(m for m in inspect()[0] if m["id"] == pointer_window["monitor"])
        pointer_width, pointer_height = dimensions(pointer_monitor)
        wx, wy = pointer_window["at"]
        wx -= pointer_monitor["x"]
        wy -= pointer_monitor["y"]
        ww, wh = window_current()["size"]
        keys.drag("left", int(wx + ww // 2), int(wy + wh // 2),
                  min(pointer_width - 1, int(wx + ww // 2 + 60)),
                  min(pointer_height - 1, int(wy + wh // 2 + 40)), window,
                  output=pointer_monitor["name"])
        time.sleep(.25)
        check(not s.status()["panelOpen"], "Super+left drag opened the launcher on modifier release")
        window = window_current()
        pointer_monitor = next(m for m in inspect()[0] if m["id"] == window["monitor"])
        pointer_width, pointer_height = dimensions(pointer_monitor)
        wx, wy = window["at"]
        wx -= pointer_monitor["x"]
        wy -= pointer_monitor["y"]
        ww, wh = window["size"]
        start_x = max(0, min(pointer_width - 1, int(wx + ww - 8)))
        start_y = max(0, min(pointer_height - 1, int(wy + wh - 8)))
        keys.drag("right", start_x, start_y,
                  min(pointer_width - 1, int(wx + ww + 60)),
                  min(pointer_height - 1, int(wy + wh + 40)), window,
                  output=pointer_monitor["name"])
        time.sleep(.25)
        check(not s.status()["panelOpen"], "Super+right resize opened the launcher on modifier release")
        check(not any(b.get("modmask") == 65 and b.get("mouse") and b.get("key") == "mouse:273"
                      for b in read("binds")), "An unexpected Shift+right-click resize binding is active")
        mutate("dispatch", f'hl.dsp.window.float({{window="address:{window["address"]}",action="unset"}})',
               client=window)
        until(lambda: not window_current()["floating"], "Pointer fixture did not return to tiled mode")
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
        shown("after-hours/ambient-instrument:spatial_overview")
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
        minimized_identity = f'identity {window["address"]} {window["pid"]}'
        s.msg("plugin", "after-hours/window-tools:minimize", "all", "minimize", minimized_identity)
        until(lambda: window_current()["workspace"]["name"] == "special:after-hours-minimized",
              "The synthetic window did not enter the real minimized workspace")
        # Ask the visible Overview for a fresh authoritative client snapshot.
        click(1057, 141)
        time.sleep(.45)
        capture(evidence / "02c-overview-minimized-provisional.png")
        s.msg("plugin", "after-hours/window-tools:minimize", "all", "restore", minimized_identity)
        until(lambda: window_current()["workspace"]["name"] == original_geometry["workspace"]["name"],
              "The minimized synthetic window did not restore to its original workspace")
        s.msg("panel-toggle", overview)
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
        s.msg("config-set", "dock.auto_hide", "true")
        time.sleep(.45)
        hidden_dock_pixels = dock()
        output_a_layers = noctalia_layer_levels("Review-A")
        output_a_reserved = next(m["reserved"] for m in inspect()[0] if m["name"] == "Review-A")
        keys.key(125)
        shown("launcher")
        check(window_current()["fullscreen"] == 2, "Opening the launcher changed true fullscreen state")
        until(lambda: noctalia_layer_levels("Review-A") == {"noctalia-dock": 3, "noctalia-bar-viaduct": 3},
              "Voluntary launcher did not promote the dock and bar to Overlay on its fullscreen output")
        check(next(m["reserved"] for m in inspect()[0] if m["name"] == "Review-A") == output_a_reserved,
              "Fullscreen launcher reveal changed output reserve_space")
        capture(evidence / "04-fullscreen-launcher.png")
        keys.key(125)
        until(lambda: not s.status()["panelOpen"], "A second Super did not close the launcher")
        until(lambda: noctalia_layer_levels("Review-A") == output_a_layers,
              "Second Super did not restore the exact dock/bar layers")
        time.sleep(.5)
        check(dock() == hidden_dock_pixels, "Second Super left the auto-hide dock visible")
        check(window_current()["fullscreen"] == 2, "Closing the launcher cleared true fullscreen")
        keys.key(125)
        shown("launcher")
        keys.key(1)
        until(lambda: not s.status()["panelOpen"], "Escape did not close the fullscreen launcher")
        until(lambda: noctalia_layer_levels("Review-A") == output_a_layers,
              "Escape did not restore the exact dock/bar layers")
        time.sleep(.5)
        check(dock() == hidden_dock_pixels, "Escape left the auto-hide dock visible")
        check(next(m["reserved"] for m in inspect()[0] if m["name"] == "Review-A") == output_a_reserved,
              "Escape changed fullscreen output reserve_space")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-B"})')
        keys.key(125)
        shown("launcher")
        check(window_current()["fullscreen"] == 2, "Opening on another output changed the fullscreen client")
        time.sleep(.45)
        capture(evidence / "03-super-segunda-salida.png", "Review-B")
        keys.key(1)
        shown(None)
        # A second fullscreen client on output B must promote only B; A remains
        # fullscreen but its dock/bar layers and reservations stay untouched.
        output_a_before_b = noctalia_layer_levels("Review-A")
        output_a_reserve_before_b = next(m["reserved"] for m in inspect()[0] if m["name"] == "Review-A")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-B"})')
        second_window_process = launch("kitty", "Review-B fullscreen")
        until(lambda: any(c.get("title") == "Review-B fullscreen" for c in inspect()[1]),
              "The second output client did not map")
        second_window = next(c for c in inspect()[1] if c.get("title") == "Review-B fullscreen")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{second_window["address"]}",action="set"}})',
               client=second_window)
        until(lambda: next(c for c in inspect()[1] if c["address"] == second_window["address"])["fullscreen"] == 2,
              "The second output client did not enter true fullscreen")
        output_b_layers = noctalia_layer_levels("Review-B")
        keys.key(125)
        shown("launcher")
        until(lambda: noctalia_layer_levels("Review-B") == {"noctalia-dock": 3, "noctalia-bar-viaduct": 3},
              "Fullscreen launcher did not promote layers on Review-B")
        check(noctalia_layer_levels("Review-A") == output_a_before_b,
              "Review-B launcher changed Review-A dock/bar layers")
        check(next(m["reserved"] for m in inspect()[0] if m["name"] == "Review-A") == output_a_reserve_before_b,
              "Review-B launcher changed Review-A reserved space")
        keys.key(1)
        until(lambda: not s.status()["panelOpen"], "Escape did not close Review-B launcher")
        until(lambda: noctalia_layer_levels("Review-B") == output_b_layers,
              "Review-B dock/bar layers did not return after close")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{second_window["address"]}",action="unset"}})',
               client=second_window)
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{second_window["address"]}"}})', client=second_window)
        until(lambda: all(c["address"] != second_window["address"] for c in inspect()[1]),
              "The second output client did not close")
        second_window_process.wait(timeout=5)
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{window["address"]}",action="unset"}})', client=window)
        until(lambda: window_current()["fullscreen"] == 0, "True fullscreen did not clear")
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{window["address"]}"}})', client=window)
        until(lambda: all(c["address"] != window["address"] for c in inspect()[1]),
              "The two-output synthetic client did not close")
    finally:
        s.stop()
    check(not any(b["description"] == "After Hours launcher" for b in read("binds")), "Temporary binds survived restore")
    restored_tab = [b for b in read("binds") if b.get("modmask") == 64 and b.get("key") == "TAB"]
    check(len(restored_tab) == 1 and restored_tab[0]["description"] != "After Hours overview",
          "Session restore did not reinstate the baseline Super+Tab callback")
    keys.send("keys", "d125", "d15", "u15", "u125")
    until(marker.exists, "The original preloaded callback was not restored after After Hours")
    marker.unlink()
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
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{gaming_window["address"]}"}})',
               client=gaming_window)
        until(lambda: all(c["address"] != gaming_window["address"] for c in inspect()[1]),
              "The Gaming synthetic client did not close")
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

    print("PASS temporary Super+Tab, Alt cycling, Super tap/chord, fullscreen overlay focus, per-output use and Gaming opt-out")


if __name__ == "__main__":
    main()
