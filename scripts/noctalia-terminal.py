#!/usr/bin/env python3
"""Use native prompt and ANSI colors for a newly launched Kitty or Alacritty."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess as sp
import sys

ANSI = ("black", "red", "green", "yellow", "blue", "magenta", "cyan", "white")


def palette_for(mode, selection, folder):
    if mode not in ("light", "dark") or not selection.startswith("custom "):
        return None
    name = selection.removeprefix("custom ")
    if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9 _-]{0,62}", name):
        return None
    file = (folder / (name + ".json")).resolve(strict=True)
    if file.parent != folder or file.stat().st_size > 65536:
        return None
    chosen = json.loads(file.read_text())[mode]
    return chosen["terminal"]


def styles(profile, name):
    def color(value):
        if not isinstance(value, str) or not re.fullmatch(r"#[a-fA-F0-9]{6}", value):
            raise ValueError("Invalid color")
        return value

    if name == "kitty":
        names = {"background": "background", "foreground": "foreground", "cursor": "cursor",
                 "cursor_text_color": "cursor_text", "selection_background": "selection_bg",
                 "selection_foreground": "selection_fg"}
        values = {key: color(profile[value]) for key, value in names.items()}
        for number, palette in enumerate(("normal", "bright")):
            for index, key in enumerate(ANSI):
                values[f"color{number * 8 + index}"] = color(profile[palette][key])
        return [token for key, v in values.items() for token in ("--override", f"{key}={v}")]
    values = {"primary.background": profile["background"], "primary.foreground": profile["foreground"],
              "cursor.cursor": profile["cursor"], "cursor.text": profile["cursor_text"],
              "selection.background": profile["selection_bg"], "selection.text": profile["selection_fg"]}
    for palette in ("normal", "bright"):
        for key in ANSI:
            values[f"{palette}.{key}"] = profile[palette][key]
    return [token for key, v in values.items() for token in ("--option", f'colors.{key}="{color(v)}"')]


def main(name):
    if name not in ("kitty", "alacritty"):
        return 2
    exe = shutil.which(name)
    if not exe:
        return 3
    config = os.environ.get("NOCTALIA_CONFIG_HOME")
    args = []
    if config:
        try:
            def message(action):
                return sp.check_output(["noctalia", "msg", action], text=True, timeout=3).strip()

            palette_dir = (Path(config) / "noctalia/palettes").resolve(strict=True)
            data = palette_for(message("theme-mode-get"), message("color-scheme-get"), palette_dir)
            if data:
                args = styles(data, name)
        except (ValueError, KeyError, TypeError, OSError, sp.SubprocessError):
            # An unknown scheme or missing palette should still open the terminal.
            pass
    sp.Popen([exe, *args], stdin=sp.DEVNULL, stdout=sp.DEVNULL, stderr=sp.DEVNULL)
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(2)
    sys.exit(main(sys.argv[1]))
