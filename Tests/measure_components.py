"""What it costs to make 1,000 of each component: milliseconds and memory, made new and used again from the pool.

Usage: python -X utf8 Tests/measure_components.py            every component, some minutes; it is not one of the tests
       python -X utf8 Tests/measure_components.py marks:     only what has this in its name: here the marks along a health, some seconds
       python -X utf8 Tests/measure_components.py absorb:    the same for the white of a shield on a health
       python -X utf8 Tests/measure_components.py group:     the frames of a party of 5 and of a raid of 40, with their effects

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
    wanted = sys.argv[1] if len(sys.argv) > 1 else ""
    best, start, runs = {}, time.perf_counter(), 0
    while runs < RUNS and time.perf_counter() - start < LIMIT * runs / (runs + 1) + 1:
        result = run_tests.lua_tests(KIT, "Tests/measure_components.lua", wanted, time.perf_counter)
        for one in result["failed"]:
            print(one["name"], one["message"], file=sys.stderr)
        if result["failed"]:
            return 1
        for one in result["skipped"]:
            name, now = one["name"].split(" > ")[-1], [float(value) for value in one["reason"].split()]
            best[name] = [min(pair) for pair in zip(best.get(name, now), now)]
        runs += 1
    bare = best.pop("bare", None)
    print(f"On the mock client, the least of {runs} runs")
    marks = {name.partition(": ")[2]: best.pop(name) for name in list(best) if name.startswith("marks: ")}
    shields = [best.pop(name) for name in list(best) if name.startswith("absorb: ")]
    groups = {name.partition(": ")[2]: best.pop(name) for name in list(best) if name.startswith("group: ")}
    if groups:
        print("\nA group on the screen, with the effects on each: not the time of the game\n\n| People | Places | Frames of the client | The buttons, ms | The places, ms | "
              "In how many frames of the game | The longest, ms | KB | Somebody came, ms | The health of one, ms | Another target, ms |\n" + "|---" * 11 + "|")
    for name, (seats, made, buttons, every, longest, frames, kept, *times) in groups.items():
        print(f"| {name} | {seats:.0f} | {made:,.0f} | {buttons:.0f} | {every:.0f} | {frames:.0f} | {longest:.0f} | {kept:,.0f} | " + " | ".join(f"{value:.1f}" for value in times) + " |")
    if best:
        print("\n1,000 of each:\n\n| Component | Made new, ms | KB | Used again, ms | KB more | Released, ms | Another theme, ms |\n|---|---|---|---|---|---|---|")
    for name, values in best.items():
        print(f"| {name} | " + " | ".join(f"{value:,.0f}" for value in values) + " |")
    if marks:
        print("\nThe marks of one StatusBar: not the time of the game, which the report of the gallery says\n\n| The greatest health | StatusBars | Frames | Textures | Made and placed, ms | KB | Bar used again, ms | Another greatest health, ms | "
              "Another value, ms | Another value without marks, ms |\n|---|---|---|---|---|---|---|---|---|---|")
    for name, (bars, frames, textures, made, kept, *times) in marks.items():
        print(f"| {name} | {bars:.0f} | {frames:.0f} | {textures:.0f} | {made:.2f} | {kept:,.0f} | " + " | ".join(f"{value:.2f}" for value in times) + " |")
    for count, made, kept, *times in shields:
        print(f"\nWhat a shield covers, on {count:.0f} StatusBars together, all hidden: not the time of the game\n\n| Made, ms | KB | Another shield, ms | Another value, ms | Another value without a shield, ms |\n|---|---|---|---|---|")
        print(f"| {made:.2f} | {kept:,.0f} | " + " | ".join(f"{value:.2f}" for value in times) + " |")
    if bare:
        frame, kb, _, _, put, more = bare
        print(f"\nA bare frame: {frame:.0f} ms, {kb:,.0f} KB. The methods of a class copied on it: {put:.1f} ms, {more:.0f} KB.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
