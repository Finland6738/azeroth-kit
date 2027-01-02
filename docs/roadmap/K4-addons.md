# K4 — The addons

**Goal:** the addons take tools, look and widgets from the kit.

**Exit criterion:** no copy of the files of the kit is left in the addons.

*State (2027-01-02): the kit is in all five addons at `v1.2.0`, fetched and checked, not loaded by the game and not in their packages. Nothing changed for the player. The refactor is
open in Threatwarden since 2027-01-02, tools and tests first. In the others it is planned, and the owner opens it.*

## Order

First the addons that are released and in use, then the others (the owner's decision, 2026-12-27). Of the first three, Threatwarden opens and Accord
follows (the owner's decision, 2027-01-01); so Unspoken is the third.

| Turn | Addon | Takes | Notes |
|---|---|---|---|
| 1 | **Threatwarden** | tools, look, widgets | the pilot; compact style |
| 2 | **Accord** | tools, look, widgets | the largest; most of the kit comes from it |
| 3 | **Unspoken** | tools, look, widgets | its own packager, which reads no list of externals, so the kit is in `vendor/`; its widgets have other names |
| 4 | **Finland Dragon Credit Points** | tools, look, widgets | the oldest copy |
| 4 | **Prestige** | tools, look, widgets | its own theme gives way to the common one; it opened with that, now with Nebula |

**Two rounds** (the owner's decision, 2027-01-01):

1. **The kit enters every addon**, in this order: its entry in `.pkgmeta` at the tag, `tools/kit.py`, `kit.toml`, and the check that the copy is the right one. The look and what the addon
   does stay as they are. **Done on 2027-01-01**, in all five at once ([below](#the-first-round-is-done)).
2. **Then, for each addon, what to make again with the kit** where it is needed or was never done: its tools, its look, its widgets. The steps are written in the roadmap of each addon. **Not started.**

In the first round the game does not load the kit: loaded and not used it would only weigh. Once loaded, its core takes about 1.2 MB, and about 4 MB with every component
(measured on the mock client, 2027-01-01); an addon names only the families it uses. Measured inside Threatwarden's own
test, which counts in another way, the same core is 632 KB. Threatwarden made room first, by loading its reports only when they are opened: it is at 4,232 KB, and its plan ends at about 5,330 of the 5,400 the owner allows.

### The first round is done

| Addon | Pull request | The plan of the refactor | Steps left |
|---|---|---|---|
| Threatwarden | [334](https://github.com/Finland6738/azeroth-threatwarden/pull/334), [335](https://github.com/Finland6738/azeroth-threatwarden/pull/335) | [M28](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/roadmap/M28-the-kit.md) | 9 |
| Accord | [1026](https://github.com/Finland6738/azeroth-accord/pull/1026) | [M43](https://github.com/Finland6738/azeroth-accord/blob/main/docs/roadmap/M43-the-kit.md) | 14 |
| Unspoken | [597](https://github.com/Finland6738/azeroth-unspoken/pull/597) | [KIT-1 to KIT-13](https://github.com/Finland6738/azeroth-unspoken/blob/main/docs/roadmap-kit.md) | 13 |
| Finland Dragon Credit Points | [255](https://github.com/Finland6738/finland-dragon-credit-points/pull/255) | [M10](https://github.com/Finland6738/finland-dragon-credit-points/blob/main/docs/roadmap/M10-the-kit.md) | 8 |
| Prestige | [221](https://github.com/Finland6738/azeroth-prestige/pull/221) | [K](https://github.com/Finland6738/azeroth-prestige/blob/main/docs/roadmap/K-azeroth-kit.md) | 9 |

- In four of them the kit is an external of `.pkgmeta`, in `Libs/AzerothKit`, and an entry of `ignore:` keeps it out of the package. Their `tools/fetch_libs.py` hands its work to `tools/kit.py fetch`, because two
  programs that download would each delete what the other put there.
- Unspoken makes its package from what git tracks, so there the kit is in `vendor/`, outside the folders of the addon.
- In each one a check fails if the kit is loaded or shipped. The first step that loads it takes that check away.
- Nothing was looked at in the game, because nothing changes there. No addon was released for it. Each pull request says which tests were run.

### What the owner answered

The questions of the plans were answered on 2027-01-01, and each answer is in the plan of its addon. Those that count for more than one:

- More memory and larger files are accepted, with the numbers written at each step. Threatwarden never goes over 5,400 KB; Accord stops and asks above 2,500 KB more.
- High contrast, the size of the text and the readable font are shown to the player, at first as today.
- The colours of the bars are those of the kit, in Threatwarden too: you yellow, a friend blue, an enemy red, a neutral one orange, a boss violet.
- The signs beside the colours show for everybody, in Accord too.
- Accord may start its tools and tests before Threatwarden's release. Its look comes after.
- Finland Dragon Credit Points is not released before its new look.

On 2027-01-02 Threatwarden opened its refactor: its tools are the kit's ([M28.2](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/roadmap/M28-the-kit.md)), then come the tests and, with M28.4, the look. Accord began its tools and tests the same day, as the owner allowed: four tools are the kit's, and the tests start on its mock client ([M43.2 and M43.3](https://github.com/Finland6738/azeroth-accord/blob/main/docs/roadmap/M43-the-kit.md)). The game loads the kit in none of them yet.

### The tag in the addons

Each release of the kit goes into the five addons ([ADR 0001](../adr/0001-how-the-kit-reaches-an-addon.md), points 13 to 15). Only the tag and the documents change.

| Tag | Threatwarden | Accord | Unspoken | Finland Dragon Credit Points | Prestige |
|---|---|---|---|---|---|
| `v1.1.0`, 2027-01-02 | [342](https://github.com/Finland6738/azeroth-threatwarden/pull/342) | [1030](https://github.com/Finland6738/azeroth-accord/pull/1030) | [601](https://github.com/Finland6738/azeroth-unspoken/pull/601) | [261](https://github.com/Finland6738/finland-dragon-credit-points/pull/261) | [239](https://github.com/Finland6738/azeroth-prestige/pull/239) |
| `v1.2.0`, 2027-01-02 | [346](https://github.com/Finland6738/azeroth-threatwarden/pull/346) | [1032](https://github.com/Finland6738/azeroth-accord/pull/1032) | [604](https://github.com/Finland6738/azeroth-unspoken/pull/604) | [264](https://github.com/Finland6738/finland-dragon-credit-points/pull/264) | [247](https://github.com/Finland6738/azeroth-prestige/pull/247) |

The colours of a level of `v1.2.0` are for Threatwarden, which takes them in its step M28.4. The others draw no level of a unit in a colour today.

### What the addons ask of the kit

Found while the plans were written. Each comes with a new tag, before the step that needs it. What Threatwarden needs comes first (the owner's choice, 2027-01-01), in four steps: [K1.11](K1-tools.md#k111--the-controls-threatwardens-tests-ask), [K3.34](K3-widgets.md#k334--wider-windows-and-the-colour-of-what-is-on), [K3.35](K3-widgets.md#k335--the-font-follows-the-letters-of-a-name) and [K3.36](K3-widgets.md#k336--a-family-in-a-folder-loaded-when-it-is-needed). They are in `v1.1.0`. What Threatwarden and Accord ask of the tools and of the mock client is open since 2027-01-02 (the owner's choice), in five steps, [K1.12 to K1.16](K1-tools.md#k112--the-pointer-and-the-names-that-are-missing). The rest waits.

| What | Asked by | Step |
|---|---|---|
| Windows from 50 to 200 % by 5, where an addon asks for it; the others keep 80 to 150 % by 10 (the owner's answer, 2027-01-01) | Threatwarden | K3.34 |
| The colour of what is on as a choice of the player: that of the theme, or teal (the owner's answer, 2027-01-01) | Threatwarden | K3.34 |
| The font chosen by the alphabet of a text, name by name | Threatwarden, Accord | K3.35 |
| The mock client: a clock that moves without timers, the list of the listeners, the end of the animations, a method added to every widget | Threatwarden, Accord | K1.11 |
| The mock client: a `/reload` that keeps the saved variables, several clients in one test | Finland Dragon Credit Points | |
| How an addon loads a family from a folder loaded on demand, and `LineChart` without the rest of its family | Threatwarden, Accord | K3.36 |
| The icons `add_circle`, `bow`, `wand_stars`; a chip in a colour of its own; a sign beside a colour inside a text | Accord | |
| `Nav` with categories that close; `Toast` that is dragged, silenced by kind and holds more rows; `Table` with rows asked one at a time and a tooltip on a cell | Accord, Finland Dragon Credit Points | |
| A button with words on more lines, an icon button that grows with the text, a button in the colour `voice-romance`, a page of text with buttons in its lines | Unspoken | |
| `Text` that cuts a name and keeps its surname | Finland Dragon Credit Points | |
| `check-addon`: the links and the words an addon is allowed; `check-docs`: a link from a page of the wiki to another | Accord | K1.14 |
| A folder with a package of its own in `kit.toml`; `install-addon --link` | Unspoken, Finland Dragon Credit Points | |
| A place for the rules of the addon itself in the checks, and an external that is fetched and held back ([the table](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/roadmap/M28-the-kit.md#m282--the-tools)) | Threatwarden, Accord | K1.14 |
| The same place in `ship-step` and in the release | Threatwarden | K1.15 |
| Its own harness in the test runner | Threatwarden, Accord | K1.16 |
| **A defect of the mock client**: at a scale that is not 1, `IsMouseOver` after `Mock.MoveMouse`, and `Mock.Hover`, look at another point; with it the names their tests had to write for themselves ([the table](https://github.com/Finland6738/azeroth-accord/blob/main/docs/roadmap/M43-the-kit.md)) | Accord, Threatwarden | K1.12 |
| The mock client with settings for the tests of an addon: secrets that raise, the widths of its fonts, a client without an alphabet, a screen of another size | Threatwarden, Accord | K1.13 |

The modules of `azeroth-lib` have a gate of their own, in that repository. An addon that takes both takes them in separate pull requests.

## Rules

1. One session for each pull request, in the addon's repository and with its rules. The owner says yes before the first one of each addon.
2. One pull request replaces one thing: tools, then look, then widgets in groups. The old code goes away in the same pull request.
3. The addon's tests pass before and after. The look does change, for the one of the family: the owner sees the new previews first, and the
   change is in the addon's changelog. The theme and the palette the player had chosen become the nearest ones of the kit, and no other setting is lost.
4. Something missing in the kit is added to the kit, with a new tag. It is not written in the addon as a copy.
5. From its first pull request on, an addon takes every new tag of the kit ([ADR 0001](../adr/0001-how-the-kit-reaches-an-addon.md), points 13 to 15; the owner's decision, 2027-01-01).

### K4.1 — The gate
- Depends on: K1.9, K3.R
- Scope: is the kit ready for addons that people use?
- Done when:
  - [x] Every test passes on the commit of the tag ([K3.R](K3-widgets.md#k3r--release)).
  - [x] No known defect is open without a line that says what it can cause, and what is **not** proved is listed in plain words: [the page](../not-seen-in-the-game.md).
  - [x] The owner said yes, for every addon (2027-01-01). The first is Threatwarden.
- Left out by the owner on 2027-01-01: every check of the gallery passed in the game with the version to be used, and the gallery left on during normal play. So the first addon is also the first long proof in the game.

### K4.2 — Accord
- Depends on: K4.3. The steps keep their numbers; the order is that of the table
- Corrected with the first round: in its `.pkgmeta` the entry `assets` had a comment at the end of the line, so the packager did not leave that folder out (5 files, 1.2 MB). Its next package does not have it.
- Done when:
  - [ ] No copy is left, and a release with the kit is out.

### K4.3 — Threatwarden
- Depends on: K4.1
- To do first: its mock files that reach inside a widget, and the way its theme tries a font file; 24 of its 125 test files ran on the kit's mock client
  ([what came out](../mock-on-threatwarden.md)).
- Also first, **done** ([K3.32](K3-widgets.md#k332--the-fifth-badge-of-a-state)): the kit has its fifth badge of a state, `state-ward` with the icon `state_ward`, for a tank that holds the mob. Not seen in the game.
- Done when:
  - [ ] No copy is left, and a release with the kit is out.

### K4.4 — Unspoken
- Depends on: K4.2
- Asked of the kit by its session on 2027-01-01 and **done** in [K3.33](K3-widgets.md#k333--a-text-at-a-size-of-its-own), not seen in the game: a text at a size in points that the player chooses, painted again when the font or the theme changes, also in an edit box.
  It is asked with `Theme.Font(text, kind, points)`, or with the option `fontSize = points` of Text, Button, Badge, Select, TextBox and TextArea, from 12 to 34 ([how](../look.md#a-size-of-its-own)).
  A box that is free on the screen and goes over the windows for a while needs nothing new: the strata `DIALOG`, as the toasts.
- Done when:
  - [ ] Its package takes the kit from a tag.
  - [ ] No copy is left, and a release with the kit is out.

### K4.5 — Finland Dragon Credit Points
- Depends on: K4.2 to K4.4
- Done when:
  - [ ] No copy is left.

### K4.6 — Prestige
- Depends on: K4.2 to K4.4
- Done when:
  - [ ] No copy is left.

### K4.R — The addons have the kit
- Depends on: K4.2 to K4.4
- Scope: it was the release `v1.0.0`, which the owner brought forward to the end of K3 (2027-01-01).
- Done when:
  - [ ] Three released addons use the kit.
  - [ ] Each addon that uses the kit names its last tag on its `main`.
