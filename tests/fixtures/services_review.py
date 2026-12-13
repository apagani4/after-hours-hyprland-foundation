"""Verify daily services and independent fullscreen on disposable outputs."""
import json
from pathlib import Path
import subprocess as sp
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_audio import Audio, sink_id
from review_session import Session
from spatial_review import until


def main():
    binary, input_binary, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    s = Session(binary)
    keys = Input(input_binary)
    specs = [(1366, 768, 1, 0, 0, 0), (1920, 1080, 1.25, 1, -864, 0)]
    a, b = outputs(*specs)
    prepare()
    with Audio() as audio:
        names = audio.wp("status")
        speakers = sink_id(names, "Review Speakers")
        headphones = sink_id(names, "Review Headphones")
        audio.wp("set-default", speakers)
        s.start("--theme", "viaduct")
        try:
            s.msg("volume-set", "57")
            until(lambda: "0.57" in audio.wp("get-volume", speakers), "Noctalia did not set dummy volume")
            audio.wp("set-default", headphones)
            time.sleep(.65)
            s.msg("volume-set", "38")
            until(lambda: "0.38" in audio.wp("get-volume", headphones), "Noctalia did not follow default device")
            check("0.57" in audio.wp("get-volume", speakers), "Volume was applied to the wrong device")
            inspect()
            sp.run(["notify-send", "Proofs ready", "A note from the disposable review session"], check=True, timeout=5)
            s.msg("panel-toggle", "control-center", "notifications")
            time.sleep(.6)
            capture(evidence / "01-notifications.png")
            keys.key(1)
            inspect()
            sp.run(["wl-copy", "Review text from the clipboard fixture"], check=True, timeout=5)
            s.msg("panel-toggle", "clipboard")
            until(lambda: s.status()["activePanelId"] == "clipboard", "Clipboard history did not open")
            capture(evidence / "02-clipboard.png")
            keys.key(1)
            start_size = next(m["reserved"] for m in read("monitors") if m["id"] == a["id"])
            mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
            launch("kitty", "Review fullscreen")
            until(lambda: len(inspect()[1]) == 1, "Terminal did not map")
            client = inspect()[1][0]
            check(client["monitor"] == a["id"], "Terminal not on the intended output")
            addr = client["address"]
            mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{addr}",action="set"}})', client=client)
            until(lambda: any(w["address"] == addr and w["fullscreen"] == 2 for w in read("clients")),
                  "Fullscreen was not set")
            keys.move(600, 757)
            capture(evidence / "03-fullscreen-output-a.png")
            capture(evidence / "04-independent-output-b.png", "Review-B")
            bpoint = (116, 31)  # Actual overview entry on the rotated output.
            keys.move(*bpoint, output="Review-B")
            keys.click()
            until(lambda: str(s.status()["activePanelId"]).endswith(":spatial_overview"),
                  "Other output's bar did not respond")
            capture(evidence / "05-overview-other-output.png", "Review-B")
            keys.key(1)
            mutate("dispatch", f'hl.dsp.window.fullscreen({{window="address:{addr}",action="unset"}})', client=client)
            until(lambda: all(w["fullscreen"] == 0 for w in read("clients")), "Fullscreen was not released")
            time.sleep(.45)
            end_size = next(m["reserved"] for m in read("monitors") if m["id"] == a["id"])
            check(start_size == end_size and end_size[3] > 0, "Exclusive dock zone did not recover")
            capture(evidence / "06-return-to-tiled.png")
            (evidence / "results.json").write_text(json.dumps({
                "volume_speakers": 0.57, "volume_headphones": 0.38,
                "displays": specs, "reserved_before": start_size, "reserved_after": end_size,
                "audio_method": "isolated PipeWire and WirePlumber with two software sinks"
            }, indent=2))
            print("PASS private notifications, clipboard, volume and device change, fullscreen and independent shell")
        finally:
            s.stop()


if __name__ == "__main__":
    main()
