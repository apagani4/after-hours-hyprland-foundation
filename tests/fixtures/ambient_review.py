"""Verify the ambient music widget's compositions and idle visibility."""
from io import BytesIO
from pathlib import Path
import subprocess as sp
import sys
import time
import tomllib

from PIL import Image, ImageChops

from review import capture, check, inspect, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def main():
    release, evidence, *options = sys.argv[1:]
    paper = options == ["paper"]
    check(not options or paper, "Unexpected appearance")
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(release)
    # Viaduct's wide ambient seed is the composition under review: the
    # calendar anchors the left field and Ambient Instrument occupies the
    # adjacent plane only while a real MPRIS player is active.
    session.start("--theme", "viaduct", "--mode", "ambient")
    settings = tomllib.loads(session.settings.read_text())
    calendar = settings["desktop_widgets"]["widget"]["viaduct_calendar"]
    check(calendar["box_width"] == 260.0 and calendar["box_height"] == 298.0,
          "Ambient seed did not use the compact calendar geometry")

    def scene():
        inspect()
        png = sp.check_output(["grim", "-g", "190,115 650x246", "-"], timeout=5)
        return Image.open(BytesIO(png)).convert("RGB")

    def changed(before):
        bounds = ImageChops.difference(scene(), before).getbbox()
        return bounds is not None and bounds[2] - bounds[0] > 80 and bounds[3] - bounds[1] > 60

    player = None
    try:
        if paper:
            session.msg("theme-mode-set", "light")
            session.msg("color-scheme-set", "custom", "Paper")
            session.msg("wallpaper-set", "Review-A", str(session.repo /
                        "assets/backgrounds/noctalia-creative/paper-left.svg"))
        # A transparent layer can stay mapped even when the widget is hidden.
        # Compare the output, not the mere existence of that layer.
        time.sleep(1.0)
        idle = scene()
        capture(evidence / "01-idle.png")
        artwork = session.repo / "assets/backgrounds/noctalia-creative/ambient-instrument-night-transit.svg"
        inspect()
        player = sp.Popen([sys.executable, "tests/fixtures/mpris_demo_publisher.py", "--art", artwork,
                           "--title", "Nos infiltramos en una crónica nocturna junto al mar y sus estaciones"])
        until(lambda: changed(idle), "Ambient Instrument did not appear during playback")
        time.sleep(.65)
        capture(evidence / "02-expanded.png")
        expanded = scene()
        session.msg("config-set", "desktop_widgets.widget.after_hours_scene_0.settings.background", "true")
        until(lambda: changed(expanded), "Media surface setting did not restore the material")
        capture(evidence / "03-surface.png")
        surface = scene()
        session.msg("config-set", "desktop_widgets.widget.after_hours_scene_0.settings.background", "false")
        until(lambda: changed(surface), "Media surface setting did not remove the material")
        no_background = scene()
        session.msg("config-set", "desktop_widgets.widget.after_hours_scene_0.settings.compact_mode", "true")
        until(lambda: changed(no_background), "Compact setting did not change the composition")
        capture(evidence / "04-compact.png")
        player.terminate()
        player.wait(timeout=5)
        until(lambda: not changed(idle), "Widget stayed visible when the player left")
        print("PASS Ambient Instrument visibility, expanded and compact live render")
    finally:
        if player and player.poll() is None:
            player.terminate()
            player.wait(timeout=5)
        session.stop()


if __name__ == "__main__":
    main()
