"""Synthetic GTK client forced onto the verified nested X11 listener."""
from pathlib import Path
import os

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gtk


root = Path(os.environ["AH_REVIEW_RUNTIME"]).resolve()
if not root.is_relative_to(Path("/tmp")) or not root.name.startswith("ah-review."):
    raise SystemExit("Unsafe XWayland review marker root")

window = Gtk.Window(title="After Hours synthetic XWayland")
window.set_wmclass("SyntheticX11", "SyntheticX11")
window.set_default_size(700, 420)
window.connect("destroy", Gtk.main_quit)
box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18)
box.set_border_width(28)
box.pack_start(Gtk.Label(label="Synthetic fullscreen focus review"), True, True, 0)
button = Gtk.Button(label="Synthetic XWayland click target")
button.connect("clicked", lambda *_: (root / "xwayland-clicked").touch(mode=0o600))
box.pack_start(button, False, False, 0)
window.add(box)
window.show_all()
Gtk.main()
