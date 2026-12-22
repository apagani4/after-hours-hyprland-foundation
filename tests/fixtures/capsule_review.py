"""Exercise the icon capsule against verified synthetic clients."""
from pathlib import Path
import sys
import time

from overview_layout_review import press_super_tab
from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def capture_capsule(session, path):
    check(session.status()["activePanelId"].endswith(":quick_switcher"),
          "Expected the quick switcher before capturing")
    capture(path)
    check(session.status()["activePanelId"].endswith(":quick_switcher"),
          "The quick switcher closed during capture")


def main():
    runtime, tool, evidence, theme, scenario = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    specs = [(1366, 768, 1, 0, 0, 0)]
    if scenario == "wide":
        specs = [(1920, 1080, 1, 0, 0, 0)]
    if scenario == "dual":
        specs = [(1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0)]
    outputs(*specs)
    prepare()
    s = Session(runtime)
    pointer = Input(tool)
    s.start("--theme", theme)
    try:
        s.msg("config-set", "shell.lang", '"es"')
        s.msg("config-set", "shell.animation.enabled", "false")
        s.msg("config-set", "shell.panel.transparency_mode", '"solid"')
        s.msg("config-set", "shell.panel.shadow", "false")
        launch("kitty", "Terminal de prueba")
        until(lambda: len(inspect()[1]) == 1, "Terminal missing")
        launch("firefox")
        until(lambda: len(inspect()[1]) == 2, "Browser missing")
        launch("kitty", "Juego sintético sin icono", "--unknown-review-class")
        until(lambda: len(inspect()[1]) == 3, "Unknown client missing")
        check(any(c["class"] == "after-hours-synthetic-unknown-game" for c in inspect()[1]),
              "Unknown class was not applied")
        if scenario == "dual":
            for index in range(9):
                monitor = "Review-A" if index % 2 else "Review-B"
                mutate("dispatch", f'hl.dsp.focus({{monitor="{monitor}"}})')
                launch("kitty", f"Ventana sintética {index + 4}")
                until(lambda: len(inspect()[1]) == index + 4, "Additional client missing")
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        ranked = sorted(inspect()[1], key=lambda c: (c["focusHistoryID"], c["address"]))
        press_super_tab(pointer)
        until(lambda: str(s.status()["activePanelId"]).endswith(":quick_switcher"), "Capsule did not open")
        time.sleep(.65)
        capture_capsule(s, evidence / "capsule.png")
        if scenario == "dual":
            pointer.key(10)  # 9 selects the first window on page two.
            time.sleep(.25)
            capture_capsule(s, evidence / "page-two.png")
            for _ in range(3):
                pointer.key(106)
            time.sleep(.8)
            capture_capsule(s, evidence / "page-two-last.png")
            pointer.key(10)
            pointer.key(28)
            until(lambda: read("activewindow").get("address") == ranked[8]["address"], "Page two focus mismatch")
        else:
            pointer.key(15)
            pointer.keys("d42", "d15", "u15", "u42")
            pointer.key(106)
            pointer.key(105)
            pointer.key(3)  # 2
            pointer.key(28)
            until(lambda: read("activewindow").get("address") == ranked[1]["address"], "Exact numeric focus mismatch")
        press_super_tab(pointer)
        until(lambda: s.status()["panelOpen"], "Capsule did not reopen")
        pointer.key(53)  # /
        pointer.keys("d44", "u44", "d44", "u44")  # zz
        time.sleep(.3)
        capture_capsule(s, evidence / "search-empty.png")
        pointer.key(14)
        pointer.key(14)
        pointer.keys("d33", "u33", "d23", "u23", "d19", "u19", "d18", "u18")
        time.sleep(.25)
        capture_capsule(s, evidence / "search-fire.png")
        pointer.key(1)
        until(lambda: not s.status()["panelOpen"], "Escape did not dismiss capsule")
        if theme == "dusk" and scenario == "normal":
            press_super_tab(pointer)
            until(lambda: s.status()["panelOpen"], "Capsule did not reopen for the pointer")
            time.sleep(.4)
            selected = min(inspect()[1], key=lambda c: c["focusHistoryID"])
            pointer.move(627, 457)
            pointer.click(client=selected, allow_hover_redraw=True)
            until(lambda: any(c["address"] == selected["address"]
                              and c["workspace"]["name"] == "special:after-hours-minimized"
                              for c in inspect()[1]), "Minimize did not move the selected client")
            if not s.status()["panelOpen"]:
                press_super_tab(pointer)
                until(lambda: s.status()["panelOpen"], "Capsule did not reopen after minimizing")
            time.sleep(.4)
            current = min((c for c in inspect()[1] if c["workspace"]["name"] != "special:after-hours-minimized"),
                          key=lambda c: c["focusHistoryID"])
            pointer.move(718, 457)
            pointer.click(client=current, allow_hover_redraw=True)
            until(lambda: all(c["address"] != current["address"] for c in inspect()[1]),
                  "Close did not remove the selected synthetic client")
        print(f"PASS icon capsule {theme}/{scenario}, focus, paging where applicable, search, Escape")
    finally:
        s.stop()


if __name__ == "__main__":
    main()
