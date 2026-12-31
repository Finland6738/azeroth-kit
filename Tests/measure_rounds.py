"""What the round charts cost beside three series of columns, made and with new data, on the mock client.

Usage: python -X utf8 Tests/measure_rounds.py       some seconds; it is not one of the tests

The milliseconds are those of the mock with the kit, not of the game: they say what a round chart costs beside one that is in use. The least of
five runs is kept, because other programs use the computer too.
"""
import os
import sys
import time

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(KIT, "tools"))
import run_tests  # noqa: E402

WHAT = {"ring": "a ring of 6 parts", "rings": "3 rings of 6 parts", "radar": "a radar, 3 profiles of 8 values", "polar": "a polar area of 6 parts",
        "columns": "a BarChart, 3 series of 8 values"}


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    result = run_tests.lua_tests(KIT, "Tests/measure_rounds.lua", "", time.perf_counter)
    for one in result["failed"]:
        print(one["name"], one["message"], file=sys.stderr)
    if result["failed"]:
        return 1
    print("Charts of 360 by 220, on the mock client\n\n| What | Made, ms | New data, ms | Pieces of a picture | Lines | All that is on the screen |\n"
          "|---|---|---|---|---|---|")
    for one in result["skipped"]:
        what, made, again, pieces, lines, every = one["reason"].split()
        print(f"| {WHAT[what]} | {float(made):.1f} | {float(again):.1f} | {pieces} | {lines} | {every} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
