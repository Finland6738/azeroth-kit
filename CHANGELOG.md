# Changelog

Each version has a part **What an addon must do**: the steps for an addon that raises its tag to it.

## Unreleased

What the tests of Threatwarden and of Accord found missing in the mock client (K1.12). No name of the interface changes. Nothing of it was seen in the game.

- **A defect of the mock client**: at a scale that is not 1, `IsMouseOver` after `Mock.MoveMouse` and `Mock.Hover` looked at another point. The cursor and the place of a widget are both in the points of the screen, and it scaled one of them again.
- **New getters**, each with its fact and refusing what nobody knows: `GetTexCoord`, `IsSnappingToPixelGrid`, `GetStartPoint`, `GetEndPoint`, `GetThickness`, `GetDrawLayer`, `GetHitRectInsets`, `IsMouseWheelEnabled`, `GetResizeBounds`, `CanWordWrap`, `GetPushedTexture` (with `SetPushedTexture`).
- **New for a test**: `Mock.KeyUp` for `OnKeyUp`, `TooltipDataProcessor.AddTooltipPostCall` with `Mock.ShowTooltipData` and `Mock.TooltipLines`, the template and the clicks in `Mock.Look`, six values from `GetBuildInfo`.
- **The level of a frame whose holder moves**: as before, a level that was given stays. It is now a fact marked as a guess (W24), with line 70 of the checks for the game to settle it.
- **Not added**: a `bit` with signed results (the game gives none), a size given as a text ([why](Mock/README.md)).

### What an addon must do

- **An addon whose tests moved the pointer or put `IsMouseOver` of their own in the mock client** takes those lines away: `Mock.MoveMouse` takes points of the screen, a widget's own units times its effective scale.
- **A test that expects four values of `GetBuildInfo`** expects six.
- **A file of tests that adds one of the names above with `Mock.AddMethod`** takes that line away: a name that is there already is refused.

## v1.2.0 — 2027-01-02

The colours of a level as the owner decided them again, the same in every addon. No name changes. Nothing of it was seen in the game. The whole suite was not run for this version, by the owner's choice: only the tests of what changed.

- **Other limits for the colours of a level, and a boss is always violet** (K3.37), decided by the owner on 2027-01-02. The unit's level less yours: grey at -7 and less, **green -6 to -3** (was -6 to 0), **yellow -2 to +2** (was +1 and +2); orange, red and violet as before.
  A boss is violet whatever its level, also in a dungeon where the game gives a number, and also when a level cannot be read. Your own number stays yellow. `LevelScale.Tokens` and `Step` take an optional last argument, `isBoss`; the calls of before work as they did.
  A `UnitFrame` followed by `Units` asks who it is again together with what it is to you, and keeps the options of `without` away then too.

### What an addon must do

- **An addon that draws the level of a unit by itself** passes the boss: `ns.Kit.LevelScale.Tokens(difference, isPlayer, ns.Kit.Units.IsBoss(unit))`. Without it a boss has the colour of its level.
- **An addon that uses `UnitFrame` with `Units`** does nothing. One that takes `who` away with `without` has the violet only for a boss that can be fought, which `power` says.
- **An addon that gives a `UnitFrame` its values itself** gives `who = "boss"` for a boss.

## v1.1.0 — 2027-01-02

What Threatwarden needs before its refactor, and what the other addons asked with it ([K4](docs/roadmap/K4-addons.md#what-the-addons-ask-of-the-kit)). Nothing of it was seen in the game. Two names changed: `Charts.xml` wants `LineChart.xml` before it, and the lists `letters` and `lacks` of `UI/MediaData.lua` are gone. No addon loads the kit yet, so the owner chose `v1.1.0` and not a new first number.

- **The colour of what is on** (K3.34) is a choice of the player, `activeColour`: teal, as before and still the first value, or the colour of the theme. Every component follows it at once, and `AppearanceForm` has the row. Its colours are measured ([ADR 0004](docs/adr/0004-the-rules-of-the-look.md#the-colour-of-what-is-on)); one pair is an exception: with the theme's colour, in Aurora with the red-green palette, what is on and `success` are 1.7 apart.
- **The size of the windows** (K3.34): an addon may ask other limits than 80 to 150 % by 10, with `scale = { least, most, step }` in `ns.KitSettings`, within 50 and 200 ([how](docs/look.md#the-scale-an-addon-asks)). From 80 % up nothing changes; under 80 % a text shrinks with its window (*proposed*).
- **The font follows the letters of a name** (K3.35): a text with a name in Korean, Chinese, Japanese, Russian, Greek or Vietnamese takes a font that draws it, at the size and in the colour it has, and goes back to its own at the next usual text. Every text written with `Theme.SetText` does it, so every component does
  ([the rules](docs/look.md#a-name-in-any-alphabet)). Which letters a font has is read from the files: `UI/LetterData.lua`, made by `tools/make_letters.py`, in place of the lists `letters` and `lacks` of `UI/MediaData.lua`. A hidden name keeps the font of its kind, and a box where the player writes keeps its own.
  With the choice *font of the game*, an alphabet that font is not made for is in the kit's (*proposed*).
- **Mock client, the controls Threatwarden's tests ask** ([K1.11](docs/roadmap/K1-tools.md#k111--the-controls-threatwardens-tests-ask)): `Mock.StepClock` moves the clock and runs no timer,
  `Mock.Listeners` says who listens to an event, `Mock.FinishAnimations` ends the running animations at once, and `Mock.AddMethod` adds to every widget of a type a method the client has
  and the mock client does not. The getters `IsClampedToScreen`, `NumLines`, `IsMouseEnabled`, `GetMinMaxValues` and `GetTextureSliceMargins`: where nobody knows what the client answers,
  they refuse ([facts W21, W22, G18, I25, I26](docs/client-facts.md)). Nothing of it was tried in the game.
- **A family in a folder loaded when it is needed** (K3.36): an addon may keep the core in its main folder and the tables or the charts in a second one, which the game loads when it is asked ([how](UI/README.md#a-family-in-a-folder-of-its-own),
  [an addon to copy](Tests/example_two_folders/); *proposed*). `ns.Kit.version` says the number of the kit, and families of another version, or with no core, stop with a sentence that says why. `LineChart.xml` is a part of the charts with a
  list of its own: 435 KB on the mock client, against 850 for all six and 115 for the table ([measured](docs/adr/0001-how-the-kit-reaches-an-addon.md#consequences)). `check-addon` and `check-package` know an addon of two folders. Not tried in the game, nor with the packager.
- Two defects of the tools: `Mock.Slice` of the mock client gave as the height of a corner the right margin in place of the top one, and `Tests/measure_theme.py` stopped.
- `EnableMouse` of the mock client now gives back the clicks taken away by `SetMouseClickEnabled(false)`, as the wiki says it does.

### What an addon must do

- **An addon that names `Charts.xml`** names `Libs\AzerothKit\UI\Charts\LineChart.xml` on a line before it (`check-addon` says so). One that wants only the `LineChart` names `Base.xml`, `Progress.xml` and `LineChart.xml`.
- **An addon that moves families to a second folder** does what [point 16](docs/adr/0001-how-the-kit-reaches-an-addon.md#a-family-in-a-folder-loaded-when-it-is-needed) says: a `path:` external for each family at the tag of the core, a `move-folders` line for each folder, `## Dependencies` and `## LoadOnDemand` in the second `.toc`, one line that sets `ns.Kit` before the lists, and the fetched folders in `.gitignore`.
- **Every addon:** give the words of four new keys in its languages, `KIT_ACTIVE_COLOUR`, `KIT_ACTIVE_COLOUR_NOTE`, `KIT_ACTIVE_COLOUR_TEAL` and `KIT_ACTIVE_COLOUR_THEME` ([their English](docs/look.md#the-texts-the-kit-asks)); a missing one is shown in English. Its `get` and `set` must keep `activeColour`, as every other choice.
- **An addon that had its own choice between the theme's colour and teal** gives it under `activeColour` with the values `theme` and `teal`. Where its first value was the theme's, its `get` answers `theme` while nothing is saved. Tabs and marks are then teal too with `teal`.
- **An addon whose players have other sizes** of the windows asks its limits with `scale`, and converts its saved value before it gives it: a whole percent (1.25 is 125), on the nearest step, inside the limits. A value that is not on a step, or outside, counts as 100 %.
- An addon that asks no limits changes nothing for the scale.
- **An addon that shows names of players** takes the fonts of the other alphabets as one more external and names their folder in `alphabets` ([how](Media/README.md#the-other-alphabets-in-an-addon)): 9.1 MB, 5.0 in the download. Without them nothing breaks: the font of the game draws those names, and may draw boxes.
- **A name is written with `Theme.SetText`**, also in a text of the addon's own, after `Theme.Font`. Then a function of the addon that chose the font of a name can go. Do not write the same text once with `Theme.SetText` and once with `SetText` of the client: at a change of the look the kit writes again what it was given last, now also in the kinds for numbers.
- **Measure a text after it is written:** a name in another font has another width and a higher line.
- **Tests on the mock client:** one that counted on clicks staying off after `EnableMouse` has to turn them off again (K1.11).

## v1.0.0 — 2027-01-01

The first version. No addon uses the kit yet.

- **Look:** three themes (Nebula, Aurora, Comet), three palettes and a high contrast, fonts, 282 icons, shapes, motion, Escape and the keyboard, as data that is measured by tests.
- **Widgets:** 55 components in eleven families, from the button to the window, the table and the charts, with the bars and the frames of the units. An addon loads only the families it uses.
- **Tools:** the mock client and the runner of the tests, the checks of an addon, its package, and the workflows of its documents, wiki and release, all reached through `tools/kit.py`.
- **Gallery:** an addon that shows all of it in the game. It is not published.

**Proved by the tests on the mock client, and only in part in the game:** [what was not seen there, and the defects that are known](docs/not-seen-in-the-game.md).

### What an addon must do

It is the first tag, so there is nothing to raise. To take the kit: [how it reaches an addon](docs/adr/0001-how-the-kit-reaches-an-addon.md), and [the entry point](tools/README.md#kitpy-the-entry-point-of-an-addon).

### How it was made, step by step

The last steps are first. "Not seen in the game" was true when a line was written.

- **Written, not seen in the game:** a text at a size in points that the player chooses: a number as the third value of `Theme.Font`, and the option `fontSize` of `Text`, `Button`, `Badge`, `Select`, `TextBox` and `TextArea`, from 12 to 34, the control higher with it; without it nothing changes ([K3.33](docs/roadmap/K3-widgets.md#k333--a-text-at-a-size-of-its-own)).
- The mock client has the names that two or more of Threatwarden, Accord and Unspoken use in their code: the [domains](Mock/README.md#domains) `client`,
  `addons`, `screens`, `player`, `progress` and `restrictions` ([K1.10](docs/roadmap/K1-tools.md#k110--the-names-the-first-addons-need), facts Z1 to Z23).
  Guessed answers have four new checks for the game, 66 to 69, also in the gallery. **Nothing of it was asked to the game.** A sample of Threatwarden's
  tests ran on it ([what came out](docs/mock-on-threatwarden.md)).
- **Written, not seen in the game:** a fifth state of the threat, a tank holds the enemy: the token `state-ward`, in every theme and palette, and the icon `state_ward`, a magnet, from Threatwarden. The word is the addon's ([K3.32](docs/roadmap/K3-widgets.md#k332--the-fifth-badge-of-a-state)).
- The cells of a `Heatmap` are squares, as the owner asked on 2027-01-01, in every size and also when cells are drawn as one; the grid is in the middle of its room. **Not seen in the game.**
- **Written, not seen in the game:** the effects on a unit say how many times they are there, from 2; the player can choose the pictures of the spells for what harms, in place of the signs (`harmIcons`), with a line of the colour of the kind and its sign in a corner. An addon gives the four texts `KIT_HARM_ICONS…` ([K3.31](docs/roadmap/K3-widgets.md#k331--stacks-on-the-effects-and-the-pictures-of-what-harms)).
- Corrected after the check in the game of 2027-01-01: the StatusBars of the marks, seen as white boxes where the greatest health is hidden, have a transparent fill too (a likely cause, not a proved one); in the gallery the
  chart of columns and the cases of the ScatterPlot were empty, and the frame of a unit closed in a fight no longer followed the game.
  **Not seen in the game.** Words still cannot be selected in a TextArea once written in.
- The common tests allow the ring of a bubble of `ScatterPlot`, as wide as its data says, the nearest drawing of a round thing: one of them failed on it. The chart draws as before: at every size the ring is a
  circle, its line 1.4 to 2.25 points instead of 2. A new test of the chart proves it on the mock client. **Not seen in the game.**
- Repository: licence (GPL-3.0), rules for the work, folders, documentation check with its tests, and the decision on how the kit reaches an
  addon ([ADR 0001](docs/adr/0001-how-the-kit-reaches-an-addon.md)).
- Roadmap in four milestones, K1 to K4: the kit is completed and proved with its own gallery addon before any addon changes.
- Every release of the kit goes into every addon that already uses it ([ADR 0001](docs/adr/0001-how-the-kit-reaches-an-addon.md), points 13 to 15).
- Comparison of the five copies of the interface the addons have today: where each piece starts from, what to correct, what stays different.
- One look for the whole family ([ADR 0002](docs/adr/0002-one-look-for-the-whole-family.md)) and how a component is described ([ADR 0003](docs/adr/0003-how-a-component-is-described.md)).
- The third theme of the family is **Comet**, green, from the values of Threatwarden's *Warden*, measured against *Accord* ([measures](docs/comparison/theme-and-media.md#the-third-theme-accord-against-warden)).
- The owner's catalogue of 955 names, each with its place: 137 components in 15 families, 47 of them in the first version ([catalogue](docs/catalogue.md)).
- Planned for the future: three extra themes, two in the look of other interfaces and *Finland*, dark and animated like the owner's site ([K5](docs/roadmap/K5-more.md)).
- The entry point, `tools/kit.py` ([how it works](tools/README.md#kitpy-the-entry-point-of-an-addon)): `fetch`, `raise`, `use`, `check`, the
  other commands passed to the fetched copy, and `kit.toml`. Proved on an example addon with local archives; not yet with a download from GitHub,
  nor in a real addon.
- The rules of the look ([page](docs/look.md), [ADR 0004](docs/adr/0004-the-rules-of-the-look.md)) and their data, `UI/ThemeData.lua`: three themes, three palettes and high contrast, states, sizes, shapes, fonts, icons and
  the names of `ns.KitSettings`. Contrast and colour blindness are measured by a test; the blue-yellow colours checked with a wrong matrix are corrected. New groups of
  colours, components and extra themes enter as data only, and a test proves it. Not seen in the game, and nothing draws it yet.
- How the code is built ([ADR 0006](docs/adr/0006-how-the-code-is-built.md)): six layers over the data, one class for each component with shared methods, behaviours in place of inheritance, and the patterns with where each is used.
- The core of the mock client, `Mock/`: the Lua of the client, errors, secret values, clock and timers. It is strict
  ([ADR 0005](docs/adr/0005-how-strict-the-mock-client-is.md)). The facts on which the addons' copies disagree are in
  [a table](docs/client-facts.md) with their sources. Nothing was tried in the game for this step: 14 short checks are written there.
- The mock client has widgets ([what is in it](Mock/README.md)): frames, textures, texts and their measure, controls, animations, mouse and keyboard, the
  windows Escape closes, combat and protected calls, with what the interfaces of the five addons use and no more. A protected call in combat does nothing, as
  in the game, and fails the test. `SetScript` removes the hooks set before it, and `SetFont` of a font object answers nothing: the two answers of the old
  copies that hid defects. Nothing of this step was tried in the game: most answers are read or guessed, and
  [22 more checks](docs/client-facts.md#checks-for-the-game) ask the game.
- The runner of the tests, `tools/run_tests.py` ([how it works](tools/README.md#run_testspy-the-tests)), for the kit and for an addon through
  `tools/kit.py test`. One process for each file, or for each class of a long one, and every failure with its file and line.
- The page on which the owner approves the look, made by `tools/look_page.py` ([how](tools/README.md#look_pagepy-the-page-of-the-look)) from `UI/ThemeData.lua`: the 47 components of the
  first version in every variant and state, in every theme, palette, contrast and size, two whole windows, Comet beside *Warden*, and five decisions. The owner approved it on 2026-12-27. It is a drawing in a browser:
  nothing of it was seen in the game, and the font of the game is not in it.
- The look data match what the owner approved, before the theme engine: the corrections of Aurora are in `UI/ThemeData.lua`, and no distance has an exception. A theme may also name what
  [moves behind a window](docs/look.md#what-moves-behind-a-window) (`ambient`; the three themes of the family set none). From what the drawn page showed: the line under the chosen tab is a measured
  pair, a scroll bar is 6 wide, and the rules say what lies on `raised`, on a bar, on a toast and on a disabled button. The colours of a player's bars were
  shown on the page as a proposal. Nothing was seen in the game.
- The [media](Media/README.md): Outfit, JetBrains Mono and Orbitron, Noto Sans for the other alphabets (left out of an addon's zip unless it
  asks), the 210 icons with their filled forms and the twelve call signs in two sheets, and the shapes for every radius, with the tools that
  make them again byte for byte. `UI/Media.lua` gives their paths, and puts the font of the game in the place of one that does not load.
  About 6 MB in each addon, 15 MB with the other alphabets. Tried with stand-ins only: nothing of it was seen in the game.
- The colours of a player's bars are in `UI/ThemeData.lua`, as [the owner chose](docs/adr/0004-the-rules-of-the-look.md#the-colours-of-a-players-bars): those known from the game, the same in every theme, on a
  dark trough also in Aurora. They are the group `vital`, and a test measures them. On the page, choice 6 shows only these, and in a narrow window the bars are no longer thin lines. Nothing was seen in the game.
- The theme engine, `ns.Kit.Theme` ([how to paint](UI/README.md)), and the ground under it: classes, signals, the access to the client, the settings. Everything painted by token is painted again at a change of theme,
  palette, contrast, effects, font, size of the text or scale, open windows too. A theme is only a table, also when it changes shapes, window, title font and what moves behind; one that is not whole stops the loading and
  names theme, palette and token. A title with a letter Orbitron lacks is written in Outfit. An addon includes one file, `Kit.xml`. About 225 KB for the first copy and 1.5 to 3 ms for 2,000 objects, measured with Lua 5.1 on
  the computer. Nothing was seen in the game: two more checks are [there](docs/client-facts.md#checks-for-the-game).
- The simple tools ([how they work](tools/README.md)), for the kit and for an addon through `tools/kit.py`: `ship-step` (the pull request, then
  `main` moved by a push to the reviewed commit; a commit without the noreply identity is refused), `check-pr-docs`, `release-notes` (cut at what
  GitHub accepts, links that work outside the repository), `sync-wiki` and `install-addon`. Each works from a second working copy. The runner no longer
  counts a skipped test as passed (a test in Lua can now `skip("reason")`), and `check_docs.py` run from an addon checks the addon. Tried with temporary repositories only: no real
  push, pull request, wiki, release or game folder.
- Escape and the keyboard, `ns.Kit.Keys` ([how to use it](UI/README.md#escape-tab-enter), [ADR 0007](docs/adr/0007-escape-and-the-keyboard.md)): one press closes one thing, the last opened, also with several addons open and in
  a fight, and no forbidden function is called when a fight starts, goes on or ends. Tab, Shift+Tab and Enter in a form. Every key the kit does not use reaches the game. In a fight the windows of the game close
  together with ours, and Tab goes only from field to field. The mock client knows `GLOBAL_MOUSE_DOWN` and says whether a frame hears the keyboard. Nothing was seen in the game: two more checks are
  [there](docs/client-facts.md#checks-for-the-game).
- Motion, `ns.Kit.Motion` ([how to move](UI/README.md#moving)): fade, rise, slide, press, pulse and rotate, with the durations and distances in `UI/ThemeData.lua` (`motion`, new: [the values](docs/look.md#motion)). A panel is put in its place
  at once and the animation only draws the way, so one opened twice, or closed while it opens, stays there. With the setting *animations* off everything is at its end at once, also what is running. A theme that names layers to move
  behind a window has its rules (still with animations off, in a fight and with the window closed; none in a compact window); nothing draws them yet. Nothing was seen in the game: four checks are [there](docs/client-facts.md#checks-for-the-game).
- The bars of who is on the screen, as data and drawings ([the rules](docs/look.md#the-bars-of-who-is-on-the-screen), [ADR 0004](docs/adr/0004-the-rules-of-the-look.md#the-bars-of-who-is-on-the-screen)): you yellow, friends blue, enemies red in every
  theme and palette, a square with the level, marks along the health with what a long one is worth, and 27 new signs drawn for the kit: rare, the ruler, more and less armour and resistance, four protections, fifteen controls. `vital-health` is gone, and
  `plate-hostile` and `plate-neutral` have other values. A sign with no ground has a dark shape under it (`Media.Icon(name, "under")`). A page draws every case, `tools/bars_page.py`, and the owner approved it on 2026-12-27. No component draws them yet, and nothing was seen
  in the game: eight more checks are [there](docs/client-facts.md#what-the-answers-on-the-bars-change).
- The larger checks ([how they work](tools/README.md)): `check-addon` (files, globals, colours, texts, languages, only the link of Ko-fi),
  `check-package` (the game files and the licences, nothing of tests, tools and documents) and `check-structure` (the layers of the code of the kit).
  The exceptions of an addon are in `kit.toml`, in `[allow.<check>]`, each with its reason; `locales` names the folders of its languages. The first
  package was made with the packager, with local copies in place of GitHub ([what was found](docs/adr/0001-how-the-kit-reaches-an-addon.md#consequences)): nothing of it was loaded in the game.
  What an addon must do: in `.pkgmeta`, no comment at the end of a line and no `/` at the end of an `ignore:` entry.
- Three reusable [workflows](tools/README.md#the-workflows) an addon calls at its tag: documents, wiki and release, none runs the tests. Each
  has a trial that publishes nothing; the kit runs the three on its example addon. The release refuses a commit that is not on `main`
  (`tools/release_plan.py`). No release, wiki page or upload was made with them yet.
- `check-addon` compares the placeholders (`%s`, `%d`…) of each text between the languages. `kit.py` refuses a comment at the end of a `tag:` line.
  `install-addon` reads an `ignore:` entry with a `/` at its end as the packager does.
- The [gallery](Gallery/README.md) is an addon that takes the kit as an addon does, and asks the game the
  [checks of the mock client](docs/client-facts.md#checks-for-the-game): `/kitg auto` runs those that need nobody, `/kitg eye` the others one after
  the other, and one report is copied from a box. It is never published. `tools/gallery_addon.py` makes it an addon of its own folder, with the local
  kit.
- The first [answers of the game](docs/client-facts.md) (2026-12-27, one client): the mock client follows them, for timers, `bit`, strings, secrets,
  events, `HookScript`, showing, the mouse, the tooltip, animations and the colour of a text. A child is shown before its parent, so what a window
  holds could be closed after the window by Escape: `ns.Kit.Keys` now keeps it over it. A faded panel goes on from the opacity of the curve the game uses.
  Still to ask: five lines, and why the fonts of the kit do not load in the game; a new start of the game did not make them load.
  What an addon must do: in its tests, expect what the game does (a timer's callback gets the same handle; a secret text is not a path of a texture).
- `kit.py build-package` makes the zip of an addon from what `check-package` works out, without the packager ([how](tools/README.md#build_packagepy-a-package-without-the-packager)).
  `Mock.Read(path)` gives a test the text of a file, to load what a `.toc` names.

- The gallery shows the look in the game (K2.7, [how](Gallery/README.md#the-look)): `/kitg look` opens seven pages (colours, texts, icons, shapes,
  the bars of who is on the screen, motion, Escape and the keyboard), with theme, palette, high contrast, text size and animations changed from the
  window; `/kitg walk` goes through them in 19 stops and puts the answers in the report. `/kitg plates on` draws the new bars over the real units, and
  `off` gives the game's bars back. Tried on the mock client only: nothing of it was seen in the game yet.
- The bars of who is on the screen: a player flagged for PvP has a flag with a cut end in place of the figure, on the bottom edge of the square
  (the new icon `pvp`, [ADR 0004](docs/adr/0004-the-rules-of-the-look.md#the-bars-of-who-is-on-the-screen), point 19), with line 53 of the
  [checks for the game](docs/client-facts.md#checks-for-the-game).
- The steps to install the gallery say to close the game and start it again: it is the safe way for new files ([why](Gallery/README.md#in-the-game)).
  It is not why the fonts of the kit did not load.
- The bars over the real units, after a first try in the game ([how](Gallery/README.md#the-bars-over-the-real-units)): the greatest health of another
  unit is hidden, of players too, so the game places the marks and picks their scale; a control has the chain and, when the client takes it, the icon
  of its spell; there is no empty strip under who has no resource. The report says what the bars heard from the game, and asks one font in more
  ways. Tried on the mock client only.
- The bars of who is on the screen, as the owner asked after that try ([ADR 0004](docs/adr/0004-the-rules-of-the-look.md#the-bars-of-who-is-on-the-screen),
  points 20 and 21): short and long marks on everybody, with a short one every 20 up to 100 of health; what the smallest mark is worth is always
  written under the square ("20", "200", "2k"); a line of numbers under your bar and your target's, with three lighter colours for a resource
  (`vital-mana-text`, `vital-rage-text`, `vital-energy-text`) and a style `bar-number` with an outline. A style of text may now have `flags`. Nothing
  of this was seen in the game.
- The name over a bar is name and surname for a player, as on WoW Forever, where the second result of a name is the surname and not a realm
  (`Client.UnitName`, fact V12); a long one is cut at the end of the bar. The mock client has the names of units, with a surname. Which call gives the
  surname of another player was not known: in the game each of the three did for a friendly player, and there was no name of a realm.
- What lies over a bar is centred on the health bar, in rows that are places of the look (`healthRows`): the name, the advice of an addon, the icon of its
  call ([ADR 0004](docs/adr/0004-the-rules-of-the-look.md#the-bars-of-who-is-on-the-screen), point 22). The pages of the bars show advice and call as
  examples. Their measures are proposed; in the game the owner saw the names centred and the marks of a hidden health, and
  found them right.
- The fonts of the kit were refused for nothing: `SetFont` of a font string answers `false` for files of an addon that a font object draws. A file is now
  refused only when the call raises (`Client.SetFont`, in place of `Client.FontLoads`), and a text given to `Media` wears a font object of the kit
  ([ADR 0006](docs/adr/0006-how-the-code-is-built.md), point 17; facts X1, X2, X10). The mock client answers as the game. Seen in the game: all six
  fonts of the kit drawn.
- The marks the game places are made and filled by time, about 2 ms of a frame and at least one bar, in place of two bars a frame: in the game a frame
  took up to 8.5 ms. Then, in the game, 2.1 ms as a mean and 6.2 at most.
- The base of the components and the first six ([how one is used](docs/components.md), [how one is written](UI/README.md#a-component)): `ns.Kit.Widgets.Text`, `Icon`, `Divider`, `Layout`, `Skeleton` and `Spinner`, in the family
  Base. A component registers itself from a table with its variants, sizes, states and options; `Set`, `Get` and `Release` are the same in all. The common tests and the gallery's new page take their cases from that table. The names of the
  options for all the 46 components, with what each is called today in the five addons, were approved by the owner on 2026-12-28. Nothing of it was seen in the game.
- Under the components: `Motion.Turn`, `Theme.Icon`, `Keys.Form(...):Remove` and `Client.Wrong`; the mock client loads what a `.toc` or an XML names (`Mock.LoadList`), and hides the size of what
  hangs on a hidden fill, as the game does.
- Seven more components (K3.2): Button, IconButton, Badge, Chip, Card, Disclosure and ProgressBar, in the families `Actions`, `Feedback` and `Content`
  ([the page](docs/components.md)). A button can ask for a second click (`confirm`): a double click does not pass, and it is as before after 8 seconds, or when it is
  hidden, disabled or released. A card answers to the pointer, and is a stop of Tab, only when it has `onClick`; its buttons are in its form. A progress bar takes a value the game hides. The tooltip and the menu of
  these, and the choices of a chip, [come with later steps](docs/components.md#not-there-yet). Nothing was seen in the game.
  `Keys.Form(...):Focus(widget)` of a widget that is not in the form answers false, in place of an error.
- Five more components (K3.3): Checkbox, RadioGroup, Switch and Slider in the new family `Choices`, SegmentedButtons in `Actions` ([the page](docs/components.md)). `onChange` speaks only of the
  player, never of a `Set`. A radio group and segmented buttons are one stop of Tab, and the arrows move in them; segmented buttons go on more lines where they do not fit. A slider takes the
  mouse, the wheel and the keys, counts with decimals, and a drag ends when it is hidden or disabled. The choices of a Chip are [not there](docs/components.md#not-there-yet).
  The line under an item of an accordion is drawn only when another item follows it. New in the base: `Behaviours.Part` and `disableable`, `States.Under`, the kind of option `ids`, and `how.placed` of a Layout.
  A component is marked released before it is hidden, so what it would tell at hiding it does not. Nothing was seen in the game.
- Four more components (K3.5, before K3.4 because a long menu scrolls and a Select has a field to search): TextBox and TextArea in the new family `Inputs`, ScrollArea in `Base`, List in `Content`
  ([the page](docs/components.md)). A field tells only what the player writes, never a `Set`; a limit in bytes never cuts a letter in half; a read-only field can be copied and keeps nothing that is typed; Enter leaves a field, and
  Escape leaves it before it closes the window. A number has its limits, its step and two buttons. A scroll area keeps the wheel at its ends, and brings into sight what gets the keyboard in it. A list of 10,000 rows makes the rows it
  shows, keeps its place and its choice when the data are given again, and is one stop of Tab. Under them: `Kit.Scroll`, `Kit.Rows`, `Kit.Field`, and `Kit.Drag`, which the slider uses too. A part of a component is told the mouse
  button. The mock client has `Mock.Under`, the cursor of an edit box and a hidden text in it; one more [check for the game](docs/client-facts.md#checks-for-the-game). Nothing was seen in the game.
- Three more components (K3.4): Menu and Tabs in the new family `Navigation`, Select in `Choices`; and the option `menu` of Button and IconButton ([the page](docs/components.md)). A menu stays inside the screen at every scale:
  it opens on the other side where there is no room, is shorter and scrolls where neither side has room, and follows what it hangs on. It closes with a choice, Escape (that press closes the menu only), a press outside, which does its
  work there, the button that opened it, its window, another menu, and a fight that starts; the keyboard goes back to what opened it. It has the arrows, Home, End, the pages, Enter and Space, a search when asked, and says under a
  disabled choice why it is so. Tabs that do not fit go in a menu at the end, with the chosen one always on the line, or on more lines with `wrap`. A Select writes how many are chosen, and keeps a value that is no longer among the
  choices. Under them: `Kit.Place`, `Kit.MenuPanel`, `Kit.Popup`; `Kit.Rows` with rows of different heights; `Field.Within`, `Keys.On`, `Settings.Text`. An arrow that turns no longer stops when the component is drawn again. The kit writes
  no word of its own: [four keys](docs/look.md#the-texts-the-kit-asks) are asked to the addon. Nothing was seen in the game.
- Seven more components (K3.6): Tooltip, Message, Toast, Notice and EmptyState in `Feedback`, Dialog and SidePanel in the new family `Windows`; and the option `tooltip` of the components ([the page](docs/components.md)).
  A tooltip stays inside the screen, never takes the mouse, and is seen also on a disabled control and on what the keyboard is on. Under a dialog with its veil nothing answers to the mouse or the wheel, Tab stays inside, Escape
  closes it only, and the keyboard goes back where it was; a Select in it opens over it; higher than its window, its text scrolls and its buttons stay in sight. A side panel slides in from its side. Toasts made on `UIParent` are a
  pile of three at the bottom left, the others wait; their time stops under the pointer, and the same one said twice is one. In a fight none of them takes a key. A menu now also closes at a press on the words of error under
  its Select, and a thing that closes takes the keyboard off a control in it. Under them: `Kit.Tip`, `Kit.Passing`, `Kit.Overlay`, `Kit.Sheet`, `Theme.Shadow`, the kind of option `tip`; one more
  [check for the game](docs/client-facts.md#checks-for-the-game). Nothing was seen in the game.
- Three more components (K3.7): TitleBar and Window in `Windows`, Navigation in `Navigation` ([the page](docs/components.md), [how it was decided](docs/adr/0008-where-a-window-is.md)). A window is never out of the screen, at every
  scale and resolution; it is moved by its title and pulled from its corner, not when it is locked. What the player chose is kept by its `id` at the end of the move, and a small screen seen once does not spoil it. A press brings it over
  the other windows, those of other addons with the kit too, with what is open on it; Escape follows the same order. In a fight it does all of this, unless something protected is in it: then what the client forbids is done when the
  fight ends. The pages at its side are one stop of Tab, scroll when the window is low, and can be icons alone with the words in a tooltip. The page Components of the gallery opens a real window with a button. Under them: `Kit.Home`,
  `Kit.Stand`, `Kit.Order`, `Client.Locked`, `Client.AfterFight`, `Client.SetLevel`, `Keys.Front`, `Keys.Closes`, the kind of option `id`. Layouts and scroll areas with something protected in them, and the release of any component that
  holds it, wait for the end of a fight. The mock client has `IsProtected`; two more [checks for the game](docs/client-facts.md#checks-for-the-game). Nothing was seen in the game.
- Fixed (K3.7): a side panel, or a dialog without its veil, that has `closable = false` no longer keeps Escape from the window under it.
- Four more components (K3.8): Table in the new family `Data`, Sheet in `Content`, CopyBox in `Inputs`, LineChart in the new family `Charts` ([the page](docs/components.md)). A table has columns of a width or sharing what is
  left, a header that stays while the rows scroll, a sort at a click that is kept by its `id`, a search, a tree, a menu for a row and one stop of Tab; 1,000 rows make the rows it shows. A sheet is a text that is read:
  paragraphs, titles, lists, names with their values. A copy box holds a text to copy with Ctrl+C, chosen whole at a click, that typing does not change. A line chart has one or more series with their names, holes where a value is
  missing or hidden, and the values under the pointer. The mock client has `strcmputf8i`; one more [check for the game](docs/client-facts.md#checks-for-the-game). Nothing was seen in the game.
- The last six of the first version (K3.9): FormField, Form and AppearanceForm in `Inputs`, Toolbar in `Actions`, StatusBar and IconSlot in the new family `Game` ([the page](docs/components.md)). A field has its label,
  its help and what is wrong with it; a press on the label goes to the control. A form disables or hides the rows that depend on another one, whoever changes its value. A toolbar goes to a new line where it has no
  room. The page of the look is the same in every addon and works with what the addon gives as `get` and `set`; the scale is applied when the slider is let go. A status bar takes a value the game keeps secret without
  reading it, and has the colours of who it is and what it measures. An icon slot has its picture and how many. The gallery shows a form, the page of the look on itself, bars and slots. Nothing was seen in the game.
- Fixed (K3.9): a table whose `id` is given after it was made reads its rows again in the order kept for it; an open table follows the kept order after a change of profile or a reset, without telling `onSort`.
- The complete [gallery](Gallery/README.md#the-check-of-the-components-in-order) (K3.10): `/kitg components` shows every component in a window of the
  kit, a walk in six parts (`/kitg part`, about half an hour) takes what is seen and said in the game, the gallery measures by itself the time and
  the memory, and one report is copied from a box of the kit. One more check, line 59, asks whether the client refuses a file it does not have.
  Not seen in the game.
- The owner's answers (K3.11): a menu, also that of a button and of a table, and a Navigation take titles among their choices (`header = true`);
  a SidePanel takes `text` and has no `side`; Menu, Dialog, SidePanel and Window have no `onOpen` in the names. Not seen in the game.
- The names of Bootstrap (K3.12): `Drawer`, `Range`, `ButtonGroup`, `Progress`, `Placeholder`, `Alert`, `Accordion`, `Field` and `Nav`; the outcomes `success`, `warning` and `danger`;
  the options `backdrop` and `placement` ([old and new](docs/components.md)). No look and no behaviour changed; nothing was released, so no addon has anything to do. Not seen in the game.
- A [page to choose more icons and fonts](docs/media-choices.html) (K3.15), made by `tools/media_choice_page.py` from pinned sources. The owner
  [chose on 2026-12-28](docs/roadmap/K3-widgets.md#k315--more-icons-and-fonts). It enters with K3.16.
- The mock client has the [domains](Mock/README.md#domains) a test takes when it needs them (K1.9): units, group, chat, guild, items, spells and
  `C_EncodingUtil`, with what two addons or more use. A tooltip of one's own can be made (`CreateFrame("GameTooltip", ..., "GameTooltipTemplate")`),
  a button takes a highlight texture and a group of animations `SetToFinalAlpha` (the button of LibDBIcon on the minimap asks both),
  `GetRealmName` answers an empty text, and `time()` and `date()` go on when a test takes `GetServerTime` away. Three more checks for the game, 60 to 62. Fixed: in the mock client, a
  chain of frames anchored by two points took twice as long to place for each frame of the chain. Accord's tests were run on it on a copy
  ([what came out](docs/mock-on-accord.md)). Nothing of this step was seen in the game: the new facts are read or chosen, and three are guessed.
  What an addon must do: in its tests take the domains it uses, `Mock.Use("guild")`; without them their names raise, as every missing name.
- The icons and fonts the owner chose (K3.16): 42 more [icons](docs/look.md#icons), 280 in all, in the same two sheets, twice as high; a third
  value of the player's `font`, `readable`, in Atkinson Hyperlegible Next, and Roboto Condensed in the tables of the size `sm` ([fonts](docs/look.md#fonts)).
  A text with a letter its font lacks is written whole in the usual font. The [media](Media/README.md) are about 20.5 MB in each addon, 11.4
  without the other alphabets (5.7 MB and 0.7 MB zipped). Not seen in the game.
- A row of chips, and a field with its words at the left (K3.13): the component [`ChipGroup`](docs/components.md#chipgroup) in `Choices`, one Chip for each of its `choices`, one chosen or with `multiple`
  more, on more lines where there is no room; and the variant `horizontal` of a Field, whose labels have one column in a Form. A Chip takes `badge` and `error`. The AppearanceForm keeps its
  own layout. `Choices` now includes the Chip and the Badge. The common tests and those of the two pass on the mock client, and the gallery shows them. Not seen in the game.
- The marks along the health in the status bar (K3.14): the option `marks` of a [`StatusBar`](docs/components.md#statusbar), and under the bar what the smallest one is worth; also when the game hides the
  greatest health, up to 100,000, and with the option `large` up to 1,000,000. They are those of the gallery, moved into the kit as `ns.Kit.Marks` ([what is in it](UI/README.md)): the bars of
  the gallery now use them. The marks of a hidden health are about 100 StatusBars for each bar, made once and filled about 2 ms a frame ([the cost](docs/adr/0006-how-the-code-is-built.md#what-k314-taught),
  on the mock client). Without the option a StatusBar makes nothing more. Not seen in the game in a StatusBar.
- Fixed: the client loaded the lists of the families more than once and showed the player an error, `Duplicate File Load Detected`, seen at the first start of the gallery in the game. No list loads another now: it
  says what it needs in one line, and the addon names all of them ([the families in an addon](UI/README.md#the-families-in-an-addon), [ADR 0003](docs/adr/0003-how-a-component-is-described.md), point 14). `check-structure`
  keeps those lines true, `check-addon` says which list is missing, in the wrong order or loaded twice, and in the mock client a file one addon loads twice is an error
  ([E15](docs/client-facts.md#the-lua-of-the-client)). Navigation needs only the Chip and the Badge of `Feedback`, and `Charts` needs no other family. The gallery reads the data of the kit once. No look and no behaviour changed. That the error is gone was
  not seen in the game.
- Gallery: line 51 of the checks no longer raises in a fight: it asks for the auras with `pcall` and always prints one line. An error of
  what a line runs after a time stays in that line, whatever its message says, and the client shows no window. Its answer was not read in the
  game yet.
- Gallery: the box of `/kitg paste` holds only the line to type, from `/run` to its end. With the number and the expected answer copied too,
  the chat joined the lines and the client answered with a syntax error.
- The mock client agrees with what the game answered on 2026-12-28. A field with a hidden value the client refuses shows nothing and
  raises nothing, and a file the client does not have is held by no texture. Not checked in the game.
- `IconSlot` shows the question mark of the game for a picture the client does not have or refuses. An empty slot (no `texture`, or
  `""`) keeps the drawn sign of its variant. Tested on the mock client, not checked in the game.
- Fixed: in the game the grounds of 19 components, a button among them, covered the whole screen. A region given to `SetAllPoints` as a written `nil` takes
  the whole screen, and the kit gave one. It was seen in the game, and the mock client now does the same ([G12](docs/client-facts.md)). That the grounds are
  as large as their components was not seen in the game yet.
- Gallery: the ground of the theme is behind everything that is to be judged, and away in a fight and where the world is needed. The pages of the look and
  the plain box of the report scroll with the kit's own scrolling: the game's template raised an error on a hidden number in a fight. Not seen in the game.
- Scroll bars answer the mouse on 16 points and draw 6 as before, a press near an end of the thumb takes it, and a hidden measure is not reckoned with. A press
  in a field does not disturb the selection of words any more. Both are corrected on a likely cause, not a proved one. The page of the motion says of each
  movement whether it moves. In the mock client a press goes to who is there (`Mock.PressAt`), and the mouse selects words (`Mock.Select`). Not checked in the game.
- Fixed: in the game a disabled button was white until the pointer went over it: its ground had lost its opacity. Why is not known. Putting the colour again at
  the next frame was not enough: the window is still entering then. The opacity now has a call of its own, and the colours are put again once, when the entry of what
  holds them has ended. Not checked in the game.
- Fixed: round buttons, badges, switches, radios, scroll bars and segments were not round enough in the game, and their line was thinner than a point. The client draws a picture cut in nine smaller, with its
  corners, when its place is smaller than its file ([facts](docs/client-facts.md), G13; measured at one height). The shapes are now files as small as they can be, and *full* has a drawing for each height a control has, 14 to 48. Not checked in the game.
- Gallery: a new step, `shapes`, the first of part 5: the same round ends and disabled grounds made in different ways, for a picture and for the report.
  What an addon must do: in its tests, let some frames pass before it counts the timers left, as the kit may have one for the next frame.
- The owner's check of the gallery of 2026-12-28 is [written](docs/roadmap/K3-widgets.md#k310--the-complete-gallery). In a fight your own armour is
  hidden, as that of a creature is, and the resistance of a creature is not ([V6](docs/client-facts.md)).
- In the game, with that correction, a TextArea still did not select words and did not scroll with the wheel. It now follows the cursor only when the cursor
  is at another place of the text or the text changed, never after the wheel, the bar or a change of the look. This is not proved to be the cause. The steps `area`,
  `copy` and `wheel` of the gallery write in the report what the pointer did in each box and bar, without what was written, and say better which bar to
  hold and where to paste. The mock client can tell the cursor again after a scroll (`Mock.CursorAgain`). Not checked in the game.
- Fixed: a component used again between the same edges as in its life before kept the size it took before it had edges, because the client tells a size only
  when it is another one. A ScrollArea in a window opened again stayed 96 points high on the mock client. It now looks at its room once, at the next frame.
  Not seen in the game.
- Decided: the look works on any frame, not only in the windows of the kit: the frame of a unit, a bar, a skin of a frame of the game ([ADR 0002](docs/adr/0002-one-look-for-the-whole-family.md), point 11). The proof in the gallery is
  planned before any addon ([K3.17](docs/roadmap/K3-widgets.md#k317--the-look-on-frames-that-are-not-of-the-kit)). No code changed.
- In the game words of a TextArea could be selected with the mouse, but no longer once something was written in it. The kit wrote the size of the box and its
  scroll again at each change the client told. Now a TextArea writes only what is another value, and while the left button is held it waits: the size and the
  cursor in sight come when it is let go, so it no longer scrolls during a selection. This is a likely cause, not a proved one, and it was not checked in the game.
- Gallery: the step `area` has a plain box of the game beside that of the kit, and the report counts for both what happens before and after the first letter, and
  what is written on them while the button is held. The step `copy` has a box to paste in, and the gallery says by itself whether the code arrived. Not
  checked in the game.
- The mock client runs `OnCursorChanged` of a box of many lines at each frame while it has the keyboard ([I22](docs/client-facts.md)). With `Mock.CursorAgain(true)` it also answers a
  size given to such a box. A selection with the mouse is lost by a size, a place or a scroll given meanwhile.
- **The look on frames that are not of the kit**, in the gallery: `/kitg frames`, and part 7 of the walk. A protected frame for your own character that chooses you with a click, a made-up party and raid, bars made with the client alone, and the name of the
  zone over the minimap dressed and given back. How an addon does the same is in [the page of the interface](UI/README.md#on-a-frame-that-is-not-of-the-kit). Tested on the mock client. Not checked in the game: any of it, a real party and a real raid first.
- `Theme.Again(object)` puts on a texture or a text once more what it was given, when the game painted over it: the picture (the white one of `Theme.Fill` too), whole, the glow and the colour.
- Fixed: the first `Theme.Fill` or `Theme.Shape` on a texture that showed a piece of a picture of the game, as an atlas does, was cut to that piece. It is whole now. Found by reading; not seen in the game.
- Fixed: `Theme.Forget` left the cut of a shape on the texture, so a picture of the game put there would have been cut too, and a text given back to the game was still written by the kit at a change of font. Found by reading; not seen in the game.
- **A boss that can be fought is violet**: the tokens `plate-boss` and `plate-boss-back`, and `power = "boss"` of a StatusBar. The owner chose the tone on 2026-12-29. A friendly boss stays blue and one taken by others grey (proposed). In the gallery a boss of a dungeon counts as one too, where the game says so.
  Tested on the mock client. Not checked in the game: any of it.
- **The part of a health a shield still absorbs is white** ([how](docs/components.md)): the option `absorb` of a StatusBar, and `ns.Kit.Absorb` on any health bar of the client, with the token `health-absorb`. It takes hidden values and reads nothing. The gallery shows it on the real units, on your own frame and on made-up members.
  Tested on the mock client. Not checked in the game: where the white ends, a shield larger than the health on a real nameplate, and what the game says with no shield; lines 64 and 65 ask it.
- Who is invulnerable, or protected from magic, keeps the colour of their health bar, as before: the owner made it a rule on 2026-12-29, and tests hold it for every colour. The page of the bars and the gallery show it on a friend and on an enemy too.
- **The number of a level and the inside of its square say how many levels are between you and them**, and no more who it is: grey at -7 and less, green to 0, yellow at +1 and +2, orange at +3 and +4, red at +5 and +6, violet from +7. The owner's limits, 2026-12-29; they are not those of Threatwarden.
  `ns.Kit.LevelScale` gives the answer, with the limits in `levelScale` and the tokens `plate-level-1` to `plate-level-6` and their `-back`, the same in every theme. Proposed: it holds for everybody, "??" is violet, a level that cannot be read has a neutral colour. The health bar and the sign of who it is do not change.
  In the gallery and on the page of the bars. Tested on the mock client. Not checked in the game: any of it.
- **The frame of a unit**, the component `UnitFrame` ([how it looks](docs/look.md#the-frame-of-a-unit)): a member of a group, the larger one for yourself, a target and a focus with a square that says who it is and the level, the small one of a pet. The health is coloured by whose it is, by class or by how much is left; dead is grey, far is faded; the sign of the role is
  white and filled, and an outline for who is dead or farther than 100 yards. Two strips are there, empty, for the effects. Its names are proposed, and it is the 48th component of the catalogue. In the gallery with `/kitg units` and part 8 of the walk. Nothing of it was seen in the game.
- `ns.Kit.Units` says who a unit is and who is a boss, the same in every addon, and gives a `UnitFrame` all it shows; it was in the gallery. `ns.Kit.WoundScale` is the green to red scale, also for a hidden health.
- New tokens, measured in every palette: `class-warrior` to `class-druid`, `wound-none` to `wound-grave`, `harm-magic` to `harm-disease`, `health-trough`, `health-text`, `health-dead`. No distance that was there is lower. The priest is a light grey, so that the white of a shield is seen (proposed).
- **The bar of the cast**, the component `CastBar` ([how it looks](docs/look.md#the-bar-of-the-cast)): the picture and the name of the spell, the seconds left, and a sign that says whether it can be interrupted: a hand, a stopwatch when nothing of yours is ready, a lock, a question mark when the game does not say. Yours has none. It lies
  under the frame of a unit, `bar:Under(frame)`, or alone, and can be turned off, in a fight too. The client moves the fill and writes the time by itself, also when it hides them, and chooses the look when it hides the answer. Its names are proposed, and it is the 49th component of the catalogue.
- `ns.Kit.Casts` asks the game what a unit casts and has a bar follow it: a cast done, stopped, interrupted or delayed, another target, a unit that is gone, a bar used again leave nothing behind.
- In the gallery with `/kitg units`: made-up casts in every look, your own and your target's; part 8 of the walk has a fourth step, and the report says what the game answered. Tested on the mock client. **Not checked in the game: any of it.** First whether an addon may hand on the object that counts the time, and whether the client writes a time it hides
  ([facts](docs/client-facts.md), V22 to V24).
- **The effects on a unit**, in the two strips of a `UnitFrame` ([how they look](docs/look.md#the-frame-of-a-unit)): over the health what harms, a sign on the colour of its kind, magic, curse, poison or disease; under the resource what helps from the left and the heals of the player from the right, each with the part of its time that has passed. The client draws them by itself, also when it
  hides them. An effect the player can give and that lacks pulses in gold, with a gold line around the frame when `lackingEdge` is given: only when it is sure, never in a fight, nor of who is dead, too far or offline.
- `ns.Kit.Effects` has a `UnitFrame` follow the effects of a unit. The kit has no list of spells: the addon gives them. Rows are made and changed only out of a fight, and what could not be done is done at its end.
- **The heals on their way**, the option `incoming` of a StatusBar and of a UnitFrame: after the health, in its colour at 50 %, cut at the end of the bar, together with the white of a shield and also when all of them are hidden. `ns.Kit.Units` gives them with the health.
- `Strip` of a `UnitFrame` is no more there: the frame fills its strips by itself. `ns.Kit.Units.InRange` asks the game only of the others of the group: the game hides both answers, so yourself and a target out of the group could have been faded.
- The icon `water_drop`, a poison, and the filled forms of it and of `bug_report`. The icons are 281.
- The page of the look draws them too. In the gallery with `/kitg units`: made-up effects of every kind and your own; part 8 of the walk has a fifth step. The mock client has the rows of effects of the client, the heals on their way and who is connected ([V25 to V28](docs/client-facts.md), and V19 corrected). Tested on the mock client. **Not checked in the game: any of it.** First whether the game lets an addon
  make those rows, and whether they go on in a fight.
- **The frames on the screen**, `ns.Kit.UnitSet` ([how they look](docs/look.md#the-frames-on-the-screen)): yourself, target and focus with the bar of the cast, the party or the raid in rows or in columns, and the pets in a group of their own, in place of those of the game, which come back when ours are off. Each is turned on and off alone. In a fight the client puts the group in order, and what it
  forbids to an addon is done at the end. Unlocked, each is moved with the mouse or the arrows, and its place is kept (`frame.<id>`); a fight locks. Its names are proposed.
- `ns.Kit.Units.Follow` has a `UnitFrame` follow a unit. `ns.Kit.Movable` is a place on the screen that the player moves, `ns.Kit.UnitGroup` a group.
- In the gallery with `/kitg groups`: the five over the real units, and a made-up party and raid of forty with their pets; part 8 of the walk has a sixth step. A raid of forty is made one place for each frame of the game: on the mock client 493 ms in all, 20 at most at a time ([the numbers](docs/adr/0006-how-the-code-is-built.md#what-k323-taught)). Tested on the mock client. **Not checked in the game: any
  of it**, and a real party and a real raid cannot be tried with one character.
- The mock client has the domain `secure`: the client's headers of a group and of its pets, its watch of a unit and the frames of the units of the game ([K11 to K18](docs/client-facts.md)). What the client itself does in a fight is not refused, and a script of an addon inside it is.
- **Nine more cases of `LineChart`** ([its options](docs/components.md#linechart)): ends of the axis that are only advised (`atLeast`, `atMost`), the `step` of its lines, a `scale` of powers of ten, of names or of time, the names of the axes (`xText`, `yText`), a title and a second line (`text`, `note`), and goals (`lines`). Without them it draws as before. Their names are proposed.
- What every chart with axes shares is a part of the family Charts, [the ground](UI/README.md#a-chart-with-axes), on which the next charts stand: the data, the scales, the room, the grid and the words. A small chart takes 0.94 ms on the mock client, where it took 0.91; a large one the same. The colours of the series were measured again for fills that touch: none changes ([ADR 0004](docs/adr/0004-the-rules-of-the-look.md#the-least-distances)).
- In the gallery the page of `LineChart` shows the nine cases, and part 4 of the walk has a step more. Tested on the mock client. **Not checked in the game: any of it**, first the name of an axis that goes upwards ([X11](docs/client-facts.md)).
- The kind of option `duration`, for an object of the client that counts a time. The mock client has channels, those objects and what writes them on a text, and the events of a cast.
- **Your own level is always yellow**, on every bar, and no more green: decided by the owner on 2026-12-29. Not seen in the game.
- The mock client has `UnitHealthPercent`, `UnitHealthMissing`, `UnitInRange`, `UnitDistanceSquared`, `UnitIsVisible`, colour curves and two functions of `C_StringUtil` ([V17 to V21](docs/client-facts.md)), read in the documentation of the client and not tried; that a texture takes a hidden colour (V18) is a guess.
- The mock client has `UnitGetTotalAbsorbs`, `UnitIsBossMob`, `UNIT_ABSORB_AMOUNT_CHANGED` and `SetReverseFill` ([V14 to V16](docs/client-facts.md)), read in the documentation of the client and not seen.
- The mock client has `SecureUnitButtonTemplate` ([K9 and K10](docs/client-facts.md)): the button is protected, and `Mock.secured` holds what its clicks asked. It also has `GetAtlas` and `ClearTextureSlice` of a texture.
- **The legend and the tooltip of a chart** ([K3.25](docs/roadmap/K3-widgets.md#k325--the-legend-and-the-tooltip-of-a-chart)): `legend` at any side or none, `legendValues`, `toggle` to hide a series with a press on its name (with the keyboard too; the colours of the others do not change), `tip = "point"`, `tipText` for a line of the addon, and `loading` with `progress` while the data are gathered. Without them a `LineChart` is as it was. They are [three parts](UI/README.md#the-legend-the-tooltip-and-the-wait) the next charts hold. The Progress has a list of its own, `UI/Feedback/Progress.xml`. Tested on the mock client. **Not checked in the game: any of it.**
- **The whole suite of the tests is a choice of the user** ([how](tools/README.md#ship_steppy-shipping-a-step)): `ship-step` runs it with `--suite` and leaves it out with `--no-suite`. With neither it asks, and where nobody can answer it ships without the suite and says so in its last line. Before, it always ran it
- **Columns and bars** ([K3.26](docs/roadmap/K3-widgets.md#k326--columns-and-bars)): the component `BarChart`, the 50th ([its options](docs/components.md#barchart)), with the variants `columns` and `bars` (bars that lie, for rankings). Series side by side or `stacked`, with `group` for more piles; `range` from a value to another; a series with `line = true` over the columns, on the scale of time too; `tokenOf` for the colour by the value; `values` for the numbers at the ends; the columns grow one after the other at the entry. It takes the options of the charts with axes, the legend, the tooltip and the wait. With more x than room, those near are drawn as one. What it shares with `LineChart` is in [parts](UI/README.md#columns-and-bars); `LineChart` draws as before, and no longer colours its lines twice at every drawing. The gallery shows the 10 cases, and part 4 of the walk has a step more. Proposed: the names, `values` and the text `KIT_TOTAL`. The tests of the component and of the other charts pass on the mock client; the common tests of the components and those of the gallery were not finished. **Not checked in the game: any of it.**
- **More lines** ([K3.27](docs/roadmap/K3-widgets.md#k327--more-lines)), in `LineChart` ([its options](docs/components.md#linechart)): `curve` (`smooth`, which never goes beyond its values, or `step`); `dash` and dots; `gaps`, to join a short hole with weak dots; `point`, the shapes on the points, also in the legend and in the tooltip; `tokenOf` and `tokenBetween` for colours by the value; `entry`, the lines draw themselves once from the left; the variant `spark`, a small line for a row; `tip = "none"` for any chart. A line over the columns of a `BarChart` takes `dash`, `gaps`, `point` and `tokenOf`. Three new shapes in [Media](Media/README.md). Without the new options both charts look and answer as before. [How it looks](docs/look.md#more-lines) is proposed. The new tests and the other tests of the charts pass on the mock client; the common tests of the components and those of the gallery were not run. **Not checked in the game: any of it.**
- **Areas** ([K3.28](docs/roadmap/K3-widgets.md#k328--areas)), in `LineChart` ([its options](docs/components.md#linechart)): `area` of a series, to `zero`, to the `bottom` or to the `top`; `band`, between two lines; `fade`, weaker downwards; and `stacked` of the chart, each series on the one before it, with the scale and the total of stacked columns. They lie under every line and follow its curve or its steps; a hole has none. The small line takes them too; a line over the columns of a `BarChart` does not. A new shape in [Media](Media/README.md), and `SetVertexOffset` in the mock client ([G15](docs/client-facts.md)). Without the new options both charts look and answer as before. The gallery shows the 4 cases in six charts, and part 4 of the walk has a step more. [How it looks](docs/look.md#areas) is proposed. The new tests and the other tests of the charts pass on the mock client; the common tests of the components and those of the gallery were not run. **Not checked in the game: any of it**, above all whether a thin line is seen between the pieces of an area.
- **Round charts** ([K3.29](docs/roadmap/K3-widgets.md#k329--round-charts)): three new components, 53 in all. `DonutChart` ([its options](docs/components.md#donutchart)): a `ring` with the total or your words in its middle, a `pie`, up to three `rings`, and an empty ring. `RadarChart` ([its options](docs/components.md#radarchart)): a `radar` of up to three profiles, and a `polar` area. `ProgressRing` ([its options](docs/components.md#progressring)): half a ring towards a goal, with the options of `Progress`. The two charts have the legend, the tooltip, the wait and the title of the others. With more than six parts the last is all the others together, called by a new text the addon gives, `KIT_OTHERS`. A value the game hides is a hole, and then no total and no share is said. Five new shapes in [Media](Media/README.md). The other charts and `Progress` look and answer as before. The gallery shows the 7 cases, and part 4 of the walk has a step more. [How it looks](docs/look.md#round-charts) is proposed. The new tests and the other tests of the charts pass on the mock client; the common tests of the components and those of the gallery were not run. **Not checked in the game: any of it**, above all whether the edges are smooth and no thin line crosses a part.
- **Points, bubbles and the heatmap** ([K3.30](docs/roadmap/K3-widgets.md#k330--points-bubbles-and-the-heatmap)), the last of the charts: two new components, 55 in all. `ScatterPlot` ([its options](docs/components.md#scatterplot)): `points` or `bubbles` on two axes of numbers, the area of a bubble after its `size`, `tokenOf` for the colour by the value, and `zones`, four parts of the plot with a name. `Heatmap` ([its options](docs/components.md#heatmap)): a grid of rows and columns in one colour from faint to full, with its scale where the legend goes; a cell without a value has a short line and no colour. Both have the title, the tooltip and the wait of the others; `ScatterPlot` has their legend too. A value the game hides is a hole. The other charts look and answer as before. The gallery shows the 5 cases, and part 4 of the walk has a step more. [How it looks](docs/look.md#points-bubbles-and-the-heatmap) is proposed. The new tests and the other tests of the charts pass on the mock client; the common tests of the components, the whole suite and those of the gallery were not run. **Not checked in the game: any of it**, above all the rings around the bubbles and the space between two cells.
- Fixed: the page of the looks had no drawing of the variant `spark` of `LineChart`, nor of its areas, and its test failed since K3.27.
- What the whole suite found after the charts is corrected. The gallery and the common tests gave every chart two series, also the ring, the pie and the polar area, which draw one: each variant of `DonutChart` and `RadarChart`
  now says how many it draws (`series`), and the samples follow it. The points of a `ScatterPlot` with zones got a real sample, which also ends five texts lost at each opening of its page. A cell of a `Heatmap`
  under 16 points on a side has square corners, and so have the five steps of its scale, as in the drawing: its round corners were drawn smaller than asked (G13). The common tests take 80 s in place of 260, on the
  same computer, because the mock client compiles each file once, and run in four processes: a line `-- run_tests: parts 4` [divides a file in Lua](tools/README.md#run_testspy-the-tests). Not seen in the game.

**What an addon must do** (when it uses the components): name in its `.toc`, after `Kit.xml`, the list of each family it uses and of those they need, each once and in
[this order](UI/README.md#the-families-in-an-addon). `tools/kit.py check-addon` prints the lines that are missing. In its tests, a file loaded twice for one namespace is an error: `Mock.LoadFamily` loads a family with what it needs.

**What an addon must do** (when it uses `marks` of a StatusBar): give `KIT_WORTH_THOUSANDS` and `KIT_WORTH_MILLIONS` of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks), else the numbers
are whole. Give `max` when it changes, not together with each `value`.

**What an addon must do** (when it draws the level of a unit): take both colours from `ns.Kit.LevelScale.Tokens(ns.Kit.LevelScale.Difference(level, own), isPlayer)`, with `isPlayer` true for the player's own, which is always yellow. Read the player's own level once, at `PLAYER_ENTERING_WORLD` and from the second value of `PLAYER_LEVEL_CHANGED`, then draw the levels again.

**What an addon must do** (when it uses `UnitFrame`): put it on a protected button of its own, call `ns.Kit.Units.Give(frame, unit)` when the unit or its greatest health changes and with `"health"`, `"resource"` or `"range"` at the events of those, and give `KIT_DEAD` of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks).

**What an addon must do** (when it uses `CastBar`): put it with `bar:Under(frame)` or where it wants, call `ns.Kit.Casts.Follow(bar, unit)` once, and again when that name is of somebody else (not for `"target"` and `"focus"`, which it hears). Give `cooling` when what the player interrupts with is not ready, and take it away when it is.

**What an addon must do** (when it shows the effects of a unit in a `UnitFrame`): call `ns.Kit.Effects.Follow(frame, unit, { heals = { ... }, lacking = { { spells = { ... }, texture = file } } })` once out of a fight, and again when the name is of somebody else or the player learns a spell. Give `lacking` only for who should have it, with every rank and what takes its place. Do not call `frame:Strip`.

**What an addon must do** (when it uses `UnitSet`): save what the player chose, and at each login give it with `ns.Kit.UnitSet.Set(id, options)` for each of the five that is on; the kit keeps only the places, so `get` and `set` of `ns.KitSettings` must take the keys `frame.<id>`. Give the five texts `KIT_PLACE_…` of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks), and a button that calls `Unlock` and `Lock`. In its tests, take the domain `secure`.

**What an addon must do** (when it uses `stacked` of a BarChart, and wants the total in the tooltip): give `KIT_TOTAL` of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks).

**What an addon must do** (when it uses `scale = "time"` of a LineChart): give the `x` of each point in seconds since 1970, and `KIT_TIME_HOUR`, `KIT_TIME_DAY` and `KIT_TIME_MONTH` of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks), as patterns of `date` in the language of the player. Without them a day is written as in ISO 8601, `12-31`.

**What an addon must do** (when it uses the family Charts or Feedback): name `Libs\AzerothKit\UI\Feedback\Progress.xml` in its `.toc` before `Charts.xml` and before `Feedback.xml`; `tools/kit.py check-addon` says where. With `toggle` give `KIT_ALL_HIDDEN`, with `loading` give `KIT_LOADING`, of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks), and save what `onChange` tells if the choice is to stay.

**What an addon must do** (when it uses `incoming`): give it as `absorb`, by its name, `bar:Set("incoming", UnitGetIncomingHeals(unit))`, at `UNIT_HEAL_PREDICTION` and when the unit changes; with a `UnitFrame`, call `ns.Kit.Units.Give(frame, unit, "health")` at that event.

**What an addon must do** (when it uses `absorb` of a StatusBar): give it by its name, `bar:Set("absorb", UnitGetTotalAbsorbs(unit))`, at `UNIT_ABSORB_AMOUNT_CHANGED` and when the unit changes. Give `power = "boss"` only for a boss that can be fought.

**What an addon must do** (when it uses AppearanceForm): give `KIT_FONT_READABLE` of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks). Without it
the third font shows as `readable`.

**What an addon must do** (when it uses AppearanceForm or a required FormField): give the words of the page of the look and `KIT_REQUIRED`, of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks).
Without them there are no labels.

**What an addon must do** (when it uses a CopyBox or a table with a search): give `KIT_COPY` and `KIT_COPY_ALL` of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks), and `KIT_SEARCH` and `KIT_NOTHING_FOUND`.

**What an addon must do** (when it uses menus, tabs or a Select): give the four words of [the texts the kit asks](docs/look.md#the-texts-the-kit-asks) in `KitSettings.text`.

**What an addon must do** (when it adopts the workflows): call them as in [the tools' page](tools/README.md#the-workflows), rename its required
checks, and give each comment of a `tag:` line of `.pkgmeta` a line of its own.
