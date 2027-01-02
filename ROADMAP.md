# Roadmap

The short version, and the rules of every step. **The steps of each milestone are in [docs/roadmap/](docs/roadmap/README.md)**, one file for
each milestone.

## Where things stand (2027-01-01)

- **Built:** the foundations (K1.1): rules, folders, documentation check, and
  [how the kit reaches an addon](docs/adr/0001-how-the-kit-reaches-an-addon.md); [the entry point of the tools](tools/README.md) (K1.2);
  [the rules of the look](docs/look.md) and their data (K2.1); the mock client with its frames, and the runner of the tests (K1.3, K1.4);
  [the domains of the mock client](Mock/README.md#domains) a test takes when it needs them, with [what Accord's tests say of them](docs/mock-on-accord.md) (K1.9, not seen in the game);
  in it, the names the first addons need, with [what Threatwarden's tests say of them](docs/mock-on-threatwarden.md) (K1.10, not seen in the game);
  [fonts, icons and shapes](Media/README.md) (K2.4); [the theme engine](UI/README.md) and the ground under it (K2.3), with motion (K2.5) and Escape and the keyboard (K2.6); the simple tools (K1.5) and the larger checks, with a first package made by the packager (K1.6); the reusable workflows, tried without publishing (K1.7);
  the data, the signs and the page of [the bars of who is on the screen](docs/look.md#the-bars-of-who-is-on-the-screen) (K2.8);
  [the gallery](Gallery/README.md) as an addon that uses the kit, with the checks for the game in it (K1.8, run in the game) and the pages of the look with a walk through them (K2.7, run in the game: the fonts, the bars over the real units and the walk);
  [the base of the components](UI/README.md#a-component) and the first six (K3.1; [the names of the options](docs/components.md) are approved);
  buttons, badges and cards (K3.2);
  checkboxes, radio buttons, switches, segmented buttons and sliders (K3.3);
  text boxes, text areas, scroll areas and lists (K3.5);
  tabs, menus and selects (K3.4);
  tooltips, dialogs, side panels, messages, toasts, notices and empty states (K3.6);
  windows with their title bar, and the pages at their side (K3.7);
  tables, sheets of text, copy boxes and line charts (K3.8);
  form fields, forms, toolbars, the page of the look, status bars and icon slots (K3.9): the last of the first 46;
  [the complete gallery](Gallery/README.md#the-check-of-the-components-in-order) (K3.10): the window of the components, a walk
  through them in parts and one report. The owner walked through the components of K3.1 to K3.9 with it on 2026-12-28 and 2026-12-29; its two boxes stay open until what was not right is looked at again;
  titles in menus and pages, and the other answers of the owner (K3.11, not seen in the game); the names of Bootstrap (K3.12, not seen in the game);
  [the page to choose more icons and fonts](docs/media-choices.html) and the owner's choice (K3.15);
  the icons and fonts the owner chose, with a font that is easier to read (K3.16, not seen in the game);
  a row of chips, the 47th component, and a field with its words at the left (K3.13, not seen in the game);
  the marks along the health in the status bar (K3.14, not seen in the game there; the owner saw them in the game on the bars of the gallery).
- **Approved by the owner on 2026-12-27:** the look, on a page with every component in every theme and state ([K2.2](docs/roadmap/K2-look.md)). Its data hold what was approved, with the colours of a player's bars. The page of the bars and their signs was approved the same day (K2.8).
- **Compared:** the five copies of the interface the addons have today ([comparison](docs/comparison.md)).
- **Decided:** [one look for the whole family](docs/adr/0002-one-look-for-the-whole-family.md), and [how a component is described](docs/adr/0003-how-a-component-is-described.md).
  Of the owner's 955 names, [55 components](docs/catalogue.md) make the first version, and
  the structure has a place for all of them: 138 components in 15 families.
- **Decided:** the rules of the look start from the interface Accord has today. The new mockups of Accord stay out.
- **Decided:** [how the code is built](docs/adr/0006-how-the-code-is-built.md): layers, classes, patterns.
- **Seen in the game on 2026-12-29, with one character:** the look on frames that are not of the kit, tried in the gallery on the frame of a unit, a bar and a skin ([K3.17](docs/roadmap/K3-widgets.md#k317--the-look-on-frames-that-are-not-of-the-kit)), before any addon.
- **Written, not seen in the game:** a boss that can be fought is violet, and the part of a health a shield still absorbs is white, on every bar of the kit and with nothing read ([K3.18](docs/roadmap/K3-widgets.md#k318--the-violet-bar-of-a-boss-and-the-white-of-a-shield)).
- **Written, not seen in the game:** the number of a level and the inside of its square say how far it is from yours, no more who it is ([K3.19](docs/roadmap/K3-widgets.md#k319--the-colours-of-a-level)).
- **Written, not seen in the game:** the frame of a unit, the 48th component, for a member, for yourself and your target, and for a pet; and your own level is yellow on every bar ([K3.20](docs/roadmap/K3-widgets.md#k320--the-frame-of-a-unit)).
- **Written, not seen in the game:** the bar of the cast, the 49th component, under your frame, that of your target and of your focus, or alone: whether it can be interrupted, its name and the seconds left, also when the game hides them ([K3.21](docs/roadmap/K3-widgets.md#k321--the-bar-of-the-cast)).
- **Written, not seen in the game:** the effects on a unit: what harms by its kind, what helps, your heals with their time, what surely lacks in gold, and the heals on their way after the health ([K3.22](docs/roadmap/K3-widgets.md#k322--the-effects-on-a-unit)).
- **Written, not seen in the game:** the frames on the screen in place of those of the game: yourself, target, focus, party or raid in rows or in columns, and the pets, each turned on and off and moved ([K3.23](docs/roadmap/K3-widgets.md#k323--groups-pets-and-moving-the-frames)). In the gallery and in no addon. With it the frames of the units are all written, as [the owner approved them](docs/roadmap/K3-widgets.md#the-frames-of-the-units-what-the-owner-approved).
- **Written, not seen in the game:** the ground every chart with axes stands on, and nine cases more of the line chart: ends that are only advised, the step, powers of ten, names, time, the names of the axes, the title with a second line, goals ([K3.24](docs/roadmap/K3-widgets.md#k324--the-ground-of-a-chart)).
- **Written, not seen in the game:** the legend and the tooltip of every chart: at any side, with the values, a series hidden with a press on its name, the tooltip of one point, a line of the addon in it, and the wait for the data ([K3.25](docs/roadmap/K3-widgets.md#k325--the-legend-and-the-tooltip-of-a-chart)).
- **Written, not seen in the game:** columns, and bars that lie for rankings: side by side, stacked, in groups, from a value to another, with a line over them, coloured by their value, one after the other at the entry. It is `BarChart`, the 50th component ([K3.26](docs/roadmap/K3-widgets.md#k326--columns-and-bars)).
- **Written, not seen in the game:** more of the line chart: curves, steps, dashes, holes, shapes, a small line for a row, the entry from the left ([K3.27](docs/roadmap/K3-widgets.md#k327--more-lines)), and areas under, between and on one another ([K3.28](docs/roadmap/K3-widgets.md#k328--areas)).
- **Written, not seen in the game:** the round charts: a ring with a number in its middle, a pie, more rings, an empty one, a polar area, a radar, and half a ring towards a goal. They are `DonutChart`, `RadarChart` and `ProgressRing`, the 51st to the 53rd component ([K3.29](docs/roadmap/K3-widgets.md#k329--round-charts)).
- **Written, not seen in the game:** points and bubbles on two axes of numbers, with four zones that have a name, and a heatmap. They are `ScatterPlot` and `Heatmap`, the 54th and 55th component ([K3.30](docs/roadmap/K3-widgets.md#k330--points-bubbles-and-the-heatmap)). With them all the charts [the owner approved](docs/roadmap/K3-widgets.md#the-charts-what-the-owner-approved) on 2026-12-31 are written.
- **Written, not seen in the game:** how many times an effect on a unit is there, and the player's choice between the signs of what harms and the pictures of the spells ([K3.31](docs/roadmap/K3-widgets.md#k331--stacks-on-the-effects-and-the-pictures-of-what-harms)).
- **Written, not seen in the game:** the fifth badge of a state, `ward`, a tank holds the enemy, from Threatwarden ([K3.32](docs/roadmap/K3-widgets.md#k332--the-fifth-badge-of-a-state)).
- **Written, not seen in the game:** a text at a size in points that the player chooses, also in a button, a badge, a select and a box to write in, asked by Unspoken ([K3.33](docs/roadmap/K3-widgets.md#k333--a-text-at-a-size-of-its-own)).
- **Released:** `v1.0.0`, the first tag, with the milestones K1 to K3 in it (the owner's decision, 2027-01-01: one release in place of `v0.1.0`, `v0.2.0` and `v0.3.0`, and no more checks in the game before it).
  [What was not seen in the game](docs/not-seen-in-the-game.md) is written, and is corrected when somebody finds it wrong.
- **In the five addons** since 2027-01-01, fetched and checked, not loaded by the game and not in their packages ([K4](docs/roadmap/K4-addons.md#the-first-round-is-done)).
- **Released:** `v1.1.0` (2027-01-02), what Threatwarden needs of the kit before its refactor: [K1.11](docs/roadmap/K1-tools.md#k111--the-controls-threatwardens-tests-ask) and [K3.34 to K3.36](docs/roadmap/K3-widgets.md#k334--wider-windows-and-the-colour-of-what-is-on). Nothing of it was seen in the game.
  It is in the five addons since the same day, [one pull request each](docs/roadmap/K4-addons.md#the-tag-in-the-addons), not loaded by the game as before.
- **Released:** `v1.2.0` (2027-01-02), other limits for the colours of a level, and a boss is always violet ([K3.37](docs/roadmap/K3-widgets.md#k337--other-limits-of-a-level-and-a-boss-always-violet)), decided by the owner. Not seen in the game.
  It is in the five addons since the same day, [one pull request each](docs/roadmap/K4-addons.md#the-tag-in-the-addons), not loaded by the game as before.
- **Now:** in Threatwarden, opened by the owner on 2027-01-02 ([its M28](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/roadmap/M28-the-kit.md)); in the others when the owner opens it: what is made again with the pieces of the kit. The steps are in the roadmap of each one, and [what they ask of the kit](docs/roadmap/K4-addons.md#what-the-addons-ask-of-the-kit) comes before. In the kit, since the same day (the owner's choice), what Threatwarden and Accord ask of the tools and of the mock client: [K1.12 to K1.16](docs/roadmap/K1-tools.md#k112--the-pointer-and-the-names-that-are-missing), one step at a time.
- **Everything else is proposed.** Order and content may change until a step starts. Most of the [65 short checks](docs/client-facts.md#checks-for-the-game) were answered in the game (not 52, nor the new 64 and 65). The owner has walked through the widgets there, on 2026-12-28 and 2026-12-29: what was not right is in [the corrections](docs/roadmap/K3-widgets.md#corrections-from-the-check-in-the-game), some still to be looked at again.

## Milestones

| Milestone | Content | Exit criterion | Release |
|---|---|---|---|
| **[K1 – Tools](docs/roadmap/K1-tools.md)** | entry point, mock client, checks, package, workflows | the gallery addon is tested, checked and packaged by the kit at a tag, as an addon would do it | `v1.0.0` |
| **[K2 – Look](docs/roadmap/K2-look.md)** | rules of the look, **a page the owner approves**, themes, media, motion, Escape and keyboard | the gallery shows every theme and palette in the game, and every text can be read on every surface | `v1.0.0` |
| **[K3 – Widgets](docs/roadmap/K3-widgets.md)** | the 55 components of the first version | the gallery shows every widget in every theme and state, and the owner approves it | `v1.0.0` |
| **[K4 – The addons](docs/roadmap/K4-addons.md)** | the gate, then one addon after the other | no copy of the kit's files is left in the addons | those the work asks for |
| **[K5 – More](docs/roadmap/K5-more.md)** | three extra themes, the next components | they enter as new files only | a new middle number |

## Rules for every step

1. **No addon is changed before the gate K4.1**: the kit is complete, released and approved by the owner. The proof before that is the
   gallery addon of this repository.
2. One step is one new session, one branch and one pull request. Two steps that write the same files never run together.
3. **No widget is written before the owner approved the page of K2.2.**
4. The code starts from the copy the [comparison](docs/comparison.md) names and takes the corrections of the others. Each correction taken gets a
   test that fails without it.
5. Before a file moves here: its history is checked for other authors, and media for their licence. The pull request says it.
6. The tests run on the owner's computer, in parts that run together when they are slow. No workflow runs them. A step runs the tests of what it
   touched; the whole suite only when the owner chooses it.
7. A check in the game needs one client and one character, and a few minutes. What was not checked is written in the pull request, in the changelog
   and in the step.
8. A version or a tag is published only when the owner says yes.
9. After the gate, a component of the *later* or *future* list enters with a step of its own, when an addon asks for it. It is new files only.
   The charts of K3.24 to K3.30 are the exception: the owner asked for them on 2026-12-31, before the gate.
10. Each step names the model and the effort proposed for it, with the reason.
11. **The look works on any frame, not only in the windows of the kit** (the owner, 2026-12-29): colours, fonts, textures and shapes of the theme can be put on the frame of a unit, on a bar and on a skin of a frame of the game.
    What that asks of the kit and of an addon is in [ADR 0002](docs/adr/0002-one-look-for-the-whole-family.md), point 11. The proof is K3.17, seen in the game with one character.
