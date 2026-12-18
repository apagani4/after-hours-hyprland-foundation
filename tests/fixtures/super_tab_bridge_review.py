"""Verify replacement, config reload, and restoration of the owner's Lua bridge."""
from pathlib import Path
import json
import os
import subprocess as sp
import sys

from review import Input, check, inspect, mutate
from review_apps import prepare
from review_session import Session
from spatial_review import until


def tab_binds(description):
    return [bind for bind in json.loads(sp.check_output(["hyprctl", "-j", "binds"], text=True))
        if bind.get("modmask") == 64 and bind.get("key") == "TAB"
        and (bind.get("submap") or "") == "" and bind.get("description") == description]


def press_super_tab(keys):
    keys.send("keys", "d125", "d15", "u15", "u125")


def main():
    runtime, input_tool = sys.argv[1:]
    prepare()
    keys = Input(input_tool)
    session = Session(runtime, repo=Path(os.environ["AH_REVIEW_REPO"]))
    session.start("--theme", "viaduct")
    try:
        marker = Path(os.environ["AH_REVIEW_RUNTIME"]) / "base-super-tab-ran"
        check(len(tab_binds("After Hours overview")) == 1,
              "The session did not replace the exact base callback handle with one owned bind")
        check(not tab_binds("After Hours baseline overview"),
              "The bridge's base callback survived replacement")
        press_super_tab(keys)
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:spatial_overview",
              "Super+Tab did not open Overview exactly once")
        check(not marker.exists(), "Base IPC callback ran alongside the session toggle")
        keys.key(1)
        until(lambda: not session.status()["panelOpen"], "Escape did not close the bridge test Overview")

        mutate("reload")
        until(lambda: len(tab_binds("After Hours overview")) == 1,
              "The staged binding did not survive configreloaded")
        check(not tab_binds("After Hours baseline overview"),
              "The owner bridge was duplicated after configreloaded")
        press_super_tab(keys)
        until(lambda: session.status().get("activePanelId") ==
              "after-hours/ambient-instrument:spatial_overview",
              "Super+Tab was not deterministic after configreloaded")
        check(not marker.exists(), "The base callback caused a double toggle after configreloaded")
        keys.key(1)
        until(lambda: not session.status()["panelOpen"], "Escape did not close Overview after configreloaded")

        session.stop()
        until(lambda: len(tab_binds("After Hours baseline overview")) == 1,
              "Session restore did not reinstate exactly one owner callback handle")
        check(not tab_binds("After Hours overview"), "The temporary After Hours callback survived restore")
        press_super_tab(keys)
        until(marker.exists, "Restored owner callback did not run its IPC bridge marker")
        print("PASS owner Super+Tab bridge replacement, no double toggle, configreloaded, and restore")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
