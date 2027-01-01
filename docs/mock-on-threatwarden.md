# Threatwarden on the mock client of the kit

For [K4.3](roadmap/K4-addons.md), the adoption in Threatwarden: what happens when a sample of Threatwarden's tests runs on the kit's mock client, with
the [domains](client-facts.md#the-domains) of K1.10. Measured on 2027-01-01, Threatwarden at `23db01c`, on a copy outside the repositories.
Threatwarden was not changed.

## How it was run

- Threatwarden's own harness, changed to build the kit's client, with every domain, in place of its general mock (core, clock, frames, font widths,
  widgets, timers). The rest of its `Tests/mock` stays, loaded after: units, threat, nameplates, spells, ranges, chat, sounds, add-ons. Where it
  defines a name the kit has too, **its file answers**: the run does not prove the kit's units, chat or addons.
- A bridge written for this run, kept outside the kit. It answers `GetLocale`, `GetBuildInfo` and `Settings` from the kit with the data of the tests, and
  is **kinder than the kit**: a missing name answers nil; its files may add a method to every widget; what goes to the chat frame is in `Mock.output`;
  its screen is of 1920 by 1080.
- The libraries are those of Threatwarden's folder, and azeroth-lib `v0.7.1`.

## Results

24 of Threatwarden's 125 test files: threat (calculator, model, state, list, drop, aggro lost, before aggro, pool), units and the API table (scanner,
names, compat), interface (window, widgets, theme, fonts, badge, mob window, level colour), settings (settings and their window, profiles,
commands, start, launcher).

| | On its own mock | On the kit's |
|---|---|---|
| tests run | 1,317 | 1,317 |
| pass | 1,315 | 1,180 |
| fail | 2 | 137 |

The two that fail on its own mock too are in `test_init.lua`: the order of the files, and a list of modules without the legend. The other 101 files
were not run. About 24 minutes of computer time, the first run on its own mock included.

## The failures, by cause

| Cause | Tests | For K4.3 |
|---|---|---|
| the test reads inside Threatwarden's mock of the widgets (`_moving`, `_texCoord`, `_texture`) | 33 | rewrite on `Mock.Look` |
| **a font file is tried on a font string**: the kit answers `false` for a file of an addon ([X2](client-facts.md), seen in the game), so every font object takes the game's font | 16 | see below |
| a control the kit does not have: `Mock.Listeners` (13), `Mock.StepClock` (6), `Mock.FinishAnimations` (1); `math.randomseed`, that the client does not have (1) | 21 | add the two first to the kit, or change the tests |
| places and sizes of windows: the screen a test chooses does not reach the kit through the bridge, and some numbers differ by a rounding only. Mostly the bridge's, not proved one by one | 14 | look again after the adoption |
| the measure of a text: half the height a character in the kit, 6 points in Threatwarden's mock | 9 | take the kit's |
| **`SetFont` of a file that is not there raises** (X1, X2) | 10 | see below |
| a getter of a widget the kit does not have, asked by tests only: `IsClampedToScreen`, `NumLines`, `IsMouseEnabled`, `GetMinMaxValues`, `GetTextureSliceMargins` | 8 | add them to the kit with the adoption |
| a font string with no font: `SetText` raises (X3, seen) | 4 | give the test's font strings a font |
| budgets of memory or of instructions: they count the mock client too | 4 | measure them again on the kit's |
| `GetChildren` asked of a font string | 3 | change the test |
| fails on its own mock too | 2 | Threatwarden's |
| **cause not looked for** | 13 | look again after the adoption |

## What the run corrected in the kit

Nothing: no fact of the kit was found wrong in the failures that were looked at. The one difference that is ours: `GetBuildInfo` gives four of the
client's six values, as nobody but a test asks the last two.

## What K4.3 must know

- **The fonts.** `Theme.lua` of Threatwarden tries each file with `SetFont` on a hidden font string. The game refused files of an addon there, and took
  them on a font object (X2, X10). And its call has no `pcall`: a file that is not there raises. The theme engine of the kit replaces this code; until
  then it is a risk in the game too, **not checked there**.
- Its mock files add methods with `getmetatable(UIParent).__index` and read `_shown`, `_points`, `_parent` inside a widget. Under the kit neither
  works: they need `Mock.Look` and the getters, and a way to add a method to every widget, which the kit does not have. **This is the larger work.**
- `Mock.StepClock` was missed by [Accord](mock-on-accord.md) too.
- What goes to the chat frame is not in `Mock.output`: `Mock.Look(DEFAULT_CHAT_FRAME).messages` has it.
- A test takes its domains with `Mock.Use`.
- What only Threatwarden uses (most of its threat, nameplate and range questions) stays in its mock.
