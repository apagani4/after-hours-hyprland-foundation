"""Verify MPRIS from Haruna on a dummy audio graph using synthetic media."""
from pathlib import Path
import subprocess as sp
import sys
import time

from review import capture, inspect, outputs
from review_apps import launch, prepare
from review_audio import Audio
from review_session import Session
from spatial_review import until


def main():
    binary, evidence = sys.argv[1:]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    s = Session(binary)
    outputs((1366, 768, 1, 0, 0, 0))
    prepare()
    media_file = s.root / "work/Archive/Review.mp4"
    sp.run(["ffmpeg", "-nostdin", "-v", "error",
            "-f", "lavfi", "-i", "color=c=0x203839:s=480x270:r=12:d=45",
            "-f", "lavfi", "-i", "sine=frequency=440:duration=45",
            "-af", "volume=0.1", "-metadata", "title=Local listening test",
            "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac", media_file], check=True, timeout=10)
    with Audio():
        s.start("--theme", "viaduct")
        try:
            launch("haruna")
            until(lambda: any(c["class"].endswith("haruna") for c in inspect()[1]), "Haruna did not map")

            def mpris():
                inspect()
                return sp.run(["playerctl", "-l"], text=True, capture_output=True, timeout=5).stdout.strip()

            def haruna(*command):
                inspect()
                return sp.run(["playerctl", "--player", "haruna", *command], text=True,
                              capture_output=True, timeout=5, check=True).stdout.strip()

            until(lambda: "haruna" in mpris().lower(), "Haruna did not provide MPRIS")
            haruna("open", "file:///work/Archive/Review.mp4")
            until(lambda: haruna("status") == "Playing" and "Review.mp4" in haruna("metadata"),
                  "Haruna did not expose playback and metadata for the local clip")
            s.panel("media_ribbon")
            time.sleep(.8)
            capture(evidence / "01-real-player.png")
            s.msg("media", "pause")
            until(lambda: haruna("status") == "Paused", "Media pause did not reach Haruna")
            time.sleep(.8)
            capture(evidence / "02-real-player-paused.png")
            print("PASS Haruna, generated local clip, native MPRIS, pause")
        finally:
            s.stop()


if __name__ == "__main__":
    main()
