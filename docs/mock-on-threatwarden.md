# Threatwarden on the mock client of the kit

For [K4.3](roadmap/K4-addons.md), the adoption in Threatwarden: what happens when a sample of Threatwarden's tests runs on the kit's mock client, with
the [domains](client-facts.md#the-domains) of K1.10. Measured on 2027-01-01, Threatwarden at `23db01c`, on a copy outside the repositories, and again
the same day with the controls and getters of [K1.11](roadmap/K1-tools.md#k111--the-controls-threatwardens-tests-ask), on the same commit.
Threatwarden was not changed.

## How it was run

- Threatwarden's own harness, changed to build the kit's client, with every domain, in place of its general mock (core, clock, frames, font widths,
  widgets, timers). The rest of its `Tests/mock` stays, loaded after: units, threat, nameplates, spells, ranges, chat, sounds, add-ons. Where it
  defines a name the kit has too, **its file answers**: the run does not prove the kit's units, chat or addons.
- A bridge written for this run, kept outside the kit. It answers `GetLocale`, `GetBuildInfo` and `Settings` from the kit with the data of the tests, and
  is **kinder than the kit**: a missing name answers nil; its files may add or replace a method of every widget; it answers the fields they read inside a
  widget (`_parent`, `_shown`, `_points`, `_scripts`); what goes to the chat frame is in `Mock.output`; its screen is of 1920 by 1080.
- The libraries are those of Threatwarden's folder, and azeroth-lib `v0.7.1`.
- With K1.11 the same files ran twice. **Same bridge**: only the mock client changed, and its new controls and getters answer where there was nothing.
  **Only `Mock.AddMethod`**: the bridge no longer replaces a method nor answers a field read inside a widget; the methods that Threatwarden's files put
  on widgets go through `Mock.AddMethod`.
- The K1.10 mock ran a second time with the bridge of the same-bridge run, and gave the same 1,180 passes and 137 failures. So that column and the
  next one differ by the kit only, and no test that passed before fails with K1.11.

## Results

24 of Threatwarden's 125 test files: threat (calculator, model, state, list, drop, aggro lost, before aggro, pool), units and the API table (scanner,
names, compat), interface (window, widgets, theme, fonts, badge, mob window, level colour), settings (settings and their window, profiles,
commands, start, launcher).

| | On its own mock | On the kit's, K1.10 | K1.11, same bridge | K1.11, only `Mock.AddMethod` |
|---|---|---|---|---|
| tests run | 1,317 | 1,317 | 1,317 | 1,317 |
| pass | 1,315 | 1,180 | 1,203 | 1,200 |
| fail | 2 | 137 | 114 | 117 |

The two that fail on its own mock too are in `test_init.lua`: the order of the files, and a list of modules without the legend. The other 101 files
were not run.

## The failures, by cause

| Cause | K1.10 | K1.11 | Only `Mock.AddMethod` | What is left, and for K4.3 |
|---|---|---|---|---|
| a field is read inside a widget (`_moving`, `_texCoord`, `_texture`), as Threatwarden's mock allows | 33 | 33 | 36 | rewrite on `Mock.Look`. The three more are the buttons that target a mob: there it is the file of secure buttons that reads `_parent` and `_points` |
| **a font file is tried on a font string**: the kit answers `false` for a file of an addon ([X2](client-facts.md), seen in the game), so every font object takes the game's font | 16 | 16 | 16 | see below |
| a control the kit did not have | 21 | 1 | 1 | `math.randomseed`, which the client does not have. `Mock.Listeners` (13), `Mock.StepClock` (6) and `Mock.FinishAnimations` (1) are in the kit |
| places and sizes of windows: the screen a test chooses does not reach the kit through the bridge, and some numbers differ by a rounding only. Mostly the bridge's, not proved one by one | 14 | 15 | 15 | look again after the adoption |
| the measure of a text: half the height a character in the kit, 6 points in Threatwarden's mock | 9 | 9 | 9 | take the kit's |
| **`SetFont` of a file that is not there raises** (X1, X2) | 10 | 10 | 10 | see below |
| a getter of a widget the kit does not have, asked by tests only | 8 | 1 | 1 | the five of K1.11 are in the kit. One test now reaches `IsSnappingToPixelGrid`, which is not |
| a font string with no font: `SetText` raises (X3, seen) | 4 | 5 | 5 | give the test's font strings a font |
| budgets of memory or of instructions: they count the mock client too | 4 | 4 | 3 | measure them again on the kit's |
| `GetChildren` asked of a font string | 3 | 3 | 3 | change the test |
| `rawequal` of a secret value raises ([S9](client-facts.md)) | — | 1 | 1 | change the test |
| a login again loses the clock: the bridge builds a new client each time, and does not carry it | — | 1 | 1 | the harness of Threatwarden must carry it (`Mock.SetServerTime`) |
| its file **replaces** a method the kit has, and `Mock.AddMethod` does not do that | — | — | 1 | see below |
| fails on its own mock too | 2 | 2 | 2 | Threatwarden's |
| **cause not looked for** | 13 | 13 | 13 | look again after the adoption |

Of the 29 tests that the first run counted as waiting for a control or a getter, 23 pass. The other six: one asks `math.randomseed`, and five stop on
another line of the table (a getter that is not in the kit, a screen, a font string with no font, a secret value, a login again).

## What the run corrected in the kit

Nothing: no fact of the kit was found wrong in the failures that were looked at, in either run. The one difference that is ours: `GetBuildInfo` gives
four of the client's six values, as nobody but a test asks the last two.

## What K4.3 must know

- **The fonts.** `Theme.lua` of Threatwarden tries each file with `SetFont` on a hidden font string. The game refused files of an addon there, and took
  them on a font object (X2, X10). And its call has no `pcall`: a file that is not there raises. The theme engine of the kit replaces this code; until
  then it is a risk in the game too, **not checked there**.
- **Its widgets.** Its mock files add methods with `getmetatable(UIParent).__index` and read `_shown`, `_points`, `_parent` inside a widget. The second
  needs `Mock.Look` and the getters; **this is the larger work.** For the first there is [`Mock.AddMethod`](../Mock/README.md), that only adds: a
  method the client has, on a type that does not have it yet. Sixteen names its files define are the kit's already, and stay the kit's: `Clear`,
  `GetAttribute`, `GetStatusBarTexture`, `HookScript`, `IsForbidden`, `IsProtected`, `RegisterForClicks`, `SetAllPoints`, `SetAlphaFromBoolean`,
  `SetAttribute`, `SetCooldownFromDurationObject`, `SetPoint`, `SetSpriteSheetCell`, `SetStatusBarTexture`, `SetTimerDuration`,
  `SetVertexColorFromBoolean`. In the second run one test needed its version: a frame that says it is forbidden (`IsForbidden`).
- What goes to the chat frame is not in `Mock.output`: `Mock.Look(DEFAULT_CHAT_FRAME).messages` has it.
- A test takes its domains with `Mock.Use`.
- What only Threatwarden uses (most of its threat, nameplate and range questions) stays in its mock.
