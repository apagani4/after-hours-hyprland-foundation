"""Wayland CSD client that sends xdg_toplevel.set_minimized via Gtk.Window.iconify."""
import gi
import os
from pathlib import Path

gi.require_version("Gtk", "3.0")
from gi.repository import Gio, Gtk


def main():
    app = Gtk.Application(application_id="org.afterhours.review.minimize",
                          flags=Gio.ApplicationFlags.NON_UNIQUE)

    def activate(application):
        window = Gtk.ApplicationWindow(application=application)
        window.set_title("Synthetic CSD minimize request")
        window.set_default_size(520, 300)
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18)
        box.set_margin_top(32)
        box.set_margin_bottom(32)
        box.set_margin_start(32)
        box.set_margin_end(32)
        box.pack_start(Gtk.Label(label="Synthetic Wayland set_minimized request"), False, False, 0)
        button = Gtk.Button(label="− Minimize window")
        def request_minimize(*_):
            marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "csd-minimize-request-issued"
            marker.write_text("gtk.Window.iconify -> xdg_toplevel.set_minimized\n")
            window.iconify()
        button.connect("clicked", request_minimize)
        box.pack_start(button, False, False, 0)
        window.add(box)
        window.show_all()

    app.connect("activate", activate)
    raise SystemExit(app.run([]))


if __name__ == "__main__":
    main()
