"""Exercise composite and independently placeable System Atlas widgets."""
import os
from pathlib import Path
import shutil
import subprocess as sp
import sys
import time
import tomllib

from review import Input, capture, check, inspect, mutate, outputs
from review_session import Session
from spatial_review import until


def open_editor(session):
    session.msg("desktop-widgets-edit")
    until(lambda: any(layer["namespace"] == "noctalia-desktop-widgets-editor"
                      for output in inspect()[2].values()
                      for level in output["levels"].values() for layer in level),
          "Native widget editor did not open")


def close_editor(session):
    session.msg("desktop-widgets-edit")
    until(lambda: not any(layer["namespace"] == "noctalia-desktop-widgets-editor"
                          for output in inspect()[2].values()
                          for level in output["levels"].values() for layer in level),
          "Native widget editor did not close")


def main():
    runtime, input_tool, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    review_root = Path(os.environ["AH_REVIEW_RUNTIME"])
    keys = Input(input_tool)

    # First validate five separate native widget entries and their placement
    # through Noctalia's editor. Each test profile is disposable and isolated.
    module_state = review_root / "state/after-hours/system-atlas-modules"
    os.environ["AFTER_HOURS_SEED_SYSTEM_ATLAS_MODULES"] = "1"
    modules = Session(runtime, profile=module_state)
    modules.start("--theme", "paper", "--mode", "everyday")
    try:
        settings = tomllib.loads(modules.settings.read_text())
        widgets = settings["desktop_widgets"]["widget"]
        expected = {
            "atlas_cpu": "cpu", "atlas_memory": "memory", "atlas_gpu": "gpu",
            "atlas_storage": "storage", "atlas_network": "network",
        }
        for widget_id, module in expected.items():
            check(widgets[widget_id]["type"] == "after-hours/system-atlas:" + module,
                  "System Atlas module missing from persistent widget configuration: " + module)
            check(widgets[widget_id]["output"] == inspect()[0][0]["name"],
                  "Module was assigned to an unexpected output")
        check(settings["desktop_widgets"]["widget_order"] == list(expected),
              "Native widget order did not retain the modular entries")
        # GPU sampling is intentionally asynchronous and opt-in. Allow its
        # first native sample to settle before the evidence capture; systems
        # without an available sensor still exercise the truthful fallback.
        time.sleep(6.2)
        check(modules.status()["barVisible"], "Noctalia did not expose a live bar")
        log = (modules.state / "noctalia.log").read_text()
        check("system-atlas" in log, "System Atlas did not appear in the runtime log")
        check("Failed to compile" not in log and "Unknown desktop widget" not in log,
              "One or more System Atlas entries failed to compile or register")
        check("unknown setting" not in log.lower(),
              "The active profile contains an unsupported desktop-widget setting")
        capture(evidence / "01-system-atlas-modules.png")
        open_editor(modules)
        time.sleep(.45)
        capture(evidence / "02-system-atlas-native-editor.png")
        # Open the native widget-type picker to verify that the plugin entries
        # are available from the real editor, then finish with its real Done
        # action. Coordinates are fresh, local to the verified virtual output.
        keys.move(465, 95)
        keys.click()
        time.sleep(.25)
        capture(evidence / "03-system-atlas-widget-picker.png")
        # The picker is a bounded scrollable native Select. System Atlas labels
        # sort after several built-in widget types, so inspect its end rather
        # than treating the first viewport as the complete catalog.
        keys.key(107)  # End
        time.sleep(.3)
        capture(evidence / "04-system-atlas-widget-picker-end.png")
        for _ in range(8):
            keys.key(103)  # Up, from the final built-in type to System Atlas.
        time.sleep(.25)
        capture(evidence / "05-system-atlas-widget-picker-modules.png")
        keys.key(1)  # Dismiss the Select popup; the editor itself remains open.
        time.sleep(.12)
        keys.move(1125, 95)
        keys.click()
        until(lambda: not any(layer["namespace"] == "noctalia-desktop-widgets-editor"
                              for output in inspect()[2].values()
                              for level in output["levels"].values() for layer in level),
              "Native widget editor did not finish through its Done control")
        after = tomllib.loads(modules.settings.read_text())["desktop_widgets"]
        check(after["widget_order"] == settings["desktop_widgets"]["widget_order"],
              "Closing the editor changed the user's widget layout")
        print("PASS System Atlas module registration, pointer navigation in native editor, layout preservation and render")
    finally:
        modules.stop()
        os.environ.pop("AFTER_HOURS_SEED_SYSTEM_ATLAS_MODULES", None)

    # Validate that the original composite widget remains available too.
    composite_state = review_root / "state/after-hours/system-atlas-composite"
    os.environ["AFTER_HOURS_SEED_SYSTEM_ATLAS"] = "1"
    composite = Session(runtime, profile=composite_state)
    composite.start("--theme", "paper", "--mode", "everyday")
    try:
        settings = tomllib.loads(composite.settings.read_text())
        widget = settings["desktop_widgets"]["widget"]["after_hours_system_atlas"]
        check(widget["type"] == "after-hours/system-atlas:atlas", "Composite System Atlas was not seeded")
        time.sleep(2.2)
        capture(evidence / "04-system-atlas-composite-compact.png")

        composite.msg("config-set", "desktop_widgets.widget.after_hours_system_atlas.settings.density", '"expanded"')
        until(lambda: tomllib.loads(composite.settings.read_text())["desktop_widgets"]["widget"]
              ["after_hours_system_atlas"]["settings"]["density"] == "expanded",
              "Composite System Atlas density did not persist")
        time.sleep(1.4)
        capture(evidence / "05-system-atlas-composite-expanded.png")
        composite.msg("config-set", "desktop_widgets.widget.after_hours_system_atlas.settings.show_network", "true")
        composite.msg("config-set", "desktop_widgets.widget.after_hours_system_atlas.settings.show_storage", "true")
        time.sleep(1.4)
        capture(evidence / "06-system-atlas-composite-details.png")
        # A compact logical output catches long summaries that technically fit
        # at desktop size but wrap units or lose their labels in daily use.
        mutate("eval", 'hl.monitor({output="Review-A",mode="931x511@60",position="0x0",scale=1,transform=0})')
        until(lambda: next((m for m in inspect()[0] if m["name"] == "Review-A"), {}).get("width") == 931,
              "Compact output mode did not apply")
        time.sleep(1.2)
        capture(evidence / "07-system-atlas-details-compact-output.png")
        if shutil.which("tesseract"):
            try:
                from PIL import Image
                image = Image.open(evidence / "07-system-atlas-details-compact-output.png")
                width, height = image.size
                zoom = image.crop((max(0, width // 2 - 250), height // 4,
                                   min(width, width // 2 + 250), height * 3 // 4))
                zoom = zoom.resize((zoom.width * 3, zoom.height * 3))
                zoom_path = evidence / "07-system-atlas-details-compact-output-zoom.png"
                zoom.save(zoom_path)
                text = sp.check_output(["tesseract", str(zoom_path), "stdout", "--psm", "6"],
                                       text=True, timeout=8)
                lines = [line.lower() for line in text.splitlines()]
                storage_lines = [line for line in lines if "storage" in line]
                network_lines = [line for line in lines if "network" in line]
                check(storage_lines and network_lines,
                      f"Compact System Atlas lost a labeled detail row: {text!r}")
                check(storage_lines[0] != network_lines[0],
                      "Storage and network values collapsed into a single diagnostic sentence")
                check("gb" in storage_lines[0] and "%" in storage_lines[0],
                      f"Storage value lost its units or percentage: {storage_lines[0]!r}")
            except ImportError:
                pass
        composite_log = (composite.state / "noctalia.log").read_text()
        check("plugin after-hours/system-atlas:atlas: call to 'chunk' failed" not in composite_log,
              "System Atlas composite raised a Luau runtime error after a settings change")
        print("PASS System Atlas composite, compact/expanded modes and live native-settings updates")
    finally:
        composite.stop()
        os.environ.pop("AFTER_HOURS_SEED_SYSTEM_ATLAS", None)


if __name__ == "__main__":
    main()
