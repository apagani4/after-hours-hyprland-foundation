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


def button_point(client, monitor, index):
    """Return the verified center of a right-aligned Hyprbars button.

    Hyprbars lays buttons from the right edge in declaration order. The
    geometry is derived from the fixture's actual client and its declared
    padding; it is never a personal-session coordinate.
    """
    bar_padding = 7
    button_padding = 4
    size = 10
    offset = bar_padding + index * (button_padding + size)
    x, y = client["at"]
    return (x - monitor["x"] + client["size"][0] - button_padding - size - offset + size / 2,
            y - monitor["y"] - 13)


def click_button(keys, client, monitor, index):
    x, y = button_point(client, monitor, index)
    keys.move(x, y, monitor["name"])
    keys.click(client=client)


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
    # Declaration order is right-to-left: maximize, minimize, close. The
    # minimize action deliberately targets only the isolated fixture's
    # private workspace. Production sessions use window-tools for origin
    # metadata and exact restore; this test proves the titlebar event path.
    lua(
        'hl.plugin.hyprbars.add_button({ bg_color = "rgba(3d6b73ff)", '
        'fg_color = "rgba(f7efe3ff)", size = 10, icon = "□", '
        'action = "hyprctl dispatch \'hl.dsp.window.fullscreen({ mode = \\\"maximized\\\", action = \\\"toggle\\\" })\'" })'
    )
    lua(
        'hl.plugin.hyprbars.add_button({ bg_color = "rgba(8a6f3dff)", '
        'fg_color = "rgba(f7efe3ff)", size = 10, icon = "_", '
        'action = "hyprctl dispatch movetoworkspacesilent special:after-hours-hyprbars-minimized" })'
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
            before_size = tuple(client["size"])
            click_button(keys, client, monitor, 0)
            until(lambda: any(c["address"] == client["address"] and
                              tuple(c["size"]) != before_size for c in inspect()[1]),
                  "Hyprbars maximize button did not change the verified client")
            capture(evidence / "02-after-maximize.png", monitor["name"])
            maximized = next(c for c in inspect()[1] if c["address"] == client["address"])
            click_button(keys, maximized, monitor, 0)
            until(lambda: any(c["address"] == client["address"] and
                              tuple(c["size"]) == before_size for c in inspect()[1]),
                  "Hyprbars maximize button did not restore the verified client")

            click_button(keys, client, monitor, 1)
            until(lambda: any(c["address"] == client["address"] and
                              c["workspace"]["name"] == "special:after-hours-hyprbars-minimized"
                              for c in inspect()[1]),
                  "Hyprbars minimize button did not hide the verified client")
            minimized = next(c for c in inspect()[1] if c["address"] == client["address"])
            mutate("eval", 'hl.dsp.window.move({window="address:' + minimized["address"] + '",workspace=1,follow=false})',
                   client=minimized)
            until(lambda: any(c["address"] == client["address"] and
                              c["workspace"].get("id") == 1 for c in inspect()[1]),
                  "The isolated minimized client did not return")

            restored = next(c for c in inspect()[1] if c["address"] == client["address"])
            click_button(keys, restored, monitor, 2)
            until(lambda: not any(c["address"] == client["address"] for c in inspect()[1]),
                  "Hyprbars close button did not close the verified client")
            capture(evidence / "03-after-close.png", monitor["name"])
            print("PASS pinned Hyprbars loaded, maximized/restored, minimized/restored and closed the synthetic client")
        else:
            print("PASS pinned Hyprbars loaded and decorated the synthetic client; pointer check not requested")
    finally:
        command("plugin", "unload", str(plugin))
        if process.poll() is None:
            process.terminate()
        process.wait(timeout=5)


if __name__ == "__main__":
    main()
