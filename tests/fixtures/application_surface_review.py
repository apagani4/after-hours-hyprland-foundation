"""Review real GTK, Qt and browser applications with isolated profiles."""
import json
import os
import select
from pathlib import Path
import subprocess as sp
import sys
import time

from PIL import Image, ImageStat

from review import Input, capture, check, inspect, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def main():
    runtime, input_binary, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    pointer = Input(input_binary)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    launched = []
    session.start("--theme", "viaduct", "--mode", "everyday")
    session.msg("config-set", "shell.lang", '"es"')
    check(session.msg("config-get", "shell.lang") == "'es'",
          "Application surface review did not select Spanish")
    time.sleep(.65)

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
        def appearance(path, client):
            x, y = client["at"]
            w, h = client["size"]
            with Image.open(path) as image:
                patch = image.convert("RGB").crop((x + w // 2, y + 12, x + w // 2 + 20, y + 24))
                return sum(ImageStat.Stat(patch).mean) / 3

        baseline = evidence / "01-firefox-dolphin-kate-libadwaita.png"
        pointer.move(1320, 720, "Review-A")
        capture(baseline)
        light = appearance(baseline, next(c for c in first_clients if c["class"].lower() == "zenity"))
        close_group(first, first_classes)

        # Advertise prefer-dark through a Settings-only portal on the
        # private nested bus. No dconf or host portal service is involved.
        inspect()
        portal = sp.Popen([sys.executable, "tests/fixtures/color_scheme_portal.py"],
                          stdout=sp.PIPE, text=True)
        launched.append(portal)
        check(select.select([portal.stdout], [], [], 5)[0]
              and portal.stdout.readline().strip() == "ready", "Private color portal unavailable")
        launch_group(("firefox", "dolphin", "kate", "zenity"))
        previous_theme = os.environ.get("GTK_THEME")
        os.environ["GTK_THEME"] = "Adwaita:dark"
        try:
            launched.append(launch("gtk3"))
        finally:
            if previous_theme is None:
                os.environ.pop("GTK_THEME", None)
            else:
                os.environ["GTK_THEME"] = previous_theme
        until(lambda: first_classes <= {c["class"].lower() for c in inspect()[1]}
              and any(c["title"] == "GTK 3 theme probe" for c in inspect()[1]),
              "Dark scheme review clients did not map")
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
        time.sleep(.6)
        dark_image = evidence / "02-libadwaita-prefer-dark.png"
        clients = {c["class"].lower(): c for c in inspect()[1]}
        pointer.move(1320, 720, "Review-A")
        capture(dark_image)
        dark = appearance(dark_image, clients["zenity"])
        check(light > 150 and dark < 100 and light - dark > 90,
              f"Zenity title area did not switch from light to dark: {light:.1f} -> {dark:.1f}")
        (evidence / "application-state.json").write_text(json.dumps({
            "zenity_title_area_mean_rgb": {"default": light, "prefer-dark": dark},
            "gtk3_effective_style": state,
        }, indent=2) + "\n")
        print(f"PASS isolated libadwaita rendered dark: title area RGB mean {light:.1f} -> {dark:.1f}")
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
