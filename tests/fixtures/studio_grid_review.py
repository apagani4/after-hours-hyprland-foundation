"""Review STUDIO transactions and the default grid on an isolated output."""
from io import BytesIO
import locale
import os
import re
import subprocess as sp
import sys
import time
from pathlib import Path

from PIL import Image, ImageChops

from review_audio import Audio
from review import Input, capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, tool, folder, theme, width, height = sys.argv[1:]
    width, height = int(width), int(height)
    evidence = Path(folder)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((width, height, 1, 0, 0, 0))
    locale.setlocale(locale.LC_TIME, "es_ES.utf8")
    os.environ["LC_TIME"] = "es_ES.utf8"
    prepare()
    session = Session(runtime)
    pointer = Input(tool)
    audio = Audio()
    player = None

    def shot(name):
        time.sleep(.45)
        capture(evidence / (name + ".png"))

    def click(x, y):
        # Re-read native placement before every action. Reference offsets
        # are local to the measured layer including its chrome.
        _, _, layers = inspect()
        panel, = [item for level in layers["Review-A"]["levels"].values()
                  for item in level if item["namespace"] == "noctalia-panel"]
        check((panel["w"], panel["h"]) == (766, 580) and
              str(session.status()["activePanelId"]).endswith(":theme_picker_panel"),
              f"Unexpected STUDIO geometry: {panel}")
        pointer.move(panel["x"] + x, panel["y"] + y)
        # Select hover transitions affect pixels without changing the guarded geometry.
        pointer.click(allow_hover_redraw=True)
        time.sleep(.25)

    def dock():
        return tuple(session.msg("config-get", "dock." + key).strip("'\"")
                     for key in ("position", "auto_hide", "smart_auto_hide"))

    media_x, media_y = width // 8 + 320, height // 5

    def media_pixels():
        inspect()
        png = sp.check_output(["grim", "-g", f"{media_x},{media_y} 304x130", "-"], timeout=5)
        return Image.open(BytesIO(png)).convert("RGB")

    def media_changed(before):
        bounds = ImageChops.difference(media_pixels(), before).getbbox()
        return bounds is not None and bounds[2] - bounds[0] > 80 and bounds[3] - bounds[1] > 60

    try:
        audio.start()
        audio.wp("set-volume", "@DEFAULT_AUDIO_SINK@", "0.42")
        session.start("--theme", theme, "--mode", "ambient")
        session.msg("config-set", "shell.lang", '"es"')
        mutate("eval", "hl.config({animations={enabled=true},decoration={blur={enabled=true}}})")
        session.msg("config-set", "shell.animation.enabled", "true")
        check(session.msg("config-get", "widget.media.hide_when_no_media").strip("'\"").lower() == "true"
              and session.msg("config-get", "widget.media.hide_when_idle").strip("'\"").lower() == "true",
              "The native media bar is not configured to hide without active playback")
        order = session.msg("config-get", "desktop_widgets.widget_order")
        check(re.findall(r"[\w]+", order) == ["grid_clock", f"{theme}_calendar", "after_hours_scene_0"],
              f"Unexpected native widget seed: {order}")

        def geometry(widget):
            return tuple(float(session.msg("config-get", f"desktop_widgets.widget.{widget}.{key}").strip("'\""))
                         for key in ("cx", "cy", "box_width", "box_height"))

        clock_x, clock_y, clock_w, clock_h = geometry("grid_clock")
        scene_x, scene_y, scene_w, scene_h = geometry("after_hours_scene_0")
        check((clock_w, scene_w, clock_h, scene_h) == (304, 304, 112, 130)
              and scene_x - clock_x == 320 and clock_y - clock_h / 2 == scene_y - scene_h / 2,
              "Clock and Ambient Instrument must share the first row's top edge")
        shot("desktop-empty")
        idle = media_pixels()
        player = sp.Popen([sys.executable, "tests/fixtures/mpris_demo_publisher.py",
                           "--title", "Tránsito nocturno"])
        until(lambda: media_changed(idle), "Ambient Instrument did not appear during playback")
        shot("desktop-mpris")
        session.msg("config-set", "shell.animation.enabled", "false")
        check(str(session.panel("theme_picker_panel")).endswith(":theme_picker_panel"), "STUDIO did not open")
        shot("studio-appearance")
        click(95, 205)
        shot("studio-widgets")
        click(95, 163)
        shot("studio-dock")
        base = dock()
        check(base == ("bottom", "false", "false"), f"Unexpected base dock {base}")
        def draft_dock():
            click(620, 317)
            pointer.key(108)
            pointer.key(28)
            click(620, 376)
            pointer.key(108)
            pointer.key(108)
            pointer.key(28)

        draft_dock()
        click(545, 518)
        check(dock() == base, "Discard changed native Settings")
        draft_dock()
        check(dock() == base, "Editing a draft wrote directly to Settings")
        shot("studio-dock-draft")
        click(646, 518)
        until(lambda: dock() == ("left", "false", "true"), "Apply did not set left and smart")
        shot("studio-dock-applied")
        click(112, 518)
        until(lambda: dock() == base, "Undo did not restore the native dock")
        shot("studio-dock-undone")
        pointer.key(1)
        until(lambda: not session.status()["panelOpen"], "STUDIO did not close")
        mutate("eval", "hl.config({animations={enabled=false},decoration={blur={enabled=false}}})")
        session.msg("config-set", "shell.animation.enabled", "false")
        shot("desktop-mpris-no-effects")
        player.terminate()
        player.wait(timeout=5)
        player = None
        until(lambda: not media_changed(idle), "Ambient Instrument remained after MPRIS exited")
        shot("desktop-no-mpris")
        media_bar = Image.open(evidence / "desktop-mpris.png").convert("RGB")
        quiet_bar = Image.open(evidence / "desktop-no-mpris.png").convert("RGB")
        icon_region = (width // 2 + 15, 0, min(width, width // 2 + 75), 58)
        check(ImageChops.difference(media_bar.crop(icon_region), quiet_bar.crop(icon_region)).getbbox() is not None,
              "The native media group beside the clock did not react to MPRIS ending")
        launch("kitty", "Terminal sintética")
        until(lambda: len(inspect()[1]) == 1, "Synthetic terminal missing")
        launch("firefox")
        until(lambda: len(inspect()[1]) == 2, "Synthetic browser missing")
        shot("desktop-tiled-no-effects")
        mutate("eval", "hl.config({animations={enabled=true},decoration={blur={enabled=true}}})")
        session.msg("config-set", "shell.animation.enabled", "true")
        shot("desktop-tiled-material")
        mutate("eval", "hl.config({animations={enabled=false},decoration={blur={enabled=false}}})")
        session.msg("config-set", "shell.animation.enabled", "false")
        session.msg("config-set", 'plugin_settings."after-hours/ambient-instrument".overview_layout', '"desktop_strip"')
        session.panel("spatial_overview")
        until(lambda: str(session.status().get("activePanelId", "")).endswith(":spatial_overview"),
              "Desktop Overview did not open")
        shot("overview-desktop-strip")
        pointer.key(1)
        until(lambda: not session.status()["panelOpen"], "Desktop Overview did not close")
        mutate("eval", "hl.config({animations={enabled=true},decoration={blur={enabled=true}}})")
        session.msg("config-set", "shell.animation.enabled", "true")
        client = next(item for item in inspect()[1] if item["class"] == "firefox")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{client["address"]}",action="set"}})',
               client=client)
        until(lambda: any(item["address"] == client["address"] and item["fullscreen"] == 2
                          for item in inspect()[1]), "Synthetic client is not in true fullscreen")
        shot("desktop-fullscreen")
        print(f"PASS native grid, draft, left/smart Apply, Undo, matched material, tiled Overview and fullscreen {theme}/{width}x{height}")
    finally:
        if player is not None:
            player.terminate()
            player.wait(timeout=5)
        try:
            if session.process is not None and session.process.poll() is None:
                session.stop()
        finally:
            audio.close()


if __name__ == "__main__":
    main()
