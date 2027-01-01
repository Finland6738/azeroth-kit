# K4 — The addons

**Goal:** the addons take tools, look and widgets from the kit.

**Exit criterion:** no copy of the files of the kit is left in the addons.

*State (2027-01-01): the owner opened it with `v1.0.0`. No addon is changed yet.*

## Order

First the addons that are released and in use, then the others (the owner's decision, 2026-12-27). Of the first three, Threatwarden opens and Accord
follows (the owner's decision, 2027-01-01); so Unspoken is the third.

| Turn | Addon | Takes | Notes |
|---|---|---|---|
| 1 | **Threatwarden** | tools, look, widgets | the pilot; compact style |
| 2 | **Accord** | tools, look, widgets | the largest; most of the kit comes from it |
| 3 | **Unspoken** | tools, look, widgets | first a list of externals and a packager that reads it; its widgets have other names |
| 4 | **Finland Dragon Credit Points** | tools, look, widgets | the oldest copy |
| 4 | **Prestige** | tools, look, widgets | its own theme gives way to the common one; it opened with that, now with Nebula |

**Two rounds** (the owner's decision, 2027-01-01):

1. **The kit enters every addon**, in this order: its entry in `.pkgmeta` at the tag, `tools/kit.py`, `kit.toml`, and the check that the copy is the right one. The look and what the addon
   does stay as they are.
2. **Then, for each addon, what to make again with the kit** where it is needed or was never done: its tools, its look, its widgets. The steps are written when the first round is done.

In the first round the game does not load the kit yet (*proposed*): loaded and not used it would only weigh. Once loaded, its core takes about 1.2 MB, and about 4 MB with every component
(measured on the mock client, 2027-01-01); an addon names only the families it uses. **Threatwarden has about 4 KB left** under the limit of its own test (5,221 of 5,225): room has to be made there first, by
taking away its copies and by loading the reports, the replay and the charts only when they are opened. Its own sessions began that the same day, with the reports (M27 of its roadmap); to be measured again before the kit is loaded there.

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
- To correct on the way: in its `.pkgmeta` the entry `assets` has a comment at the end of the line, so the packager does not leave that folder out (4 files, about 0.7 MB). Its published package was not opened to see it.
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
