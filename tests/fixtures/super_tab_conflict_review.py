"""Negative-only review for an external Super+Tab callback without a handle."""
import os
from pathlib import Path
import sys
import time

from review import Input, check, inspect, read
from review_session import Session, repo_for_runtime
from spatial_review import until


def main():
    release, input_tool = sys.argv[1:]
    session = Session(release, repo=repo_for_runtime(release))
    keys = Input(input_tool)
    root = Path(os.environ["AH_REVIEW_RUNTIME"])
    marker = root / "external-super-tab-ran"
    session.start("--theme", "viaduct", "--super-launcher")
    try:
        launcher_log = (root / "launcher.log").read_text()
        check("external bind(s)" in launcher_log and "suspended the After Hours callback" in launcher_log,
              "Startup did not report the external Super+Tab conflict")
        from review import mutate
        mutate("reload")
        until(lambda: any("Super+Tab has 1 external bind(s)" in (session.state / "noctalia.log").read_text()
                          for _ in [0]), "Noctalia did not log its configreloaded conflict handling")
        binds = [b for b in read("binds") if b.get("modmask") == 64 and b.get("key") == "TAB"
                 and (b.get("submap") or "") == ""]
        check(len(binds) == 1 and binds[0].get("description") == "External legacy Super+Tab",
              f"After Hours duplicated or removed the external callback: {binds}")
        keys.send("keys", "d125", "d15", "u15", "u125")
        until(marker.exists, "The isolated external callback did not run")
        check(session.status().get("activePanelId") != "after-hours/ambient-instrument:spatial_overview",
              "The negative external callback unexpectedly toggled Overview")
    finally:
        session.stop()
    restored = [b for b in read("binds") if b.get("modmask") == 64 and b.get("key") == "TAB"
                and (b.get("submap") or "") == ""]
    check(sum(b.get("description") == "External legacy Super+Tab" for b in restored) == 1,
          "Restore changed the unknown external callback")
    print("PASS negative external Super+Tab fixture: diagnosed, left intact and no duplicate registered")


if __name__ == "__main__":
    main()
