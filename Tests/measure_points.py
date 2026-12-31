"""What points, bubbles and the heatmap cost beside three series of columns, made and with new data, on the mock client.

Usage: python -X utf8 Tests/measure_points.py       under a minute; it is not one of the tests

The milliseconds are those of the mock with the kit, not of the game: they say what these charts cost beside one that is in use. The least of
five runs is kept, because other programs use the computer too.
"""
import os
import sys
import time

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(KIT, "tools"))
import run_tests  # noqa: E402

WHAT = {"points": "400 points, 4 series", "bubbles": "60 bubbles, 2 series", "heatmap": "a heatmap of 24 by 7", "columns": "a BarChart, 3 series of 8 values"}


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    result = run_tests.lua_tests(KIT, "Tests/measure_points.lua", "", time.perf_counter)
    for one in result["failed"]:
        print(one["name"], one["message"], file=sys.stderr)
    if result["failed"]:
        return 1
    print("Charts of 360 by 220, on the mock client\n\n| What | Made, ms | New data, ms | All that is on the screen |\n|---|---|---|---|")
    for one in result["skipped"]:
        what, made, again, every = one["reason"].split()
        print(f"| {WHAT[what]} | {float(made):.1f} | {float(again):.1f} | {every} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
