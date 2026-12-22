"""Review compact Overview views with real synthetic applications in nested Hyprland."""
from pathlib import Path
import json
import os
import subprocess as sp
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


SETTING = 'plugin_settings."after-hours/ambient-instrument".overview_layout'
LAYOUTS = ("quick_switcher", "desktop_strip")


def layout_value(session):
    return session.msg("config-get", SETTING).strip("'\" ")


def close_clients():
    for client in list(inspect()[1]):
        mutate("dispatch", f'hl.dsp.window.close({{window="address:{client["address"]}"}})',
               client=client)
    until(lambda: not inspect()[1], "Synthetic Overview clients did not close")


def process_sample(pid, seconds=0.8):
    proc = Path("/proc") / str(pid)

    def values():
        stat_fields = (proc / "stat").read_text().rsplit(")", 1)[1].split()
        status = (proc / "status").read_text()
        rollup = (proc / "smaps_rollup").read_text()
        rss = next(int(line.split()[1]) for line in status.splitlines() if line.startswith("VmRSS:"))
        pss = next(int(line.split()[1]) for line in rollup.splitlines() if line.startswith("Pss:"))
        cpu = int(stat_fields[11]) + int(stat_fields[12])
        return rss, pss, cpu

    first = values()
    time.sleep(seconds)
    second = values()
    hz = os.sysconf("SC_CLK_TCK")
    cpu_percent = max(0.0, (second[2] - first[2]) / hz / seconds * 100)
    return {"rss_mib": round(second[0] / 1024, 1), "pss_mib": round(second[1] / 1024, 1),
            "cpu_percent_0_8s": round(cpu_percent, 1)}


def panel_point(output, dx, dy):
    monitors, _, layers = inspect()
    monitor = next(item for item in monitors if item["name"] == output)
    found = [layer for level in layers[output]["levels"].values() for layer in level
             if layer.get("namespace") == "noctalia-panel"]
    check(len(found) == 1, "Expected one isolated Noctalia panel on the target output")
    x, y = found[0]["x"], found[0]["y"]
    return x - monitor["x"] + dx, y - monitor["y"] + dy


def press_super_tab(pointer):
    pointer.keys("d125", "d15", "u15", "u125")


def main():
    runtime, input_tool, evidence_root, topology = sys.argv[1:]
    check(os.environ.get("LANG", "").lower().replace("-", "_").startswith("es_es."),
          "This pointer review requires the installed Spanish Spain UTF-8 locale")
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
    metrics = {}
    session.start("--theme", "dusk", "--mode", "everyday")
    try:
        session.msg("config-set", "shell.lang", '"es"')
        session.msg("config-set", "shell.animation.enabled", "false")
        session.msg("config-set", "shell.panel.transparency_mode", '"solid"')
        session.msg("config-set", "shell.panel.shadow", "false")
        reduced_motion = session.msg("config-get", "shell.animation.enabled").strip("'\" ")
        panel_material = session.msg("config-get", "shell.panel.transparency_mode").strip("'\" ")
        panel_shadow = session.msg("config-get", "shell.panel.shadow").strip("'\" ")
        check(reduced_motion == "false" and panel_material == "solid" and panel_shadow == "false",
              "No-effects capture settings were not applied to the isolated shell")
        session.msg("config-set", SETTING, '"quick_switcher"')
        noctalia_pid = session.pid()
        metrics["ready"] = process_sample(noctalia_pid)
        if topology == "single":
            base = displays[0]["activeWorkspace"]["id"]
            for index in range(8):
                target_workspace = base + index
                mutate("dispatch", f'hl.dsp.focus({{workspace={target_workspace}}})')
                launch("kitty", f"Síntesis · ventana {index + 1:02d}")
                until(lambda count=index + 1: len(inspect()[1]) == count,
                      f"Synthetic client {index + 1} did not map")
            for index in range(4):
                target_workspace = base + index
                mutate("dispatch", f'hl.dsp.focus({{workspace={target_workspace}}})')
                launch("kitty", f"Síntesis · ventana extra {index + 1:02d}")
                until(lambda count=index + 9: len(inspect()[1]) == count,
                      f"Synthetic extra client {index + 1} did not map")
            clients = inspect()[1]
            check(len(clients) == 12 and len({client["workspace"]["id"] for client in clients}) == 8,
                  "The load scenario did not populate eight workspaces and twelve windows")
            metrics["twelve_windows"] = process_sample(noctalia_pid)
        else:
            check(len(displays) == 2 and displays[0]["x"] == -1920 and displays[1]["x"] == 0,
                  "Dual review output geometry is not the requested negative-origin pair")
            left = next(item for item in displays if item["name"] == "Review-A")
            right = next(item for item in displays if item["name"] == "Review-B")
            left_base = left["activeWorkspace"]["id"]
            existing_ids = [item["id"] for item in read("workspaces")
                            if isinstance(item.get("id"), int) and item["id"] > 0]
            next_workspace = max(existing_ids, default=0) + 1
            left_third = next_workspace
            left_empty = next_workspace + 1
            right_second = next_workspace + 2
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
            launch("kitty", "Review A · espacio uno")
            until(lambda: len(inspect()[1]) == 1 and inspect()[1][0]["monitor"] == left["id"]
                  and inspect()[1][0]["workspace"]["id"] == left_base,
                  "Review-A first Kitty did not map in its original workspace")
            mutate("eval", f'hl.dispatch(hl.dsp.focus({{monitor="Review-A"}})); '
                   f'hl.dispatch(hl.dsp.focus({{workspace={left_third}}}))')
            launch("kitty", "Review A · espacio tres")
            until(lambda: len(inspect()[1]) == 2 and any(client["monitor"] == left["id"]
                  and client["workspace"]["id"] == left_third for client in inspect()[1]),
                  "Review-A third-workspace Kitty did not map")
            mutate("eval", f'hl.dispatch(hl.dsp.focus({{monitor="Review-A"}})); '
                   f'hl.dispatch(hl.dsp.focus({{workspace={left_empty}}}))')
            check(next(item for item in inspect()[0] if item["name"] == "Review-A")
                  ["activeWorkspace"]["id"] == left_empty,
                  "Review-A empty active workspace was not established")
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-B"})')
            right_base = next(item for item in inspect()[0] if item["name"] == "Review-B")
            right_base = right_base["activeWorkspace"]["id"]
            launch("dolphin")
            until(lambda: len(inspect()[1]) == 3 and any(client["monitor"] == right["id"]
                  and client["workspace"]["id"] == right_base for client in inspect()[1]),
                  "Review-B Dolphin did not map in its original workspace")
            mutate("eval", f'hl.dispatch(hl.dsp.focus({{monitor="Review-B"}})); '
                   f'hl.dispatch(hl.dsp.focus({{workspace={right_second}}}))')
            launch("firefox")
            until(lambda: len(inspect()[1]) == 4 and any(client["monitor"] == right["id"]
                  and client["workspace"]["id"] == right_second for client in inspect()[1]),
                  "Review-B Firefox did not map")
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
            clients = inspect()[1]
            check(sum(client["monitor"] == left["id"] for client in clients) == 2
                  and sum(client["monitor"] == right["id"] for client in clients) == 2,
                  "The two-output synthetic clients are not distributed as expected")

        # Open through the actual temporary Super+Tab binding, then exercise the
        # panel's normal capture API without involving the personal compositor.
        press_super_tab(pointer)
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:spatial_overview", "Super+Tab did not open Overview")
        time.sleep(.65)
        quick_capture = "overview-quick-switcher.png" if topology == "dual-negative" \
            else "overview-quick-switcher-before-filter.png"
        capture(evidence / quick_capture, "Review-A")
        metrics["quick_switcher_open"] = process_sample(noctalia_pid)
        if topology == "single":
            # The panel's native input receives ordinary text while it has focus.
            # Search for the uniquely titled 03 client and verify exact focus.
            pointer.key(53)  # Reveal search with /.
            pointer.keys("d18", "u18", "d45", "u45", "d20", "u20", "d19", "u19",
                         "d30", "u30", "d57", "u57", "d11", "u11", "d4", "u4")
            time.sleep(.25)
            capture(evidence / "overview-quick-filter-extra-03.png", "Review-A")
            pointer.key(28)  # Enter / Return
            until(lambda: not session.status().get("panelOpen")
                  and "extra 03" in read("activewindow").get("title", "").lower(),
                  "Typing a title fragment did not filter to and open the matching synthetic window")
            press_super_tab(pointer)
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:spatial_overview",
                  "Quick switcher did not reopen after the text-filter test")
            time.sleep(.35)
            capture(evidence / "overview-quick-switcher.png", "Review-A")
            ranked_clients = sorted(inspect()[1], key=lambda client: (
                client.get("focusHistoryID", 999999), client["address"]))
            pointer.keys("d3", "u3")  # The bare digit selects the second recent window.
            time.sleep(.2)
            capture(evidence / "overview-quick-number-2.png", "Review-A")
            pointer.key(28)
            until(lambda: not session.status().get("panelOpen")
                  and read("activewindow").get("address") == ranked_clients[1]["address"],
                  "Typing 2 did not select and open the second recent synthetic window")
            press_super_tab(pointer)
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:spatial_overview",
                  "Quick switcher did not reopen after numeric selection")
            time.sleep(.3)
        check("overview-quick-switcher" in (Path(os.environ["AH_REVIEW_REPO"])
              / "integrations/noctalia/plugins/ambient-instrument/spatial_overview.luau").read_text(),
              "Quick switcher renderer was not loaded from the expected repository source")
        prior_capture = (evidence / "overview-quick-switcher.png").read_bytes()
        pointer.keys("d42", "d15", "u15", "u42")
        capture(evidence / "overview-keyboard-shift-tab.png", "Review-A")
        check((evidence / "overview-keyboard-shift-tab.png").read_bytes() != prior_capture,
              "Shift+Tab did not change the selected quick-switcher window")
        prior_capture = (evidence / "overview-keyboard-shift-tab.png").read_bytes()
        pointer.keys("d15", "u15")
        capture(evidence / "overview-keyboard-tab.png", "Review-A")
        check((evidence / "overview-keyboard-tab.png").read_bytes() != prior_capture,
              "Tab did not change the selected quick-switcher window")
        prior_capture = (evidence / "overview-keyboard-tab.png").read_bytes()
        pointer.keys("d106", "u106")
        capture(evidence / "overview-keyboard-right.png", "Review-A")
        check((evidence / "overview-keyboard-right.png").read_bytes() != prior_capture,
              "Right arrow did not change the selected quick-switcher window")
        check(session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:spatial_overview",
              "Tab/Shift+Tab/arrows closed the quick switcher")

        if topology == "single":
            target = min(inspect()[1], key=lambda client: client.get("focusHistoryID", 999999))
            x, y = 386, 330  # First icon of the eight-item row at 1366×768.
            pointer.move(x, y)
            pointer.click(client=target)
            until(lambda: not session.status().get("panelOpen")
                  and read("activewindow").get("address") == target["address"],
                  "One click in the quick switcher did not focus and close to its window")
            press_super_tab(pointer)
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:spatial_overview", "Overview did not reopen")
            pointer.keys("d28", "u28")
            until(lambda: not session.status().get("panelOpen")
                  and read("activewindow").get("address") == target["address"],
                  "Enter did not focus and close to the selected quick-switcher window")
        else:
            pointer.keys("d1", "u1")
            until(lambda: not session.status().get("panelOpen"), "Escape did not close Overview")

        session.msg("config-set", SETTING, '"desktop_strip"')
        check(layout_value(session) == "desktop_strip", "Desktop view did not persist natively")
        press_super_tab(pointer)
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:spatial_overview", "Desktop view did not open")
        time.sleep(.65)
        capture(evidence / "overview-desktop-strip.png", "Review-A")
        if topology == "single":
            metrics["desktop_strip_open"] = process_sample(noctalia_pid)
            # Every one of the eight workspace cards remains in the same fixed
            # panel surface. A native scrollable node is forbidden in this view.
            text = (Path(os.environ["AH_REVIEW_REPO"])
                    / "integrations/noctalia/plugins/ambient-instrument/spatial_overview.luau").read_text()
            check("ui.scroll" not in text, "Overview reintroduced vertical scrolling")
            workspace_targets = [client for client in inspect()[1]
                                 if client["workspace"]["id"] == base]
            check(workspace_targets, "No window remained in the first desktop-strip workspace")
            desktop_target = next(c for c in workspace_targets if c["title"].endswith("ventana 01"))
            x, y = 290, 345  # First row in the verified 1366×768 capture.
            pointer.move(x, y)
            pointer.click(client=desktop_target)
            until(lambda: not session.status().get("panelOpen")
                  and read("activewindow").get("address") == desktop_target["address"],
                  "One click in the desktop strip did not focus and close to its window")
            metrics["switcher_closed"] = process_sample(noctalia_pid)
            press_super_tab(pointer)
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:spatial_overview",
                  "Desktop strip did not reopen for fullscreen sampling")
            fullscreen = min(inspect()[1], key=lambda client: client.get("focusHistoryID", 999999))
            mutate("eval", f'hl.dispatch(hl.dsp.window.fullscreen({{window="address:{fullscreen["address"]}",'
                   'action="set"}))', client=fullscreen)
            until(lambda: next(client for client in inspect()[1]
                               if client["address"] == fullscreen["address"])["fullscreen"] == 2,
                  "Synthetic client did not enter true fullscreen")
            pointer.keys("d1", "u1")
            until(lambda: not session.status().get("panelOpen"), "Escape did not close fullscreen Overview")
            metrics["true_fullscreen_closed"] = process_sample(noctalia_pid)
            press_super_tab(pointer)
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:spatial_overview", "Overview did not open over fullscreen")
            metrics["true_fullscreen_overlay"] = process_sample(noctalia_pid)
            capture(evidence / "overview-fullscreen-overlay.png", "Review-A")
            pointer.keys("d1", "u1")
            until(lambda: not session.status().get("panelOpen"), "Fullscreen overlay did not close")
            mutate("eval", f'hl.dispatch(hl.dsp.window.fullscreen({{window="address:{fullscreen["address"]}",'
                   'action="unset"}))', client=fullscreen)
        else:
            # The first window card on Review-A drops onto the first workspace
            # card on Review-B; the nested helper rechecks peer and pixels.
            left_client = next(client for client in inspect()[1]
                               if client["monitor"] == left["id"] and client["workspace"]["id"] == left_base)
            start = (570, 550)
            end = (1050, 550)
            pointer.drag_region("left", start[0], start[1], end[0], end[1], output="Review-A")
            until(lambda: next(client for client in inspect()[1]
                               if client["address"] == left_client["address"])["workspace"]["id"] == right_base,
                  "Desktop strip did not move the synthetic window across outputs")
            pointer.keys("d1", "u1")
            until(lambda: not session.status().get("panelOpen"), "Escape did not close desktop view")

        # STUDIO remains the native Settings editor. Pointer/keyboard Draft and
        # Apply/Undo are validated once on the normal single-output topology.
        if topology == "single":
            session.msg("config-set", SETTING, '"quick_switcher"')
            session.panel("theme_picker_panel")
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:theme_picker_panel", "STUDIO did not open")
            time.sleep(.45)
            capture(evidence / "studio-overview-layout-initial.png")
            pointer.move(740, 278)
            pointer.click()
            time.sleep(.3)
            pointer.move(541, 447)
            pointer.click()
            time.sleep(.3)
            pointer.key(108)  # Down selects Desktop view from Window switcher.
            pointer.key(28)
            time.sleep(.3)
            check(layout_value(session) == "quick_switcher",
                  "Changing the selector applied before STUDIO Apply")
            capture(evidence / "studio-overview-layout-draft.png")
            pointer.move(850, 600)
            pointer.click()
            until(lambda: layout_value(session) == "desktop_strip",
                  "STUDIO Apply did not persist Desktop view to native Settings")
            if session.status().get("activePanelId") != "after-hours/ambient-instrument:theme_picker_panel":
                session.panel("theme_picker_panel")
            until(lambda: session.status().get("activePanelId") ==
                  "after-hours/ambient-instrument:theme_picker_panel", "STUDIO did not reopen after Apply")
            pointer.move(740, 278)
            pointer.click()
            time.sleep(.25)
            capture(evidence / "studio-overview-layout-applied.png")
            pointer.move(550, 600)
            pointer.click()
            until(lambda: layout_value(session) == "quick_switcher",
                  "STUDIO Undo did not restore Window switcher")
            pointer.keys("d1", "u1")

        close_clients()
        (evidence / "review-result.json").write_text(json.dumps({
            "topology": topology,
            "outputs": specs,
            "locale": os.environ.get("LANG"),
            "layouts": LAYOUTS,
            "studio_draft_apply_undo": topology == "single",
            "cross_output_drag": topology == "dual-negative",
            "keyboard_capture": ["Super+Tab", "Tab", "Shift+Tab", "Right", "Enter", "Escape"],
            "metrics": metrics,
            "baseline_reference": "7f99f88 context: Noctalia PSS 192–217 MiB; historical CPU/RSS unavailable",
            "native_settings_key": SETTING,
        }, indent=2, ensure_ascii=False) + "\n")
        print(f"PASS compact Overview, native STUDIO preference and synthetic topology={topology}")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
