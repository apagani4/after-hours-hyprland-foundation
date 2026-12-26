"""Review the opt-in native WindowSwitcher binding in an isolated compositor."""
import os
from pathlib import Path
import subprocess as sp
import sys
import time

from review import Input, capture, check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from review_session import Session
from spatial_review import until


def tab_binds():
    return [bind for bind in read("binds") if bind.get("key") == "TAB"
            and (bind.get("submap") or "") == "" and bind.get("modmask") in (8, 9)]


def switcher_visible():
    _, _, layers = inspect()
    return any(item.get("namespace") == "noctalia-window-switcher"
               for display in layers.values()
               for level in display.get("levels", {}).values()
               for item in level)


def focus(keys, address):
    client = next(item for item in inspect()[1] if item["address"] == address)
    mutate("dispatch", f'hl.dsp.focus({{window="address:{address}"}})', client=client)
    until(lambda: read("activewindow").get("address") == address, "Synthetic target did not receive focus")


def press_alt_tab(keys, reverse=False):
    keys.send("keys", "d56", *( ["d42"] if reverse else [] ), "d15", "u15")
    until(switcher_visible, "Native WindowSwitcher did not open from the Alt+Tab binding")


def release_alt(keys, reverse=False):
    if reverse:
        keys.send("keys", "u42")  # Release Shift while Alt remains held.
    keys.send("keys", "u56")      # Release Alt; native shortcut commits and closes.
    until(lambda: not switcher_visible(), "Native WindowSwitcher did not close on modifier release")


def check_native_binds():
    binds = tab_binds()
    check(len(binds) == 2 and all(b.get("dispatcher") == "HL.Dispatcher(exec_cmd)"
                                  and b.get("description") == "After Hours native window switcher"
                                  for b in binds),
          f"Alt+Tab is not owned exclusively by the native switcher: {binds}")
    check({b.get("modmask") for b in binds} == {8, 9}, "Forward and reverse Alt+Tab binds are not both present")


def main():
    runtime, input_tool, evidence_root = sys.argv[1:]
    evidence = Path(evidence_root)
    evidence.mkdir(parents=True, exist_ok=True)
    displays = outputs((1366, 768, 1, 0, 0, 0))
    check(len(displays) == 1, "Expected the single isolated output")
    prepare()
    keys = Input(input_tool)
    repo = Path(os.environ["AH_REVIEW_REPO"])
    processes = []
    baseline = Session(runtime, repo=repo, profile=Path(os.environ["AH_REVIEW_RUNTIME"]) / "state/baseline-session")
    native = Session(runtime, repo=repo, profile=Path(os.environ["AH_REVIEW_RUNTIME"]) / "state/native-session")
    baseline.start("--theme", "viaduct")
    try:
        processes.append(launch("kitty", "Alt+Tab synthetic A"))
        until(lambda: len(inspect()[1]) == 1, "Synthetic A did not map")
        first = inspect()[1][0]
        processes.append(launch("kitty", "Alt+Tab synthetic B"))
        until(lambda: len(inspect()[1]) == 2, "Synthetic B did not map")
        clients = inspect()[1]
        a = next(item for item in clients if item["title"].endswith("synthetic A"))
        b = next(item for item in clients if item["title"].endswith("synthetic B"))
        baseline_binds = tab_binds()
        check(len(baseline_binds) == 2 and {item.get("description") for item in baseline_binds} == {
                  "After Hours baseline Alt+Tab", "After Hours baseline Alt+Shift+Tab"}
              and all(item.get("dispatcher") != "HL.Dispatcher(exec_cmd)" for item in baseline_binds),
              f"Opt-out did not preserve the portable Alt+Tab cycle: {baseline_binds}")
        focus(keys, b["address"])
        keys.send("keys", "d56", "d15", "u15", "u56")
        until(lambda: read("activewindow").get("address") != b["address"],
              "Portable Alt+Tab stopped cycling while opt-in was off")
        check(not switcher_visible(), "Native WindowSwitcher opened without the opt-in")
        baseline.stop()

        native.start("--theme", "viaduct", "--native-window-switcher")
        native.msg("config-set", "shell.lang", '"es"')
        check(native.msg("config-get", "shell.lang") == "'es'",
              "Nested native WindowSwitcher session did not select Spanish")
        check_native_binds()
        check((native.state / "window-switcher.active").is_file(),
              "Opt-in did not create its isolated reversible ownership record")
        style = native.msg("config-get", "shell.window_switcher.style").strip("'\" ")
        check(style == "compact", f"The fresh native Settings seed did not choose compact: {style}")
        focus(keys, b["address"])
        keys.send("keys", "d56", "d15", "u15")
        until(switcher_visible, "Alt+Tab did not reveal the native WindowSwitcher")
        keys.move(1340, 740, "Review-A")
        capture(evidence / "native-window-switcher-1366.png", "Review-A")
        release_alt(keys)
        until(lambda: read("activewindow").get("address") == a["address"],
              "Releasing Alt did not commit the next native window")

        # A fast tap may release Alt before the shell process has moved
        # keyboard focus to Noctalia. Record the observed fallback explicitly.
        focus(keys, b["address"])
        keys.send("keys", "d56", "d15", "u15", "u56")
        time.sleep(.65)
        if switcher_visible():
            quick_tap = "overlay stayed open; Alt release was not delivered after the focus handoff"
            keys.key(1)  # Keep the isolated test surface clean after the measured result.
            until(lambda: not switcher_visible(), "Escape did not close the fast-tap WindowSwitcher")
        else:
            quick_tap = "overlay closed and committed the next client"
            check(read("activewindow").get("address") == a["address"],
                  "A fast Alt+Tab tap closed without committing the next client")

        focus(keys, b["address"])
        hold_response = native.msg("window-switcher", "hold")
        check(hold_response == "ok", f"Noctalia's hold IPC returned an error: {hold_response}")
        until(lambda: not switcher_visible(), "The hold IPC did not resolve its consumed Alt modifier")
        check(read("activewindow").get("address") == a["address"],
              "The hold IPC closed without activating the selected client")

        focus(keys, a["address"])
        press_alt_tab(keys, reverse=True)
        capture(evidence / "native-window-switcher-reverse-1366.png", "Review-A")
        release_alt(keys, reverse=True)
        until(lambda: read("activewindow").get("address") == b["address"],
              "Alt+Shift+Tab did not commit the previous native window")

        mutate("eval", 'hl.monitor({output="Review-A",mode="1920x1080@60",position="0x0",scale=1,transform=0})')
        until(lambda: inspect()[0][0]["width"] == 1920, "Nested output did not resize to 1920×1080")
        focus(keys, b["address"])
        keys.send("keys", "d56", "d15", "u15")
        until(switcher_visible, "Native switcher did not open at 1920×1080")
        keys.move(1890, 1050, "Review-A")
        capture(evidence / "native-window-switcher-1920.png", "Review-A")
        release_alt(keys)
        until(lambda: read("activewindow").get("address") == a["address"],
              "Native switcher did not commit at 1920×1080")

        mutate("reload")
        until(lambda: len([item for item in tab_binds()
                           if item.get("description") == "After Hours native window switcher"]) == 2,
              "configreloaded did not reapply both owned native bindings")
        check_native_binds()
        focus(keys, b["address"])
        keys.send("keys", "d56", "d15", "u15", "u56")
        until(lambda: read("activewindow").get("address") == a["address"] and not switcher_visible(),
              "Native WindowSwitcher was not deterministic after configreloaded")

        native.stop()
        restored = tab_binds()
        check(len(restored) == 2 and {item.get("description") for item in restored} == {
                  "After Hours baseline Alt+Tab", "After Hours baseline Alt+Shift+Tab"}
              and all(item.get("dispatcher") != "HL.Dispatcher(exec_cmd)" for item in restored),
              f"Restore did not reinstate only the baseline cycle bindings: {restored}")
        check(not (native.state / "window-switcher.active").exists(),
              "Restore left the native WindowSwitcher ownership marker behind")
        print("PASS native Alt+Tab opt-in, compact style, held/reverse, 1366/1920, reload and baseline restore")
        print("Fast Alt+Tab tap:", quick_tap)
        print("Direct hold IPC without Alt held: committed and closed immediately")
    finally:
        for session in (native, baseline):
            if session.process and session.process.poll() is None:
                session.stop()
        for process in processes:
            if process.poll() is None:
                process.terminate()
        for process in processes:
            try:
                process.wait(timeout=4)
            except sp.TimeoutExpired:
                process.kill()
                process.wait(timeout=4)


if __name__ == "__main__":
    main()
