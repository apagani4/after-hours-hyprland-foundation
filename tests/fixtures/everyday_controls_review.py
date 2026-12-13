"""Exercise the daily Super, window and widget-editor journeys."""
from pathlib import Path
import hashlib
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, identity, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    primary, _ = outputs((1366, 768, 1, 0, 0, 0), (1920, 1080, 1.25, 1, -864, 0))
    prepare()
    s = Session(release)
    keys = Input(input_tool)
    overview = "after-hours/ambient-instrument:spatial_overview"

    def shown(panel_id):
        until(lambda: s.status()["activePanelId"] == panel_id, "Expected panel " + str(panel_id))

    def click(x, y, window=None):
        keys.move(x, y)
        keys.click(client=window)

    def dock():
        inspect()
        return hashlib.sha256(sp.check_output(["grim", "-t", "ppm", "-g", "540,720 290x36", "-"], timeout=4)).digest()

    def window_current():
        matches = [w for w in inspect()[1] if identity(w) == identity(window)]
        check(len(matches) == 1, "The original terminal disappeared")
        return matches[0]

    def editor_outputs():
        return {name for name, output in inspect()[2].items() if any(
                layer["namespace"] == "noctalia-desktop-widgets-editor"
                for level in output["levels"].values() for layer in level)}

    s.start("--theme", "viaduct", "--super-launcher")
    try:
        check(len([b for b in read("binds") if b["description"] == "After Hours launcher"]) == 2,
              "Super bindings were not installed")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        launch("kitty", "Archive checklist")
        until(lambda: len(inspect()[1]) == 1, "Expected the test terminal")
        window = inspect()[1][0]
        check(window["monitor"] == primary["id"], "Terminal on unintended output")
        s.msg("config-set", "dock.auto_hide", "true")
        time.sleep(.55)
        hidden = dock()
        keys.key(125)
        shown("launcher")
        time.sleep(.55)
        check(dock() != hidden, "The dock did not reveal with Super")
        capture(evidence / "01-super-launcher-dock.png")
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
        until(lambda: read("activewindow").get("address") == window["address"], "Launcher did not restore focus")
        print("PASS Super left/right, long press, eight existing chords, unbound chord, Escape, dock restoration and focus")

        s.msg("config-set", "dock.auto_hide", "false")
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
        check(saved == tomllib.loads(s.settings.read_text()).get("desktop_widgets"), "Opening editor rewrote widgets")
        print("PASS exact maximize/restore respecting reserved space, two-output widget editor, Escape and unchanged preferences")

        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{window["address"]}",action="set"}})', client=window)
        until(lambda: window_current()["fullscreen"] == 2, "Expected true fullscreen")
        keys.key(125)
        time.sleep(.35)
        check(not s.status()["panelOpen"], "Super interrupted fullscreen")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-B"})')
        keys.key(125)
        shown("launcher")
        time.sleep(.45)
        capture(evidence / "03-super-segunda-salida.png", "Review-B")
        keys.key(1)
        shown(None)
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{window["address"]}",action="unset"}})', client=window)
        until(lambda: window_current()["fullscreen"] == 0, "True fullscreen did not clear")
    finally:
        s.stop()
    check(not any(b["description"] == "After Hours launcher" for b in read("binds")), "Temporary binds survived restore")
    s.start("--mode", "gaming", "--super-launcher", register=False)
    try:
        check(not any(b["description"] == "After Hours launcher" for b in read("binds")), "Gaming installed Super")
        keys.key(125)
        time.sleep(.25)
        check(not s.status()["panelOpen"], "Gaming opened the launcher")
    finally:
        s.stop()
    print("PASS per-output fullscreen, reversible binds and gaming opt-out")


if __name__ == "__main__":
    main()
