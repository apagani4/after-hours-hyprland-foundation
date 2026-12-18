"""Synthetic GTK client forced onto the verified nested X11 listener."""
from pathlib import Path
import os
import re
import sys

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, Gtk


root = Path(os.environ["AH_REVIEW_RUNTIME"]).resolve()
if not root.is_relative_to(Path("/tmp")) or not root.name.startswith("ah-review."):
    raise SystemExit("Unsafe XWayland review marker root")

title = sys.argv[1] if len(sys.argv) > 1 else "After Hours synthetic XWayland"
marker_stem = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")
window = Gtk.Window(title=title)
window.set_wmclass("SyntheticX11", "SyntheticX11")
window.set_default_size(700, 420)
window.connect("destroy", Gtk.main_quit)


def mark_body_click(*_):
    (root / f"{marker_stem}-body-clicked").touch(mode=0o600)
    return False


window.add_events(Gdk.EventMask.BUTTON_PRESS_MASK)
window.connect("button-press-event", mark_body_click)
box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
box.set_border_width(0)
top_button = Gtk.Button(label="Synthetic client top-edge input target")
top_button.set_size_request(-1, 54)
top_button.connect("clicked", lambda *_: (root / f"{marker_stem}-top-clicked").touch(mode=0o600))
button = Gtk.Button(label="Synthetic XWayland click target")
button.set_size_request(280, 54)
button.set_vexpand(True)
button.connect("clicked", lambda *_: (root / f"{marker_stem}-body-clicked").touch(mode=0o600))
row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
row.set_halign(Gtk.Align.CENTER)
row.set_valign(Gtk.Align.CENTER)
row.pack_start(button, False, False, 0)
box.pack_start(top_button, False, True, 0)
box.pack_start(Gtk.Label(label="Synthetic fullscreen focus review"), False, False, 0)
box.pack_start(row, True, True, 0)
window.add(box)
window.show_all()
Gtk.main()
