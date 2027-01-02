# What was not seen in the game

The first release, `v1.0.0`, is proved by the tests on the mock client, and only in part in the game. On 2027-01-01 the owner chose to take the rest as good, to release, and to correct later what turns out wrong. Of `v1.1.0` (2027-01-02) nothing that is new was seen in the game.
This page says what that rest is. A line goes away when somebody saw the thing in the game, with the date in its step of [the roadmap](roadmap/README.md).

## Known defects, still open

| What | What it can cause |
|---|---|
| The words of a `TextArea` cannot always be selected with the mouse once something was written in it (seen on 2026-12-29 and 2027-01-01, right in a later try the same day). The cause is not known | the player selects with the keyboard, or cannot copy a part of what they wrote. A `CopyBox` is not touched |
| Curved lines one on the other may cross zero ([K3.27, K3.28](roadmap/K3-widgets.md)) | a chart that goes a little under its ground between two points |

## Corrected, and not seen again

The corners of round things at each height, a disabled button that was white when its window opened, the squares of the heatmap, the cases of the ScatterPlot in the gallery, the frame of a unit closed in a fight.
Each is in [the corrections](roadmap/K3-widgets.md#corrections-from-the-check-in-the-game).

## Never seen

| What | Where it is tried |
|---|---|
| The violet of a boss, the white of a shield, the colours of a level ([K3.18, K3.19](roadmap/K3-widgets.md)) | [the gallery](../Gallery/README.md#a-boss-and-a-shield) |
| The [limits of a level and the violet of a boss](look.md#the-bars-of-who-is-on-the-screen) decided on 2027-01-02 ([K3.37](roadmap/K3-widgets.md#k337--other-limits-of-a-level-and-a-boss-always-violet)), not released yet | [the gallery](../Gallery/README.md#the-level-beside-yours) |
| The frames of a party, a raid and the pets with real players ([K3.20, K3.23](roadmap/K3-widgets.md)) | `/kitg units` |
| The effects on a unit, how many times they are there, the pictures of the spells ([K3.22, K3.31](roadmap/K3-widgets.md)) | `/kitg units` |
| The charts, but for the columns, seen on 2027-01-01 ([K3.24 to K3.30](roadmap/K3-widgets.md)) | `/kitg part 4`, `/kitg components` |
| The [colour of what is on](look.md#the-colour-of-what-is-on) and the windows [at 50 and 200 %](look.md#the-scale-an-addon-asks) ([K3.34](roadmap/K3-widgets.md#k334--wider-windows-and-the-colour-of-what-is-on)) | `/kitg part 5`, `/kitg part 1` |
| The fifth badge of a state ([K3.32](roadmap/K3-widgets.md)) and a text at a size of its own ([K3.33](roadmap/K3-widgets.md)) | `/kitg look bars`, `/kitg components` |
| [A name in any alphabet](look.md#a-name-in-any-alphabet) ([K3.35](roadmap/K3-widgets.md#k335--the-font-follows-the-letters-of-a-name)): that no name is boxes, with the three choices of the font; how it sits in a row, on a bar and when it is cut | `/kitg look texts`, and the name of a player in Korean or Cyrillic in an addon |
| [A family in a second folder](../UI/README.md#a-family-in-a-folder-of-its-own) ([K3.36](roadmap/K3-widgets.md#k336--a-family-in-a-folder-loaded-when-it-is-needed)): that the game loads it and its table and charts are drawn; whether it can be loaded in a fight; the package with its two folders made by the packager | the first addon that takes it; the gallery has no second folder |
| Lines 52, 64, 65 and 66 to 69 of [the checks for the game](client-facts.md#checks-for-the-game) | `/kitg auto`, `/kitg eye` |
| The kit inside an addon that people use, for hours, in raids | the first addon, [K4.3](roadmap/K4-addons.md) |

Also never tried for real: the [workflows](../tools/README.md#the-workflows) of the release, the wiki and CurseForge, which ran only as trials.
