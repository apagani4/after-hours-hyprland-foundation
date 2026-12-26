"""Review the first local desktop-widget wave in isolated native Settings."""
import json
import os
from pathlib import Path
import re
import signal
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, inspect, mutate, outputs
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


LONG_TITLE = "Una crónica nocturna junto al mar, sus estaciones y el último tren que cruza el puente"
WIDGETS = (
    ("ah_editorial_clock", "after-hours/ambient-instrument:editorial_clock"),
    ("ah_agenda", "after-hours/ambient-instrument:agenda"),
    ("ah_day_board", "after-hours/ambient-instrument:day_board"),
    ("ah_pomodoro", "after-hours/ambient-instrument:pomodoro"),
    ("ah_weekly_schedule", "after-hours/ambient-instrument:weekly_schedule"),
    ("ah_quick_access", "after-hours/ambient-instrument:quick_access"),
    ("ah_system_atlas", "after-hours/system-atlas:atlas"),
    ("ah_media", "after-hours/ambient-instrument:scene"),
)


def toml_value(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, str):
        return json.dumps(value, ensure_ascii=False)
    return str(value)


def replace_section_value(text, section, key, value):
    lines = text.splitlines()
    start = next((index for index, line in enumerate(lines) if line.strip() == f"[{section}]"), None)
    if start is None:
        lines.extend(["", f"[{section}]", f"{key} = {value}"])
        return "\n".join(lines) + "\n"
    end = next((index for index in range(start + 1, len(lines))
                if lines[index].startswith("[") and not lines[index].startswith("[ ")), len(lines))
    for index in range(start + 1, end):
        if re.match(rf"^\s*{re.escape(key)}\s*=", lines[index]):
            lines[index] = f"{key} = {value}"
            return "\n".join(lines) + "\n"
    lines.insert(start + 1, f"{key} = {value}")
    return "\n".join(lines) + "\n"


def disable_existing(text, ids):
    lines = text.splitlines()
    for widget_id in ids:
        target = f"[desktop_widgets.widget.{widget_id}]"
        start = next((index for index, line in enumerate(lines) if line.strip() == target), None)
        if start is None:
            continue
        end = next((index for index in range(start + 1, len(lines))
                    if lines[index].strip().startswith("[")), len(lines))
        if any(re.match(r"^\s*enabled\s*=", line) for line in lines[start + 1:end]):
            continue
        type_line = next((index for index in range(start + 1, end)
                          if re.match(r"^\s*type\s*=", lines[index])), None)
        if type_line is not None:
            lines.insert(type_line + 1, "    enabled = false")
    return "\n".join(lines) + "\n"


def install_native_catalog(session, width, height):
    source = session.settings.read_text()
    settings = tomllib.loads(source)
    original = settings.get("desktop_widgets", {}).get("widget", {})
    left = width // 2 - 160
    right = left + 320
    center_y = height // 2
    quick_enabled = width >= 1800
    entries = {
        "ah_editorial_clock": (left, 112, 304, 112, True, {
            "format_24h": True, "show_seconds": False, "show_date": True,
            "hide_if_bar_clock": False,
        }),
        "ah_agenda": (left, 296, 304, 240, True, {}),
        "ah_day_board": (left, 548, 304, 240, True, {}),
        "ah_pomodoro": (right, 232, 304, 112, True, {"focus_minutes": 25, "break_minutes": 5}),
        "ah_weekly_schedule": (right, 548, 304, 240, True, {}),
        "ah_quick_access": (left, 748, 304, 112, quick_enabled, {}),
        "ah_system_atlas": (right, 796, 304, 240, False, {
            "presentation": "rings", "show_history": True, "show_gpu": False,
            "show_storage": False, "show_network": False,
        }),
        # Keep the grid MPRIS item on the same top edge as the editorial clock.
        # The larger review below expands it explicitly for long-title review.
        "ah_media": (right, 112, 304, 112, True, {
            "show_media": True, "hide_when_idle": True, "compact_mode": False,
            "background": True, "grid_card": True, "show_cover": True,
            "show_metadata": True,
        }),
    }
    all_ids = [widget_id for widget_id, _ in WIDGETS]
    order = list(all_ids)
    source = disable_existing(source, original.keys())
    source = replace_section_value(
        source, "desktop_widgets", "widget_order", "[" + ", ".join(json.dumps(item) for item in order) + "]")
    for widget_id, value in entries.items():
        if widget_id not in all_ids:
            raise RuntimeError("Unexpected catalog fixture identity")
    for widget_id, kind in WIDGETS:
        cx, cy, box_width, box_height, enabled, widget_settings = entries[widget_id]
        source += f"\n[desktop_widgets.widget.{widget_id}]\n"
        source += (f"type = {json.dumps(kind)}\noutput = \"Review-A\"\n"
                   f"cx = {cx}\ncy = {cy}\nbox_width = {box_width}\n"
                   f"box_height = {box_height}\nrotation = 0\nenabled = "
                   f"{'true' if enabled else 'false'}\n")
        if widget_id.startswith("ah_") and widget_id not in ("ah_editorial_clock", "ah_pomodoro", "ah_system_atlas", "ah_media"):
            widget_settings = {}
        common = {
            "surface": "translucent", "surface_opacity": 0.88,
            "surface_radius": 12, "presentation_density": "normal", "visibility": "always",
        }
        if widget_id != "ah_media" and widget_id != "ah_system_atlas":
            common.update(widget_settings)
            widget_settings = common
        elif widget_id == "ah_media":
            widget_settings.update(common)
            widget_settings["surface"] = "open"
            widget_settings["compact_mode"] = False
        elif widget_id == "ah_system_atlas":
            widget_settings.update(common)
        if widget_settings:
            source += f"\n[desktop_widgets.widget.{widget_id}.settings]\n"
            for key, setting in widget_settings.items():
                source += f"{key} = {toml_value(setting)}\n"

    source = replace_section_value(
        source, "dock", "pinned", '["kitty", "org.kde.dolphin", "firefox"]')
    session.settings.write_text(source)
    data_dir = session.state / "state/noctalia/plugins/data/after-hours/ambient-instrument"
    data_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
    data_dir.chmod(0o700)
    (data_dir / "day-board.json").write_text(json.dumps({
        "version": 1,
        "tasks": [
            {"id": "synthetic-task-1", "title": "Revisar el mapa de la semana", "done": False},
            {"id": "synthetic-task-2", "title": "Preparar notas de lectura", "done": True},
        ],
        "notes": "Sesión de prueba aislada.\nContenido inventado para revisar la interfaz.",
    }, ensure_ascii=False))
    now_ms = int(time.time() * 1000)
    (data_dir / "agenda.json").write_text(json.dumps({
        "version": 1,
        "events": [{"id": "synthetic-agenda-1", "title": "Revisión local de calendario",
                    "start_ms": now_ms + 30 * 60_000, "end_ms": now_ms + 60 * 60_000,
                    "all_day": False}],
    }, ensure_ascii=False))
    today = time.localtime().tm_wday + 1
    days = [(today + offset - 1) % 7 + 1 for offset in range(3)]
    blocks = [
        {"id": f"synthetic-block-{index}", "day": day,
         "start": f"{9 + index:02d}:00", "finish": f"{10 + index:02d}:00",
         "title": title}
        for index, (day, title) in enumerate(zip(days, (
            "Lectura y apuntes", "Pausa de estudio", "Planificar la semana")), start=0)
    ]
    (data_dir / "weekly-schedule.json").write_text(json.dumps({"version": 1, "blocks": blocks}, ensure_ascii=False))
    return entries


def main():
    runtime, input_tool, evidence_root, theme, width, height = sys.argv[1:]
    width, height = int(width), int(height)
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((width, height, 1, 0, 0, 0))
    locale_dir = Path(os.environ["AH_REVIEW_RUNTIME"])
    prepare()
    session = Session(runtime, profile=locale_dir / f"state/widget-catalog-{theme}-{width}")
    pointer = Input(input_tool)
    publisher = None
    app_client = None
    app_process = None

    def widgets():
        return tomllib.loads(session.settings.read_text())["desktop_widgets"]["widget"]

    def set_field(widget_id, field, value):
        session.msg("config-set", f"desktop_widgets.widget.{widget_id}.{field}", toml_value(value))

    def enable_only(widget_id):
        for candidate, _ in WIDGETS:
            set_field(candidate, "enabled", candidate == widget_id)

    def position(widget_id, cx, cy, box_width, box_height):
        for key, value in (("cx", cx), ("cy", cy), ("box_width", box_width), ("box_height", box_height)):
            set_field(widget_id, key, value)

    def shot(name):
        time.sleep(.65)
        capture(evidence / f"{name}.png")

    def wait_player():
        until(lambda: "after_hours_demo" in sp.run(
            ["playerctl", "-l"], text=True, capture_output=True, timeout=4).stdout.splitlines(),
            "Synthetic MPRIS publisher did not appear on the private bus")

    try:
        session.start("--theme", theme, "--mode", "ambient")
        session.stop()
        entries = install_native_catalog(session, width, height)
        publisher = sp.Popen([sys.executable, str(session.repo / "tests/fixtures/mpris_demo_publisher.py"),
                              "--art", str(session.repo / "assets/backgrounds/noctalia-creative/ambient-instrument-night-transit.svg"),
                              "--title", LONG_TITLE], stdout=sp.DEVNULL, stderr=sp.DEVNULL)
        wait_player()
        session.start("--theme", theme, "--mode", "ambient", register=False)
        state = tomllib.loads(session.settings.read_text())
        current = state["desktop_widgets"]["widget"]
        check(all(current[widget_id]["type"] == kind for widget_id, kind in WIDGETS),
              "Native widget Settings did not load the complete local catalog")
        check(state["desktop_widgets"]["widget_order"] == [widget_id for widget_id, _ in WIDGETS],
              "Native widget ordering did not retain the synthetic catalog")
        check(state.get("dock", {}).get("pinned") == ["kitty", "org.kde.dolphin", "firefox"],
              "Quick Access did not read the native dock pinned IDs")
        session.msg("config-set", "shell.lang", '"es"')
        time.sleep(2.2)
        shot("01-widget-grid")

        if width >= 1800:
            enable_only("ah_quick_access")
            position("ah_quick_access", width // 2 - 160, 732, 304, 112)
            time.sleep(2.0)
            shot("02-quick-access")
            # The grid includes a native pin-backed app row. Its click is
            # confined to the nested compositor and launches the synthetic
            # DesktopEntry wrappers prepared for this test.
            pointer.move(width // 2 - 200, 732)
            pointer.click(allow_hover_redraw=True)
            marker = locale_dir / "synthetic-kitty-launch-requested"
            until(marker.exists, "Quick Access did not launch the pinned Kitty DesktopEntry")
            received = dict(line.split("=", 1) for line in marker.read_text().splitlines())
            for key in ("XDG_CONFIG_HOME", "XDG_STATE_HOME", "XDG_DATA_HOME",
                        "XDG_CACHE_HOME", "XDG_DATA_DIRS"):
                check(received.get(key) == os.environ.get(key),
                      f"Quick Access did not restore caller {key}")
                check(str(session.state) not in received[key],
                      f"Quick Access leaked the shell profile through {key}")
            check(received.get("AFTER_HOURS_APP_XDG_CONFIG_HOME") == "<unset>",
                  "Quick Access passed its caller mapping to the app")
            (evidence / "quick-access-xdg.txt").write_text(
                "Caller XDG roots restored; shell profile and caller mapping absent.\n")

            until(lambda: any(item.get("initialClass", "").lower().startswith("kitty")
                              for item in inspect()[1]), "Pinned Kitty did not map after launch")
            clients = inspect()[1]
            app_client = next((item for item in clients if item.get("initialClass", "").lower().startswith("kitty")), None)
            check(app_client is not None, "Pinned Kitty launch did not create its nested test client")
            os.kill(app_client["pid"], signal.SIGTERM)
            until(lambda: all(item["address"] != app_client["address"] for item in inspect()[1]),
                  "Pinned Kitty test client did not exit after its guarded signal")
        else:
            enable_only("ah_quick_access")
            position("ah_quick_access", width // 2, height // 2, 304, 112)
            time.sleep(2.0)
            shot("02-quick-access")

        enable_only("ah_media")
        position("ah_media", width // 2, height // 2, 624, 240)
        set_field("ah_media", "settings.grid_card", False)
        set_field("ah_media", "settings.compact_mode", True)
        time.sleep(1.0)
        shot("03-ambient-long-title")
        media_log = session.state / "noctalia.log"
        check("plugin after-hours/ambient-instrument:scene: call to 'chunk' failed" not in
              media_log.read_text(errors="replace"), "Ambient Instrument raised a Luau runtime error")
        if publisher and publisher.poll() is None:
            publisher.terminate()
            publisher.wait(timeout=5)
        publisher = None
        time.sleep(1.5)
        shot("04-ambient-inactive")

        enable_only("ah_system_atlas")
        position("ah_system_atlas", width // 2, height // 2, 624, 240)
        for field, value in (("presentation", "rings"), ("show_history", True),
                             ("show_gpu", False), ("show_storage", False), ("show_network", False)):
            set_field("ah_system_atlas", "settings." + field, value)
        # SystemStats follows Noctalia's configured 2 s sampling cadence. Give
        # the in-memory history several real samples before capturing it.
        time.sleep(6.5)
        shot("05-system-atlas-rings")
        set_field("ah_system_atlas", "settings.presentation", "bars")
        time.sleep(.8)
        shot("06-system-atlas-bars")

        if theme == "paper" and width >= 1800:
            check(str(session.panel("day_board_panel")).endswith(":day_board_panel"),
                  "Tasks and notes panel did not open")
            shot("07-day-board-editor")
            session.panel("day_board_panel")
            check(str(session.panel("weekly_schedule_panel")).endswith(":weekly_schedule_panel"),
                  "Weekly schedule panel did not open")
            shot("08-weekly-schedule-editor")

        if theme == "dusk" and width >= 1800:
            app_process = launch("kitty", "Synthetic tiled widget review")
            until(lambda: any(item.get("initialClass", "").lower().startswith("kitty")
                              for item in inspect()[1]), "Synthetic tiled Kitty did not map")
            clients = inspect()[1]
            tiled = next(item for item in clients if item.get("initialClass", "").lower().startswith("kitty"))
            check(tiled["fullscreen"] == 0, "Synthetic Kitty unexpectedly started fullscreen")
            capture(evidence / "07-tiled-client.png")
            mutate("dispatch", f'hl.dsp.focus({{window="address:{tiled["address"]}"}})', client=tiled)
            mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{tiled["address"]}",action="set"}})',
                   client=tiled)
            until(lambda: any(item["address"] == tiled["address"] and item["fullscreen"] == 2
                              for item in inspect()[1]), "Synthetic tiled client did not enter true fullscreen")
            capture(evidence / "08-fullscreen-client.png")

        logs = media_log.read_text(errors="replace")
        check("call to 'chunk' failed" not in logs and "luau_load failed" not in logs,
              "A local catalog widget raised a Luau runtime error")
        print(f"PASS local widget catalog {theme} {width}x{height}: native settings, local synthetic agenda/tasks, MPRIS, Atlas modes and pin-backed Quick Access")
    finally:
        if publisher and publisher.poll() is None:
            publisher.terminate()
            publisher.wait(timeout=5)
        if session.process and session.process.poll() is None:
            session.stop()
        if app_process and app_process.poll() is None:
            app_process.terminate()
            app_process.wait(timeout=5)


if __name__ == "__main__":
    main()
