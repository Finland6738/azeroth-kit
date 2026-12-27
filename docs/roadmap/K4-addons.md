# K4 — The addons

**Goal:** the addons take tools, look and widgets from the kit.

**Exit criterion:** no copy of the files of the kit is left in the addons.

*State (2026-12-27): not started. **Nothing here begins before K4.1.***

## Order

First the addons that are released and in use, then the others (the owner's decision, 2026-12-27).

| Turn | Addon | Takes | Notes |
|---|---|---|---|
| 1 | **Accord** | tools, look, widgets | the largest; most of the kit comes from it |
| 1 | **Threatwarden** | tools, look, widgets | compact style |
| 1 | **Unspoken** | tools, look, widgets | first a list of externals and a packager that reads it; its widgets have other names |
| 2 | **Finland Dragon Credit Points** | tools, look, widgets | the oldest copy |
| 2 | **Prestige** | tools, look, widgets | its own theme gives way to the common one; it opened with that, now with Nebula |
| 2 | **Chronicle** | tools | no interface of the kit is planned |

Which of the first three opens is decided at the gate. The first addon is the pilot: the next one starts when its release has been in the players' hands without a
defect of the kit.

The modules of `azeroth-lib` have a gate of their own, in that repository. An addon that takes both takes them in separate pull requests.

## Rules

1. One session for each pull request, in the addon's repository and with its rules. The owner says yes before the first one of each addon.
2. One pull request replaces one thing: tools, then look, then widgets in groups. The old code goes away in the same pull request.
3. The addon's tests pass before and after. The look does change, for the one of the family: the owner sees the new previews first, and the
   change is in the addon's changelog. The theme and the palette the player had chosen become the nearest ones of the kit, and no other setting is lost.
4. Something missing in the kit is added to the kit, with a new tag. It is not written in the addon as a copy.

### K4.1 — The gate
- Depends on: K1.9, K3.R
- Scope: is the kit ready for addons that people use?
- Done when:
  - [ ] Every test passes, and no known defect is open without a line that says what it can cause.
  - [ ] Every check of the gallery passed in the game with the version to be used.
  - [ ] The gallery stayed on during normal play, a fight included, with no error in its report.
  - [ ] What is **not** proved is listed in plain words.
  - [ ] The owner said yes, and chose the first addon.

### K4.2 — Accord
- Depends on: K4.1
- To correct on the way: in its `.pkgmeta` the entry `assets` has a comment at the end of the line, so the packager does not leave that folder out (4 files, about 0.7 MB). Its published package was not opened to see it.
- Done when:
  - [ ] No copy is left, and a release with the kit is out.

### K4.3 — Threatwarden
- Depends on: K4.1
- Done when:
  - [ ] No copy is left, and a release with the kit is out.

### K4.4 — Unspoken
- Depends on: K4.1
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

### K4.7 — Chronicle
- Depends on: K4.4
- Done when:
  - [ ] Its tools come from the kit.

### K4.R — `v1.0.0`
- Depends on: K4.2 to K4.4
- Scope: the names are kept from here on. After the owner's yes.
- Done when:
  - [ ] Three released addons use the kit, and the owner said yes.
