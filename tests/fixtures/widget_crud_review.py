"""Focused local widget CRUD review inside nested-review.sh."""
import json
from pathlib import Path
import sys
import time

from review import Input, capture, check, outputs
from review_session import Session
from spatial_review import until
from widget_catalog_review import install_native_catalog


def main():
    runtime, device, destination = sys.argv[1:]
    evidence = Path(destination)
    evidence.mkdir(parents=True, exist_ok=True)
    outputs((1920, 1080, 1, 0, 0, 0))
    session = Session(runtime)
    pointer = Input(device)
    data = session.state / "state/noctalia/plugins/data/after-hours/ambient-instrument"
    board = data / "day-board.json"
    schedule = data / "weekly-schedule.json"

    def read(path):
        return json.loads(path.read_text())

    def click(x, y):
        pointer.move(x, y)
        pointer.click(allow_hover_redraw=True)
        time.sleep(.25)

    def shot(name):
        time.sleep(.35)
        capture(evidence / (name + ".png"))

    session.start("--theme", "paper", "--mode", "ambient")
    try:
        session.stop()
        install_native_catalog(session, 1920, 1080)
        session.start("--theme", "paper", "--mode", "ambient", register=False)
        session.stop()
        session.start("--theme", "paper", "--mode", "ambient", register=False)
        session.msg("config-set", "shell.lang", '"es"')
        shot("00-normal-after-restart")
        session.stop()
        board.write_text('{"version":1,"tasks":[],"notes":""}')
        schedule.write_text('{"version":1,"blocks":[]}')
        session.start("--theme", "paper", "--mode", "ambient", register=False)
        session.msg("config-set", "shell.lang", '"es"')
        session.panel("day_board_panel")
        shot("01-tasks-empty")
        click(790, 414)
        for _ in range(9):
            pointer.keys(*(["d30", "u30"] * 10))
        pointer.key(28)
        until(lambda: len(read(board)["tasks"]) == 1, "Task was not added")
        check(read(board)["tasks"][0]["title"] == "a" * 80, "Task title limit failed")
        click(760, 580)
        for key in (49, 24, 20, 30):
            pointer.key(key)
        shot("02-note-draft")
        click(700, 463)
        until(lambda: read(board)["tasks"][0]["done"], "Task did not complete")
        check(read(board)["notes"] == "", "Completing a task committed the note draft")
        shot("03-completed")
        click(1172, 680)
        until(lambda: read(board)["notes"] == "nota", "Note did not save")
        shot("04-note-saved")
        click(1220, 463)
        until(lambda: not read(board)["tasks"], "Task did not delete")
        pointer.key(1)
        session.panel("weekly_schedule_panel")
        shot("05-week-empty")
        click(1250, 411)
        shot("06-day-picker")
        click(700, 475)
        click(990, 451)
        for _ in range(9):
            pointer.keys(*(["d30", "u30"] * 10))
        click(960, 491)
        until(lambda: len(read(schedule)["blocks"]) == 1, "First weekly block missing")
        first = read(schedule)["blocks"][0]
        check(first["day"] > 1 and first["title"] == "a" * 80,
              f"Unexpected first block: {first}")
        click(1250, 411)
        click(700, 447)
        click(990, 451)
        pointer.key(50)
        click(960, 491)
        until(lambda: len(read(schedule)["blocks"]) == 2, "Second weekly block missing")
        blocks = read(schedule)["blocks"]
        check({item["day"] for item in blocks} == {1, first["day"]}, "Days are not distinct")
        shot("07-week-editor-order")
        pointer.key(1)
        time.sleep(16)
        shot("08-week-widget-order")
        session.panel("weekly_schedule_panel")
        click(1250, 540)
        until(lambda: len(read(schedule)["blocks"]) == 1, "Weekly block did not delete")
        check(read(schedule)["blocks"][0]["id"] == first["id"], "Wrong block deleted")
        saved_board, saved_schedule = read(board), read(schedule)
        session.stop()
        session.start("--theme", "paper", "--mode", "ambient", register=False)
        check(read(board) == saved_board and read(schedule) == saved_schedule,
              "Restart changed persisted widget content")
        shot("09-extreme-after-restart")
        print("PASS task CRUD, note isolation and weekly CRUD with restart")
    finally:
        if session.process and session.process.poll() is None:
            session.stop()


if __name__ == "__main__":
    main()
