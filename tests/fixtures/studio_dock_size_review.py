"""Pointer-test and capture STUDIO's native dock icon size control."""
import json
from pathlib import Path
import sys
import time
import tomllib

from PIL import Image, ImageChops

from review import Input, capture, check, inspect, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def dock_reservations():
    monitors, _, layers = inspect()
    return {m["name"]: list(m["reserved"]) for m in monitors}, layers


def main():
    runtime, input_binary, evidence_root, *options = sys.argv[1:]
    theme = options[0] if options else "viaduct"
    if theme not in ("viaduct", "paper", "dusk"):
        raise RuntimeError("Unexpected theme")
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    pointer = Input(input_binary)
    session.start("--theme", theme)
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.msg("config-set", "shell.lang", '"es"')
        session.panel("theme_picker_panel")
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:theme_picker_panel", "STUDIO did not open")
        time.sleep(.35)
        capture(evidence / "studio-initial.png")
        before_size = int(session.msg("config-get", "dock.icon_size").strip("'\""))
        before_reserved, _ = dock_reservations()

        # Navigate to Bar and dock, then raise the pending value with the
        # visible + control. Exact coordinates are set from the screenshot
        # layout for this standard 1366x768 output.
        pointer.move(404, 272)
        pointer.click()
        time.sleep(.25)
        capture(evidence / "studio-dock-layout.png")
        pointer.move(1006, 346)
        pointer.click()
        time.sleep(.25)
        pending = int(session.msg("config-get", "dock.icon_size").strip("'\""))
        check(pending == before_size, "Changing dock size applied before the explicit Apply action")
        capture(evidence / "studio-dock-draft.png")

        # The Apply button is in the persistent footer. Click it after taking
        # a fresh hover snapshot; this fixture intentionally tests pointer
        # geometry rather than calling the panel IPC shortcut.
        pointer.move(958, 614)
        pointer.click()
        until(lambda: int(session.msg("config-get", "dock.icon_size").strip("'\"")) != before_size,
              "STUDIO did not apply dock.icon_size through native Settings")
        applied_size = int(session.msg("config-get", "dock.icon_size").strip("'\""))
        time.sleep(.45)
        capture(evidence / "studio-dock-applied.png")
        after_reserved, _ = dock_reservations()
        check(set(after_reserved) == set(before_reserved), "An output disappeared after applying dock size")
        for name, reserved in after_reserved.items():
            check(len(reserved) == 4 and len(before_reserved[name]) == 4
                  and reserved[:3] == before_reserved[name][:3]
                  and reserved[3] > 0 and before_reserved[name][3] > 0,
                  f"Everyday bar/dock reservations were lost or shifted unexpectedly on {name}: "
                  f"{before_reserved[name]} → {reserved}")

        # Exercise the resized dock without a covering panel. Keep both
        # clients synthetic and open only their native dock gallery.
        pointer.key(1)
        until(lambda: not session.status().get("panelOpen"), "Escape did not close STUDIO")
        launch("kitty", "Dock gallery first")
        launch("kitty", "Dock gallery second")
        until(lambda: len(inspect()[1]) == 2, "Dock gallery clients did not map")
        capture(evidence / "dock-no-hover.png")
        pointer.move(647, 720)
        time.sleep(1.15)
        capture(evidence / "studio-dock-tooltip.png")
        no_hover = Image.open(evidence / "dock-no-hover.png").convert("RGB")
        hovered = Image.open(evidence / "studio-dock-tooltip.png").convert("RGB")
        check(ImageChops.difference(no_hover.crop((580, 600, 730, 710)),
                                    hovered.crop((580, 600, 730, 710))).getbbox() is not None,
              "Dock hover did not produce visible tooltip or hover state after resizing")
        pointer.click()
        time.sleep(.4)
        capture(evidence / "studio-dock-gallery.png")
        gallery = Image.open(evidence / "studio-dock-gallery.png").convert("RGB")
        check(ImageChops.difference(hovered, gallery).getbbox() is not None,
              "Dock click did not present a visible gallery after resizing")
        pointer.key(1)
        check(applied_size == before_size + 4,
              f"Expected one + step from {before_size}, got {applied_size}")
        result = {
            "before_icon_size": before_size,
            "applied_icon_size": applied_size,
            "reserved_before": before_reserved,
            "reserved_after": after_reserved,
            "gallery_opened_after_resize": True,
        }
        (evidence / "dock-size-result.json").write_text(json.dumps(result, indent=2) + "\n")
        print(f"PASS pointer Draft/Apply dock.icon_size {before_size}→{applied_size}; "
              "bar reservation preserved, dock reservation retained; resized dock tooltip/gallery route inspected")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
