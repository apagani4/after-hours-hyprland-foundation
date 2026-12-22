#!/usr/bin/env python3
"""Publish a small, local MPRIS player for manual shell/widget tests.

This is deliberately a test fixture, not a media daemon. It exposes fixed
demonstration metadata, accepts only a local artwork path, and never fetches
network resources or touches a user's player configuration.
"""

from __future__ import annotations

import argparse
import pathlib
import signal
import sys
from typing import Any

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib


BUS_NAME = "org.mpris.MediaPlayer2.after_hours_demo"
OBJECT_PATH = "/org/mpris/MediaPlayer2"
TRACK_PATH = "/org/mpris/MediaPlayer2/Track/1"


def dbus_value(value: Any) -> Any:
    if isinstance(value, dict):
        return dbus.Dictionary(
            {str(key): dbus_value(item) for key, item in value.items()},
            signature="sv",
        )
    if isinstance(value, bool):
        return dbus.Boolean(value)
    if isinstance(value, float):
        return dbus.Double(value)
    if isinstance(value, int):
        return dbus.Int64(value)
    return value


class DemoPlayer(dbus.service.Object):
    def __init__(self, bus: dbus.Bus, art_url: str | None, args: argparse.Namespace) -> None:
        super().__init__(bus, OBJECT_PATH)
        self.art_url = art_url or ""
        self.status = "Playing"
        self.position = 0
        self.track_index = 0
        self.args = args
        self.tracks = [
            (args.title or "Night Transit", "After Hours Demo", "A controlled MPRIS rehearsal"),
            ("Warm Signal — an extended radio session from the station on the northern coast",
             "After Hours Demo", "A second track for change events"),
        ]

    @property
    def track(self) -> tuple[str, str, str]:
        return self.tracks[self.track_index]

    def metadata(self) -> dict[str, Any]:
        title, artist, album = self.track
        result: dict[str, Any] = {
            "mpris:trackid": dbus.ObjectPath(TRACK_PATH + str(self.track_index)),
            "xesam:title": dbus.String(title),
            "xesam:artist": dbus.Array([dbus.String(artist)], signature="s"),
            "xesam:album": dbus.String(album),
        }
        if not self.args.unknown_length:
            result["mpris:length"] = dbus.Int64(214_000_000)
        if self.args.incomplete:
            result.pop("xesam:title")
            result.pop("xesam:artist")
            result.pop("xesam:album")
        if self.art_url:
            result["mpris:artUrl"] = dbus.String(self.art_url)
        return dbus.Dictionary(result, signature="sv")

    def emit(self, changed: dict[str, Any]) -> None:
        self.PropertiesChanged(
            "org.mpris.MediaPlayer2.Player",
            {key: dbus_value(value) for key, value in changed.items()},
            [],
        )

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="ss", out_signature="v")
    def Get(self, interface: str, name: str) -> Any:
        return self.GetAll(interface)[name]

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface: str) -> dict[str, Any]:
        if interface == "org.mpris.MediaPlayer2":
            return dbus.Dictionary({
                "CanQuit": dbus.Boolean(False),
                "CanRaise": dbus.Boolean(False),
                "HasTrackList": dbus.Boolean(False),
                "Identity": dbus.String(self.args.identity),
                "DesktopEntry": dbus.String("after-hours-demo"),
                "SupportedUriSchemes": dbus.Array([], signature="s"),
                "SupportedMimeTypes": dbus.Array([], signature="s"),
            }, signature="sv")
        if interface == "org.mpris.MediaPlayer2.Player":
            return dbus.Dictionary({
                "PlaybackStatus": dbus.String(self.status),
                "LoopStatus": dbus.String("None"),
                "Rate": dbus.Double(1.0),
                "Shuffle": dbus.Boolean(False),
                "Metadata": self.metadata(),
                "Volume": dbus.Double(1.0),
                "Position": dbus.Int64(self.position),
                "MinimumRate": dbus.Double(1.0),
                "MaximumRate": dbus.Double(1.0),
                "CanGoNext": dbus.Boolean(not self.args.read_only),
                "CanGoPrevious": dbus.Boolean(not self.args.read_only),
                "CanPlay": dbus.Boolean(not self.args.read_only),
                "CanPause": dbus.Boolean(not self.args.read_only),
                "CanSeek": dbus.Boolean(not self.args.read_only and not self.args.unknown_length),
                "CanControl": dbus.Boolean(not self.args.read_only),
            }, signature="sv")
        raise dbus.exceptions.DBusException("org.freedesktop.DBus.Error.UnknownInterface")

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="ssv")
    def Set(self, interface: str, name: str, value: Any) -> None:
        if interface != "org.mpris.MediaPlayer2.Player":
            raise dbus.exceptions.DBusException("org.freedesktop.DBus.Error.PropertyReadOnly")
        if name == "Volume":
            self.emit({"Volume": float(value)})
            return
        if name == "LoopStatus":
            self.emit({"LoopStatus": str(value)})
            return
        raise dbus.exceptions.DBusException("org.freedesktop.DBus.Error.PropertyReadOnly")

    @dbus.service.signal("org.freedesktop.DBus.Properties", signature="sa{sv}as")
    def PropertiesChanged(self, interface: str, changed: dict[str, Any], invalidated: list[str]) -> None:
        pass

    @dbus.service.method("org.mpris.MediaPlayer2.Player")
    def Next(self) -> None:
        self.track_index = (self.track_index + 1) % len(self.tracks)
        self.position = 0
        self.emit({"Metadata": self.metadata(), "Position": self.position})

    @dbus.service.method("org.mpris.MediaPlayer2.Player")
    def Previous(self) -> None:
        self.track_index = (self.track_index - 1) % len(self.tracks)
        self.position = 0
        self.emit({"Metadata": self.metadata(), "Position": self.position})

    @dbus.service.method("org.mpris.MediaPlayer2.Player")
    def Play(self) -> None:
        self.status = "Playing"
        self.emit({"PlaybackStatus": self.status})

    @dbus.service.method("org.mpris.MediaPlayer2.Player")
    def Pause(self) -> None:
        self.status = "Paused"
        self.emit({"PlaybackStatus": self.status})

    @dbus.service.method("org.mpris.MediaPlayer2.Player")
    def PlayPause(self) -> None:
        self.status = "Paused" if self.status == "Playing" else "Playing"
        self.emit({"PlaybackStatus": self.status})

    @dbus.service.method("org.mpris.MediaPlayer2.Player")
    def Stop(self) -> None:
        self.status = "Stopped"
        self.position = 0
        self.emit({"PlaybackStatus": self.status, "Position": self.position})

    @dbus.service.method("org.mpris.MediaPlayer2.Player", in_signature="x")
    def Seek(self, offset: int) -> None:
        self.position = max(0, min(214_000_000, self.position + int(offset)))
        self.emit({"Position": self.position})

    @dbus.service.method("org.mpris.MediaPlayer2.Player", in_signature="ox")
    def SetPosition(self, track_id: dbus.ObjectPath, position: int) -> None:
        if str(track_id) == TRACK_PATH + str(self.track_index):
            self.position = max(0, min(214_000_000, int(position)))
            self.emit({"Position": self.position})

    @dbus.service.method("org.mpris.MediaPlayer2")
    def Raise(self) -> None:
        return None

    @dbus.service.method("org.mpris.MediaPlayer2")
    def Quit(self) -> None:
        loop.quit()


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--art", type=pathlib.Path, help="optional local artwork file")
    parser.add_argument("--title", default=None, help="synthetic first-track title")
    parser.add_argument("--identity", default="After Hours Demo Player")
    parser.add_argument("--secondary", action="store_true")
    parser.add_argument("--read-only", action="store_true")
    parser.add_argument("--unknown-length", action="store_true")
    parser.add_argument("--incomplete", action="store_true")
    return parser.parse_args()


DBusGMainLoop(set_as_default=True)
args = parse_args()
if args.art and not args.art.is_file():
    raise SystemExit(f"artwork does not exist: {args.art}")

bus = dbus.SessionBus()
name = dbus.service.BusName(BUS_NAME + ("_second" if args.secondary else ""), bus)
art_url = args.art.resolve().as_uri() if args.art else None
player = DemoPlayer(bus, art_url, args)
loop = GLib.MainLoop()
signal.signal(signal.SIGTERM, lambda *_: loop.quit())
signal.signal(signal.SIGINT, lambda *_: loop.quit())
print("MPRIS demo publisher ready", flush=True)

def tick() -> bool:
    if player.status == "Playing":
        player.position += 500_000
    return True

GLib.timeout_add(500, tick)
loop.run()
