"""Verify global Super+1..0 workspace IDs across one, two and three outputs."""
import sys

from review import Input, check, inspect, mutate, outputs, read
from review_apps import prepare
from review_session import Session, repo_for_runtime
from spatial_review import until


def workspace_on(name):
    monitor = next(item for item in read("monitors") if item["name"] == name)
    return monitor["activeWorkspace"]["id"]


def focused_output():
    return next(item["name"] for item in read("monitors") if item["focused"])


def press(keys, digit):
    keys.send("keys", "d125", f"d{digit}", f"u{digit}", "u125")


def main():
    runtime, input_tool = sys.argv[1:]
    prepare()
    session = Session(runtime, repo=repo_for_runtime(runtime))
    keys = Input(input_tool)
    session.start("--theme", "viaduct", "--super-launcher")
    try:
        initial = inspect()[0]
        check(len(initial) == 1, "One-output phase did not start with one nested output")
        one = initial[0]["name"]
        for key, expected in (("6", 6), ("0", 10)):
            mutate("dispatch", f'hl.dsp.focus({{monitor="{one}"}})')
            press(keys, {"0": 11, "6": 7}[key])
            until(lambda: workspace_on(one) == expected, f"Super+{key} did not select global workspace {expected}")
            check(not session.status()["panelOpen"], f"Super+{key} tap opened a shell panel")
        print("PASS one output: workspace 6 and 10")

        for name, position in (("Review-A", "1366x0"), ("Review-B", "2732x0")):
            mutate("output", "create", "headless", name)
            mutate("eval", f'hl.monitor({{output="{name}",mode="1366x768@60",position="{position}",scale=1}})')
        mutate("eval", f'hl.monitor({{output="{one}",disabled=true}})')
        until(lambda: {m["name"] for m in read("monitors")} == {"Review-A", "Review-B"},
              "Two-output topology did not settle")
        for monitor_name, digit, keycode, expected in (("Review-A", "1", 2, 1),
                                                        ("Review-B", "6", 7, 6),
                                                        ("Review-A", "0", 11, 10)):
            mutate("dispatch", f'hl.dsp.focus({{monitor="{monitor_name}"}})')
            keys.send("keys", "d125", f"d{keycode}", f"u{keycode}", "u125")
            until(lambda: workspace_on(monitor_name) == expected,
                  f"Super+{digit} did not select global workspace {expected} on {monitor_name}")
            check(not session.status()["panelOpen"], f"Super+{digit} chord opened a shell panel")
        print("PASS two outputs: IDs 1–10 remain global and follow focused output")

        mutate("output", "create", "headless", "Review-C")
        mutate("eval", 'hl.monitor({output="Review-C",mode="1366x768@60",position="4098x0",scale=1})')
        until(lambda: len(read("monitors")) == 3, "Three-output topology did not settle")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-C"})')
        press(keys, 11)
        until(lambda: read("activeworkspace").get("id") == 10 and focused_output() == "Review-A",
              "Super+0 did not return to the existing global workspace 10")
        check(workspace_on("Review-C") != 10,
              "Workspace 10 unexpectedly became monitor-private on the third output")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-C"})')
        press(keys, 9)
        until(lambda: workspace_on("Review-C") == 8 and focused_output() == "Review-C",
              "Super+8 did not create an unassigned global workspace on the third output")
        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        press(keys, 7)
        until(lambda: read("activeworkspace").get("id") == 6 and focused_output() == "Review-B",
              "Super+6 did not return to the existing global workspace 6")
        print("PASS three outputs: existing workspace IDs follow their owning monitor; unassigned IDs use focus")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
