"""Verify opt-in allowlisted true-fullscreen relocation on the same monitor."""
from pathlib import Path
import sys
import time

from review import check, inspect, mutate, outputs, read
from review_apps import launch, prepare
from spatial_review import until


def client_by_title(title):
    return next((client for client in inspect()[1] if client.get("title") == title), None)


def fullscreen(client):
    mutate("eval", f'hl.dispatch(hl.dsp.window.fullscreen({{window="address:{client["address"]}",action="set"}}))',
           client=client)


def main():
    repo = Path(sys.argv[1]).resolve()
    outputs((1920, 1080, 1, 0, -1920, 0), (1920, 1080, 1, 0, 0, 0))
    prepare()

    mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
    mutate("dispatch", 'hl.dsp.focus({workspace=2})')
    until(lambda: next(m for m in inspect()[0] if m["name"] == "Review-A")
          ["activeWorkspace"]["id"] == 2, "Could not create an empty Review-A workspace")
    mutate("dispatch", 'hl.dsp.focus({workspace=1})')
    until(lambda: next(m for m in inspect()[0] if m["name"] == "Review-A")
          ["activeWorkspace"]["id"] == 1, "Could not return to Review-A workspace 1")
    print("A4_WORKSPACES_BEFORE", read("workspaces"))

    module = str(repo / "config/hypr/game-workspace.lua")
    output_b_before = next(m for m in inspect()[0] if m["name"] == "Review-B")["activeWorkspace"]["id"]

    # A configured allowlist is inert unless the explicit opt-in switch is on.
    mutate("eval", f'dofile("{module}")({{enabled=false,classes={{["SyntheticX11"]=true}}}})')
    game_process = launch("gtkx11", "Disabled synthetic game")
    native_process = None
    try:
        until(lambda: client_by_title("Disabled synthetic game"), "Disabled XWayland client did not map")
        game = client_by_title("Disabled synthetic game")
        check(game["xwayland"] and game["class"].lower() == "syntheticx11",
              f"Disabled fixture has an unexpected identity: {game}")
        origin_workspace = game["workspace"]["id"]
        origin_monitor = game["monitor"]
        fullscreen(game)
        until(lambda: (current := client_by_title("Disabled synthetic game")) is not None
              and current["fullscreen"] == 2, "Synthetic XWayland game did not enter fullscreen")
        check(client_by_title("Disabled synthetic game")["workspace"]["id"] == origin_workspace,
              "Disabled game isolation moved a fullscreen client")
        mutate("eval", f'hl.dispatch(hl.dsp.window.close({{window="address:{game["address"]}"}}))', client=game)
        until(lambda: client_by_title("Disabled synthetic game") is None,
              "Could not close the disabled synthetic client")
        if game_process.poll() is None:
            game_process.terminate()
            game_process.wait(timeout=5)

        mutate("eval", f'dofile("{module}")({{enabled=true,classes={{["SyntheticX11"]=true}}}})')
        game_process = launch("gtkx11", "Allowlisted synthetic game")
        until(lambda: client_by_title("Allowlisted synthetic game"), "Allowlisted XWayland client did not map")
        game = client_by_title("Allowlisted synthetic game")
        check(game["xwayland"] and game["class"].lower() == "syntheticx11",
              f"Allowlisted fixture has an unexpected identity: {game}")
        origin_workspace = game["workspace"]["id"]
        origin_monitor = game["monitor"]
        fullscreen(game)
        until(lambda: (current := client_by_title("Allowlisted synthetic game")) is not None
              and current["fullscreen"] == 2, "Synthetic XWayland game did not enter fullscreen")
        time.sleep(.2)
        print("A4_FULLSCREEN_STATE", client_by_title("Allowlisted synthetic game"))
        moved = client_by_title("Allowlisted synthetic game")
        check(moved["workspace"]["id"] == 2 and moved["fullscreen"] == 2,
              f"Allowlisted game was not isolated while preserving fullscreen: {moved}")
        check(moved["monitor"] == origin_monitor, f"Game changed monitor during isolation: {moved}")
        check(next(m for m in inspect()[0] if m["name"] == "Review-A")
              ["activeWorkspace"]["id"] == origin_workspace,
              "Game relocation followed to the destination workspace")
        check(next(m for m in inspect()[0] if m["name"] == "Review-B")
              ["activeWorkspace"]["id"] == output_b_before,
              "The independent output changed workspace during isolation")

        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        mutate("dispatch", 'hl.dsp.focus({workspace=2})')
        until(lambda: client_by_title("Allowlisted synthetic game")["fullscreen"] == 2,
              "Returning to the destination lost fullscreen")
        mutate("eval", f'hl.dispatch(hl.dsp.window.close({{window="address:{moved["address"]}"}}))', client=moved)
        until(lambda: client_by_title("Allowlisted synthetic game") is None,
              "Could not close the allowlisted synthetic client")

        mutate("dispatch", 'hl.dsp.focus({monitor="Review-A"})')
        mutate("dispatch", 'hl.dsp.focus({workspace=1})')
        native_process = launch("gtk3")
        until(lambda: client_by_title("GTK 3 theme probe"), "Unlisted native client did not map")
        native = client_by_title("GTK 3 theme probe")
        fullscreen(native)
        until(lambda: client_by_title("GTK 3 theme probe")["fullscreen"] == 2,
              "Unlisted client did not enter fullscreen")
        check(client_by_title("GTK 3 theme probe")["workspace"]["id"] == 1,
              "A non-allowlisted fullscreen window was relocated")
        mutate("eval", f'hl.dispatch(hl.dsp.window.close({{window="address:{native["address"]}"}}))', client=native)
        until(lambda: client_by_title("GTK 3 theme probe") is None, "Could not close the native fixture")

        print("PASS A4 disabled-by-default exact class allowlist, same-monitor free workspace, true fullscreen, no follow, and unlisted fullscreen stays put")
    finally:
        for current in list(inspect()[1]):
            try:
                mutate("eval", f'hl.dispatch(hl.dsp.window.close({{window="address:{current["address"]}"}}))',
                       client=current)
            except Exception:
                pass
        for process in (game_process, native_process):
            if process and process.poll() is None:
                process.terminate()
                process.wait(timeout=5)


if __name__ == "__main__":
    main()
