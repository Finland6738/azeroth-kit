# Facts about the client

What the mock client ([Mock/](../Mock/README.md)) answers, and why. A wrong fact here spoils the tests of every addon, so each one has a source, says how sure it
is, and has a test with its id in the name ([Tests/](../Tests/README.md)). How strict the mock client is, and how to ask it for something that may be missing, is in
[ADR 0005](adr/0005-how-strict-the-mock-client-is.md). Written for steps K1.3 and K1.4 on 2026-12-27.

**How sure**, the first word of the last column:

- **seen**: somebody saw it in WoW Forever, on the date of the source.
- **read**: it is in a source below, and nobody of us tried it.
- **guessed**: no source says it. The guess is ours, and is written with its reason.
- **unknown**: we did not even guess. The mock client raises an error that says so.
- **chosen**: not a fact of the client, but a choice that makes a test give the same result on every computer.

What is guessed or unknown is in the [checks for the game](#checks-for-the-game), a few minutes in all.

## The copies

Each answer was measured by running the mock client of each repository, at `origin/main` of 2026-12-27.

| Letter | Repository | Commit |
|---|---|---|
| A | azeroth-accord | `fc18c658` |
| T | azeroth-threatwarden | `8ca9611` |
| U | azeroth-unspoken | `0165bc2` |
| P | azeroth-prestige | `c4abfe6` |
| F | finland-dragon-credit-points | `f0f5e93` |
| L | azeroth-lib | `e250a3f` |

A, T, P and F come from one ancestor, so four equal answers among them are one witness and not four.

For the widgets, from [Widgets](#widgets) on, the same day: A at `8100e0e3`, the others as above. L has no widgets. "Not measured" means that nobody asked the copies.

## The sources

- **lib M1**, **lib M2**: the checks of azeroth-lib in the game, 2026-12-27, WoW Forever 1.60.1 build 71619, one client:
  [M1](https://github.com/Finland6738/azeroth-lib/blob/main/docs/checklists/M1.md), [M2](https://github.com/Finland6738/azeroth-lib/blob/main/docs/checklists/M2.md), and its ADRs
  [0006](https://github.com/Finland6738/azeroth-lib/blob/main/docs/adr/0006-safe-calls-with-a-state.md) (secrets) and 0008 (the text of an error).
- **the changelogs and the issues** of Accord and Prestige, where a player's report or a check in the game is written down.
- **list**: the functions and the `C_` tables an addon found in the running client, 1.60.1 build 70170, 2026-10-01. It holds no other table, so it says nothing on `os` or `debug`.
- **Blizzard code**: the interface of the game, 1.60.1 build 71619, in the public copy [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), branch `forever`.
- **wowlua 262**: [a recording of one fight](https://github.com/DomenikIrrgang/wowlua/issues/262) by somebody else, WoW Forever 1.60.1 build 70888, 2026-11-15.
- **gallery**: the [checks for the game](#checks-for-the-game), run by [the gallery](../Gallery/README.md#in-the-game) on 2026-12-27, WoW Forever 1.60.1 build 71619, one client, one character.
  Its lines ran as the code of an addon. `UTUU`, `T9 321` and the like are what it printed. Run again on 2026-12-28 (gallery `kit-6b7c0fb`,
  build 71619, interface 16001, one character): where a fact says "line" and that day, it is this run. In it every message of the client named
  `*** ForceTaint_Strong ***` for a line run by the gallery, and the addon for its own code.
- **wiki**: [warcraft.wiki.gg](https://warcraft.wiki.gg/wiki/Lua_functions), which is mostly about retail: true there, likely here.

## The Lua of the client

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| E1 | `load`, `loadfile`, `dofile`, `module`, `io` and `os` are not there | A T P F have an `os` with `time`, `date`, `clock`; U L have all | absent | list for the first four; the gallery, line 7 on 2026-12-28, for `io` and `os` | seen |
| E2 | `tCount` is not there | A P F have it | absent | list | read |
| E3 | `math.randomseed` is not there | T U F L have it | absent | Accord v0.11.0 did not start because of it (its changelog) | seen |
| E4 | `xpcall` gives its other arguments to the function | U: no; the others: yes | yes | lib M1, 3 of 3 | seen |
| E5 | `%d` or `%i` with a number over 32 bits raises | P raises; the others write `-2147483648` | raises | Prestige's changelog, 2026-11-29, for `%d`; gallery for `%i` | seen |
| E6 | the short names `sin`, `cos`, `atan2`… are in degrees; those of `math` in radians | no copy has them | degrees | Blizzard code, `Compat.lua`; wiki; gallery, for `sin` | seen |
| E7 | `CopyTable` gives a table without the metatable; a second argument keeps the inner tables; a table that holds itself never ends | A T P F keep the metatable and follow cycles | as the fact | Blizzard code, `TableUtil.lua`; gallery, for the metatable | seen |
| E8 | an error names the file from the folder of the game, `Interface/AddOns/Addon/File.lua:12:`, and a long name is cut at its beginning | each copy has a name of its own, without that folder | as the fact | lib ADR 0008; Accord's issues 552, 571 and 799 | seen |
| E9 | `string.gfind` and `table.setn` raise and call themselves obsolete | `gfind` works in all six | raise; `gfind` in the client's words | wiki; gallery, for `gfind` | seen |
| E10 | `debug`, `package`, `string.dump` and `math.mod` are not there | U L have the first two; all six the others | absent | the gallery, line 7 on 2026-12-28 | seen |
| E11 | `strsplit` divides at each byte of its first argument, with a limit; `strtrim` takes the bytes to remove | U L have none | as the fact | wiki, its examples | read |
| E12 | `strjoin` with `nil`, a boolean or a table | A T P F write it as a text | refused; the client raises for a boolean | gallery, for a boolean: "attempt to concatenate a boolean value". `nil` and a table were not asked alone | seen |
| E13 | `string.format` takes the place of a value in the text, as in `%2$s %1$s` | not measured | as the fact; a text that mixes places and none is left to Lua | gallery | seen |
| E14 | `strcmputf8i(a, b)` compares two texts whatever their case, letters of UTF-8 taken whole: below 0 when `a` comes first, 0 when they are equal, else above 0 | A calls it, and lives without it; the others not measured | as the fact; an accented letter comes by its number, after its small letter: `é` after `z` | list for the function; the gallery, line 58 on 2026-12-28, for the order | seen |
| E15 | a list (XML) that one addon names twice is loaded in again, and the player sees an error: `Duplicate File Load Detected`, with who names it first and who again. No line named a `.lua` that was loaded twice | not measured | an error of the test, for a list and for a `.lua` | the first start of the gallery `kit-6b7c0fb`, 2026-12-28, interface 16001: the error, and 35 such lines in `FrameXML.log`, which name again also the lists inside. That their `.lua` files run again is likely, not seen | seen |
| B1 | `bit` is the old BitLib: `band bor bxor bnot lshift rshift arshift mod`, and no `ror`, `rol`, `tobit`, `tohex`, `bswap` | A has the eight; P seven, without `mod`; F has LuaBitOp; T U L none | the eight | Prestige's changelog and Accord's SPEC-07, 2026-11-29 and 30; `mod` from Accord and the wiki | seen |
| B2 | its results go from 0 to 2^32 - 1 | F: signed, -2 for `bnot(1)` | unsigned | Prestige, 2026-11-29: `bxor(4294967295, 1)` is 4294967294 | seen |
| B3 | a positive number over 32 bits wraps, a positive fraction is cut, a shift of 32 is one of 0, and `mod` of a negative number keeps its sign | they wrap or cut, each in its way | as the fact; a negative number out of 32 bits or with a fraction, a shift over 32 and `mod` by a negative number are refused | gallery | seen |

## Errors

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| R1 | an error in what the client calls goes to the error handler, and the rest of the frame goes on | U L raise it in the test | as the fact | Blizzard code: its handler is set with `seterrorhandler`; gallery: a ticker whose callback raised went on. That the other timers of the frame go on is our guess | seen |
| R2 | `securecall` and `securecallfunction` give the error to the handler, and nothing to who called | A T P F let the error through; L gives back the handler's answer; U has none | as the fact | wiki; gallery | seen |
| R3 | a function with a hook still gives every result, also a last `nil` | all lose the last `nil` (1 result of 3) | all the results | gallery | seen |
| R4 | an error in a hook goes to the handler, and who called does not see it | all raise it in who called | to the handler | gallery | seen |
| R5 | a line of `debugstack` is `[Interface/AddOns/Addon/File.lua]:12: in function <…:10>` | A T P F give the plain text of Lua; U L none | as the fact | lib ADR 0008. An older form, from the folder of the addon, is in Accord's issues | seen |
| R6 | `CallErrorHandler` gives the handler every argument, and gives back its answer | A T P F give the first only | as the fact | Blizzard code, `ErrorUtil.lua` | read |

## Secret values

A secret is a value the client lets an addon keep and show, but not read. The four copies that have them disagree the most here.

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| S1 | `type` answers the type of what the secret hides | A F U: `"table"`; T P: as the fact; L none | the real type | lib M2; Accord's issue 799 | seen |
| S2 | it can be kept, given to `pcall` and `select`, and be the text of an error | the same | the same | lib M2 | seen |
| S3 | a secret number or text can be joined and formatted, and the result is secret; a boolean and a table raise | all raise for each | as the fact | lib M2 | seen |
| S4 | arithmetic, `#`, a field and a call raise | A F U answer 0 to `#`; A F `nil` to a field | raise | lib M2 | seen |
| S5 | `== nil` works. Compared with a text or a number, a secret raises; the copies answer false | all: false | **false: the mock cannot raise**. Two secrets do raise | lib M2 for a text; gallery for a number and for two secrets | seen |
| S6 | a secret boolean in a condition raises; the other types count as true | all: true | **true: the mock cannot raise** | lib M2 | seen |
| S7 | a secret as the key of a table raises | all keep it | **kept: the mock cannot raise** | lib M2 | seen |
| S8 | `issecrettable` and `canaccesstable` speak of the table itself, not of the secrets it holds | P: `issecrettable({ secret })` is true; T U: false; A F none | of the table | Blizzard's documentation in its code; gallery, for a table that holds a secret | seen |
| S9 | `tonumber` of a secret number is a secret, `rawequal` of two secrets raises, and `secretwrap(nil)` is a secret | plain Lua answers, as if nothing were wrong | as the fact; `secretwrap` of a function and `tonumber` of a text that is no number are refused | gallery | seen |
| S10 | `tostring` of a secret works, and its answer is secret too | T raises | as the fact | lib M2; gallery | seen |
| S11 | `hasanysecretvalues`, `canaccessallvalues`, `canaccesssecrets`, `scrubsecretvalues`, `scrub` and `secretwrap` are there | only P has most of them | there | list; Blizzard's documentation in its code. `secretwrap` and the three functions of line 12 were seen | read |

**S5, S6 and S7 are holes of the mock client**, not only differences: plain Lua asks nobody in these cases. The first was a defect in a released addon. The rule for the code is
one: `issecretvalue` comes before a comparison, a condition and a key.

## Clock and timers

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| C1 | `GetTime` does not change inside a frame | U moves it to the moment of each timer | as the fact | lib M1 | seen |
| C2 | `debugprofilestop` moves inside a frame, in milliseconds since `debugprofilestart` | A T P F: still; U: the real clock; L none | moves with `Mock.Work` | lib M1; "since the start" is from the wiki | seen |
| C3 | `GetTimePreciseSec` moves inside a frame | A T P F: like `GetTime`; U L none | moves | gallery: 0.016 seconds inside a frame | seen |
| C4 | `time`, `date` and `GetServerTime` | U: a fixed moment, in the zone of the computer | one clock, and dates in UTC | in the client they are the computer's clock and the realm's | chosen |
| T1 | the handle of a timer is a userdata | A U: a table | userdata | lib M1; Prestige's changelog, 2026-11-29 | seen |
| T2 | the callback of `NewTimer` and `NewTicker` receives the handle the constructor gave; the one of `After` receives nothing | A T: a table; P F: the same value; U L: nothing | as the fact | gallery, with `NewTimer`; that `NewTicker` does the same is our guess | seen |
| T3 | a handle has `Cancel`, `IsCancelled` and `Invoke` | U L: `Cancel` only; the others: the first two | `Invoke` says that it is missing | wiki; gallery, for `Invoke` and `IsCancelled`; `Cancel` seen | seen |
| T4 | a negative delay raises | only L raises | raises, in the client's words | lib M1, for `After` and `NewTimer`; gallery for `NewTicker` | seen |
| T5 | a delay of 0 runs at the next frame, never inside the call; so does one asked by a callback | U runs them all in one step | as the fact | lib M1 | seen |
| T6 | a ticker that fell behind runs at most once in a frame, and the lost passes do not come back | A T P F: 5 times in one frame; U 4 | once | lib M1: after 500 ms, one pass in the first two frames. "Lost" is what its count of 5 says | seen |
| T7 | the third argument of `NewTicker` is the number of passes, and 0 is no limit | U ignores it; L has no `NewTicker` | as the fact; a negative and a fraction are refused | Blizzard's documentation in its code; gallery for 0 | seen |
| T8 | the callback must be a function | U L take `nil` | raises | wiki; Blizzard's documentation in its code; gallery | seen |
| T9 | in one frame the earliest runs first, and for the same moment the one made last | L: the last made first | as the fact | gallery | seen |
| T10 | a ticker whose callback raises goes on | U L: the error leaves the loop | goes on | gallery | seen |
| T11 | after its last pass a timer does not say that it is cancelled | A T P F: yes; U L have no `IsCancelled` | as the fact | gallery | seen |
| T12 | a ticker keeps its beat: the next pass is counted from when this one was due, not from when it ran | the same in those that have it | as the fact | none. Line 3 counted 97 passes of 100 in 10 seconds, and 96 on 2026-12-28; a lost beat would give as many above about 100 frames a second, and the rate was not written | guessed |

## Widgets

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| W1 | `SetScript` removes the hooks set before it | A T P F keep them; U removes them | removed | wiki, `SetScript` | read |
| W2 | `HookScript` on a script that is not set sets it | all run it | as the fact | wiki, `HookScript` | read |
| W3 | `GetScript` after `HookScript` gives another function, not the script | A T P F: yes; U: another function | as the fact | gallery | seen |
| W4 | `OnShow` and `OnHide` follow what is seen: they run for a child when its parent is shown or hidden, and not for a change under a hidden parent | A P F U run `OnShow` under a hidden parent; T does not | as the fact | wiki, `OnShow` and `OnHide` | read |
| W5 | `Show` of a shown frame and `Hide` of a hidden one run nothing | U runs `OnShow` again | nothing | wiki, `OnShow`: "when a hidden frame is about to become visible" | read |
| W6 | a child runs its script before its parent | A T P F: yes; U runs the parent's only | as the fact | gallery, for `OnShow`; for `OnHide` our guess | seen |
| W7 | a script that the type does not have raises, and `HasScript` answers false | all take any script; A T P F answer true to `HasScript`, U a table | as the fact | Blizzard's documentation in its code: `SetScript` takes only a script the object can have | read |
| W8 | `RegisterEvent` answers true, and raises for an event that does not exist | U raises; the others take any name | as the fact, for the events the interfaces register; `Mock.KnowEvent` adds one | lib M1. The names are in Blizzard's documentation in its code | seen |
| W9 | an event goes to the frames in the order they registered it, not the order they were made | A T P F: as the fact; U has no way to send one | as the fact | gallery. That a frame which registers it again keeps its turn is our guess | seen |
| W10 | `CreateFrame` with a name that is a global already makes a second frame, and the name keeps the first | A T P F raise; U replaces the global | as the fact. A region and a font under a taken name are still refused: nobody asked them | gallery, line 17, on 2026-12-28 | seen |
| W11 | an unknown type of frame raises, and so does an unknown template | U takes any type; all take any template | as the fact | gallery | seen |
| W12 | a child is one level above its parent and has its strata | a child of a parent of level 5: A P F 1, T U 6. All give the strata `MEDIUM` | as the fact | gallery | seen |
| W13 | `OnUpdate` runs after the timers of the frame, and not on a hidden frame | A T P F: as the fact; U runs no `OnUpdate` | as the fact | gallery: in a frame the timers ran before `OnUpdate`; a frame made by a command also had an `OnUpdate` in the frame of the command | seen |
| W14 | `OnSizeChanged` runs at the next frame, also when only the anchors changed the size | no copy runs it | as the fact | gallery | seen |
| W15 | a widget that was given a secret gives back a secret, also in the measures of a text | not measured | as the fact | Blizzard's documentation in its code: the secret aspects of the methods | read |
| W16 | a frame made without a parent has none | A T P F put it in `UIParent`; U: none | none | gallery | seen |
| W17 | an empty text as the template is no template | all take it | as the fact | gallery | seen |
| W18 | `CooldownFrameTemplate` covers its parent and starts hidden | A T P F: shown, with no anchor | as the fact | Blizzard code, `Cooldown.xml` | read |
| W19 | the tooltip has no `OnTooltipSetItem` and no `OnTooltipSetUnit`: `HasScript` answers false | not measured | as the fact | gallery | seen |
| W20 | `SetFrameLevel` on a frame moves by as much the level of what is in it, also of who was given one | not measured | as the fact. `Client.SetLevel` of the kit still looks at each, and finds nothing to move | gallery, line 57, on 2026-12-28 | seen |

## Positions and textures

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| G1 | a point name the client does not have raises | all take it | raises | gallery | seen |
| G2 | an anchor to itself, or one that makes a loop, raises | all take it | raises | gallery | seen |
| G3 | two opposite anchors give the width, whatever `SetWidth` said | A T P: what `SetWidth` said; F U: the anchors | the anchors | gallery | seen |
| G4 | two anchors give a region its size | A T P: 0; F U: as the fact | as the fact | Blizzard code stretches frames by two anchors and gives them no size | read |
| G5 | a region with no point has no sides: `GetLeft` and `GetRect` give nothing | all give nothing | nothing | wiki, `GetLeft`; Blizzard's documentation in its code | read |
| G6 | a point without a region is one on the parent, and `GetPoint` gives the parent | all: as the fact | as the fact | gallery | seen |
| G7 | the size of the screen, in the units of the interface | A T P F: 1920 by 1080; U: 1024 by 768 | 1366 by 768, scale 1; `Mock.SetScreen` changes it | in the client it is the player's screen; the height of 768 is what the game counts at scale 1 | chosen |
| G8 | a frame that was told to move is left with one anchor, on the screen and on no region. At the middle of the screen it is `CENTER` on `CENTER`. Which point a frame gets elsewhere, or one that was dragged, is not known: `TOPLEFT` on `BOTTOMLEFT` is our guess | A T P F keep the anchor it had | as the fact | none for a frame that is not at the middle. Line 20, a frame at the middle that did not move: on 2026-12-27 it kept its anchor; on 2026-12-28 `CENTER nil CENTER -7.2946393629536e-05 0`, an offset that is not the 0 it was given | guessed |
| G9 | the alpha of a texture and the alpha of its vertex colour are one value, kept in 8 bits | A P: one; T F U: two | one, not rounded | gallery | seen |
| G10 | when `UI_SCALE_CHANGED` comes, `GetEffectiveScale` and `GetPhysicalScreenSize` already say the new measures | not measured | as the fact | none: a line of one real pixel is measured again there. The gallery, line 38: `G10 true` three times, and once `G10 false 1`, another scale a second later: a second change of the options or a measure not new yet, not told apart | guessed |
| G11 | `SetTexture` answers `true` also for a file the client does not have, and `GetTexture` then gives `nil`. `IconSlot` of the kit shows the question mark of the game then | not measured | as the fact, for the files a test says it does not have (`Mock.MissingFile`); `SetAtlas` answers false for them, which nobody asked | gallery, line 59, on 2026-12-28. What `GetTexture` gives right after a file the client has was not printed | seen |
| G12 | `SetAllPoints(nil)`, with a `nil` that is written, anchors a region to the whole screen; without an argument, to its parent. `SetPoint` with a written `nil` is taken to do the same: our reading | not measured | as the fact | the owner, 2026-12-28: a texture of a frame of 50 by 50 at the centre, with `SetAllPoints(nil)`: the whole screen turned orange, and `G12 2133.3334960938 2133.3334960938`, the width of the texture and then of `UIParent`. Line 63 | seen |
| G13 | a texture cut in nine (`SetTextureSliceMargins`) that is smaller than its file, in width or in height, is drawn smaller whole: corners and lines are multiplied by the smaller of width / width of the file and height / height of the file, and never by more than 1 | not measured | the corners and the scale, from `Mock.Slice`, for a file whose size a test says (`Mock.FileSize`); nothing is drawn | the owner's picture of a button, 2026-12-28: a file of 64 with a margin of 16, 32 points high (77 by 38 pixels), has corners of 9 to 9.5 pixels, and 16 × 38 / 64 is 9.5. Only that height was measured. The step `shapes` of the gallery asks 16, 20, 24, 32 and 40 | guessed |
| G14 | the opacity given with the colour (the fourth value of `SetVertexColor`) to a texture cut in nine, while an animation of the opacity of what holds it plays, is not seen: the texture is drawn solid until its colour is written again. `SetAlpha` is not lost so | not measured | it does not lose it: G9 holds always | none: a disabled button was white until the pointer went over it (the owner, 2026-12-28), also when its colour was written again a frame later, while the window was still entering. Which of these things makes it is not known. The step `shapes` of the gallery tries them one by one | guessed |
| G15 | `SetVertexOffset(corner, x, y)` moves one corner of a texture from its place, in units of the interface, y upwards: 1 upper left, 2 lower left, 3 upper right, 4 lower right. `GetVertexOffset(corner)` gives it back and `ClearVertexOffsets()` puts all four in their place. The picture is pulled with them | `SimpleTextureBaseAPIDocumentation.lua` of the branch `forever` has the three calls; the numbers of the corners are in its `Constants.lua`, and `Blizzard_ArtifactPerks.lua` moves corners so | the same; what was moved is in `Mock.Look(texture).corners`, and nothing is drawn | the documentation of the client, read on 2026-12-31; the way of y from [the wiki](https://warcraft.wiki.gg/wiki/API:TextureBase_SetVertexOffset). Not seen in the game | read |
| G16 | two textures side by side whose moved corners are at the same places have no hair and no double line between them, also when they are half transparent | not measured | nothing is drawn: a test asks only that the two edges are the same numbers | none: it is how a graphics card fills shapes that share an edge. The step `chartareas` of the gallery shows it | guessed |
| G17 | `SetTexCoord` with eight numbers gives a place in the picture to each corner: upper left, lower left, upper right, lower right, x before y. On a texture whose corners are moved too, when the four places in the picture follow the four on the screen by one rule (moved, turned, made larger), the picture is not bent, whichever way the client cuts the piece in two triangles, and pieces that touch show no line and no step | not measured | nothing is drawn: a test asks only that both are kept, and `Tests/test_round_numbers.lua` that the kit gives such places | [the wiki](https://warcraft.wiki.gg/wiki/API:TextureBase_SetTexCoord) for the order of the eight numbers; the rest is how a graphics card fills a triangle. The step `chartround` of the gallery shows it | guessed |

## Texts and fonts

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| X1 | `SetFont` of a font object answers nothing, and keeps the file, also one of an addon. For a file that is not there it raises `Invalid font asset ... file not found` | A P F: true; T: nothing; U: `nil` | nothing; raises after `Mock.MissingFile` | Threatwarden in the game, 2026-12-20 ([comparison](comparison.md#defects-of-today), 1); the report of the gallery on 2026-12-27 (kit-33dd7b1), for the file kept and the error | seen |
| X2 | `SetFont` of a font string answers `true` for a file of the game. For a file of an addon it answered `false` and kept its font, although a font object draws the same file (X10); one file was taken once, and why is not known. Where a font object had had the file first, it answered `true` for every file asked. For a file that is not there it raises | all: true | `false` for a file under `Interface\AddOns` that no font object has had, which keeps the font, else `true`; raises after `Mock.MissingFile`. The client has both refused and taken such a file: the mock client keeps the refusal, the stricter case | the reports of the gallery on 2026-12-27 (kit-33dd7b1, kit-7977ae8) and lines typed by the owner the same day: five fonts of another addon and the Orbitron of three addons, all `false`; the report of kit-153ef09, six files of the kit and six copies of one, all `true` after a font object; its documentation says less; on 2026-12-28 a font string took at once each of the 11 fonts of the kit | seen |
| X3 | `SetText` on a font string with no font raises `Font not set` | all take it | raises | gallery | seen |
| X4 | with nothing set, `GetText` of a font string and of a button is `nil`, of an edit box an empty text | A T P F: an empty text for a font string | as the fact | gallery | seen |
| X5 | the measure of a text | A: 6 a character at height 12; U: 6, and a line of 14 | a character is half the height, an East Asian one the whole height, a line is the height | the mock client has no font files, so the numbers are the same everywhere | chosen |
| X6 | colour codes and the codes of a link have no width | all count them | no width | gallery | seen |
| X7 | the game's font objects: `FRIZQT__.TTF`, 10, 12 and 16, gold or white, with a shadow | not measured | the six the interfaces use | Blizzard code, `FontStyles.xml` and `Fonts.xml` | read |
| X8 | `SetFont` of a font object needs the flags | not measured | raises without them | Blizzard's documentation in its code: the argument cannot be `nil` | read |
| X9 | `SetFontObject` keeps the colour that `SetTextColor` gave to a text | not measured | as the fact; the shadow is that of the font again | gallery for the colour; for the shadow our guess | seen |
| X10 | a font object keeps the path of a file of an addon, and a text that wears it is measured with that file: so the `false` of X2 says nothing of the file | not measured | as the fact | the owner, 2026-12-27: the Orbitron of an addon that a font string had just refused, on a font object, on a shown text: `GetFont` gave its path and the width was 188.33, where the file takes 187.2 and the game's font about 157. Then the report of kit-153ef09: the six fonts of the kit through font objects, each with a width of its own (JetBrains Mono 202.50, the game's 139.17; Outfit 163.33 to 165.83 and Orbitron 212.50, the game's 177.50), and the owner found them all right on the screen | seen |
| X11 | `SetRotation` of a font string turns what is drawn around its middle, and leaves its width, its height and its anchors as they were | not measured | the measures as the fact; nothing is drawn | none: the method is in the documentation of the client, what it leaves as it was is our guess. The step `chartnames` of the gallery shows the name of an axis that goes upwards | guessed |

## Mouse and keyboard

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| I1 | `Click` on a disabled button does nothing | U runs `OnClick` | nothing | wiki, `Button:Click` | read |
| I2 | a check button changes before its scripts see the click | no copy changes it | as the fact | gallery | seen |
| I3 | `SetText` of an edit box runs `OnTextChanged` with `userInput` false | all: false | false | wiki, `OnTextChanged` | read |
| I4 | `OnTextChanged` runs only when the text changed | U runs it each time | only then | gallery | seen |
| I5 | `Slider:SetValue` clamps, runs `OnValueChanged` with `userInput` false, and does nothing for the same value | T runs it with the value out of the limits; the others do not run it | as the fact | gallery | seen |
| I6 | a frame with a script `OnEnter` hears the mouse come over it, also without `EnableMouse` | not measured | as the fact; a click still asks `EnableMouse` | gallery. That a click still asks it is our guess | seen |
| I7 | a frame that hears the keyboard keeps a key, unless `SetPropagateKeyboardInput(true)`; the client asks at the end of `OnKeyDown` | not measured | as the fact | wiki, `EnableKeyboard`; the gallery, line 28: a new frame kept the key B and the bags did not open. When the client asks was not tried | seen |
| I8 | Escape hides every shown frame of `UISpecialFrames` at once | no copy has `CloseSpecialWindows` | as the fact | Blizzard code, `CloseSpecialWindows`; gallery: in a fight, with a frame of an addon | seen |
| I9 | an edit box with the focus takes the keys and Escape first | not measured | as the fact | wiki, `EnableKeyboard`: the order is the focus of an edit box, then strata, then level; the gallery, line 29: Escape went to the box and the window stayed open | seen |
| I10 | an edit box that is hidden loses the focus | all keep it | loses it | gallery | seen |
| I11 | `GameTooltip:SetOwner` does not hide a tooltip that is shown, and empties it | A T P F leave it shown | as the fact | gallery. That it empties it is our guess | seen |
| I12 | a disabled button gets `OnEnter` only after `SetMotionScriptsWhileDisabled` | not measured | as the fact | gallery | seen |
| I13 | the tooltip of an item, a spell or a link | not measured | what was asked is kept and no line is made, but of an item of the domain `items`; `GetUnit` gives nothing | the mock client has no data of the game; the domain [items](#items-and-spells) makes the line of an item (O6) | chosen |
| I14 | of the frames that hear the keyboard, the one above hears a key first: strata, then level | not measured | as the fact | wiki, `EnableKeyboard` and `SetPropagateKeyboardInput` | read |
| I15 | `GLOBAL_MOUSE_DOWN` comes at every press of the mouse, with the button | not measured | before the `OnMouseDown` of the widget: that order is our guess, and nothing of the kit needs it | Blizzard's documentation in its code; wiki | read |
| I16 | a key that is held down runs `OnKeyDown` once | not measured | `Mock.Key` is one press | gallery | seen |
| I17 | `SetText` of an edit box refuses a secret text, and keeps none | not measured | as the fact; the words of the error are ours | gallery, line 54, on 2026-12-28 | seen |
| I18 | `GetCursorPosition` of an edit box gives where the cursor is, in bytes | A U P: in bytes | as the fact | wiki, `EditBox:GetCursorPosition` | read |
| I19 | a click and the wheel go to the frame above under the pointer that takes them: strata, then level | not measured | `Mock.Under` says which one, with the hit insets of each; what a scroll frame cuts off is not left out | wiki, `EnableMouse` and `Frame Strata` | read |
| I20 | `GetCurrentKeyBoardFocus` gives the edit box that has the keys, nil without one | no copy asks it | as the fact; the kit also lives without the function | gallery, line 55, on 2026-12-28 | seen |
| I21 | what a script does to an edit box while the player selects with the mouse (text, cursor, selection, colours, size or place, a scroll or a new size of what holds it) may lose the selection | not measured | it always loses it, the stricter answer: `Mock.Select` | the owner's walks: on 2026-12-28 words could not be selected in a TextArea, on 2026-12-29 they could until something was written in it. That one of these calls is the cause is not proved: the gallery counts them at the step `area` | chosen |
| I22 | a box of many lines runs `OnCursorChanged` again and again, thousands of times in one step, also with the cursor where it was | not measured | at each frame while such a box has the keyboard; not in a box of one line | the owner's walk of 2026-12-29, the report: 8,046 and 5,064 times in two boxes of many lines, 3 and 18 in two of one line. That it is once a frame, and only with the keyboard, is our guess | seen |
| I23 | whether the client answers a scroll of what holds an edit box with `OnCursorChanged`, and a size given to the box, also the one it had, with `OnTextChanged` and `OnCursorChanged` | not measured | it does not; `Mock.CursorAgain(true)` is the harsh client that does both | nobody saw it. A kit that writes the size at each `OnTextChanged` would then go round at each frame; the gallery counts it at the step `area` | chosen |
| I24 | after `SetMouseClickEnabled(false)` a frame still hears the pointer come and go, and a press goes to what is under it | not measured | as the fact | none: the method is in the documentation of the client, what becomes of the press is our guess. The step `chartlines` of the gallery tries it on a small line in a row | guessed |

## Animations

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| N1 | animations of one order play together, the next order after them; then `OnFinished` of the group | no copy finishes one by time | as the fact | gallery | seen |
| N2 | `Finish` lets the pass that plays get to its end, then runs `OnFinished` with `requested` true; `Stop` runs none | `Finish`: A T P F run it, U does not | as the fact; a group that is paused goes on | wiki, `OnFinished`; gallery. What it does to a paused group is our guess | seen |
| N3 | the animations of a region that is not seen go on | no copy moves them | as the fact | gallery | seen |
| N4 | what a script reads while an animation plays | all: the value set by a script | the same: an animation changes only its time | in the client some values move; no interface of ours should read them then | chosen |
| N5 | `GetSmoothProgress` of an animation that plays says how far it has got, from 0 to 1, after the curve of its smoothing | no copy asks it | as the fact for `OUT`, a quarter of a sine; the other curves are not imitated | gallery, for `OUT` | seen |

## Combat and protected calls

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| K1 | `InCombatLockdown` is still false in `PLAYER_REGEN_DISABLED`, true after it, false in `PLAYER_REGEN_ENABLED` | all answer false out of combat; the order around the events was not measured | as the fact | lib M1 | seen |
| K2 | a protected call in combat does nothing and raises nothing; `ADDON_ACTION_BLOCKED` comes inside the call | only T imitates it | as the fact, and the test fails unless it says `Mock.AllowBlocked()`. The text of the call, `Name:Method()`, is our choice | lib ADR 0006 | seen |
| K3 | the parents of a protected frame, and what it is anchored to, are protected too | not measured | as the fact | wiki, secure execution and tainting | read |
| K4 | `SetPropagateKeyboardInput` is restricted in combat on every frame | not measured | refused | wowlua 262, on a plain frame; Blizzard's documentation in its code; wiki | seen |
| K5 | the protected methods: those the documentation marks, such as `Show`, `Hide`, `SetPoint`, and `SetAttribute` | not measured | those of them the mock client has | Blizzard's documentation in its code; wiki for `SetAttribute` | read |
| K6 | a secure frame can be made in combat: `CreateFrame` raises nothing and gives the frame | not measured | as the fact; the new frame is protected like any other. What a protected call on it does in that fight was not asked | gallery, line 30, on 2026-12-28 | seen |
| K7 | `EnableKeyboard` in combat works on a frame that is not protected | not measured | as the fact | wowlua 262 | seen |
| K8 | `IsProtected` answers whether a frame is protected now, also for what it holds or what is anchored to it, and whether it was made so | not measured | as the fact | wiki, `ScriptRegion:IsProtected`; the gallery, line 56, on 2026-12-28 | seen |
| K9 | a button made with `SecureUnitButtonTemplate` is protected from the start; the template asks for nothing else, and the frame is an ordinary one of the interface with the attributes `unit` and `type…` | not measured | as the fact | Blizzard's code of 1.60.1, build 71619: `SecureTemplates.xml` and `SecureTemplatesBase.xml` (`SecureFrameTemplate`, `protected="true"`) | read |
| K10 | its click looks for `type` and `unit` with the keys held down and the button of the mouse (`shift-type1`), with a star in place of the first (`*type1`) or of the second, then alone; with no `type` it does nothing; `target` makes the unit the target, in a fight too. The work is done by the `OnClick` of the template: a script of ours goes in `PostClick` | not measured | as the fact, and what was asked is written in `Mock.secured`; nobody becomes the target. Not imitated: the client also asks the player's own bindings of the clicks (`C_ClickBindings`), and does nothing for `target` and the menu when the player took them off that click | Blizzard's code of 1.60.1, build 71619: `SecureTemplates.lua` (`SecureUnitButton_OnClick`, `SecureButton_GetModifiedAttribute`, `SECURE_ACTIONS.target`) | read |
| K11 | `SetAttribute` keeps the value and runs `OnAttributeChanged` of the frame each time, also when the value is the one of before | not measured | as the fact | Blizzard's code of 1.60.1, build 71619: the headers of `SecureGroupHeaders.lua` count on it; the step `moved` of the gallery says in its report how many times it was told | read |
| K12 | what the client's own secure code does in a fight is not refused: it shows, sizes, moves and gives a unit to protected frames. A script of an addon that runs inside it is still an addon's, and is refused | not measured | `ui.trust(fn)`: what is inside is not refused, a script of a test or of the kit called from there is | Blizzard's code of 1.60.1, build 71619: `SecureGroupHeaders.lua`, `SecureStateDriver.lua` | read |
| K13 | `SecureGroupHeaderTemplate` and `SecureGroupPetHeaderTemplate` are hidden when made. While one is seen it looks again at `GROUP_ROSTER_UPDATE` (the pets also at `UNIT_PET` and `UNIT_NAME_UPDATE`), when it is shown, and at each change of an attribute; not while its attribute `_ignore` is set | not measured | domain `secure`: as the fact; `Mock.HeaderChanges()` counts the times | Blizzard's code of 1.60.1, build 71619: `SecureGroupHeaders.lua` | read |
| K14 | who is in it: with `showRaid` the members of the groups in `groupFilter`; with `showParty` and `showPlayer` you, then `party1` to `party4`; with `showSolo` you when you are alone. The header of the pets has `pet`, `partypet1` to `partypet4` or `raidpet1` to `raidpet40`, only those that are there | not measured | as the fact, with the attributes the kit uses; another one is an error | Blizzard's code of 1.60.1, build 71619: `SecureGroupHeaders.lua` | read |
| K15 | it makes the buttons that lack, from `template`, also in a fight, and gives each its `unit`; those left over are hidden, with no anchor and no unit. It adds the anchors of `point` and takes away no other, and takes its own size, at least `minWidth` and `minHeight`. With `startingIndex` before the first it makes empty buttons | not measured | as the fact. **What a button does with an anchor left from another `point` was not asked**: the kit clears them itself, out of a fight | Blizzard's code of 1.60.1, build 71619: `SecureGroupHeaders.lua` | read |
| K16 | `RegisterUnitWatch(frame)` has the client show the frame while its `unit` is there and hide it when it is not, in a fight too: at the events of the target, the focus, the pets and the group, and every 0.2 seconds; `UnregisterUnitWatch` ends it and leaves it as it is | not measured | domain `secure`: as the fact | Blizzard's code of 1.60.1, build 71619: `SecureStateDriver.lua` | read |
| K17 | the game's own frames of the units are global names that the game shows by itself, protected but for the last: `PlayerFrame`, which holds `PetFrame` and the bars of a class, `TargetFrame`, which holds the combo points, `FocusFrame`, `PartyFrame`, `CompactRaidFrameContainer`, and `PlayerCastingBarFrame`. In a hidden parent they are not seen, whoever shows them | not measured | domain `secure`: `Mock.GameFrames()` makes them | Blizzard's code of 1.60.1, build 71619: `PlayerFrame.xml`, `TargetFrame.xml`, `PartyFrame.xml`, `Blizzard_CompactRaidFrameContainer.xml`, `CastingBarFrame.xml`; the step `moved` of the gallery says in its report which are seen | read |
| K18 | the edit mode of the game may give one of them its parent again, and tells `EDIT_MODE_LAYOUTS_UPDATED` when its layouts change | not measured | a test does it by hand; the event is known in the domain `secure` | Blizzard's code of 1.60.1, build 71619: `EditModeSystemTemplates.lua`; the step `moved` of the gallery says in its report whether one came back | read |

## What an addon may know of others

For the bars of who is on the screen ([K2.8](roadmap/K2-look.md)), written on 2026-12-27. "Its documentation" is Blizzard's documentation in its code (`Blizzard_APIDocumentationGenerated`), 1.60.1 build
71619: which answers are secret, and when. The copies were not measured. Without a [domain](#the-domains) the mock client has none of these functions, and says which domain has them when one is asked.

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| V1 | `SetTexture` refuses a path made with a secret text | not measured | raises, in the client's words. A secret number is taken: nobody asked | gallery | seen |
| V2 | a texture anchored to the end of the fill of a `StatusBar` with a secret greatest value stands where the fill ends | not measured | the mock client does not say how long the fill is | gallery: a texture anchored to the end of the fill stood there; line 48 on 2026-12-28: 2.5 ms to make 400 bars and 2.7 to give each a secret | seen |
| V3 | `UnitHealth` is always secret. `UnitHealthMax` is secret for **every other unit**, player or creature, in a fight or not, although its documentation says it only for who is not controlled by a player. It can be read for yourself and for your pet; for your group nobody asked | not measured | domain `units`: the health is secret; the greatest health can be read for `player` and `pet`, and is secret for every other unit, the group too: the stricter answer, as nobody asked | gallery, line 49, out of a fight; `print(issecretvalue(h),h)` of `UnitHealthMax("target")` on another player, typed by the owner on 2026-12-27: `true 9096`; the report of the gallery on 2026-12-27 (kit-7977ae8): yours and your pet's could be read; its documentation, `UnitDocumentation.lua` and `SecretPredicatesDocumentation.lua`, says less; seen again on 2026-12-28, the power of another creature secret too | seen |
| V4 | level, classification, reaction, "in a fight", "already of others" and the colour of the name (`UnitLevel`, `UnitClassification`, `UnitReaction`, `UnitAffectingCombat`, `UnitIsTapDenied`, `UnitSelectionColor`) are never secret | not measured | domain `units`: never secret. `UnitSelectionColor` is absent | its documentation; gallery, out of a fight | seen |
| V5 | `UnitThreatSituation("player", unit)` is a plain number for a target that has you on its list, not secret, also in the fight; it gives nothing when you are not on it, also once you ran away while it still fought. The documentation says it is generally not secret for an enemy with a bar and a boss too | not measured | domain `units`: the number the test gave, and only yours | its documentation, `CompactUnitFrame.lua`; the gallery, line 50 on 2026-12-28: `3` in the fight, then `nil` | seen |
| V6 | in a fight the armour of a creature is secret, and so is your own; the resistance of a creature (`UnitResistance(unit, 2)`) is not; the auras of anybody are secret, but for some spells | not measured | armour and resistances absent; domain `spells`: reading the auras raises in a fight, and with `Mock.AurasSecret` | the gallery, line 51, on 2026-12-28: `V6 true false true false false`; with a bar on a creature, `GetAuraDataByIndex` raised `Auras cannot be accessed when secret while tainted by` the addon (report of kit-153ef09); its documentation for the spells whose auras can be read | seen |
| V7 | the kind, the spell and the time of a control are always secret. How many there are, the `priority` of each and its `displayType` are not. The filter `CROWD_CONTROL` says which auras are controls | not measured | absent | its documentation, `LossOfControlDocumentation.lua`; `AuraUtil.lua` for the filter; the gallery, line 52: `GetActiveLossOfControlDataByUnit` gave nothing, and it is not known whether the creature was under a control then; line 52 raised on 2026-12-28, as there was no control: still to ask | read |
| V8 | a neutral animal that is attacked stays neutral for the client: `UnitReaction` stays 4 and the colour of its name yellow (1, 1, 0), also while it fights | not measured | domain `units`: `UnitReaction` is what the test says; nothing changes by itself; `UnitSelectionColor` is absent | gallery, line 50, on 2026-12-28, one animal | seen |
| V9 | `UnitIsPVP` is secret when the identity of a unit is restricted (who is not controlled by a player and not in the party or raid); `UnitIsPVPFreeForAll` and `UnitIsPlayer` are not marked so. A region takes a secret boolean in `SetAlphaFromBoolean`. A change of the flag is told by `UNIT_FACTION` and by `PLAYER_FLAGS_CHANGED` | not measured | `SetAlphaFromBoolean` as here; the two functions absent | its documentation, `UnitDocumentation.lua`, `SecretPredicatesDocumentation.lua`, `SimpleRegionAPIDocumentation.lua`; the two events: the gallery, line 53. The secret flag was not met | read |
| V10 | `UnitPower` is not secret for a unit that has no power of that type, although `UnitPowerMax` is for who is not controlled by a player: a value that can be read says there is no resource | not measured | absent | the rule on secrets of `UnitPower` in its documentation; the report of the gallery says what it heard | read |
| V11 | `AbbreviateNumbers`, then `SetFormattedText`, take a secret number: a hidden health or resource can be written without being read | not measured | absent | their documentation (`LocalizationDocumentation.lua`, `SimpleFontStringAPIDocumentation.lua`); the report of kit-153ef09: health and resource taken as a text 86 times, refused 0 | seen |
| V12 | the second result of `UnitFullName("player")` is the **surname** of the character, not a realm. The documentation calls it `unitServer` for `UnitName`, `UnitFullName` and `UnitNameUnmodified`; for yourself and a friendly player each of the three gave two texts, none hidden, and `GetRealmName` and `GetNormalizedRealmName` were empty: there is no name of a realm. An enemy player was not met | the one that asked knew it for yourself | `Mock.Name`: a surname from all three for a player, none for a creature; `GetRealmName` and `GetNormalizedRealmName` are empty | Accord, `Core/Compat.lua`, `Player.Surname`; Threatwarden, ADR 0007; their documentation (`UnitDocumentation.lua`); for another player, the report of kit-153ef09 on 2026-12-27; seen again on 2026-12-28, for yourself | seen |
| V13 | the width of a frame hung on the fill of a `StatusBar` that holds a secret is a secret number: compared or counted with, it raises | not measured | a secret, and so are its height and the size of what hangs on it through others: nobody asked these two, and it is the stricter answer | the report of the gallery, kit-7977ae8 | seen |
| V14 | `UnitIsBossMob(unit)` says whether a unit is a boss, also one of a dungeon, whose classification is `elite`. It is not marked as secret | Threatwarden asks it when the classification is not `worldboss`, and takes only a plain `true`; the others not measured | domain `units`: what the test says, `false` by itself, never secret. The kit takes a missing function, one that raises and a secret answer as "not known", and the classification decides | its documentation, `UnitDocumentation.lua`; line 64 asks it | read |
| V15 | `UnitGetTotalAbsorbs(unit)` is the damage the shields on a unit can still absorb. It is **always secret**, for yourself too, and marked as never `nil`: with no shield it is then a secret 0. A change is told by `UNIT_ABSORB_AMOUNT_CHANGED`, with the unit. BetterBlizzPlates uses both on this client | not measured | domain `units`: a secret for everybody, 0 with no shield, and `nil` when a test says so (`absorb = false`): nobody saw which of the two the game gives, and the kit draws nothing for either | its documentation, `UnitDocumentation.lua`; the code of BetterBlizzPlates, read for the fact; line 65 asks it | read |
| V16 | a `StatusBar` can be filled from its right end (`SetReverseFill`, which refuses a secret), hang on the end of the fill of another that holds a secret, and be cut by the frame it is in (`SetClipsChildren`): what a shield covers of a hidden health is drawn so, with nothing read | not measured | `SetReverseFill` keeps what it is given and refuses a secret; where the white falls is not worked out: the tests ask what it hangs on | its documentation, `SimpleStatusBarAPIDocumentation.lua`; the end of a hidden fill is V2, the cut was seen with the marks; the three together: the page of the bars of the gallery shows them | read |
| V17 | `UnitHealthPercent(unit, usePredicted, curve)` gives the part of its health a unit still has, from 0 to 1, or, with a curve, what the curve has there; `C_CurveUtil.CreateColorCurve()` makes a curve of colours, with `AddPoint(x, colour)`, and then the answer is a colour. So a health nobody can read may be coloured by how much of it is left. Whether the numbers of that colour are secret is not said | not measured | domain `units`: the part, and the three numbers of the colour, are secret for everybody, the stricter answer; a curve is straight between two points | its documentation, `UnitDocumentation.lua`, in the list of the functions of the client (1.60.1, build 70170); the step `wounds` of the gallery shows it and its report says what was answered | read |
| V18 | the numbers given to `SetVertexColor` of a texture may be secret, as those of the colour of V17 are | not measured | taken and kept as they are | none of the family does it; the documentation of `SetVertexColorFromBoolean`, which takes a secret boolean, and V17, which has no other use; the step `wounds` of the gallery shows it and its report says whether it was taken | guessed |
| V19 | `UnitInRange(unit)` gives whether a unit is near enough for your spells, and whether that was looked at: not for yourself, nor for who is not in your group. **Both answers are always secret**, so nobody can see that it was not looked at: an addon asks it only of the others of its group. `UNIT_IN_RANGE_UPDATE` tells of a change | not measured | domain `units`: what the test says, always secret; without it, a secret false twice. The kit takes a plain answer too | its documentation, `UnitDocumentation.lua` (1.60.1, build 71619), where both are marked so; the step `yours` of the gallery says in its report what is answered of yourself; of somebody else nobody asked | read |
| V20 | `UnitHealthMissing(unit, usePredicted)` is the greatest health less the present one. `C_StringUtil.TruncateWhenZero(number)` writes a whole number, and the empty text for 0; `C_StringUtil.WrapString(text, prefix, suffix)` puts words around a text that is not empty. So "-1200" can be written, and nothing at full health, with nothing read | not measured | domain `units`: the missing health is secret for everybody, and what the two write of a secret is a secret | its documentation, `UnitDocumentation.lua` and `StringUtilDocumentation.lua`, in the list of the functions of the client (1.60.1, build 70170); the step `wounds` of the gallery shows it and its report says what was answered | read |
| V21 | `UnitDistanceSquared(unit)` gives the square of the distance in yards and whether it was measured, and `UNIT_DISTANCE_CHECK_UPDATE` tells of a change. `UnitIsVisible(unit)` says whether the client still sees a unit, which is said to end at about 100 yards. Whether they can be hidden, and for whom the distance is measured, is not said | not measured | domain `units`: the distance the test says, else 0 and not measured; who is there is seen, unless the test says no | its documentation, `UnitDocumentation.lua`, in the list of the functions of the client (1.60.1, build 70170); the step `yours` of the gallery says in its report what is answered of yourself; of somebody else nobody asked | read |
| V22 | `UnitCastingDuration(unit)` and `UnitChannelDuration(unit)` give an object that counts the time of the cast, or nothing; `StatusBar:SetTimerDuration(duration, interpolation, direction)` then moves the fill by itself: `Enum.StatusBarTimerDirection.ElapsedTime` (0) grows, `RemainingTime` (1) goes down. **Not said clearly:** the answer of the first is marked as secret, and the second takes a secret object only from code of the game. Whether an addon can hand it on, and whether a bar that is moved so takes a plain value again, is a guess: a refusal leaves the name without fill and time | not measured | domain `spells`: a plain object that hides its time when the cast is hidden; with `duration = "secret"` the object is hidden and refused | its documentation, `UnitDocumentation.lua`, `StatusBarAPIDocumentation.lua` and `DurationObjectAPIDocumentation.lua` (1.60.1, build 71619). Threatwarden hands it on in the same way; the step `casts` of the gallery says in its report whether the bar takes it | read |
| V23 | the client writes a time that is hidden: `C_DurationUtil.CreateDurationTextBinding()` ties a text to a duration object, with `SetFontString`, `SetDuration`, `SetFormatter`, `SetUpdateInterval`, `SetExpiredText`, `SetZeroDurationText`, `SetEnabled`, `UpdateFontString`; `C_StringUtil.CreateNumericRuleFormatter()` says how a number is written, with `SetBreakpoints({ { threshold, format }, ... })`. The interface of the game uses it for its own auras. What a disabled one leaves in the text is not said: the kit empties it | not measured | domain `spells`: it writes at each interval while it is enabled, hidden when the time is | its documentation, `DurationUtilDocumentation.lua` and `StringUtilDocumentation.lua`, and `Blizzard_CustomAuraButton.lua` (1.60.1, build 71619); the step `casts` of the gallery says in its report whether the time was written | read |
| V24 | the events of a cast are `UNIT_SPELLCAST_` and `START`, `STOP`, `FAILED`, `INTERRUPTED`, `DELAYED`, `CHANNEL_START`, `CHANNEL_UPDATE`, `CHANNEL_STOP`, `INTERRUPTIBLE`, `NOT_INTERRUPTIBLE`; what they carry may be hidden. `FAILED` also comes for another spell, pressed during the cast, and the game does not answer of a cast once it stopped. In which order they come at an end is not said | not measured | they are known; the test fires them | its documentation, `UnitDocumentation.lua`, and its own bar, `CastingBarFrame.lua` (1.60.1, build 71619); the step `casts` of the gallery writes the last events and whether something was still cast at each | read |
| V25 | the client draws the effects on a unit by itself, also those it hides: `CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")`, then `SetUnit(unit)`, `AddAuraGroup(key, filter, options)` and `SetEnabled(true)`. A group makes its buttons ten at once, when it is added, and gives each to `initializeFrame`, where an addon puts its own pictures and hands them over: `SetIcon`, `SetDurationCooldown`, `SetApplicationCount` (a FontString inside the button, with a font: the client writes the number from 2, or as `formatter` says, and nothing else), `AddDispelTypeTexture` with a colour and a picture for each kind (`customDispelColorMap`, `customDispelAssetMap`). The filters are `HELPFUL`, `HARMFUL`, `PLAYER` and `!PLAYER`, and `candidateFilters` keeps or leaves out numbers of spells and kinds. A group is never taken away, only turned off. The buttons have the size the addon gives them. It hears `UNIT_AURA` by itself while it is on and seen | Threatwarden uses it for its own bars; the others not measured | domain `spells`: as the fact, with the filters and the options the kit uses; the place of the lines is not worked out | the code of the game, `Blizzard_CustomAuraContainer.lua`, `Blizzard_CustomAuraButton.lua` and `AuraContainerSharedDocumentation.lua` (1.60.1, build 71619), read for the facts; the step `effects` of the gallery says in its report whether the rows were made | read |
| V26 | while effects are hidden an addon cannot touch a button of V25: any call on it raises. `SetUnit`, `UpdateAllAuras` and showing or hiding what the container is in are not refused by its code. **Whether a container can be made, turned on or laid out in a fight is not said**: the kit never does | not measured | a call on a button, or on what is in it, raises while auras are hidden; to make a container, to turn it on or off, to change a group or a layout then makes the test fail: the stricter answer | the same files, `AccessRestrictionFlags`; the step `effects` of the gallery says in its report whether a button answered in a fight | read |
| V27 | `UnitGetIncomingHeals(unit)` is the health the heals on their way will give. It is **always secret**, and may be `nil`. A change is told by `UNIT_HEAL_PREDICTION`, with the unit | not measured | domain `units`: a secret when the test says a number, else `nil` | its documentation, `UnitDocumentation.lua` (1.60.1, build 71619); the step `effects` of the gallery says in its report what was answered at each change | read |
| V28 | `UnitIsConnected`, `UnitCanAssist`, `UnitPlayerOrPetInParty` and `UnitPlayerOrPetInRaid` are not marked as secret. `UNIT_CONNECTION`, `UNIT_FLAGS` and `UNIT_PHASE` tell of a change; `ADDON_RESTRICTION_STATE_CHANGED` says that what is hidden may have changed. `GetUnitAuraBySpellID` gives nothing both for an effect that is not there and for one that is hidden: it cannot say that one lacks | not measured | domain `units`: what the test says, never secret by itself; the last is absent | their documentation, `UnitDocumentation.lua`, `UnitAuraDocumentation.lua`, `RestrictedActionsDocumentation.lua` (1.60.1, build 71619) | read |

## The domains

Parts of the mock client that a test takes only when it needs them, with `Mock.Use("guild")`
([Mock/README.md](../Mock/README.md)). They hold what two addons or more use, counted on 2026-12-28 on their code and not their tests; what only one uses is listed in
[mock-on-accord.md](mock-on-accord.md#what-only-one-addon-uses). The "copies" below are A (Accord's `Tests/mock`), U (`Tests/MockWoWAPI.lua` of Unspoken) and the others' own, at `origin/main`
of 2026-12-28. Under a domain, a name the test did not give a value to is an error, and nothing is made up.

### Taking a domain and units

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| D1 | what a domain has is there only for who takes it | A U P load everything for every test | without the domain, reading a name of it raises and says which domain to take | [ADR 0005](adr/0005-how-strict-the-mock-client-is.md) | chosen |
| D2 | a unit that is not there is nobody: `UnitClass`, `UnitRace` and `UnitCreatureType` give nothing, `UnitGUID` nil, a yes or no is no; a class has the colour the test gave it | A U: nil; U has the colours of Blizzard | as the fact | Blizzard's documentation (`UnitDocumentation.lua`, `MayReturnNothing`); wiki | read |
| D3 | what the test did not say of a unit that is there is an error, and a yes or no is no | A U answer with a value of their own for the player | as the fact; a player is controlled by a player; you are "in a fight" when the client is; two places are the same unit with the same guid | our choice, so that no test passes by chance | chosen |
| D4 | when the identity of a unit is restricted, its names, guid, class, race and creature type come as secrets, and `C_Secrets.ShouldUnitIdentityBeSecret` says so; its level does not | not measured | as the fact; all three results of `UnitClass` secret, the stricter answer | Blizzard's documentation in its code (`SecretWhenUnitIdentityRestricted`) | read |
| D5 | attack, reaction and threat are said between you and another unit | A U: only what a test set | as the fact; between two others it raises | our choice: no addon of the family asks two others | chosen |

### Group

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| J1 | 1 is the group of your own, 2 the group of an instance; the others are `party1` to `party4`, or `raid1` to `raid40` with you among them; `GROUP_ROSTER_UPDATE` says that it changed | A: no category | as the fact | Blizzard code (`LE_PARTY_CATEGORY_HOME`, `_INSTANCE`); wiki | read |
| J2 | `GetRaidRosterInfo` gives name, rank (2 the leader, 1 an assistant), subgroup, level, class, file of the class, zone, online, dead, role, master looter and the role in a fight | A: eleven of them, without the role in a fight | the twelve | wiki, `GetRaidRosterInfo` | read |
| J3 | the name in the roster of a raid is the name and the surname, with a space | A: the name alone | name, space, surname | none: as the name of the guild roster (M4) and the sender of a message (H4) | guessed |
| J4 | out of an instance `IsInInstance` gives `false, "none"` | A U the same | as the fact; `GetInstanceInfo` gives a world of the mock, `"Mock World", "none", 0, "", 0, 0, false, 0, 0`, chosen | wiki, `IsInInstance` | read |

### Chat: addon messages, chat lines, slash commands

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| H1 | an addon message over 255 bytes is cut to 255 and answered 0, which means success; the prefix is not counted | A: over 255 with the prefix, refused | as the fact | lib M1 | seen |
| H2 | the codes of `SendAddonMessage` (`Enum.SendAddonMessageResult`): bad prefix 1, a zero byte in the text 2, unknown kind 4, not in the group 5, a whisper without a target 6, a channel 7, not in a guild 10, lockdown 11 | A: `GUILD` without a guild is 9 | as the fact; a channel is 7, as the mock client has none | Blizzard's documentation in its code; wiki, `C_ChatInfo.SendAddonMessage` | read |
| H3 | ten messages of each prefix, then one a second; over that the answer is 3. A whisper outside of an instance is not counted | A: no limit | as the fact | wiki, `C_ChatInfo.SendAddonMessage`; the gallery, line 62 on 2026-12-28, for the ten and the 3 | seen |
| H4 | your own message to the guild comes back to you as `CHAT_MSG_ADDON`, with your name and surname as the sender | A: no echo | echoed for `GUILD` on the next frame; the other channels give nothing back, chosen | lib M1 (6 of 6) and lib ADR 0007 | seen |
| H5 | `AreOutgoingAddonChatMessagesRestricted` answers true while messages go through | A: a value of the test | true | Accord's changelog, 2026-11-27; lib ADR 0007 | seen |
| H6 | `SendChatMessage` takes at most 255 bytes, and in a lockdown nobody knows | A: keeps everything | over 255 or in a lockdown it raises | wiki for the limit; what happens to it is our choice | chosen |
| H7 | a line `/command words` runs `SlashCmdList.NAME` of the `SLASH_NAMEn` that is the command, whatever its case, with the words trimmed; `ChatEdit_InsertLink` takes a link only into an open chat box | A: the same, without the trim at the end | as the fact | Blizzard code, `ChatFrameEditBox.lua` and `SlashCommandsRegistry.lua` | read |
| H8 | registering a prefix of 1 to 16 bytes answers 0, again 1, a bad one 2 | A: the same | as the fact | lib M1 (0); Blizzard's documentation in its code (`RegisterAddonMessagePrefixResult`) | read |

### Guild

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| M1 | after a login `IsInGuild` is true while `GetGuildInfo` gives nothing, for about a second, then `PLAYER_GUILD_UPDATE` | A has a late login | `loading = true`: in a guild, and nothing else of it | lib ADR 0007 | seen |
| M2 | `GetGuildInfo(unit)` gives guild name, rank name, rank index (0 is the leader) and the realm, which is nil | A: the same; without a guild one nil | as the fact; without a guild nothing, which of the two the client does was not checked | lib M1 (no realm); wiki | read |
| M3 | `GetGuildRosterInfo` gives 17 values with the rank counted from 0; `GuildControlGetRankName` counts from 1; you are in the roster | A: the same | as the fact; the two values after "mobile" are not the client's | wiki, `GetGuildRosterInfo`, `GuildControlGetRankName` | read |
| M4 | a name of the guild roster is the name and the surname, with a space | A: the name alone | name, space, surname | gallery, line 60, on 2026-12-28 | seen |
| M5 | the club of your guild has the name of the guild; its id is nil without a guild | not measured | as the fact | lib ADR 0007 | seen |
| M6 | `C_GuildInfo.GuildRoster` asks the server, and `GUILD_ROSTER_UPDATE` comes later | A: on the next frame | on the next frame | wiki, `C_GuildInfo.GuildRoster`: that it comes on the next frame is ours | read |
| M7 | what you may do with ranks and notes | A: by a number of the officer ranks | what the test says, or yes for the leader | our choice: the game reads them from the rank, which a test does not have to set | chosen |

### Items and spells

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| O1 | `GetItemInfo` of an item the client has not loaded gives nothing and asks for it; `GET_ITEM_INFO_RECEIVED` says when; a name finds only a loaded item | A: nothing, asks for nothing | as the fact | wiki, `C_Item.GetItemInfo` | read |
| O2 | `RequestLoadItemDataByID` answers with `ITEM_DATA_LOAD_RESULT` on a later frame | A: the other event | as the fact | wiki, `C_Item.RequestLoadItemDataByID` | read |
| O3 | a request fires `ITEM_DATA_LOAD_RESULT` and not `GET_ITEM_INFO_RECEIVED`, with success false for an item that does not exist | A: `GET_ITEM_INFO_RECEIVED` | as the fact | gallery, line 61, on 2026-12-28 | seen |
| O4 | `GetItemInfoInstant` does not wait for the data | A: the same | as the fact | Blizzard's documentation in its code; wiki | read |
| O5 | the lines of the chat for what you got are the `LOOT_ITEM_*` texts | the tests of an addon that is not public: the English ones | the English ones | Blizzard code, `GlobalStrings`, through its `Tests/Prelude.lua` | read |
| O6 | the tooltip of an item set by `SetItemByID` or `SetHyperlink` has a line with its name, of a loaded item | A: its own lines | as the fact, one line; of one not loaded, none | our choice, enough to see which item was asked | chosen |
| O7 | the old global functions of items and spells are gone: `GetItemInfo`, `GetItemInfoInstant`, `GetSpellInfo`, `GetSpellTexture`, `UseContainerItem`, `CanEditOfficerNote` | U and F have some | absent | list; a public list of the functions of build 70170 | read |
| Q1 | `C_Spell` gives nothing for a spell the client does not know; a spell is asked by number, `spell:ID`, link or name | A: by number only | as the fact | Blizzard's documentation in its code (`Returns nil if spell is not found`) | read |
| Q2 | `GetAuraDataByIndex` counts the helpful or the harmful auras, and in a fight raises `Auras cannot be accessed when secret while tainted by '<addon>'` | not measured | as the fact | gallery, report of kit-153ef09 (V6); seen again on 2026-12-28 on the target, in kit-6b7c0fb, line 51, with the name `*** ForceTaint_Strong ***` in place of the addon's | seen |
| Q3 | `UnitCastingInfo` gives nothing for who casts nothing, else name, text, texture, start, end, recipe, cast id, not interruptible, spell, bar, delay. `UnitChannelInfo` gives name, text, texture, start, end, recipe, not interruptible (the 7th, not the 8th), spell, stages, how many, bar. "Not interruptible" may be `nil`. All of it may be hidden, but whether it is a recipe | not measured | as the fact; hidden when the test says so. No event is fired by itself | Blizzard's documentation in its code, `UnitDocumentation.lua` (1.60.1, build 71619) | read |

### Encoding

`C_EncodingUtil`, taken from Accord's `Tests/mock/70_encoding.lua` (same owner, GPL-3.0; its history holds only the owner) with what azeroth-lib saw in the game. The bytes of a compression are those of the computer's zlib.

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| Y1 | `Gzip` ends with the CRC-32 of the text; what is compressed comes back | A: the same | as the fact | lib ADR 0013 (in the game, 2026-12-27) | seen |
| Y2 | a damaged Base64 raises nothing and gives a short or empty text | A: raises | as the fact | lib ADR 0013 | seen |
| Y3 | a cut Deflate or CBOR raises, a wrong sum of Zlib raises, bytes behind the end are ignored, a lying length raises, 100 tables deep are read and 101 raise, a tag or a function raises | A: most of them | as the fact | lib ADR 0013 | seen |
| Y4 | a list is CBOR `83`, a table with names `a1`, an empty table `80`; not-a-number, infinity, holes and names come back | A: the same | as the fact | lib ADR 0013 | seen |
| Y5 | a text is CBOR text when it is valid UTF-8, else bytes; a whole number is an integer, else a float of 8 bytes | A: the same | as the fact | our choice: what the client does between the two is not known | chosen |

## Checks for the game

What only the game can tell. **One client, WoW Forever, one character, out of combat, nobody else: about 26 minutes.** Lines 15 to 44 and 54 to 57 are for the widgets and for motion, line 58 for the tables, line 59 for the icons, line 63 for the anchors, 60 to 62 for the [domains](#the-domains) (60 and 62 need a character in a guild), 45 to 53, 64 and 65 for the [bars](#what-the-answers-on-the-bars-change), and these can be done alone; some ask to move the mouse or press a key, and line 30 for a fight with a weak creature. Most were answered on 2026-12-27; the others wait for a session in
which the game is open anyway. Disable the other addons, type `/console scriptErrors 1`, then paste the lines one by one: each one prints what is
asked, with the id of the fact. G13 and G14 are asked by no line but by the step `shapes` of [the walk through the components](../Gallery/README.md#the-check-of-the-components-in-order), part 5: a picture and the report answer them. G16 is asked in the same way by its step `chartareas`, and G17 by `chartround`, both in part 4. V17 to V24 are asked by no line but by part 8, `yours`, `wounds` and `casts`, and the report answers them. K11, K17 and K18 are asked by its step `moved` in the same way; K12 to K16 in a group only by who has one. Or let [the gallery](../Gallery/README.md#in-the-game) run them, with `/kitg auto`, `/kitg bars` and `/kitg eye`: it
writes one report to copy, and only line 7 is left to paste. A picture of the chat is enough, without the name of the character. At the end, `/console scriptErrors 0` and `/reload`: line 4 may leave a ticker
running.

The third column is what the game answered on 2026-12-27 and 2026-12-28, and what the mock client answers where it can; the one line still without an answer is 52. J3 waits for a raid and G8 for a frame that is dragged: no line asks them so. A different answer is not a fault: it corrects the table, the mock client and the test, together.

| No. | Line | Expected |
|---|---|---|
| 1 | `/run local s="";for i=1,3 do C_Timer.After(.5,function()s=s..i end)end;C_Timer.After(1,function()print("T9",s)end)` | `T9 321`: of the same moment, the last made first |
| 2 | `/run local n=0;local t=C_Timer.NewTicker(.2,function()n=n+1;if n==1 then error("wanted")end end,3);C_Timer.After(2,function()print("T10",n,"T11",t:IsCancelled())end)` | one error, `wanted` (R1); then `T10 3 T11 false` |
| 3 | `/run local n=0;local t=C_Timer.NewTicker(.1,function()n=n+1 end);C_Timer.After(10,function()t:Cancel()print("T12",n)end)` | `T12`, and 95 to 100: the game answered 97, then 96. About 85 at 60 frames a second would mean that the beat is lost |
| 4 | `/run local n=0;local function f()n=n+1 end;print("T4",pcall(C_Timer.NewTicker,-1,f,1));print("T7",pcall(C_Timer.NewTicker,.2,f,0));C_Timer.After(2,function()print("T7",n)end)` | `T4 false` and a message; `T7 true` and a ticker; then `T7` and 9 or 10: 0 passes is no limit |
| 5 | `/run local t;t=C_Timer.NewTimer(0,function(h)h.x=1;print("T2",type(h),h==t,t.x,"T3",type(t.Invoke))end);C_Timer.After(0,function(...)print("T2",select("#",...))end);print("T8",pcall(C_Timer.After,0))` | `T8 false` and a message; `T2 userdata true 1 T3 function`; `T2 0` |
| 6 | `/run KitT=function()return 1,nil,nil end;hooksecurefunc("KitT",function()error("wanted")end);print("R3",select("#",KitT()));print("R4",pcall(KitT));print("R2",select("#",securecallfunction(error,"wanted")))` | errors `wanted`; `R3 3`; `R4 true 1 nil nil`; `R2 0` |
| 7 | `/run print("E1",type(os),type(io),"E10",type(debug),type(package),type(string.dump),type(math.mod),"secure",issecure())` | `nil` six times. Then `secure false`: every copy answers true. No interface calls `issecure`, so the mock client does not have it |
| 8 | `/run print("E6",sin(90),"E7",getmetatable(CopyTable(setmetatable({},{}))),"E9",pcall(string.gfind,"a","a"));print("E12",pcall(strjoin,",",1,nil,true))` | `E6 1 E7 nil E9 false` and a message; `E12 false` and a message: a boolean is not joined |
| 9 | `/run for _,c in ipairs{"band(2^32+5,255)","band(-1,255)","band(1.5,3)","lshift(1,32)","mod(-3,2)"}do print("B3",c,pcall(loadstring("return bit."..c)))end;print("E5",pcall(format,"%i",2^31))` | a line for each, `true` with 5, 255, 1, 1 and -1: a number over 32 bits wraps, a fraction is cut. `E5 false` and a message |
| 10 | `/run debugprofilestart()local a,b=GetTime(),GetTimePreciseSec();for i=1,3e6 do end;print("C1",GetTime()-a,"C3",GetTimePreciseSec()-b,"C2",debugprofilestop())` | `C1 0`; C3 more than 0; C2 the same time in milliseconds |
| 11 | `/run local s=secretwrap(7);print("S10",issecretvalue(tostring(s)));print("S9",pcall(tonumber,s));print("S9",pcall(rawequal,s,s));print("S9",pcall(secretwrap,nil))` | `S10 true`; `S9 true <secret>`, the number of a secret; `S9 false` and a message; `S9 true <secret>` |
| 12 | `/run local s,t=secretwrap(7),{secretwrap(1)};print("S5",pcall(function()return s==t[1]end),pcall(function()return s==7 end));print("S8",issecrettable(t),canaccesstable(t),"S11",hasanysecretvalues(1,s),canaccessallvalues(s),canaccesssecrets())` | `S5 false` twice: a secret is compared neither with a secret nor with a number. The mock client cannot raise for the second and answers `true false`. `S8 false true S11 true false false` |
| 13 | `/run print("order",pcall(format,"%2$s %1$s","a","b"))` | `order true b a`: the client takes the place of a value in the text (E13) |
| 14 | `/run local f,s=CreateFrame("Frame"),"";C_Timer.After(0,function()s=s.."T"end);f:SetScript("OnUpdate",function()s=s.."U";if #s>3 then f:Hide()print("W13",s)end end)` | `W13` and `TUUU`, or `UTUU` when the line runs before the `OnUpdate` of its frame, as in the game: in a frame the timers run before `OnUpdate` |
| 15 | `/run local f=CreateFrame("Frame")local a=function()end f:SetScript("OnShow",a)f:HookScript("OnShow",a)print("W3",f:GetScript("OnShow")==a,"W16",f:GetParent())` | `W3 false W16 nil` |
| 16 | `/run local s,f,e="",{},"MODIFIER_STATE_CHANGED" for i=1,2 do f[i]=CreateFrame("Frame")f[i]:SetScript("OnEvent",function(x)s=s..i x:UnregisterAllEvents()end)end f[2]:RegisterEvent(e)f[1]:RegisterEvent(e)C_Timer.After(5,function()print("W9",s)end)` | press Shift once within 5 seconds: `W9 21`, the order they registered |
| 17 | `/run local C,p,n=CreateFrame,pcall,"KitW"..GetTime()local a=C("Frame",n)local _,b=p(C,"Frame",n)print("W10",_G[n]==a,_G[n]==b)print("W11",p(C,"Frme"))print("W11",p(C,"Frame",nil,nil,"KitNo"))print("W17",p(C,"Frame",nil,nil,""))` | `W10 true false`: under a taken name the game makes a second frame, and the name keeps the first. `W11 false` twice; `W17 true` |
| 18 | `/run local p=CreateFrame("Frame")p:SetFrameStrata("HIGH")p:SetFrameLevel(5)local c=CreateFrame("Frame",nil,p)print("W12",c:GetFrameLevel(),c:GetFrameStrata())print("G1",pcall(c.SetPoint,c,"MIDDLE"))print("G2",pcall(c.SetPoint,c,"TOP",c))` | `W12 6 HIGH`; `G1 false` and `G2 false`, each with a message |
| 19 | `/run local f=CreateFrame("Frame",nil,UIParent)f:SetSize(50,10)f:SetPoint("LEFT",10,0)f:SetPoint("RIGHT",UIParent,"LEFT",210,0)print("G3",f:GetWidth(),"G6",select(2,f:GetPoint(1))==UIParent)` | `G3 200 G6 true` |
| 20 | `/run local f=CreateFrame("Frame",nil,UIParent)f:SetSize(50,50)f:SetPoint("CENTER")f:SetMovable(true)f:StartMoving()f:StopMovingOrSizing()print("G8",f:GetNumPoints(),f:GetPoint(1))local t=f:CreateTexture()t:SetVertexColor(1,0,0,.25)print("G9",t:GetAlpha())` | `G8 1 CENTER nil CENTER` and two numbers near 0: the frame is at the middle and was not moved; `G9 0.25` |
| 21 | `/run local f,n=CreateFrame("Frame",nil,UIParent),0 f:SetSize(9,9)f:SetPoint("CENTER")f:SetScript("OnSizeChanged",function()n=n+1 end)C_Timer.After(1,function()n=0 f:SetWidth(20)local a=n C_Timer.After(1,function()print("W14",a,n)end)end)` | `W14 0 1`: not inside the call, once after it |
| 22 | `/run local s=CreateFrame("Frame"):CreateFontString()print("X3",pcall(s.SetText,s,"a"))s:SetFontObject(GameFontNormal)print("X4",s:GetText())s:SetText("ab")local w=s:GetStringWidth()s:SetText("\124cffff0000ab\124r")print("X6",s:GetStringWidth()==w)` | `X3 false` and a message; `X4 nil`, or `X4` and nothing; `X6 true` |
| 23 | `/run local b=CreateFrame("CheckButton")b:SetScript("OnClick",function(x)print("I2",x:GetChecked())end)b:Click()` | `I2 true` |
| 24 | `/run local s,g=CreateFrame("Slider"),""s:SetMinMaxValues(0,10)s:SetScript("OnValueChanged",function(_,v)g=g..v.." "end)s:SetValue(20)s:SetValue(20)print("I5",g,s:GetValue())` | `I5 10 10` |
| 25 | `/run local e,T,U=CreateFrame("EditBox",nil,UIParent),GameTooltip,UIParent e:SetAutoFocus(false)e:SetFocus()e:Hide()print("I10",e:HasFocus())T:SetOwner(U,"ANCHOR_CURSOR")T:SetText("a")T:Show()T:SetOwner(U,"ANCHOR_CURSOR")print("I11",T:IsShown())` | `I10 false`; `I11 true`: `SetOwner` does not hide the tooltip |
| 26 | `/run local b=CreateFrame("Button",nil,UIParent)b:SetSize(200,200)b:SetPoint("CENTER")b:Disable()b:SetScript("OnEnter",function()print("I12")end)local t=b:CreateTexture()t:SetAllPoints()t:SetColorTexture(1,0,0)C_Timer.After(10,function()b:Hide()end)` | move the mouse over the red square: nothing is printed |
| 27 | `/run local f=CreateFrame("Frame",nil,UIParent)f:SetSize(200,200)f:SetPoint("CENTER")f:SetScript("OnEnter",function()print("I6")end)local t=f:CreateTexture()t:SetAllPoints()t:SetColorTexture(0,1,0)C_Timer.After(10,function()f:Hide()end)` | move the mouse over the green square: `I6` each time it comes over it |
| 28 | `/run local f=CreateFrame("Frame",nil,UIParent)f:EnableKeyboard(true)f:SetScript("OnKeyDown",function(_,k)print("I7",k)end)C_Timer.After(8,function()f:Hide()print("I7","end")end)` | press B within 8 seconds: `I7 B`, and the bags do not open |
| 29 | `/run local e=CreateFrame("EditBox",nil,UIParent,"InputBoxTemplate")e:SetSize(99,20)e:SetPoint("CENTER")e:SetScript("OnEscapePressed",function(x)print("I9","box")x:Hide()end)C_Timer.After(5,function()e:SetFocus()end)` | open the character window, and after 5 seconds press Escape: `I9 box`, and the window stays open |
| 30 | `/run C_Timer.After(10,function()print("K6",InCombatLockdown(),pcall(CreateFrame,"Button",nil,UIParent,"SecureActionButtonTemplate"))end)` | start a fight within 10 seconds: `K6 true true` and the frame: the game lets a secure frame be made in a fight |
| 31 | `/run local g=CreateFrame("Frame"):CreateAnimationGroup()g:CreateAnimation("Alpha"):SetDuration(5)g:SetScript("OnFinished",function(_,r)print("N2","finished",r)end)g:Play()g:Stop()print("N2","stopped")g:Play()g:Finish()` | `N2 stopped`, and 5 seconds later `N2 finished true` and nothing more: `Finish` lets the play get to its end |
| 32 | `/run local g=CreateFrame("Frame",nil,UIParent):CreateAnimationGroup()for i=1,2 do local a=g:CreateAnimation("Alpha")a:SetDuration(1)a:SetOrder(i)end local t=GetTime()g:SetScript("OnFinished",function()print("N1",GetTime()-t)end)g:Play()` | `N1` and about 2 |
| 33 | `/run local f=CreateFrame("Frame",nil,UIParent)local g=f:CreateAnimationGroup()g:CreateAnimation("Alpha"):SetDuration(1)g:SetScript("OnFinished",function()print("N3","finished")end)g:Play()f:Hide()C_Timer.After(3,function()print("N3","shown")f:Show()end)` | `N3 finished`, then `N3 shown`: the animations of a hidden frame go on |
| 34 | `/run local s,C="",CreateFrame local p=C("Frame")local c=C("Frame",nil,p)p:SetScript("OnShow",function()s=s.."p"end)c:SetScript("OnShow",function()s=s.."c"end)p:Hide()p:Show()print("W6",s)` | `W6 cp`: a child runs its script before its parent |
| 35 | `/run local e,n=CreateFrame("EditBox"),0 e:SetAutoFocus(false)e:SetScript("OnTextChanged",function()n=n+1 end)e:SetText("a")e:SetText("a")C_Timer.After(1,function()print("I4",n)end)` | `I4 1` |
| 36 | `/run local T=GameTooltip print("W19",T:HasScript("OnTooltipSetItem"),T:HasScript("OnTooltipSetUnit"))` | `W19 false false` |
| 37 | `/run local s=CreateFrame("Frame"):CreateFontString()s:SetFontObject(GameFontNormal)s:SetTextColor(0,0,1)s:SetFontObject(GameFontHighlight)print("X9",s:GetTextColor())` | `X9 0 0 1 1`: the text keeps the colour that was given to it |
| 38 | `/run local U,f=UIParent,CreateFrame("Frame")f:RegisterEvent("UI_SCALE_CHANGED")f:SetScript("OnEvent",function()local a=U:GetEffectiveScale()C_Timer.After(1,function()print("G10",a==U:GetEffectiveScale(),a)end)end)` | change the scale of the interface in the options of the game: `G10 true` and the new scale |
| 39 | `/run local n,f=0,CreateFrame("Frame",nil,UIParent)f:SetPropagateKeyboardInput(true)f:EnableKeyboard(true)f:SetScript("OnKeyDown",function(_,k)if k=="B"then n=n+1 end end)C_Timer.After(6,function()f:Hide()print("I16",n)end)` | hold B down for three seconds, once: `I16 1`, and the bags open, although the frame heard the key |
| 40 | `/run local f=CreateFrame("Frame","KitZ")tinsert(UISpecialFrames,"KitZ")f:SetScript("OnHide",function()print("I8",InCombatLockdown())C_Timer.After(0,function()f:Show()end)end)` | in a fight with a weak creature press Escape twice, a second apart: `I8 true` twice, no message of a blocked action, and the menu of the game does not open. Then `/reload` |
| 41 | `/run local f=CreateFrame("Frame",nil,UIParent)f:SetSize(50,50)f:SetPoint("CENTER")local t=f:CreateTexture()t:SetAllPoints()t:SetColorTexture(1,0,0)KitA=f:CreateAnimationGroup()` | nothing yet but a red square at the centre: line 42 moves it |
| 42 | `/run for i=1,2 do local a=KitA:CreateAnimation("Translation")a:SetOrder(i)a:SetDuration((i-1)*2)a:SetOffset(0,(i*2-3)*99)end KitA:Play()` | it jumps 99 points down, comes up in 2 seconds and stops where it was: a panel rises this way (`UI/Motion.lua`) |
| 43 | `/run local t=UIParent:CreateTexture()t:SetSize(50,50)t:SetPoint("LEFT")t:SetColorTexture(0,1,0)t:SetAlpha(.5)local g=t:CreateAnimationGroup()local a=g:CreateAnimation("Alpha")a:SetFromAlpha(.5)a:SetToAlpha(.5)a:SetDuration(5)g:Play()` | a green square that looks the same during the 5 seconds and after them: the animation takes the place of the opacity, it does not multiply it |
| 44 | `/run local g=CreateFrame("Frame",nil,UIParent):CreateAnimationGroup()local a=g:CreateAnimation("Alpha")a:SetDuration(4)a:SetSmoothing("OUT")g:Play()C_Timer.After(2,function()print("N5",a:GetSmoothProgress(),a:GetProgress())end)` | `N5`, about 0.71, then about 0.5: the first is after the curve of `OUT`, a quarter of a sine |
| 45 | `/run local t=UIParent:CreateTexture()t:SetSize(64,64)t:SetPoint("CENTER")print("V1",pcall(t.SetTexture,t,"Interface\\Icons\\"..secretwrap("Spell_Frost_Stun")))C_Timer.After(8,function()t:Hide()end)` | `V1 false` and a message: `SetTexture` refuses a path made with a secret text, and nothing is drawn |
| 46 | `/run local U=UIParent local b=CreateFrame("StatusBar",nil,U)b:SetSize(200,20)b:SetPoint("CENTER")b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")b:SetMinMaxValues(0,secretwrap(4000))b:SetValue(1000)KitB=b` | nothing printed: a white bar at the centre, full for a quarter. Line 47 goes on with it |
| 47 | `/run local b=KitB local t=UIParent:CreateTexture()t:SetColorTexture(1,0,0)t:SetSize(4,60)print("V2",pcall(t.SetPoint,t,"CENTER",b:GetStatusBarTexture(),"RIGHT"))C_Timer.After(8,function()b:Hide()t:Hide()end)` | `V2 true`, and for 8 seconds a red line where the white ends |
| 48 | `/run local f,b,s={},CreateFrame,secretwrap(4000)debugprofilestart()for i=1,400 do f[i]=b("StatusBar")f[i]:SetStatusBarTexture("a")end print("V2 made",debugprofilestop())for i=1,400 do f[i]:SetMinMaxValues(0,s)end print("V2 set",debugprofilestop())` | two times in milliseconds, to make 400 bars and to give a secret to each. For the marks of 40 enemies |
| 49 | `/run local u,s="target",issecretvalue print("V3",s(UnitHealthMax(u)),s(UnitHealthMax("player")),s(UnitHealth("player")))print("V4",s(UnitLevel(u)),s(UnitClassification(u)),s(UnitReaction(u,"player")),s(UnitIsTapDenied(u)))` | with a neutral animal as the target, before the fight: `V3 true false true V4 false false false false` |
| 50 | `/run local n="player"C_Timer.NewTicker(4,function()local u="target"local t=UnitThreatSituation(n,u)print("V5",issecretvalue(t)and"secret"or t,"V8",UnitReaction(u,n),UnitAffectingCombat(u),UnitSelectionColor(u))end,12)` | hit the animal within 4 seconds and, after about 20, run away until it goes back. A line every 4 seconds: `V5` with `nil` or a number (`secret` would be news); `V8` with 4 also in the fight, `true` or `false`, and the colour of its name, yellow, `1 1 0 1`. **Look at its bar too**: does it turn red, and then yellow again? |
| 51 | `/run C_Timer.After(9,function()local u,s="target",issecretvalue local o,a=pcall(C_UnitAuras.GetAuraDataByIndex,u,1,"HARMFUL")print("V6",s(UnitArmor(u)),s(UnitResistance(u,2)),s(UnitArmor("player")),o,o and a and s(a.spellId))end)` | paste it, then hit the creature with something that leaves an effect on it, within 9 seconds: `V6 true false true false false`. The last two: the auras were refused. `true` and then `nil`, `true` or `false` in their place: they could be read, with no effect, or with the spell of the effect secret or not |
| 52 | `/run local t,C=UIParent:CreateTexture(),C_LossOfControl t:SetSize(64,64)t:SetPoint("CENTER")C_Timer.After(9,function()local d=C.GetActiveLossOfControlDataByUnit("target",1)print("V7",d.priority,issecretvalue(d.locType))t:SetTexture(d.iconTexture)end)` | only a character with a spell that stops a creature (sheep, stun, root, fear, slow): paste it and use the spell within 9 seconds. `V7`, a number, `true`; then the icon of the spell at the centre. An error means that there was no control |
| 53 | `/run local f=CreateFrame("Frame")for _,e in ipairs({"UNIT_FACTION","PLAYER_FLAGS_CHANGED"})do f:RegisterUnitEvent(e,"player")end f:SetScript("OnEvent",function(_,e)print("V9",e)end)print("V9",issecretvalue(UnitIsPVP("target")))` | in a town of yours, where no enemy can reach you, with another player as the target: `V9 false`. Then type `/pvp`: a line `V9` with the event, or two. Type `/pvp` again after: the flag goes away some minutes later |
| 54 | `/run local e=CreateFrame("EditBox")e:SetFontObject(GameFontNormal)e:SetAutoFocus(false)print("I17",pcall(e.SetText,e,secretwrap("x")),issecretvalue(e:GetText()))e:Hide()` | `I17 false false`: the box refuses a secret and keeps none, and the kit shows nothing there |
| 55 | `/run local e=CreateFrame("EditBox")e:SetFontObject(GameFontNormal)e:SetFocus()print("I20",GetCurrentKeyBoardFocus()==e)e:Hide()print("I20",GetCurrentKeyBoardFocus())` | `I20 true`, then `I20 nil` |
| 56 | `/run local C,s=CreateFrame,"SecureActionButtonTemplate"local a,b=C("Frame"),C("Frame")local c=C("Button",nil,a,s)print("K8",a:IsProtected(),b:IsProtected())c:SetPoint("CENTER",b)print("K8",b:IsProtected())` | `K8 true false false`, then `K8 true false`: the first is what holds a secure button, the second what one is anchored to |
| 57 | `/run local C=CreateFrame local a=C("Frame")local b=C("Frame",nil,a)local c=C("Frame",nil,b)c:SetFrameLevel(60)a:SetFrameLevel(500)print("W20",b:GetFrameLevel(),c:GetFrameLevel())` | `W20 501 560`: what is in a frame moves with its level |
| 58 | `/run print("E14",strcmputf8i("a","B")<0,strcmputf8i("é","É"),strcmputf8i("é","z")<0)` | `E14 true 0 false`: whatever the case, and an accented letter after `z`. `true` at the end: it is next to its letter, and only the mock client is corrected |
| 59 | `/run local t,p=UIParent:CreateTexture(),"Interface\\Icons\\"print("G11",t:SetTexture(p.."INV_Misc_QuestionMark"),t:SetTexture(p.."KitNoSuchIcon"),t:GetTexture())t:Hide()` | `G11 true true nil`: `SetTexture` answers `true` also for a file the client does not have, and the texture then holds nothing: `IconSlot` shows the question mark of the game |
| 60 | `/run C_GuildInfo.GuildRoster()C_Timer.After(3,function()local a,b=UnitName("player")for i=1,GetNumGuildMembers()do local n,s=GetGuildRosterInfo(i),a.." "..(b or "")if n==a or n==s or n==a.."-"..(b or "")then print("M4",n==s,"J3",n==a)end end end)` | `M4 true J3 false`, after 3 seconds: your own name in the roster of the guild is name, space, surname; the roster of a raid is taken to do the same. A line for each name that is yours |
| 61 | `/run local f=CreateFrame("Frame")f:SetScript("OnEvent",function(_,e,n,k)print("O3",e,n,k)end)f:RegisterEvent("ITEM_DATA_LOAD_RESULT")f:RegisterEvent("GET_ITEM_INFO_RECEIVED")local C=C_Item.RequestLoadItemDataByID C(19019)C(999999)` | `O3 ITEM_DATA_LOAD_RESULT 19019 true` and the same event for 999999 with `false`, and no `GET_ITEM_INFO_RECEIVED` |
| 62 | `/run C_ChatInfo.RegisterAddonMessagePrefix("KitH")local r=""for i=1,12 do r=r..C_ChatInfo.SendAddonMessage("KitH","x","GUILD")..","end print("H3",r)` | `H3 0,0,0,0,0,0,0,0,0,0,3,3,`: ten messages of a prefix at once, then 3 |
| 63 | `/run local f=CreateFrame("Frame",nil,UIParent)f:SetSize(50,50)f:SetPoint("CENTER")local a,b=f:CreateTexture(),f:CreateTexture()a:SetAllPoints(nil)b:SetAllPoints()print("G12",a:GetWidth()>50,b:GetWidth()<51)f:Hide()` | `G12 true true`: with a `nil` that is written a region takes the whole screen, without an argument its parent |
| 64 | `/run local u,s="target",issecretvalue local o,v=pcall(UnitIsBossMob,u)print("V14",o,s(v)and"secret"or v,UnitClassification(u))` | with an ordinary creature as the target: `V14 true false normal`. In front of a boss of a dungeon, when there is one: `true true` and its classification. `secret` in the place of the second would be news; `V14 false` and a message: the client has no such function, and the classification alone says who is a boss |
| 65 | `/run local s,U,t=issecretvalue,UnitGetTotalAbsorbs,UIParent:CreateFontString(nil,nil,"GameFontNormal")t:SetPoint("CENTER")C_Timer.NewTicker(4,function()local a,b=U("player"),U("target")print("V15",s(a)or a,s(b)or b)t:SetFormattedText("%s, %s",a,b)end,5)` | with a creature as the target, and with a shield that absorbs on yourself within 8 seconds when you can have one (a spell, a potion, a scroll): five lines, one every 4 seconds, `V15 true true`: both are secret, with no shield too. A number or `nil` in the place of `true` was read. **Look at the centre**: the game writes there the two amounts, yours first, `0` where there is no shield |

### What the answers on the bars change

A second session, the same day, asked lines 50 to 52 and did not get their answers. Line 50 kept only what comes before the fight (`V5 nil`, the
reaction 4, a yellow name). Line 51 read `false false false nil`: the armour and the resistance of the creature could be read, and it had no effect
on it, so the auras were not asked. Line 52 raised, because there was no control. Line 30 answered `K6 false`: the fight had not begun.

The first try of the new bars over the real units, the same day, showed no mark on anybody: the greatest health of another player is secret too (V3).
So every unit but yourself takes the way of V2, for short marks and long ones (the owner asked for both, so the
cost of line 48 is paid over several frames). What the bars hear is now in the report of the gallery, with nothing to paste: the
greatest health by kind of unit (V3, also of your pet and your group), whether frames could be hung on a hidden fill, what the two ways of asking a
control answer (V7) and the power of who has none (V10).

The report with the bars on, the same day (kit-7977ae8, 25 bars, all of friendly players): the greatest health of a friendly player was secret 25 times of 25, and the greatest power too; yours (2937) and your pet's (3173) could be
read. The marks took 1,957 StatusBars on 19 bars (103 each) in 25.2 ms, at most 2.76 for one bar, and were filled 25 times in 4.5 ms, at most 0.30; drawing one bar took 0.52 ms, at most 1.40. A frame that made or filled marks took
3.76 ms as a mean and 8.51 at most, with up to 13 bars waiting: too much, so they are now done by time. Frames were hung on a hidden fill 19 times, and their width is a secret number. The levels on a plate: plate 100, bar 107,
health 108, marks 109, signs 110; the plate merges its layers. No number was written, and a control was asked 42 times and never seen: there was no target and no enemy, so the numbers, a control and creatures are still to see.

The report of kit-153ef09, later the same day, with creatures: the greatest health and power of a friendly player were secret 61 times of 61, those of another creature 136 of 136. Health and resource were written as a text 86 times, none
refused. A frame that made or filled marks took 2.12 ms as a mean and 6.24 at most (80 frames, up to 10 bars waiting); one bar took at most 1.99 ms to make and 0.46 to fill. A control was asked 220 times and never seen. The last bar was
at level 3 on a plate at level 102, where the report before had 107 over 100: nothing wrong was seen, and two plates one over the other would show it. A copy of a font first measured while the files ran, and at `ADDON_LOADED`, was 168.53
wide, and 163.33 a second later, as every other time: why is not known.

Lines 45 to 52, 64 and 65 can be pasted alone, in less than six minutes, with one character near a neutral animal, and line 53 in a town; then `/reload`. Until they are answered nothing of [K2.8](roadmap/K2-look.md) depends on them: the page shows both cases.

| Answer | If it is as expected | If it is not |
|---|---|---|
| Of V1 | the sign of a control is the right one: a file for each kind, named with the word the game uses, and its colour is **in the file**, one for each palette, because it cannot be chosen from a secret | every control has one sign, the chain (`loss_unknown`), with the icon of the spell |
| Of V2 | the marks of a creature are at the right place: one bar that is not seen for each mark | the marks are only on the bar of who has a greatest health that can be read, yourself; every other has a bar without marks and without the worth of a long one |
| Of V2, its times | up to 2 ms for 400: a bar that is not seen for each long mark and each short one | over it: only long marks on creatures |
| Of V3 | the scale is chosen by the game too, with a bar that is full only over the limit of the scale, and frames that cut what is outside them hung on its fill. Seen on 2026-12-27: the owner found the marks right on the bars of the game | when it can be read, all the marks are worked out by the kit, and V2 is not needed: so only for yourself |
| Of V4 | level, sign of who it is, relation and grey are always right | what is secret is drawn as not known: `??`, no sign, `plate-unknown` |
| Of V5 | a neutral one that has you on its list is red ([who says the relation](adr/0004-the-rules-of-the-look.md#the-bars-of-who-is-on-the-screen)) | `UnitAffectingCombat` of both, less exact |
| Of V6 | the marks of armour are drawn on nobody in a fight, yourself included; those of resistances are on everybody whose numbers can be read | they are on everybody whose numbers can be read |
| Of V7 | the time is a ring the game empties; `priority` may tell the groups apart, and is looked at then | nothing changes: the sign needs V1 |
| Of V8 | the kit has nothing to do but follow the reaction | the kit turns it red from V5, and orange when the list is empty |
| Of V9 | the sign of a flagged player is drawn at once, and changes at the event seen | when the flag of a player is hidden, both signs lie one over the other and the game shows one (`SetAlphaFromBoolean`); with no event, the sign changes at the next redraw |
| Of V11 | your bar and your target's have the health and the resource as numbers ([K2.8](roadmap/K2-look.md)) | no numbers there: nothing is guessed |
| Of V14 | a boss of a dungeon that can be fought is violet with the skull too, as one of the world | only who is `worldboss` has the violet and the skull; the others of a dungeon keep the star and the red |
| Of V15 | the end of the health is white for as much, with nothing read; a secret 0 draws nothing | a value that can be read, or `nil`, is drawn by the same way: the kit has nothing to change |

**Answered on 2026-12-27**, on the right of the table for V1: every control has one sign, the chain, with the icon of the spell. Whether `SetTexture` takes a secret number, as that icon may be, was not asked.
V2 is as expected, but its times are over the limit (2.4 ms to make 400 bars and 2.6 to give each a secret; 2.5 and 2.7 on 2026-12-28): at first only long marks on creatures, then,
after the first look in the game, short ones too, a few bars made at each frame. The owner then found these marks right in the game. V3 and V4 are as expected. V5 to V8 wait for a fight.

**Answered on 2026-12-28**, V5 and V8: the threat is a plain number, and a neutral animal keeps its reaction and its yellow name while it
fights. So the right side of the table for V8 holds, and it is what the kit does: red from V5, and the reaction again when the list is
empty. That is also so while an animal that you ran away from still fights. V6 and V7 are still to ask.

**Answered later on 2026-12-28**, V6, in a fight: your own armour is secret as that of a creature is, so the marks of armour are on nobody
then; the resistance of a creature can be read. V7 is still to ask.

**Answered on 2027-01-01**, with the gallery `kit-eb4b91d`: line 7 (E1, E10) as expected, and lines 64 (V14, on an ordinary creature) and 65 (V15) as expected. Line 52 (V7)
raised `attempt to index local 'd' (a nil value)`: the game gave no control of the target. Which spell was used is not known, so nothing is said of V7.

## The measures of 2026-12-28

The report of the gallery `kit-6b7c0fb`, one character, on the owner's computer.

- **Marks along the health:** 802 StatusBars on 6 bars in 10.661 ms, at most 2.039 for one bar. For one bar as a mean 134 StatusBars, 1.777 ms
  to make them, 1.085 to place them and 0.158 to fill them again. 27 frames of work, 2.045 ms as a mean and 5.404 at most.
- **Components:** the largest page (Button, 116 cases, 1,020 objects) was made in 120 ms over 10 frames, the longest 15 ms; a change of theme
  with it open took 9 ms. A table of 1,000 rows was made in 11 ms, sorted by a number in 13 ms and by words in 18 ms.
- **Memory of the gallery:** 2,809 KB before, 11,457 after every page was opened and closed once, 11,537 after twice.
- **Fonts:** the 11 of the kit were there. Through a font object asked at the first moments of the load, the width of the proof was 168.53, and
  163.33 a second later.
- **Heard:** `UI_SCALE_CHANGED`, with a scale of 0.64.

A later report of the same day, gallery `kit-e397e21`:

- **Marks along the health:** 699 StatusBars on 5 bars. To make those of one bar took 1.825 ms as a mean; the worst frame took 5.424 ms.
- **Health and resource as a text:** taken 48 times, refused 0.
