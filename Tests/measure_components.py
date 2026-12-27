"""What it costs to make 1,000 of each component: milliseconds and memory, made new and used again from the pool.

Usage: python -X utf8 Tests/measure_components.py      about a minute at most; it is not one of the tests

It runs on the mock client, so the milliseconds are those of the mock with the kit, not of the game: they say which component costs more
than another, and whether a change made one slower. The KB hold what the mock remembers of each region, and are more than in the game.
The least of three runs is kept, because other programs use the computer too.
"""
import os
import sys
import time

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(KIT, "tools"))
import run_tests  # noqa: E402

RUNS, LIMIT = 3, 50


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    best, start, runs = {}, time.perf_counter(), 0
    while runs < RUNS and time.perf_counter() - start < LIMIT * runs / (runs + 1) + 1:
        result = run_tests.lua_tests(KIT, "Tests/measure_components.lua", "", time.perf_counter)
        for one in result["failed"]:
            print(one["name"], one["message"], file=sys.stderr)
        if result["failed"]:
            return 1
        for one in result["skipped"]:
            name, now = one["name"].split(" > ")[-1], [float(value) for value in one["reason"].split()]
            best[name] = [min(pair) for pair in zip(best.get(name, now), now)]
        runs += 1
    frame, kb, _, _, put, more = best.pop("bare")
    print(f"1,000 of each on the mock client, the least of {runs} runs\n")
    print("| Component | Made new, ms | KB | Used again, ms | KB more | Released, ms | Another theme, ms |\n|---|---|---|---|---|---|---|")
    for name, values in best.items():
        print(f"| {name} | " + " | ".join(f"{value:,.0f}" for value in values) + " |")
    print(f"\nA bare frame: {frame:.0f} ms, {kb:,.0f} KB. The methods of a class copied on it: {put:.1f} ms, {more:.0f} KB.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
