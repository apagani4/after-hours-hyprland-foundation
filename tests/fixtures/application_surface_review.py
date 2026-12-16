"""Review real GTK, Qt and browser applications with isolated profiles."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys
import time

from review import capture, check, inspect, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    launched = []
    session.start("--theme", "viaduct", "--mode", "everyday")

    def close_group(processes, expected_classes):
        for process in processes:
            if process.poll() is None:
                process.terminate()
        for process in processes:
            try:
                process.wait(timeout=4)
            except sp.TimeoutExpired:
                process.kill()
                process.wait(timeout=4)
        # A client can disappear from /proc just before Hyprland publishes its
        # close event. This wait is observational only; use the verified child
        # command socket and do not weaken identity checks for later actions.
        until(lambda: not any(client["class"].lower() in expected_classes
                              for client in read("clients")),
              "Synthetic application clients did not close cleanly")

    def launch_group(apps):
        group = [launch(app) for app in apps]
        launched.extend(group)
        return group

    try:
        # Actual applications run in bubblewrap with private XDG, home and bus
        # only repository-local offline content.
        first = launch_group(("firefox", "dolphin", "kate", "zenity"))
        first_classes = {"firefox", "org.kde.dolphin", "org.kde.kate", "zenity"}
        until(lambda: all(any(client["class"].lower() == class_name
                              for client in inspect()[1]) for class_name in first_classes),
              "Browser, Qt applications and GTK4/libadwaita reader did not all map")
        first_clients = inspect()[1]
        selected_native = {
            client["class"].lower(): {
                key: client.get(key) for key in
                ("address", "pid", "class", "title", "workspace", "monitor", "floating")
            }
            for client in first_clients if client["class"].lower() in first_classes
        }
        check(set(selected_native) == first_classes,
              "Native application identities were missing or duplicated")
        capture(evidence / "01-firefox-dolphin-kate-libadwaita.png")
        close_group(first, first_classes)

        # GTK_THEME is an opt-in per-process boundary. A GTK 3 probe records
        # the effective theme background. Zenity 4 is GTK4/libadwaita; it is
        # tested separately because GTK_THEME does not necessarily control
        # libadwaita's color-scheme choice. The shell and Qt apps stay native.
        second = launch_group(("dolphin", "kate"))
        previous = os.environ.get("GTK_THEME")
        os.environ["GTK_THEME"] = "Adwaita:dark"
        try:
            gtk_process = launch("gtk3")
            second.append(gtk_process)
            launched.append(gtk_process)
            zenity_process = launch("zenity")
            second.append(zenity_process)
            launched.append(zenity_process)
        finally:
            if previous is None:
                os.environ.pop("GTK_THEME", None)
            else:
                os.environ["GTK_THEME"] = previous
        until(lambda: any(client["title"] == "GTK 3 theme probe" for client in inspect()[1]),
              "Scoped GTK 3 test application did not map")
        gtk_client = next(client for client in inspect()[1]
                          if client["title"] == "GTK 3 theme probe")
        gtk_environment = Path(f"/proc/{gtk_client['pid']}/environ").read_bytes().split(b"\0")
        check(b"GTK_THEME=Adwaita:dark" in gtk_environment,
              "The process-scoped GTK theme did not reach the GTK 3 client")
        state_path = Path(os.environ["AH_REVIEW_RUNTIME"]) / "state/gtk3-theme-state.json"
        until(lambda: state_path.is_file(), "GTK 3 theme probe did not report its effective style")
        state = json.loads(state_path.read_text())
        check(state["gtk_version"][0] == 3 and state["gtk_theme_environment"] == "Adwaita:dark",
              "GTK 3 did not initialize with the requested process-scoped theme")
        check(state["theme_bg_color_found"], "GTK 3 did not expose its effective theme background")
        red, green, blue, _ = state["theme_bg_rgba"]
        luminance = .2126 * red + .7152 * green + .0722 * blue
        check(luminance < .45,
              "GTK 3 Adwaita dark did not produce a dark background: " + json.dumps(state))
        zenity_client = next((client for client in inspect()[1]
                              if client["class"].lower() == "zenity"), None)
        check(zenity_client is not None, "Scoped GTK4/libadwaita Zenity client did not map")
        zenity_environment = Path(f"/proc/{zenity_client['pid']}/environ").read_bytes().split(b"\0")
        check(b"GTK_THEME=Adwaita:dark" in zenity_environment,
              "The process-scoped GTK theme did not reach GTK4/libadwaita Zenity")
        selected_native["gtk3"] = {
            key: gtk_client.get(key) for key in
            ("address", "pid", "class", "title", "workspace", "monitor", "floating")
        }
        (evidence / "application-state.json").write_text(json.dumps({
            "native_applications": selected_native,
            "gtk3_effective_style": state,
            "gtk4_libadwaita": {
                "application": "Zenity 4 (system package links GTK4 and libadwaita)",
                "process_scoped_gtk_theme": "Adwaita:dark",
                "rendered_appearance": "See capture 02; this test does not alter libadwaita or desktop-wide preferences.",
            },
            "qt_style": "Dolphin and Kate launched without a Qt theme override",
        }, indent=2) + "\n")
        time.sleep(.6)
        capture(evidence / "02-gtk3-scoped-dark-with-native-qt.png")
        print("PASS Firefox, Dolphin, Kate, GTK 3 and GTK4/libadwaita clients with isolated profiles; GTK 3 dark override verified from effective style; GTK_THEME process scope checked for Zenity; Qt remained native")
    finally:
        # Stop the verified shell while its client identities are still live;
        # review_session validates every client before issuing its stop route.
        session.stop()
        for process in launched:
            if process.poll() is None:
                process.terminate()
        for process in launched:
            try:
                process.wait(timeout=4)
            except sp.TimeoutExpired:
                process.kill()
                process.wait(timeout=4)


if __name__ == "__main__":
    main()
