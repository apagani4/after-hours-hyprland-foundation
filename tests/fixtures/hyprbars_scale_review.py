"""Check the optional pinned Hyprbars plugin on a fractional-scale output."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys

from nested_session import verify
from review import Input, capture, check, inspect, outputs
from review_apps import launch, prepare
from spatial_review import until
from hyprbars_review import button_point


def command(*args):
    verify()
    result = sp.run(["hyprctl", *args], text=True, capture_output=True, timeout=5)
    check(result.returncode == 0, result.stderr or result.stdout)
    return result.stdout.strip()


def lua(code):
    check(command("eval", code) == "ok", "Hyprland rejected the fractional-scale plugin setup")


def main():
    plugin, input_tool, evidence_path = sys.argv[1:]
    plugin = Path(plugin).resolve(strict=True)
    evidence = Path(evidence_path)
    evidence.mkdir(parents=True, exist_ok=True)
    prepare()
    verify()
    # Loading a Hyprland plugin triggers a config reload. Load it before
    # defining the virtual output so the fixture's Lua monitor dispatcher is
    # not replaced by the base config during plugin initialization.
    check(command("plugin", "load", str(plugin)) == "ok", "Pinned Hyprbars failed to load")
    monitor = outputs((1920, 1080, 1.25, 0, 0, 0))[0]
    check(monitor["name"] == "Review-A" and monitor["scale"] == 1.25,
          "Fractional-scale virtual output was not retained")
    check((round(monitor["width"] / monitor["scale"]),
           round(monitor["height"] / monitor["scale"])) == (1536, 864),
          "Fractional output did not expose the expected logical dimensions")

    marker = Path(os.environ["XDG_RUNTIME_DIR"]) / "hyprbars-scale-click"
    config = (
        'hl.config({plugin={hyprbars={enabled=true,bar_height=32,bar_title_enabled=true,'
        'bar_text_size=12,bar_text_font="Sans",bar_part_of_window=true,'
        'bar_precedence_over_border=true,bar_buttons_alignment="right",'
        'bar_button_padding=6,bar_padding=7,buttons_on_hover=false}}})'
    )
    lua(config)
    lua("hl.plugin.hyprbars.add_button({bg_color='rgb(ffcc55)',fg_color='rgb(1a1a1a)',"
        "size=17,icon='!',action=" + json.dumps("/usr/bin/touch " + str(marker)) + "})")

    client_process = launch("alacritty", "Hyprbars fractional-scale control")
    try:
        until(lambda: any(c["title"] == "Hyprbars fractional-scale control" for c in inspect()[1]),
              "Fractional-scale synthetic client did not map")
        client = next(c for c in inspect()[1] if c["title"] == "Hyprbars fractional-scale control")
        monitor = next(m for m in inspect()[0] if m["id"] == client["monitor"])
        check(monitor["name"] == "Review-A" and monitor["scale"] == 1.25,
              "Synthetic client left the fractional-scale output")
        check("Hyprbar" in command("decorations", "address:" + client["address"]),
              "Hyprbars decoration was not attached at fractional scale")
        (evidence / "geometry.json").write_text(json.dumps({
            "monitor": monitor,
            "client": {key: client[key] for key in ("address", "pid", "at", "size", "title")},
            "logical_size": [round(monitor["width"] / monitor["scale"]),
                             round(monitor["height"] / monitor["scale"])],
        }, indent=2) + "\n")
        capture(evidence / "hyprbars-fractional-scale.png", monitor["name"])

        keys = Input(input_tool)
        x, y = button_point(client, monitor, 0)
        keys.move(x, y, monitor["name"])
        live = next(c for c in inspect()[1] if c["address"] == client["address"])
        check(live["pid"] == client["pid"], "Target identity changed during fractional-scale hover")
        capture(evidence / "hyprbars-fractional-scale-hover.png", monitor["name"])
        keys.click(client=live)
        until(marker.exists, "Fractional-scale titlebar button did not dispatch its bounded test action")
        check(marker.read_text() == "", "Unexpected test marker contents")
        print("PASS pinned Hyprbars attaches and its guarded titlebar control dispatches at scale 1.25")
    finally:
        if client_process.poll() is None:
            client_process.terminate()
            client_process.wait(timeout=5)
        try:
            command("plugin", "unload", str(plugin))
        except Exception:
            pass
        marker.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
