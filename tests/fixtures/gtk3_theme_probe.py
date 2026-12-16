"""Tiny GTK 3 client used to verify a process-scoped theme in nested review."""
import json
import os
from pathlib import Path

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gio, GLib, Gtk


def main():
    app = Gtk.Application(application_id="org.afterhours.review.gtk3",
                          flags=Gio.ApplicationFlags.NON_UNIQUE)

    def activate(application):
        window = Gtk.ApplicationWindow(application=application)
        window.set_title("GTK 3 theme probe")
        window.set_default_size(460, 300)
        label = Gtk.Label(label="Scoped GTK appearance\nAfter Hours review client")
        label.set_margin_top(36)
        label.set_margin_bottom(36)
        label.set_margin_start(36)
        label.set_margin_end(36)
        window.add(label)
        window.show_all()

        def persist_effective_style():
            settings = Gtk.Settings.get_default()
            found, color = window.get_style_context().lookup_color("theme_bg_color")
            state = {
                "gtk_version": [Gtk.get_major_version(), Gtk.get_minor_version()],
                "theme_name": settings.get_property("gtk-theme-name"),
                "prefer_dark": settings.get_property("gtk-application-prefer-dark-theme"),
                "theme_bg_color_found": found,
                "theme_bg_rgba": ([color.red, color.green, color.blue, color.alpha]
                                  if found else None),
                "gtk_theme_environment": os.environ.get("GTK_THEME"),
            }
            path = Path(os.environ["AH_REVIEW_RUNTIME"]) / "state/gtk3-theme-state.json"
            path.write_text(json.dumps(state, indent=2) + "\n")
            return GLib.SOURCE_REMOVE

        GLib.timeout_add(350, persist_effective_style)

    app.connect("activate", activate)
    raise SystemExit(app.run([]))


if __name__ == "__main__":
    main()
