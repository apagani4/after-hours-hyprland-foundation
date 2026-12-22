"""Nested graphical review helpers. Coordinates are output-local logical pixels."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess as sp
import time

from nested_session import verify


def check(ok, why):
    if not ok:
        raise RuntimeError(why)


def read(name):
    verify()
    return json.loads(sp.check_output(["hyprctl", "-j", name], timeout=4))


def check_client(pid):
    # The compositor socket has already been verified as the private nested
    # server, so identify only the mapped process itself; never inspect procfs
    # process environments while checking a client.
    proc = Path("/proc") / str(pid)
    check(proc.stat().st_uid == os.getuid(), "Unexpected client owner")
    before = (proc / "stat").read_text().rsplit(")", 1)[1].split()[19]
    executable = Path(os.readlink(proc / "exe")).name
    argv = (proc / "cmdline").read_bytes()
    after = (proc / "stat").read_text().rsplit(")", 1)[1].split()[19]
    check(before == after and executable and argv,
          f"Unstable or unidentified client process {pid}")


def dimensions(output):
    w, h = output["width"], output["height"]
    if output["transform"] % 2:
        w, h = h, w
    return round(w / output["scale"]), round(h / output["scale"])


def inspect():
    monitors = read("monitors")
    check(monitors and all(re.fullmatch(r"WAYLAND-\d+|Review-[A-Z]", m["name"]) and
                           min(dimensions(m)) > 0 for m in monitors), "Unexpected output")
    clients = read("clients")
    for c in clients:
        check_client(c["pid"])
        check(re.fullmatch(r"0x[0-9a-f]+", c["address"]) and c["mapped"] and
              len(c["at"]) == 2 and min(c["size"]) > 0 and
              any(m["id"] == c["monitor"] for m in monitors), "Unstable client geometry")
    layers = read("layers")
    for display in layers.values():
        for level in display["levels"].values():
            for layer in level:
                if layer.get("pid", 0) > 0:
                    check_client(layer["pid"])
    return monitors, clients, layers


def identity(client):
    return client["address"], client["pid"], client["initialClass"]


def mutate(*args, client=None):
    _, clients, _ = inspect()
    if client:
        check(sum(identity(c) == identity(client) for c in clients) == 1, "Stale window target")
    verify()
    result = sp.check_output(["hyprctl", *args], text=True, timeout=4).strip()
    check(result == "ok", result)


def outputs(*specs):
    """Provide (physical width, height, scale, transform, x, y) per output."""
    monitors, clients, layers = inspect()
    check(not clients and len(monitors) == 1 and monitors[0]["name"].startswith("WAYLAND-")
          and 0 < len(specs) <= 8, "Set up displays before starting clients")
    for i, (w, h, scale, transform, x, y) in enumerate(specs):
        name = "Review-" + chr(65 + i)
        check(all(isinstance(n, int) for n in (w, h, transform, x, y)) and
              320 <= w <= 8192 and 320 <= h <= 8192 and transform in range(8)
              and 0.5 <= float(scale) <= 4, "Invalid virtual monitor")
        mutate("output", "create", "headless", name)
        mutate("eval", f'hl.monitor({{output="{name}",mode="{w}x{h}@60",'
               f'position="{x}x{y}",scale={float(scale)},transform={transform}}})')
    mutate("eval", 'hl.monitor({output="' + monitors[0]["name"] + '",disabled=true})')
    time.sleep(.28)
    monitors = sorted(inspect()[0], key=lambda m: m["name"])
    actual = [(m["width"], m["height"], m["scale"], m["transform"], m["x"], m["y"]) for m in monitors]
    check(actual == list(specs), f"Requested {specs}, got {actual}")
    return monitors


def capture(path, output="Review-A"):
    monitors, _, _ = inspect()
    check(any(m["name"] == output for m in monitors), "Output disappeared")
    m = next(m for m in monitors if m["name"] == output)
    pixels = sp.check_output(["grim", "-s", str(m["scale"]), "-o", output, "-"], timeout=8)
    with Path(path).open("xb") as target:
        target.write(pixels)


def signature():
    monitors, clients, layers = inspect()
    return ([(m["name"], m["x"], m["y"], dimensions(m), m["scale"], m["transform"],
              m["reserved"], m["focused"], m["activeWorkspace"]["id"]) for m in monitors],
            [(identity(c), c["at"], c["size"], (c.get("workspace") or {}).get("id"), c["fullscreen"],
              c["focusHistoryID"]) for c in clients], layers, read("cursorpos"))


class Input:
    def __init__(self, tool):
        self.tool = Path(tool).resolve(strict=True)
        self.point = None
        self.pointer_geometry = None

    def send(self, *args):
        inspect()
        sp.run([self.tool, *map(str, args)], check=True, timeout=4)

    def key(self, keycode):
        self.point = None
        check(isinstance(keycode, int) and 0 < keycode < 256, "Expected evdev keycode")
        self.send(keycode)

    def keys(self, *actions):
        """Send a bounded virtual keyboard sequence to the verified child compositor."""
        self.point = None
        check(1 <= len(actions) <= 22 and all(
            isinstance(action, str) and len(action) > 1 and action[0] in "duw"
            and action[1:].isdigit() for action in actions), "Invalid nested key sequence")
        self.send("keys", *actions)

    def move(self, x, y, output="Review-A"):
        self.point = None
        self.pointer_geometry = None
        monitors = inspect()[0]
        dest = next(m for m in monitors if m["name"] == output)
        w, h = dimensions(dest)
        check(0 <= x < w and 0 <= y < h, "Outside output")
        ox, oy = min(m["x"] for m in monitors), min(m["y"] for m in monitors)
        tw = max(m["x"] + dimensions(m)[0] for m in monitors) - ox
        th = max(m["y"] + dimensions(m)[1] for m in monitors) - oy
        tx, ty = dest["x"] + x, dest["y"] + y
        self.send(tx - ox, ty - oy, tw, th)
        time.sleep(.32)
        state = signature()
        pos = state[-1]
        check(abs(pos["x"] - tx) <= 1 and abs(pos["y"] - ty) <= 1, "Cursor did not reach target")
        self.point = state, self.region(pos)
        self.pointer_geometry = (tx - ox, ty - oy, tw, th)

    @staticmethod
    def region(pos):
        verify()
        box = f'{pos["x"] - 10},{pos["y"] - 10} 21x21'
        pixels = sp.check_output(["grim", "-t", "ppm", "-g", box, "-"], timeout=4)
        return hashlib.sha256(pixels).digest()

    def click(self, button="left", client=None, allow_hover_redraw=False):
        check(self.point and button in ("left", "right"), "Move to a fresh target before each click")
        state, target = self.point
        geometry = self.pointer_geometry
        self.point = None
        self.pointer_geometry = None
        current = signature()
        changed = [name for name, old, new in zip(
            ("monitors", "clients", "layers", "cursor"), state, current
        ) if old != new]
        check(not changed, "Target state changed after hover: " + ", ".join(changed))
        if not allow_hover_redraw:
            check(self.region(current[-1]) == target, "Target pixels changed after hover")
        if client:
            check(any(identity(c) == identity(client) for c in inspect()[1]), "Window disappeared")
        check(button == "left", "Only guarded left-click is supported by this fixture")
        check(geometry is not None, "Missing checked pointer geometry")
        self.send("click", *geometry)

    def drag(self, button, start_x, start_y, end_x, end_y, client, output="Review-A"):
        check(button in ("left", "right"), "Only left or right window drags are supported")
        self.move(start_x, start_y, output)
        state, target = self.point
        geometry = self.pointer_geometry
        self.point = None
        self.pointer_geometry = None
        monitors, clients, _ = inspect()
        check(signature() == state, "Window or output changed after drag hover")
        check(self.region(read("cursorpos")) == target, "Drag pointer target changed after hover")
        check(any(identity(item) == identity(client) for item in clients), "Window disappeared before drag")
        display = next(m for m in monitors if m["name"] == output)
        width, height = dimensions(display)
        check(0 <= end_x < width and 0 <= end_y < height, "Drag ended outside its output")
        ox, oy = min(m["x"] for m in monitors), min(m["y"] for m in monitors)
        start_abs = (display["x"] + start_x - ox, display["y"] + start_y - oy)
        end_abs = (display["x"] + end_x - ox, display["y"] + end_y - oy)
        check(geometry is not None, "Missing checked drag geometry")
        self.send("drag", button, *start_abs, geometry[2], geometry[3], *end_abs)

    def drag_region(self, button, start_x, start_y, end_x, end_y, output="Review-A"):
        """Drag within a nested surface without Super or a window dispatcher."""
        check(button in ("left", "right"), "Only left or right surface drags are supported")
        self.move(start_x, start_y, output)
        state, target = self.point
        geometry = self.pointer_geometry
        self.point = None
        self.pointer_geometry = None
        monitors = inspect()[0]
        check(signature() == state, "Surface state changed after drag hover")
        check(self.region(read("cursorpos")) == target, "Surface drag pointer target changed after hover")
        display = next(m for m in monitors if m["name"] == output)
        width, height = dimensions(display)
        check(0 <= end_x < width and 0 <= end_y < height, "Drag ended outside its output")
        ox, oy = min(m["x"] for m in monitors), min(m["y"] for m in monitors)
        tw = max(m["x"] + dimensions(m)[0] for m in monitors) - ox
        th = max(m["y"] + dimensions(m)[1] for m in monitors) - oy
        start_abs = (display["x"] + start_x - ox, display["y"] + start_y - oy)
        end_abs = (display["x"] + end_x - ox, display["y"] + end_y - oy)
        check(geometry is not None, "Missing checked surface drag geometry")
        self.send("region-drag", button, *start_abs, tw, th, *end_abs)

    def scroll(self, x, y, delta=120, output="Review-A"):
        """Send one bounded wheel event after checking current child geometry."""
        self.move(x, y, output)
        state, target = self.point
        geometry = self.pointer_geometry
        check(isinstance(delta, int) and -1200 <= delta <= 1200 and delta != 0,
              "Expected a bounded nonzero wheel delta")
        self.point = None
        self.pointer_geometry = None
        current = signature()
        check(state == current, "Scroll target state changed after hover")
        check(self.region(current[-1]) == target, "Scroll target pixels changed after hover")
        check(geometry is not None, "Missing checked scroll geometry")
        self.send("wheel", *geometry, delta)
