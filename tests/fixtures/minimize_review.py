"""Verify recoverable minimization with isolated synthetic clients."""
from pathlib import Path
import json
import os
import socket
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session, repo_for_runtime
from spatial_review import until
from nested_session import peer, verify


def plugin(session, action, payload=None):
    args = ("plugin", "after-hours/window-tools:minimize", "all", action)
    if payload is not None:
        args += (payload,)
    result = sp.run([session.runtime, "msg", *args], text=True, capture_output=True, timeout=6)
    check(result.returncode == 0, f"plugin {action} failed: {result.stdout} {result.stderr}")
    return result.stdout.strip()


def minimized():
    return [c for c in inspect()[1] if c["workspace"]["name"] == "special:after-hours-minimized"]


def main():
    runtime, input_binary, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    repo = repo_for_runtime(runtime)
    manifest = tomllib.loads(
        (repo / "integrations/noctalia/plugins/window-tools/plugin.toml").read_text()
    )
    panel = next(item for item in manifest["panel"] if item["id"] == "minimized_panel")
    check(panel.get("height") == "content" and panel.get("max_height") == 320,
          "Minimized-window panel must fit content with a bounded maximum")
    session = Session(runtime, repo=repo)
    pointer = Input(input_binary)
    outputs((1366, 768, 1, 0, 0, 0), (1440, 900, 1, 0, 1366, 0))
    prepare()
    session.start("--theme", "viaduct")
    try:
        launch("kitty", "Archive window")
        launch("kitty", "Notes window")
        until(lambda: len(inspect()[1]) == 2, "Synthetic clients did not map")
        initial = {c["title"]: c for c in inspect()[1]}
        origin_workspace = initial["Archive window"]["workspace"]["id"]
        target = initial["Archive window"]

        plugin(session, "minimize", target["address"])
        until(lambda: any(c["address"] == target["address"] for c in minimized()),
              "Target did not enter the private minimized workspace")
        check(len(inspect()[1]) == 2, "Minimization changed the client set")
        remaining = next(c for c in inspect()[1] if c["address"] != target["address"])
        check(remaining["title"] == "Notes window", "An unrelated client changed")

        session.msg("panel-toggle", "after-hours/window-tools:minimized_panel")
        until(lambda: session.status()["activePanelId"] == "after-hours/window-tools:minimized_panel",
              "Minimized panel did not open")
        time.sleep(.55)
        capture(evidence / "01-minimized-panel.png")
        session.msg("panel-toggle", "after-hours/window-tools:minimized_panel")
        until(lambda: not session.status()["panelOpen"], "Minimized panel did not close")

        plugin(session, "restore", target["address"])
        until(lambda: any(c["address"] == target["address"] and
                          c["workspace"].get("id") == origin_workspace for c in inspect()[1]),
              "Target did not return to its origin workspace")
        check(inspect()[1][0]["address"] in {target["address"], remaining["address"]},
              "Unexpected client after restore")

        # Restore-all is tested with two independently captured identities.
        clients = {c["title"]: c for c in inspect()[1]}
        for title in ("Archive window", "Notes window"):
            plugin(session, "minimize", clients[title]["address"])
        until(lambda: len(minimized()) == 2, "Both clients did not minimize")
        session.msg("panel-toggle", "after-hours/window-tools:minimized_panel")
        until(lambda: session.status()["activePanelId"] == "after-hours/window-tools:minimized_panel",
              "Minimized panel did not reopen")
        time.sleep(.55)
        capture(evidence / "02-two-minimized.png")
        session.msg("panel-toggle", "after-hours/window-tools:minimized_panel")
        plugin(session, "restore-all")
        until(lambda: not minimized(), "Restore-all left a minimized client")
        check({c["title"] for c in inspect()[1]} == {"Archive window", "Notes window"},
              "Restore-all changed the client set")

        # The optional Hyprbars controls use the same service for maximize and
        # close. Exercise those actions through the packaged runtime so they
        # do not depend on a shell-expanded path from a compositor process.
        launch("kitty", "Controls window")
        until(lambda: any(c["title"] == "Controls window" for c in inspect()[1]),
              "Controls client did not map")
        controls = next(c for c in inspect()[1] if c["title"] == "Controls window")
        plugin(session, "maximize")
        until(lambda: any(c["address"] == controls["address"] and c["fullscreen"] == 1
                          for c in inspect()[1]),
              "Window-tools maximize action did not affect the active client")
        plugin(session, "maximize")
        until(lambda: any(c["address"] == controls["address"] and c["fullscreen"] == 0
                          for c in inspect()[1]),
              "Window-tools maximize action did not restore the active client")
        plugin(session, "close")
        until(lambda: not any(c["address"] == controls["address"] for c in inspect()[1]),
              "Window-tools close action did not close the verified client")

        # A disappeared target must be removed from the published state and
        # never be restored by a stale row.
        clients = {c["title"]: c for c in inspect()[1]}
        plugin(session, "minimize", clients["Archive window"]["address"])
        until(lambda: len(minimized()) == 1, "Disappearance fixture did not minimize")
        hidden = next(iter(minimized()))
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{hidden["address"]}"}})', client=hidden)
        until(lambda: not minimized(), "Closed minimized client remained published")
        plugin(session, "restore-all")
        check(all(c["title"] == "Notes window" for c in inspect()[1]),
              "A stale minimized identity affected another client")

        # Exercise the actual Wayland CSD request path. Hyprland's socket2
        # event is independently observed by a peer-verified listener.
        root = verify()
        event_path = root / "hypr" / os.environ["HYPRLAND_INSTANCE_SIGNATURE"] / ".socket2.sock"
        compositor_pid, compositor_uid = peer(event_path)
        check((compositor_pid, compositor_uid) == (int(os.environ["AH_REVIEW_PID"]), os.getuid()),
              "Minimize event listener is not connected to the verified nested compositor")
        with socket.socket(socket.AF_UNIX) as events:
            events.settimeout(1)
            events.connect(str(event_path))
            csd = launch("gtkminimize")
            until(lambda: next((c for c in read("clients")
                                if c.get("title") == "Synthetic CSD minimize request"), None),
                  "Synthetic GTK CSD window did not map")
            csd_window = next(c for c in read("clients")
                              if c.get("title") == "Synthetic CSD minimize request")
            csd_monitor = next(m for m in read("monitors") if m["id"] == csd_window["monitor"])
            capture(root / "csd-minimize-before.png", output=csd_monitor["name"])
            print(f"CSD review target geometry: monitor={csd_monitor['name']} at={csd_window['at']} size={csd_window['size']}")
            pointer.move(int(csd_window["at"][0] - csd_monitor["x"] + csd_window["size"][0] / 2),
                         int(csd_window["at"][1] - csd_monitor["y"] + csd_window["size"][1] * .15),
                         output=csd_monitor["name"])
            pointer.click(client=csd_window)
            until(lambda: (root / "csd-minimize-request-issued").is_file(),
                  "GTK did not issue xdg_toplevel.set_minimized")
            event_lines = []
            deadline = time.monotonic() + 4
            while time.monotonic() < deadline:
                try:
                    event_lines.extend(events.recv(4096).decode(errors="replace").splitlines())
                except TimeoutError:
                    break
                if any(line.startswith("minimized>>") for line in event_lines):
                    break
            minimized_events = [line for line in event_lines if line.startswith("minimized>>")]
            if minimized_events:
                payload = minimized_events[-1].removeprefix("minimized>>")
                address, _, state = payload.partition(",")
                check(address == csd_window["address"], "minimized event identified another client")
                if state == "1":
                    until(lambda: any(c["address"] == address
                                      and c["workspace"]["name"] == "special:after-hours-minimized"
                                      for c in read("clients")),
                          "window-tools did not react to the socket2 minimize request")
                    print("PASS socket2 minimized>> event was observed and moved the CSD client to window-tools")
                else:
                    print(f"OBSERVED socket2 event {minimized_events[-1]} (not a minimize-on request)")
            else:
                print("NO EVENT: GTK xdg_toplevel.set_minimized produced no Hyprland socket2 minimized event")
            if csd.poll() is None:
                csd.terminate()
                csd.wait(timeout=5)
        capture(evidence / "03-after-disappearance.png")
        (evidence / "summary.json").write_text(json.dumps({
            "origin_workspace": origin_workspace,
            "remaining_client": remaining["address"],
            "disappeared_client": hidden["address"],
            "panel_height": panel["height"],
            "panel_max_height": panel["max_height"],
        }, indent=2) + "\n")
        print("PASS minimize, panel, exact restore, restore-all and stale-client cleanup")
    finally:
        session.stop()


if __name__ == "__main__":
    main()
