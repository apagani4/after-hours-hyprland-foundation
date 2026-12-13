"""Verify the on-demand native gallery with real, isolated Kitty clients."""
from pathlib import Path
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    s = Session(release)
    keys = Input(input_tool)
    a, b = outputs((1366, 768, 1, 0, 0, 0), (1920, 1080, 1.25, 1, -864, 0))
    prepare()
    s.start("--theme", "viaduct")
    evidence.mkdir(exist_ok=True)
    try:
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        for n, title in enumerate(("Print proofs", "Long title from the editorial archive for window gallery review"), 1):
            launch("kitty", title)
            until(lambda: len(inspect()[1]) == n, "Kitty did not map")
        one, two = inspect()[1]
        check(one["title"] == "Print proofs" and two["title"].startswith("Long title"), "Unexpected window order")

        def gallery():
            # The seeded dock has only the launcher and three pins.
            check(len(inspect()[1]) == 2, "Fixture geometry changed")
            keys.move(645, 718)
            keys.click()
            time.sleep(.65)

        gallery()
        capture(evidence / "01-gallery-actual-previews.png")
        keys.key(106)
        time.sleep(.36)
        capture(evidence / "02-gallery-keyboard-selection.png")
        keys.key(1)
        time.sleep(.36)
        check(not (s.root / "work/terminal-input.count").exists(), "Gallery let navigation keys reach the terminal")
        gallery()
        keys.key(28)
        until(lambda: read("activewindow").get("address") == one["address"], "Gallery did not activate first client")
        gallery()
        keys.move(904, 352)
        keys.click()
        time.sleep(.35)
        capture(evidence / "03-gallery-outside-click.png")

        gallery()
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{two["address"]}"}})', client=two)
        until(lambda: len(inspect()[1]) == 1, "Fixture window did not disappear")
        capture(evidence / "04-gallery-window-disappeared.png")
        keys.key(1)
        check(read("activewindow").get("address") == one["address"], "Focus was not returned")
        launch("kitty", "Review on the other output")
        until(lambda: len(inspect()[1]) == 2, "Second Kitty did not appear")
        clients = inspect()[1]
        other = next(c for c in clients if c["address"] != one["address"])
        mutate("dispatch", f'hl.dsp.window.move({{window="address:{other["address"]}",'
               f'workspace={b["activeWorkspace"]["id"]},follow=false}})', client=other)
        until(lambda: any(c["address"] == other["address"] and c["monitor"] == b["id"] for c in inspect()[1]),
              "Window did not reach other display")
        gallery()
        capture(evidence / "05-gallery-two-outputs.png")
        keys.key(1)
        print("PASS grouped dock, keyboard navigation, activation, dismissal, stale-window refresh and two outputs")
    finally:
        s.stop()


if __name__ == "__main__":
    main()
