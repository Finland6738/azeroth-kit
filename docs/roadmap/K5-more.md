# K5 — More themes and more components

**Goal:** the kit grows without a change to what is there: extra themes for players who like all their addons to look alike, and the components of the
[catalogue](../catalogue.md) that an addon asks for.

**Exit criterion:** an extra theme and a component of the *later* list are in the game, and no file of the engine or of another component changed for them.

*State (2026-12-31): ideas of the owner for the future. Nothing starts before K4.R, when the first three addons use the kit. The charts the owner asked for on 2026-12-31 were taken forward and are in [K3.24 to K3.30](K3-widgets.md#the-charts-what-the-owner-approved).*

### K5.1 — Two extra themes: Polestar and OneForAll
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

### K5.2 — The extra theme Finland
- Depends on: K4.R
- Scope: a theme in the look of the owner's own site, [finland6738.github.io](https://finland6738.github.io/it/), **in its dark version and with its scenic animations** (the owner, 2026-12-27). An extra theme like the
  two of K5.1: listed apart, never the default ([ADR 0002](../adr/0002-one-look-for-the-whole-family.md), point 10).
- What was read on 2026-12-27, in the site and in its public code (`src/styles/global.css`, `src/scripts/scenic.ts`):

  | What | In the site |
  |---|---|
  | Grounds | `#030B1F`, `#050F2A`, `#0A1A3F`, `#0E2453`: a very dark navy |
  | Texts | `#F5F8FF`, `#B4C7E3`, `#8EA3C4`; edges `#C9DDF2` at 12 and 24 % |
  | Accent | ice cyan `#00E1FF` with `#022033` on it; blue `#1FA3FF`; links `#6FD3FF` |
  | Outcomes | `#4EE6A6` good, `#FF8A8A` bad |
  | Bars | from blue `#0B6BE6` to cyan `#00E1FF` |
  | Shapes | cards with round corners (22) and a thin edge, buttons round, small corners 8 and 12 |
  | Fonts | Sora for titles, Atkinson Hyperlegible Next for texts, JetBrains Mono for numbers |
  | Ornament | wide curved ribbons, cyan and blue, behind the top of the page |
  | What moves | the ribbons drift slowly (11 to 17 seconds); an aurora of three soft bands; ice flakes that rise and twinkle; a light that runs over the title; a button that rises by 2 points and glows |

- Measured: every text of the site reads at 5.5 or more on each of the four grounds. `#00E1FF` is 16.6 from `control-active` of the dark themes, so the main button does not look like something that is on; for a tritanope
  it is 4.8 from the green of the outcomes, which the palette *blue-yellow* has to correct. The first two grounds are only 1.03 apart, where the family has 1.11 or more. What the site does not have (levels, graph, voices, warning…) is new.
- Rules:
  - **The bear and the signature stay out**: they are a logo, and the kit is under GPL-3.0. The ribbons and the flakes are drawn again by the tools of the kit. Sora and Atkinson Hyperlegible Next enter only after
    their licences are checked, with the weight they add to each addon.
  - The game has no shaders: ribbons, aurora and flakes are a few textures moved by the animations of the client, from a pool. They stay behind the content, and a text never lies on them without a ground of its own.
  - **On at the beginning, never forced**: they stop with the setting *animations* off, in a fight, and when the window is closed. Compact windows have none. The other themes do not have them.
  - The ring that follows the mouse in the site is left out: it would work at every frame and hide the game's own pointer.
- Needs from the steps before: a theme may name what moves behind a window, as data (K2.3, K2.5). The field is in the data: [`ambient`](../look.md#what-moves-behind-a-window).
- Proposed: Opus, high effort. It is design, and the first theme that moves.
- Done when:
  - [ ] It has every token in every palette, passes the same tests as the others, and changed no code of the engine or of a component.
  - [ ] The time for each frame with a large window open is measured in the game, with the animations on and off, and written here. In a fight it is that of the other themes.
  - [ ] The owner saw it beside the site, in the game, and approved it.

### K5.3 — The next components
- Depends on: K4.R
- Scope: one step for each component of the *later* and *future* lists, when an addon asks for it. This is the model of those steps.
- Proposed: Sonnet, high effort, for most; Opus for a new family.
- Done when:
  - [ ] What the client allows was checked first, when the catalogue has a note.
  - [ ] The component is only new files, and page, gallery and tests found it by themselves.

### K5.R — Release
- Depends on: K5.1, K5.2
- Scope: a new middle number, after the owner's yes.
- Done when:
  - [ ] The owner said yes.
  - [ ] Each addon that uses the kit names this tag on its `main`.
