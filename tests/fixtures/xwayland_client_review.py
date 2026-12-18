"""Exercise a real synthetic GTK/X11 client only on nested Xwayland."""
from pathlib import Path
import os
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def noctalia_layer_levels(output):
    layers = inspect()[2].get(output, {})
    result = {}
    for level, items in layers.get("levels", {}).items():
        for item in items:
            if item.get("namespace") in ("noctalia-dock", "noctalia-bar-viaduct"):
                result[item["namespace"]] = int(level)
    check(set(result) == {"noctalia-dock", "noctalia-bar-viaduct"},
          f"Expected dock and bar layers on {output}, got {result}")
    return result


def main():
    runtime, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime, repo=Path(os.environ["AH_REVIEW_REPO"]))
    keys = Input(input_tool)
    session.start("--theme", "viaduct", "--super-launcher")
    client_process = None
    try:
        client_process = launch("gtkx11")
        until(lambda: next((c for c in inspect()[1]
                            if c.get("title") == "After Hours synthetic XWayland"), None),
              "Verified XWayland GTK client did not map")
        client = next(c for c in inspect()[1] if c.get("title") == "After Hours synthetic XWayland")
        check(client.get("xwayland") is True, "Synthetic GTK client did not use XWayland")
        monitor = next(m for m in inspect()[0] if m["id"] == client["monitor"])
        print(f"Verified XWayland client geometry: {client['at']} {client['size']} on {monitor['name']}")
        capture(evidence / "xwayland-client-before.png", output=monitor["name"])
        marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "xwayland-clicked"
        keys.move(int(client["at"][0] - monitor["x"] + client["size"][0] / 2),
                  int(client["at"][1] - monitor["y"] + client["size"][1] * .90),
                  output=monitor["name"])
        keys.click(client=client)
        until(marker.exists, "Synthetic XWayland button did not receive a pointer click")
        mutate("dispatch", f'hl.dsp.focus({{window="address:{client["address"]}"}})', client=client)
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{client["address"]}",action="set"}})',
               client=client)
        until(lambda: next(c for c in inspect()[1] if c["address"] == client["address"])["fullscreen"] == 2,
              "XWayland client did not enter true fullscreen")
        before_layers = noctalia_layer_levels(monitor["name"])
        before_reserved = next(m["reserved"] for m in inspect()[0] if m["name"] == monitor["name"])
        keys.key(125)
        until(lambda: session.status().get("activePanelId") == "launcher",
              "Super did not reveal the launcher over XWayland fullscreen")
        check(next(c for c in inspect()[1] if c["address"] == client["address"])["fullscreen"] == 2,
              "Launcher cleared XWayland true fullscreen")
        until(lambda: noctalia_layer_levels(monitor["name"]) ==
              {"noctalia-dock": 3, "noctalia-bar-viaduct": 3},
              "Launcher did not promote the dock and bar over XWayland fullscreen")
        check(next(m["reserved"] for m in inspect()[0] if m["name"] == monitor["name"]) == before_reserved,
              "Launcher reveal changed XWayland fullscreen reserved space")
        time.sleep(.45)
        capture(evidence / "xwayland-fullscreen-launcher.png", output=monitor["name"])
        keys.key(1)
        until(lambda: not session.status()["panelOpen"], "Escape did not close the launcher")
        until(lambda: read("activewindow").get("address") == client["address"],
              "Escape did not return focus to the XWayland client")
        check(next(c for c in inspect()[1] if c["address"] == client["address"])["fullscreen"] == 2,
              "Closing launcher cleared XWayland true fullscreen")
        until(lambda: noctalia_layer_levels(monitor["name"]) == before_layers,
              "Escape did not restore the exact dock/bar layers")
        check(next(m["reserved"] for m in inspect()[0] if m["name"] == monitor["name"]) == before_reserved,
              "Closing launcher changed XWayland reserved space")
        def layer_signature():
            layers = inspect()[2]
            return sorted((name, level, layer["namespace"])
                          for name, display in layers.items()
                          for level, items in display["levels"].items()
                          for layer in items)
        layers_before_overview = layer_signature()

        # Overview must retain a real fullscreen XWayland client in its model
        # and remove its input layer cleanly when dismissed.
        session.panel("spatial_overview")
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:spatial_overview",
              "Overview did not open over fullscreen XWayland")
        check(next(c for c in inspect()[1] if c["address"] == client["address"])["fullscreen"] == 2,
              "Opening Overview cleared XWayland true fullscreen")
        capture(evidence / "xwayland-fullscreen-overview.png", output=monitor["name"])
        keys.key(1)
        until(lambda: not session.status()["panelOpen"], "Escape did not close Overview")
        until(lambda: read("activewindow").get("address") == client["address"],
              "Overview did not return focus to XWayland")
        check(layer_signature() == layers_before_overview,
              "Overview left a layer surface behind after Escape")

        # The same client must remain clickable while fullscreen. Clear the
        # prior marker and verify the actual Wayland-to-X11 pointer path again.
        marker.unlink()
        client = next(c for c in inspect()[1] if c["address"] == client["address"])
        monitor = next(m for m in inspect()[0] if m["id"] == client["monitor"])
        # The synthetic GTK button is laid out at the bottom of its fullscreen
        # surface; true fullscreen geometry includes the reserved bar/dock
        # work area differently from a normal toplevel.
        output_width = monitor["width"] // int(monitor["scale"])
        output_height = monitor["height"] // int(monitor["scale"])
        keys.move(output_width // 2, int(output_height * .94), output=monitor["name"])
        keys.click(client=client)
        until(marker.exists, "Fullscreen XWayland client did not receive a pointer click")
        mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{client["address"]}",action="unset"}})',
               client=client)
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{client["address"]}"}})', client=client)
        until(lambda: all(c["address"] != client["address"] for c in inspect()[1]),
              "Synthetic XWayland client did not close")
        client_process.wait(timeout=5)
        print("PASS verified XWayland peer, fullscreen and Overview layers, Super/Escape, focus return, and clicks")
    finally:
        if client_process and client_process.poll() is None:
            client_process.terminate()
            client_process.wait(timeout=5)
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
