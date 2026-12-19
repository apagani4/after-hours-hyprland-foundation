"""Exercise the display footer over the owner's reported Settings geometry."""
import json
import os
from pathlib import Path
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs
from review_apps import prepare
from review_session import Session
from spatial_review import until


def settings_client():
    matches = [client for client in inspect()[1]
               if client.get("class") == "dev.noctalia.Noctalia"
               or client.get("initialClass") == "dev.noctalia.Noctalia"]
    check(len(matches) == 1, f"Expected one isolated Noctalia Settings client, found {len(matches)}")
    return matches[0]


def main():
    runtime, input_binary, evidence_root, *layout_arg = sys.argv[1:]
    layout = layout_arg[0] if layout_arg else "floating"
    check(layout in ("floating", "tiled"), f"Unsupported Settings review layout: {layout}")
    os.environ["LANG"] = "es_ES.UTF-8"
    os.environ["LC_ALL"] = "es_ES.UTF-8"
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    displays = outputs((1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0))
    prepare()
    session = Session(runtime)
    pointer = Input(input_binary)
    session.start("--theme", "viaduct")
    try:
        pointer.move(500, 300, "Review-A")
        session.msg("settings-open")
        until(lambda: any(client.get("class") == "dev.noctalia.Noctalia"
                          or client.get("initialClass") == "dev.noctalia.Noctalia"
                          for client in inspect()[1]), "Noctalia Settings window did not open")
        window = settings_client()
        check(window["monitor"] == displays[0]["id"],
              "Settings did not open on the focused negative-origin output")
        if layout == "floating":
            if not window["floating"]:
                mutate("dispatch", f'hl.dsp.window.float({{window="address:{window["address"]}",action="set"}})',
                       client=window)
            mutate("dispatch", f'hl.dsp.window.resize({{window="address:{window["address"]}",'
                   'x=1890,y=1012,relative=false})', client=window)
            until(lambda: settings_client()["size"] == [1890, 1012],
                  "Settings window did not retain the reported 1890×1012 geometry")
            window = settings_client()
            check(window["monitor"] == displays[0]["id"] and window["floating"],
                  "Settings changed output or floating state while resizing")
            capture(evidence / "settings-window-1890x1012-floating.png", "Review-A")
        else:
            if window["floating"]:
                mutate("dispatch", f'hl.dsp.window.float({{window="address:{window["address"]}",action="unset"}})',
                       client=window)
            until(lambda: not settings_client()["floating"],
                  "Settings did not return to tiled layout")
            window = settings_client()
            check(window["monitor"] == displays[0]["id"] and not window["floating"],
                  "Settings left the negative-origin tiled workspace")
            print("TILED_SETTINGS_GEOMETRY", {"at": window["at"], "size": window["size"]})
            capture(evidence / "settings-window-tiled.png", "Review-A")

        session.msg("config-set", "shell.lang", '"es"')
        check(session.panel("displays") == "after-hours/ambient-instrument:displays",
              "Organizar pantallas did not open over Settings")
        time.sleep(.45)
        capture(evidence / "displays-footer-over-settings.png", "Review-A")
        pointer.move(1125, 758, "Review-A")
        pointer.click()
        saved = session.state / "state/after-hours/display-layout.json"
        until(saved.is_file, "Guardar disposición did not persist over the large Settings window")
        record = json.loads(saved.read_text())
        check(record.get("version") == 2 and len(record.get("monitors", {})) == 2,
              "The large-window Save action did not retain both negative and primary outputs")
        capture(evidence / "displays-footer-saved.png", "Review-A")
        print(f"PASS Settings {layout} on negative-origin output; Spanish display footer saved both outputs")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
