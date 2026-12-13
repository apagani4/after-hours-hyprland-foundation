"""Verify the on-demand native gallery with real, isolated Kitty clients."""
import csv
from pathlib import Path
import sys
import time

from measure_beta import FIELDS, repeat
from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    release, input_tool, evidence, *options = sys.argv[1:]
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
            check(all(client["class"] == "kitty" for client in inspect()[1]), "Fixture dock changed")
            keys.move(645, 718)
            keys.click()
            time.sleep(.65)

        if options:
            check(len(options) == 1 and options[0] in ("closed_before", "open", "closed_after"),
                  "Provide one gallery measurement phase")
            phase = options[0]
            if phase != "closed_before":
                gallery()
            if phase == "closed_after":
                keys.key(1)
            with (evidence / "metrics.csv").open("x", newline="", buffering=1) as file:
                writer = csv.writer(file)
                writer.writerow(FIELDS)
                repeat(s, "release-10", "gallery_" + phase, writer)
            return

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
        for n in range(3, 8):
            launch("kitty", f"Editorial window {n}")
            until(lambda: len(inspect()[1]) == n, "Paged gallery client did not map")
        # A page shows at most three thumbnails. Starting from the first
        # window, four steps must select an item from a different page.
        gallery()
        capture(evidence / "06-gallery-first-page.png")
        for _ in range(4):
            keys.key(106)
        time.sleep(.65)
        capture(evidence / "07-gallery-next-page.png")
        keys.key(28)
        until(lambda: read("activewindow").get("title", "").startswith("Editorial window"),
              "The paged selection did not activate an editorial client")
        # Cancel right after opening, before waiting for a full capture queue.
        for _ in range(3):
            keys.move(645, 718)
            keys.click()
            keys.key(1)
            time.sleep(.24)
        check(not (s.root / "work/terminal-input.count").exists(), "Paged keyboard input leaked")
        print("PASS grouped dock, keyboard, stale-window refresh, two outputs, pagination and early cancellation")
    finally:
        s.stop()


if __name__ == "__main__":
    main()
