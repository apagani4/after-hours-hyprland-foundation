"""Serve only the color preference on the verified nested session bus."""
import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

from nested_session import verify

SETTINGS = "org.freedesktop.portal.Settings"
APPEARANCE = "org.freedesktop.appearance"


class Settings(dbus.service.Object):
    @dbus.service.method(SETTINGS, in_signature="ss", out_signature="v")
    def Read(self, namespace, key):
        if (namespace, key) != (APPEARANCE, "color-scheme"):
            raise dbus.exceptions.DBusException("Unknown setting")
        return dbus.UInt32(1, variant_level=2)

    @dbus.service.method(SETTINGS, in_signature="as", out_signature="a{sa{sv}}")
    def ReadAll(self, namespaces):
        if not namespaces or any(n in ("*", APPEARANCE, "org.freedesktop.*") for n in namespaces):
            return {APPEARANCE: {"color-scheme": dbus.UInt32(1)}}
        return {}


if __name__ == "__main__":
    verify()
    DBusGMainLoop(set_as_default=True)
    name = dbus.service.BusName("org.freedesktop.portal.Desktop", dbus.SessionBus(), do_not_queue=True)
    settings = Settings(name, "/org/freedesktop/portal/desktop")
    print("ready", flush=True)
    GLib.MainLoop().run()
