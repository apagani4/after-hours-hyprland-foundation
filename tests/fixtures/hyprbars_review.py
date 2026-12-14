"""Review the pinned Hyprbars build only inside nested Hyprland.

The plugin is deliberately not part of After Hours' release. This fixture
keeps its compilation and optional pointer check reproducible without ever
touching the personal compositor.
"""
import json
from pathlib import Path
import subprocess as sp
import sys
import time

from nested_session import verify
from review import Input, capture, check, inspect, outputs
from review_apps import launch, prepare
from spatial_review import until


def command(*args):
    verify()
    result = sp.run(["hyprctl", *args], text=True, capture_output=True, timeout=5)
    check(result.returncode == 0, result.stderr or result.stdout)
    return result.stdout.strip()


def lua(code):
    check(command("eval", code) == "ok", "Hyprland rejected Lua configuration")


def main():
    plugin, evidence, *input_tools = sys.argv[1:]
    plugin = Path(plugin).resolve(strict=True)
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    verify()
    check(command("plugin", "load", str(plugin)) == "ok", "Hyprbars did not load")
    lua(
        'hl.config({ plugin = { hyprbars = { enabled = true, bar_height = 26, '
        'bar_title_enabled = true, bar_text_size = 11, bar_text_font = "Sans", '
        'bar_part_of_window = true, bar_precedence_over_border = true, '
        'bar_buttons_alignment = "right", bar_button_padding = 4 } } })'
    )
    lua(
        'hl.plugin.hyprbars.add_button({ bg_color = "rgba(3d6b73ff)", '
        'fg_color = "rgba(f7efe3ff)", size = 10, icon = "□", '
        'action = "hyprctl dispatch \'hl.dsp.window.fullscreen({ mode = \\\"maximized\\\", action = \\\"toggle\\\" })\'" })'
    )
    lua(
        'hl.plugin.hyprbars.add_button({ bg_color = "rgba(a94c46ff)", '
        'fg_color = "rgba(f7efe3ff)", size = 10, icon = "×", '
        'action = "hyprctl dispatch \'hl.dsp.window.close()\'" })'
    )
    process = launch("alacritty", "After Hours controls")
    try:
        until(lambda: len(inspect()[1]) == 1, "Synthetic client did not map")
        monitors, clients, _ = inspect()
        client = clients[0]
        check(client["initialClass"] == "Alacritty", "Unexpected test client identity")
        monitor = next(m for m in monitors if m["id"] == client["monitor"])
        decorations = command("decorations", "address:" + client["address"])
        check("Hyprbar" in decorations, "Hyprbars decoration was not attached")
        (evidence / "client.json").write_text(json.dumps(client, indent=2))
        (evidence / "decorations.txt").write_text(decorations + "\n")
        capture(evidence / "01-hyprbars-controls.png", monitor["name"])

        if input_tools:
            check(len(input_tools) == 1, "Expected one isolated input tool")
            keys = Input(input_tools[0])
            # The close button is the second button from the right. Its
            # center is derived from the verified client geometry and the
            # pinned fixture's 26px bar, never from a personal coordinate.
            x, y = client["at"]
            width = client["size"][0]
            keys.move(x - monitor["x"] + width - 26, y - monitor["y"] - 13, monitor["name"])
            keys.click(client=client)
            until(lambda: not any(c["address"] == client["address"] for c in inspect()[1]),
                  "Hyprbars close button did not close the verified client")
            capture(evidence / "02-after-close.png", monitor["name"])
            print("PASS pinned Hyprbars loaded, decorated and closed the synthetic client")
        else:
            print("PASS pinned Hyprbars loaded and decorated the synthetic client; pointer check not requested")
    finally:
        command("plugin", "unload", str(plugin))
        if process.poll() is None:
            process.terminate()
        process.wait(timeout=5)


if __name__ == "__main__":
    main()
