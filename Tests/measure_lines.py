"""What six curves of 400 points cost beside six straight lines, made and with new data, on the mock client.

Usage: python -X utf8 Tests/measure_lines.py       some seconds; it is not one of the tests

The milliseconds are those of the mock with the kit, not of the game: they say what a curve costs beside a straight line. The least of five
runs is kept, because other programs use the computer too. With 40 points the two points of a curve are far apart, and it is many pieces.
"""
import os
import sys
import time

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(KIT, "tools"))
import run_tests  # noqa: E402


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    result = run_tests.lua_tests(KIT, "Tests/measure_lines.lua", "", time.perf_counter)
    for one in result["failed"]:
        print(one["name"], one["message"], file=sys.stderr)
    if result["failed"]:
        return 1
    print("Six series in a LineChart 600 by 220, on the mock client\n\n| Points of each | Way | Made, ms | New data, ms | Lines drawn |\n|---|---|---|---|---|")
    for one in result["skipped"]:
        points, way, made, again, lines = one["reason"].split()
        print(f"| {points} | {way} | {float(made):.0f} | {float(again):.0f} | {int(lines):,} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
