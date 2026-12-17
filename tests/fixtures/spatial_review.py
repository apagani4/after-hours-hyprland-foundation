"""Exercise the overview from actual pointer and keyboard events."""
import json
from pathlib import Path
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session, repo_for_runtime


def until(predicate, what):
    end = time.monotonic() + 6
    while time.monotonic() < end:
        if predicate():
            return
        time.sleep(.14)
    raise RuntimeError(what)


def main():
    exe, input_binary, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    s = Session(exe, repo=repo_for_runtime(exe))
    inp = Input(input_binary)
    specs = [(1366, 768, 1, 0, 0, 0), (1920, 1080, 1.25, 1, -864, 0)]
    a, b = outputs(*specs)
    ws_a, ws_b = a["activeWorkspace"]["id"], b["activeWorkspace"]["id"]
    prepare()
    s.start("--theme", "viaduct")
    try:
        native_moves = [b for b in read("binds") if b.get("mouse") and b.get("modmask") == 64]
        check(any(b.get("key") == "mouse:272" and "drag" in b.get("dispatcher", "").lower()
                  for b in native_moves), "Native Super+left-drag move binding is missing")
        check(any(b.get("key") == "mouse:273" and "resize" in b.get("dispatcher", "").lower()
                  for b in native_moves), "Native Super+right-drag resize binding is missing")
        # Focus via the isolated compositor and then launch three different apps.
        mutate("dispatch", 'hl.dsp.focus({ monitor = "Review-A" })')
        for n, app in enumerate(("kitty", "dolphin", "kate"), 1):
            launch(app)
            until(lambda: len(inspect()[1]) == n, "App did not map: " + app)
        clients = {c["class"]: c for c in inspect()[1]}
        check(all(c["workspace"]["id"] == ws_a for c in clients.values()), "Fixture workspace mismatch")
        captured = clients["kitty"]
        capture(evidence / "01-workspace-desktop.png")

        # Exercise the native mouse path on a floating client with no titlebar.
        mutate("dispatch", f'hl.dsp.window.float({{window="address:{captured["address"]}",action="set"}})',
               client=captured)
        until(lambda: next(c for c in inspect()[1] if c["address"] == captured["address"])["floating"],
              "Synthetic target did not become floating")
        # A tiled client can retain its previous full-workarea size after it
        # becomes floating. Give the pointer test a bounded, reachable handle.
        mutate("dispatch", f'hl.dsp.window.resize({{window="address:{captured["address"]}",'
               'x=720,y=460,relative=false})', client=captured)
        try:
            until(lambda: next(c for c in inspect()[1]
                               if c["address"] == captured["address"])["size"] in ([720, 460], [721, 460]),
                  "Could not size the synthetic floating client for drag review")
        except RuntimeError as error:
            current = next(c for c in inspect()[1] if c["address"] == captured["address"])
            raise RuntimeError(f"{error}: geometry={current['at']} size={current['size']} "
                               f"floating={current['floating']} monitor={current['monitor']}")
        before_drag = next(c for c in inspect()[1] if c["address"] == captured["address"])
        sx, sy = (int(before_drag["at"][0] + before_drag["size"][0] / 2),
                  int(before_drag["at"][1] + before_drag["size"][1] / 2))
        inp.drag("left", sx, sy, sx + 82, sy + 58, before_drag)
        until(lambda: next(c for c in inspect()[1] if c["address"] == captured["address"])["at"]
              != before_drag["at"], "Super+left-drag did not move the floating client")
        moved = next(c for c in inspect()[1] if c["address"] == captured["address"])
        rx, ry = int(moved["at"][0] + moved["size"][0] - 12), int(moved["at"][1] + moved["size"][1] - 12)
        review_a = next(m for m in inspect()[0] if m["name"] == "Review-A")
        width, height = (round(review_a["width"] / review_a["scale"]),
                         round(review_a["height"] / review_a["scale"]))
        check(0 <= rx < width and 0 <= ry < height,
              f"Fresh resize handle is outside Review-A: window={moved} output={(width, height)}")
        inp.drag("right", rx, ry, rx + 55, ry + 42, moved)
        until(lambda: next(c for c in inspect()[1] if c["address"] == captured["address"])["size"]
              != moved["size"], "Super+right-drag did not resize the floating client")
        (evidence / "native-window-drag.json").write_text(json.dumps({
            "identity": {"address": captured["address"], "pid": captured["pid"]},
            "before": {"at": before_drag["at"], "size": before_drag["size"]},
            "moved": {"at": moved["at"], "size": moved["size"]},
            "resized": {"at": next(c for c in inspect()[1] if c["address"] == captured["address"])["at"],
                        "size": next(c for c in inspect()[1] if c["address"] == captured["address"])["size"]},
        }))

        # The four-square button lives next to the workspace indicator.
        inp.move(117, 30)
        inp.click()
        until(lambda: s.status()["activePanelId"] == "after-hours/ambient-instrument:spatial_overview",
              "Bar did not open overview")
        time.sleep(.55)
        capture(evidence / "02-spatial-overview.png")
        order = [window for window in inspect()[1] if window["workspace"]["id"] == ws_a]
        steps = next((index + 1 for index, window in enumerate(order)
                      if window["address"] == captured["address"]), None)
        check(steps is not None, "The captured client disappeared from the current workspace order")
        for _ in range(steps):
            inp.key(106)
        time.sleep(.32)
        capture(evidence / "03-window-selected.png")
        inp.key(28)  # Enter opens the selected window and dismisses.
        until(lambda: not s.status()["panelOpen"] and read("activewindow").get("address") == captured["address"],
              "Keyboard did not open the selected window")
        check(not (s.root / "work/terminal-input.count").exists(), "A key reached the terminal")

        inp.move(117, 30)
        inp.click()
        until(lambda: s.status()["panelOpen"], "Overview did not reopen")
        time.sleep(.55)
        inp.key(103)  # Up selects the left monitor's workspace, empty at this point.
        time.sleep(.38)
        capture(evidence / "04-empty-workspace.png")
        inp.key(28)
        until(lambda: not s.status()["panelOpen"] and any(
            m["id"] == b["id"] and m["focused"] and m["activeWorkspace"]["id"] == ws_b for m in read("monitors")),
              "Workspace activation did not focus the second output")
        s.panel("spatial_overview")
        capture(evidence / "05-portrait-overview.png", "Review-B")
        inp.key(1)  # Escape cancels without changing the workspace.
        until(lambda: not s.status()["panelOpen"], "Escape did not dismiss")
        check(any(m["id"] == b["id"] and m["focused"] for m in read("monitors")), "Escape changed display")

        # Return to the reviewed two-window layout before using pointer
        # coordinates. Targets are rechecked after each motion.
        addr = captured["address"]
        kate = clients["org.kde.kate"]
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{kate["address"]}"}})', client=kate)
        until(lambda: len(inspect()[1]) == 2, "Fixture editor did not close")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')

        def click(x, y, target=None):
            inp.move(x, y)
            inp.click(client=target)
            time.sleep(.38)

        click(117, 30)
        until(lambda: s.status()["panelOpen"], "Overview did not reopen")
        click(700, 350, captured)
        click(938, 495, captured)
        capture(evidence / "06-move-destination.png")
        click(634, 522, captured)
        until(lambda: any(c["address"] == addr and c["monitor"] == b["id"] for c in inspect()[1]),
              "Overview did not move the selected window")
        inp.key(1)
        mutate("dispatch", f'hl.dsp.window.float({{window="address:{addr}",action="set"}})', client=captured)
        until(lambda: any(c["address"] == addr and c["floating"] and c["monitor"] == b["id"]
                          for c in inspect()[1]), "Window not floating on the other output")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-B"})')
        s.panel("spatial_overview")
        capture(evidence / "07-floating-portrait.png", "Review-B")
        inp.key(1)
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        click(117, 30)
        until(lambda: s.status()["panelOpen"], "Overview did not reopen for close")
        click(321, 218, captured)
        inp.key(106)
        time.sleep(.36)
        capture(evidence / "08-close-target.png")
        # The action row now exposes Close, Maximize and Minimize separately;
        # keep the pointer target aligned with the actual Close control.
        click(660, 493, captured)
        until(lambda: all(c["address"] != addr for c in inspect()[1]), "Overview did not close the selected window")
        check([c["class"] for c in inspect()[1]] == ["org.kde.dolphin"], "An unrelated window changed")
        capture(evidence / "09-after-close.png")
        print("PASS bar, keyboard selection and cancel, cross-output workspace focus, portrait, move and exact close")
        (evidence / "outputs.json").write_text(json.dumps(specs))
    finally:
        s.stop()


if __name__ == "__main__":
    main()
