# The five copies of the interface, compared

Which copy each piece of the kit starts from, which corrections only the others have, and which differences are wanted. Read on 2026-12-27; no addon was
changed. The evidence, with files and lines, is in three pages: [theme and media](comparison/theme-and-media.md),
[motion and windows](comparison/motion-and-windows.md), [widgets](comparison/widgets.md).

| Addon | Commit read | Place in the family |
|---|---|---|
| Finland Dragon Credit Points (FDCP) | `f0f5e93` | the first copy, the oldest code |
| Accord | `b393ff6d` | from FDCP; the newest and the most corrected |
| Threatwarden | `8ca9611` | from FDCP and Accord; compact, rounded text boxes and menus |
| Prestige | `c4abfe6` | from Accord, without its later corrections |
| Unspoken | `0165bc2` | from Accord, then the best in keyboard, combat and scrolling |

**How sure it is.** Everything was read in the code. The points marked ✔ were checked a second time by the coordinating session, in the code or by running a
measure again. Nothing was tried in the game.

## In short

1. **Accord is the base of most of the kit**, but no copy is complete: Unspoken and Threatwarden have corrections that Accord does not.
2. **Prestige is not the closest to the base any more**, as the first plan said: it is an older Accord. That is one more reason not to begin with it.
3. **The two common themes are almost one already.** Between the five copies four colours differ.
4. **Two defects make the look of today different from the one designed**: the fonts and the blue-yellow palette (below). The page of K2.2 will look different
   from what is seen in the game now, even where the design does not change.
5. **The same name means different things** in different copies: `Motion.Slide`, `Select:Select`, the second value of a slider's `onChange`, the second argument of the
   table's `SetData`, `Divider`, `TrackState`, `Theme.STATE`, a badge without tone. K3.1 gives each one meaning.

## Which copy each piece starts from

### Look

| Piece | Start from | Corrections only the others have | Wanted differences |
|---|---|---|---|
| Theme engine | Accord | Threatwarden: colours looked up once for each repaint, entries used again. Unspoken: an error in the first paint is caught too. Prestige: nothing is made until it is needed | — |
| Nebula and Aurora | Accord | the darker `ok`, `warn`, `err` of Aurora are missing in Prestige and FDCP ✔ | the teal of "on" in Nebula: Threatwarden has another ✔ |
| Colours for colour blindness | Accord | Threatwarden: the right matrix ✔; the blue-yellow colours have to be chosen again | Threatwarden's palettes for threat |
| Contrast | Accord | Unspoken: public functions. FDCP, Prestige and Unspoken do not darken the game's colours on a light theme | — |
| Fonts | Accord and Threatwarden | Threatwarden: the way to know that a font loaded ✔. Unspoken: text size | alphabets: only in some addons |
| Pixel, lines, shapes | Accord and Unspoken | Unspoken: lines measured again after a change of scale | — |
| Icons | Accord | 20 glyphs of Unspoken, 2 of Prestige | Threatwarden's own signs |
| Motion | Accord | Unspoken: a panel that opens twice stays in its place ✔, nothing waits on a hidden frame. Threatwarden: a value that moves in time | — |
| Escape and keyboard | Unspoken and Accord | Accord: one Escape closes one layer, Tab and Enter in a form. Unspoken: what happens when a fight starts ✔ | which frames Escape never closes |

### Widgets

| Piece | Start from | Corrections only the others have | Wanted differences |
|---|---|---|---|
| Badge | Accord | Unspoken: opaque base under every tone, a sign beside the colour | height |
| Button, icon button, gloss | Accord | Unspoken: focus drawn, kinds *danger* and *quiet*, state cleared when hidden | Threatwarden lower |
| Card | Accord | Unspoken: title, icon, height from the content | radius |
| Choice list | Accord | Unspoken: scroll bar when needed. Threatwarden: disabled choice, note. FDCP: long text cut with a tooltip in every list | row height |
| Dialog | Accord | Unspoken: a question with its answers, keyboard, fight | Threatwarden: no veil |
| Text box | Accord | Unspoken: area of more lines, scrolled, read only | height |
| Segmented buttons | Accord | Unspoken: one segment disabled. Threatwarden: more than one row | — |
| Select and menu | Accord for the look, Unspoken for the behaviour | Unspoken: scroll, keys, opens upwards, closes with its window. Threatwarden: disabled choice with its reason | row height |
| Slider | Unspoken, with Accord's options | Accord: steps that are not whole numbers | — |
| Switch | Accord | Unspoken: words for the two states | small one in Threatwarden |
| Tabs | Accord | Prestige: second level. Unspoken: a tab added later | compact in Threatwarden |
| Thin bar | Prestige | Unspoken: colour changed later, a value that is not a number | — |
| Title bar | Accord | Unspoken: a long title is cut, a badge for the state | compact in Threatwarden |
| Tooltip | Accord | Threatwarden: note and state lines | — |
| Scroll bar and area | Unspoken | Accord: thumb easier to take | — |
| Window | Unspoken's main window | Accord: resizing inside the screen. Threatwarden: compact, locked, height from the content | compact and full |
| Table | Accord | Unspoken: keeps its place when the data change. The calls to Accord's own code have to go | — |
| Sheet, side sheet, chips, copy box | Accord | Unspoken: long lines that wrap | — |
| Short message | Unspoken | Accord: colour of the tone | — |
| Form and grid | Unspoken, the only copy | — | — |
| Line chart | Accord, the only copy | — | — |

## Defects of today

Found while reading. They are corrected in the kit in any case; whether an addon gets one before the gate is a decision of the owner, because
[no addon is changed before it](../ROADMAP.md#rules-for-every-step).

| | Defect | Where | How sure |
|---|---|---|---|
| 1 | **The addon's own fonts are probably never used.** On this client setting the file of a font object answers nothing, and the code takes that for a failure. Threatwarden saw it in the game (25 fonts of 25) and corrected it on 2026-12-20 | Accord, Prestige, FDCP | ✔ same code; the effect in these three not seen in the game |
| 2 | **The blue-yellow colours were checked with a wrong matrix.** With the published one, quest and graph colours are too close: 4.1 and 7.5 in Nebula, where 7 and 10 are the least; 4.0 for the graphs of Aurora. The states of the third theme give 7.1 of 10 | Accord; Unspoken only the third theme | ✔ measured again |
| 3 | A panel opened twice within a third of a second stays 16 points lower | Accord, Threatwarden, Prestige, FDCP | ✔ in the code |
| 4 | A list open when a fight starts still calls a function the game protects in combat | Accord | ✔ in the code; effect not seen |
| 5 | One Escape closes the dialog and the window under it | Threatwarden, Prestige, FDCP | read |
| 6 | A double click passes a confirmation that asks for two clicks | Threatwarden, Unspoken | ✔ in the code (in Unspoken, the button that binds the key of the wheel) |
| 7 | The tooltip of a cut text in a closed select never shows | Accord | ✔ in the code |
| 8 | "More columns" can fail in the table; the player's names `nan` and `inf` sort as numbers | Prestige; the names also FDCP | read |

Smaller ones are in the three pages. The mock clients hide 1 and 7: they answer what the real client does not. K1.3 and K1.4 correct that first.

## Licences

- Every commit of the five repositories has the same author, under two names; the only other names are those of the models that helped. The history of each file is checked again
  when it moves.
- **Can enter:** Outfit, JetBrains Mono, Orbitron and the Noto Sans fonts (SIL OFL 1.1, with their texts), the Material Symbols icons (Apache 2.0, with its text), the shapes drawn
  by the tools (GPL-3.0).
- **Stay out:** logos of the addons and of a community (not GPL), badges, emblems and effects of Prestige (all rights reserved), emblems and banners of Accord (its own).
- **To redo:** the three textures of the gloss button have no tool that draws them in these repositories. The Latin fonts were downloaded without fixing the version: the kit fixes version
  and checksum.

## What the owner decided, and what is still open

**Decided on 2026-12-27** ([ADR 0002](adr/0002-one-look-for-the-whole-family.md)): the same three themes, palettes, fonts, icons and components in every addon. So "wanted differences" above
means a **size** (compact windows) or a **group of colours** kept in the kit, and never another look.

| | Still open | Today | Proposal |
|---|---|---|---|
| 1 | The name of the third theme. Its values are decided: those of *Warden* ([measures](comparison/theme-and-media.md#the-third-theme-accord-against-warden)) | *Accord*, *Warden*, *Prestige*, *Drago* | a name of the sky, like Nebula and Aurora |
| 2 | Is the new look on which the mockups of Accord are working decided? | open | if it is, K2.1 starts from it |

These are proposals that the page of K2.2 will show, and the owner says yes or no there:

| | Point | Today | Proposal |
|---|---|---|---|
| 3 | Shape of text boxes, selects, choice chips and menus (buttons are rounded everywhere) | square: Accord, Unspoken. Rounded: Threatwarden, Prestige, FDCP | square: it is what the owner chose for Accord, for every menu too on 2026-12-27 |
| 4 | Colour of "on" | teal: Accord, Unspoken. Colour of the theme: Prestige, FDCP. The player chooses: Threatwarden | teal, with the value of Threatwarden, which is farther from the green of `ok` |
| 5 | Smallest text, and how pale is what is disabled | 10 points and 38 %: Accord. 12 points and 55 %: Unspoken | 12 and 55 %; 10 only in the size `sm` |
| 6 | A window made smaller by a small screen | Accord keeps the smaller size; Threatwarden and Unspoken go back to the player's | go back to the player's |

Settled without asking, because one answer costs nothing or is a correction: muted text at 4.5:1 (both themes already reach it ✔), one Escape for one layer, the keyboard released when a fight
starts, a table keeps its place when its data change.
