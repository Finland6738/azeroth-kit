# K5 — More themes and more components

**Goal:** the kit grows without a change to what is there: extra themes for players who like all their addons to look alike, and the components of the
[catalogue](../catalogue.md) that an addon asks for.

**Exit criterion:** an extra theme and a component of the *later* list are in the game, and no file of the engine or of another component changed for them.

*State (2026-12-27): an idea of the owner for the future. Nothing starts before K4 is done.*

### K5.1 — Two extra themes
- Depends on: K4.R
- Scope: one theme in the look of [Polestar: UI](https://www.curseforge.com/wow/addons/polestar-ui) and one in the look of
  [OneForAll - Forever](https://www.curseforge.com/wow/addons/oneforall-forever), as choices beside the three of the family
  ([ADR 0002](../adr/0002-one-look-for-the-whole-family.md), point 10).
- What was read on 2026-12-27, in their pages and public code, not in the game:
  - *Polestar*: dark blue grounds, a pale gold accent, a thin gold line around the window with small ornaments in the corners, a starry band at the top, square rows, tabs with a gold line, the font Inter.
    It has three schemes: Dusk, Night and Graphite.
  - *OneForAll*: warm, almost black grounds, a gold line with short accents in the corners, a painted picture at the top, tabs and buttons like dark plates with a gold edge.
  - Both are under GPL-3.0; the text of Polestar says version 3 only. Files of others inside them have their own licences.
- Rules: colours and shapes are made again as data and drawn by the tools of the kit. **No picture, logo or name of theirs enters**, and the picture at the top of OneForAll is not copied. If a line of their code
  or a file of theirs is ever taken, its author, licence and source are written beside it. The two addons change: what is followed is one version, with its date.
- Proposed: Opus, high effort. To give the feel of another look with the tokens of the kit, and still read well, is design.
- Done when:
  - [ ] The owner chose their names, and whether to write to the two authors first.
  - [ ] Each has every token in every palette, passes the same tests of contrast and of colour blindness, and changed no code.
  - [ ] The owner saw each one beside the addon it follows, in the game, and approved it.

### K5.2 — The next components
- Depends on: K4.R
- Scope: one step for each component of the *later* and *future* lists, when an addon asks for it. This is the model of those steps.
- Proposed: Sonnet, high effort, for most; Opus for a new family.
- Done when:
  - [ ] What the client allows was checked first, when the catalogue has a note.
  - [ ] The component is only new files, and page, gallery and tests found it by themselves.

### K5.R — Release
- Depends on: K5.1
- Scope: `v1.1.0`, after the owner's yes.
- Done when:
  - [ ] The owner said yes.
