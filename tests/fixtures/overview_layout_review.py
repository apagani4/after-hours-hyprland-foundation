"""Exercise the three Overview layouts and native STUDIO preference in nested Hyprland."""
from pathlib import Path
import json
import subprocess as sp
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


SETTING = 'plugin_settings."after-hours/ambient-instrument".overview_layout'
LAYOUTS = ("lanes", "focus_strip", "storyboard")


def layout_value(session):
    return session.msg("config-get", SETTING).strip("'\" ")


def close_clients():
    for client in list(inspect()[1]):
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{client["address"]}"}})',
               client=client)
    until(lambda: not inspect()[1], "Synthetic Overview clients did not close")


def main():
    runtime, input_tool, evidence_root, topology = sys.argv[1:]
    evidence = Path(evidence_root) / topology
    evidence.mkdir(parents=True, exist_ok=True)
    if topology == "single":
        specs = [(1366, 768, 1, 0, 0, 0)]
    elif topology == "dual-negative":
        specs = [(1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0)]
    else:
        raise RuntimeError("Unknown synthetic topology")
    displays = outputs(*specs)
    prepare()
    session = Session(runtime)
    pointer = Input(input_tool)
    session.start("--theme", "dusk", "--mode", "everyday")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.msg("config-set", SETTING, '"lanes"')
        if topology == "single":
            launch("kitty", "Synthetic terminal · Overview")
            launch("dolphin")
            launch("firefox")
            until(lambda: len(inspect()[1]) == 3, "Three synthetic applications did not map")
            # Keep two active workspace cards on one display, using the
            # compositor's actual initial id rather than guessing it.
            base_workspace = inspect()[0][0]["activeWorkspace"]["id"]
            second_workspace = max(m["activeWorkspace"]["id"] for m in inspect()[0]) + 1
            mutate("dispatch", f'hl.dsp.focus({{workspace={second_workspace}}})')
            launch("kitty", "Synthetic second workspace")
            until(lambda: len(inspect()[1]) == 4, "Second synthetic workspace client did not map")
            check(any(c["workspace"]["id"] == base_workspace for c in inspect()[1])
                  and any(c["workspace"]["id"] == second_workspace for c in inspect()[1]),
                  "Synthetic clients did not occupy both workspace ids")
        else:
            check(len(displays) == 2 and displays[0]["x"] == -1920 and displays[1]["x"] == 0,
                  "Dual review output geometry is not the requested negative-origin pair")
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
            source_workspace = next(m["activeWorkspace"]["id"] for m in inspect()[0]
                                    if m["name"] == "Review-A")
            launch("kitty", "Synthetic negative-output client")
            until(lambda: any(c["monitor"] == displays[0]["id"] for c in inspect()[1]),
                  "The negative-origin synthetic client did not map on Review-A")
            destination_workspace = max(m["activeWorkspace"]["id"] for m in inspect()[0]) + 1
            mutate("eval", f'hl.dispatch(hl.dsp.focus({{monitor="Review-B"}})); '
                   f'hl.dispatch(hl.dsp.focus({{workspace={destination_workspace}}}))')
            launch("dolphin")
            until(lambda: any(c["monitor"] == displays[1]["id"] for c in inspect()[1]),
                  "The second synthetic client did not map on Review-B")
            check(any(c["workspace"]["id"] == source_workspace for c in inspect()[1])
                  and any(c["workspace"]["id"] == destination_workspace for c in inspect()[1]),
                  "Synthetic clients did not occupy distinct output workspaces")
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')

        # Capture each real layout against the same native settings snapshot.
        for layout in LAYOUTS:
            session.msg("config-set", SETTING, f'"{layout}"')
            check(layout_value(session) == layout, "The native Noctalia layout setting did not persist")
            session.panel("spatial_overview")
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:spatial_overview", "Overview did not open")
            time.sleep(.7)
            capture(evidence / f"overview-{layout}.png", "Review-A")
            overview_status = session.status()
            check(overview_status.get("activePanelId") ==
                  "after-hours/ambient-instrument:spatial_overview", "Overview closed during capture")
            if topology == "single" and layout == "lanes":
                target = next(c for c in inspect()[1] if c["title"] == "Synthetic terminal · Overview")
                pointer.move(360, 385)
                pointer.click()
                time.sleep(.3)
                check(session.status().get("activePanelId") ==
                      "after-hours/ambient-instrument:spatial_overview",
                      "Selecting a window closed Overview instead of marking it")
                capture(evidence / "overview-window-selected.png")
                pointer.key(28)
                until(lambda: not session.status().get("panelOpen")
                      and read("activewindow").get("address") == target["address"],
                      "Enter did not open the selected window from its source workspace")
            else:
                pointer.key(1)  # Escape, handled by Noctalia's exclusive panel.
                until(lambda: not session.status().get("panelOpen"), "Escape did not close Overview")

        # Pointer-edit the select in STUDIO, verify Draft leaves native Settings
        # unchanged, then Apply through the existing transactional panel path.
        if topology == "single":
            session.msg("config-set", SETTING, '"lanes"')
            session.panel("theme_picker_panel")
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:theme_picker_panel", "STUDIO did not open")
            time.sleep(.45)
            capture(evidence / "studio-overview-layout-initial.png")
            pointer.move(740, 278)
            pointer.click()
            time.sleep(.35)
            pointer.move(541, 447)
            pointer.click()
            time.sleep(.35)
            capture(evidence / "studio-overview-layout-options.png")
            pointer.key(108)  # Down selects Focus stage from the default Lanes entry.
            pointer.key(28)   # Enter commits the select's local Draft only.
            time.sleep(.35)
            check(layout_value(session) == "lanes", "Changing the selector applied before STUDIO Apply")
            capture(evidence / "studio-overview-layout-draft.png")
            pointer.move(850, 600)
            pointer.click()
            until(lambda: layout_value(session) == "focus_strip",
                  "STUDIO Apply did not persist the Overview layout to native Noctalia Settings")
            time.sleep(.45)
            if session.status().get("activePanelId") != "after-hours/ambient-instrument:theme_picker_panel":
                session.panel("theme_picker_panel")
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:theme_picker_panel", "STUDIO did not reopen after Apply")
            time.sleep(.35)
            pointer.move(740, 278)
            pointer.click()
            time.sleep(.3)
            capture(evidence / "studio-overview-layout-applied.png")
            pointer.move(550, 600)
            pointer.click()
            until(lambda: layout_value(session) == "lanes",
                  "STUDIO Undo did not restore the previous native Overview layout")
            if session.status().get("activePanelId") != "after-hours/ambient-instrument:theme_picker_panel":
                session.panel("theme_picker_panel")
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:theme_picker_panel", "STUDIO did not reopen after Undo")
            pointer.move(740, 278)
            pointer.click()
            time.sleep(.3)
            capture(evidence / "studio-overview-layout-undone.png")
            pointer.key(1)
            until(lambda: not session.status().get("panelOpen"), "Escape did not close STUDIO")

        if topology == "dual-negative":
            session.msg("config-set", SETTING, '"storyboard"')
            session.panel("spatial_overview")
            time.sleep(.7)
            capture(evidence / "overview-dnd-before.png", "Review-A")
            monitor_ids = {m["name"]: m["id"] for m in inspect()[0]}
            clients = inspect()[1]
            source = next(c for c in clients if c["monitor"] == monitor_ids["Review-A"])
            destination = next(c for c in clients if c["monitor"] == monitor_ids["Review-B"])
            check(source["workspace"]["id"] != destination["workspace"]["id"],
                  "Cross-output test requires distinct active workspaces")
            # Card source/target positions are output-local and are checked
            # again by the guarded nested surface drag helper before input.
            pointer.drag_region("left", 620, 545, 640, 670, output="Review-A")
            until(lambda: next(c for c in inspect()[1] if c["address"] == source["address"])
                  ["workspace"]["id"] == destination["workspace"]["id"],
                  "Overview drag did not move the synthetic window across outputs")
            check(next(c for c in inspect()[1] if c["address"] == source["address"])["pid"] == source["pid"],
                  "Cross-output move did not retain the exact client identity")
            capture(evidence / "overview-dnd-after.png", "Review-A")
            used = {w["id"] for w in json.loads(
                sp.check_output(["hyprctl", "-j", "workspaces"], text=True))
                    if w["id"] > 0}
            expected_new = next((value for value in range(1, 11) if value not in used), max(used, default=0) + 1)
            active_before = next(m["activeWorkspace"]["id"] for m in inspect()[0]
                                 if m["name"] == "Review-A")
            pointer.move(657, 338)
            pointer.click()
            until(lambda: not session.status().get("panelOpen"), "New workspace action did not close Overview")
            until(lambda: next(m["activeWorkspace"]["id"] for m in inspect()[0]
                               if m["name"] == "Review-A") == expected_new,
                  "Per-output + button did not focus the first unused workspace id")
            check(active_before != expected_new,
                  "New workspace action reused the current workspace id")

        close_clients()
        print(f"PASS Overview layouts, native STUDIO preference and synthetic topology={topology}")
        (evidence / "review-result.json").write_text(json.dumps({
            "topology": topology,
            "outputs": specs,
            "layouts": LAYOUTS,
            "studio_draft_apply": topology == "single",
            "cross_output_drag": topology == "dual-negative",
            "native_settings_key": SETTING,
        }, indent=2) + "\n")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
