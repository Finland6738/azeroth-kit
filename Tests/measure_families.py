"""The memory of the lists of charts and of tables, as a second folder of an addon loads them, on the mock client.

Usage: python -X utf8 Tests/measure_families.py       some seconds; it is not one of the tests

It is Lua 5.1, 64-bit (lupa), and not the game, after a full collection of the garbage. The files are loaded and nothing is made.
"""
import os
import sys

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(KIT, "tools"))
import run_tests  # noqa: E402

WHAT = {"line": "`LineChart.xml` alone", "charts": "all the charts: `LineChart.xml` and `Charts.xml`", "data": "`Data.xml`",
        "second": "a second folder with the charts and the tables, `Progress.xml` with them"}
NEEDS = {"line": "Base, Progress", "charts": "Base, Progress", "data": "Inputs, and with it Base, Actions, Range",
         "second": "Inputs, and with it Base, Actions, Range"}


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    rows, core = [], None
    for case in WHAT:
        result = run_tests.lua_tests(KIT, "Tests/measure_families.lua", f"cost > {case}")
        for one in result["failed"]:
            print(one["name"], one["message"], file=sys.stderr)
        if result["failed"] or len(result["skipped"]) != 1:
            return 1
        what, core, needs, own = result["skipped"][0]["reason"].split()
        rows.append(f"| {WHAT[what]} | {float(own):.0f} | {NEEDS[what]}: {float(needs):.0f} |")
    print(f"The core, `Kit.xml`: {float(core):.0f} KB\n")
    print("| The lists | Their files, KB | What they need over the core, KB |\n|---|---|---|")
    print("\n".join(rows))
    return 0


if __name__ == "__main__":
    sys.exit(main())
