"""Exercise the Overview workspace + and special:magic tray in a nested session."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    exe, input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    session = Session(exe, repo=Path(os.environ["AH_REVIEW_REPO"]))
    pointer = Input(input_binary)
    specs = [(1366, 768, 1, 0, 0, 0), (1920, 1080, 1.25, 1, -864, 0)]
    review_a, review_b = outputs(*specs)
    prepare()
    processes = []
    session.start("--theme", "viaduct")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.msg("config-set", 'plugin_settings."after-hours/ambient-instrument".overview_layout', '"desktop_strip"')
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        processes.append(launch("kitty", "Overview synthetic terminal"))
        until(lambda: len(inspect()[1]) == 1, "Synthetic Kitty did not map")
        processes.append(launch("dolphin"))
        until(lambda: len(inspect()[1]) == 2, "Synthetic Dolphin did not map")
        clients = {client["class"]: client for client in inspect()[1]}
        check(all(client["monitor"] == review_a["id"] for client in clients.values()),
              f"Synthetic applications were not kept on Review-A: {inspect()[1]}")

        pointer.move(117, 30, "Review-A")
        pointer.click()
        until(lambda: session.status()["activePanelId"] == "after-hours/ambient-instrument:spatial_overview",
              "The Overview bar control did not open the panel")
        time.sleep(.5)
        pointer.move(1300, 700, "Review-A")
        capture(evidence / "overview-plus-before.png")

        before_ids = {item["id"] for item in read("workspaces") if isinstance(item.get("id"), int)}
        # This coordinate was measured from the freshly captured native-size
        # Overview and points to the + button above Review-A's workspace cards.
        pointer.move(1088, 330, "Review-A")
        pointer.click(allow_hover_redraw=True)
        until(lambda: not session.status()["panelOpen"], "The + button did not dismiss Overview after its action")
        after_workspaces = read("workspaces")
        after_ids = {item["id"] for item in after_workspaces if isinstance(item.get("id"), int)}
        added = after_ids - before_ids
        check(len(added) == 1, f"The + button did not create exactly one workspace: {after_workspaces}")
        new_id = next(iter(added))
        check(any(monitor["name"] == "Review-A" and monitor["focused"]
                  and monitor["activeWorkspace"]["id"] == new_id for monitor in read("monitors")),
              f"The new workspace was not focused on Review-A: {read('monitors')}")

        target = next(client for client in inspect()[1] if client["class"] == "org.kde.dolphin")
        mutate("eval", f'local w=hl.get_window("address:{target["address"]}"); '
               f'assert(w and w.mapped and w.pid=={target["pid"]},"Synthetic window changed"); '
               f'hl.dispatch(hl.dsp.window.move({{window="address:{target["address"]}",'
               'workspace="special:magic",follow=false}))', client=target)
        until(lambda: any(client["address"] == target["address"]
                          and client["workspace"]["name"] == "special:magic" for client in inspect()[1]),
              "The synthetic client did not enter special:magic")
        magic = next(client for client in inspect()[1] if client["address"] == target["address"])
        special = next((workspace for workspace in read("workspaces")
                        if workspace["name"] == "special:magic"), None)
        check(special is not None, f"Hyprland did not expose special:magic: {read('workspaces')}")
        check(magic["workspace"].get("id") is None or isinstance(magic["workspace"].get("id"), int),
              f"Unexpected special workspace id: {magic['workspace']}")

        session.panel("spatial_overview")
        time.sleep(.6)
        pointer.move(1300, 700, "Review-A")
        capture(evidence / "overview-special-magic.png")
        result = {
            "outputs": specs,
            "new_workspace": new_id,
            "special_workspace": {"name": special["name"], "id": special.get("id")},
            "special_client": {"address": magic["address"], "pid": magic["pid"],
                               "class": magic["initialClass"]},
        }
        (evidence / "overview-results.json").write_text(json.dumps(result, indent=2) + "\n")
        print("PASS actual Overview + click and special:magic tray with nullable-id-safe client snapshot")
    finally:
        session.stop()
        for process in processes:
            if process.poll() is None:
                process.terminate()
        for process in processes:
            try:
                process.wait(timeout=4)
            except sp.TimeoutExpired:
                process.kill()
                process.wait(timeout=4)


if __name__ == "__main__":
    main()
