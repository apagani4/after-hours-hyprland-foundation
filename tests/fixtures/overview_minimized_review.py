"""Show a real minimized client in Overview and verify its recorded origin."""
import json
import os
from pathlib import Path
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    pointer = Input(input_binary)
    session = Session(runtime, repo=Path(os.environ["AH_REVIEW_REPO"]))
    session.start("--theme", "viaduct", "--mode", "everyday")
    try:
        session.msg("config-set", 'plugin_settings."after-hours/ambient-instrument".overview_layout',
                    '"desktop_strip"')
        launch("kitty", "Overview origin window")
        launch("kitty", "Overview remaining window")
        until(lambda: len(inspect()[1]) == 2, "Synthetic Overview clients did not map")
        target = next(client for client in inspect()[1] if client["title"] == "Overview origin window")
        origin = target["workspace"]["name"]
        identity = f'identity {target["address"]} {target["pid"]}'
        session.msg("plugin", "after-hours/window-tools:minimize", "all", "minimize", identity)
        until(lambda: next(client for client in inspect()[1] if client["address"] == target["address"])
              ["workspace"]["name"] == "special:after-hours-minimized",
              "Target did not move to the real minimized workspace")
        session.panel("spatial_overview")
        time.sleep(1.5)
        capture(evidence / "overview-minimized.png")
        origin_path = (session.state / "state/noctalia/plugins/data/after-hours/window-tools/origins.json")
        origins = json.loads(origin_path.read_text())
        record = origins[target["address"]]
        check(record["pid"] == target["pid"] and record["workspaceName"] == origin,
              "Window-tools did not retain the origin tied to PID/address")
        print(f"Overview minimized target: address={target['address']} pid={target['pid']} "
              f"origin={record['workspaceName']}; client-count={len(inspect()[1])}")
        # At 1366x768 the centered Overview card places its first Restore
        # button at this measured location. Input.move rechecks output and
        # cursor geometry before each pointer click.
        pointer.move(1056, 235)
        pointer.click(client=next(c for c in inspect()[1]
                                  if c["address"] == target["address"]))
        until(lambda: next(client for client in inspect()[1] if client["address"] == target["address"])
              ["workspace"]["name"] == origin, "The minimized target did not return to its origin")
        session.msg("panel-toggle", "after-hours/ambient-instrument:spatial_overview")
        until(lambda: not session.status()["panelOpen"], "Overview did not close after restore")
        check(any(client["address"] == target["address"] and client["pid"] == target["pid"]
                  for client in inspect()[1]), "Restoration did not preserve the original client identity")
        for client in list(inspect()[1]):
            mutate("dispatch", f'hl.dsp.window.close({{window="address:{client["address"]}"}})', client=client)
        until(lambda: not inspect()[1], "Synthetic Overview clients did not close")
        print("PASS Overview minimized snapshot and PID/address-verified restore")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
