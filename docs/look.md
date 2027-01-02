# The rules of the look

The look of every addon of the family: what each colour is for, how big things are, what an icon means. The values are data, in
[UI/ThemeData.lua](../UI/ThemeData.lua); the page of K2.2 and the theme engine (K2.3) read that file. Why each thing is so is in
[ADR 0004](adr/0004-the-rules-of-the-look.md). `Tests/test_look.py` checks the file, and that this page says the same.

*State: measured on the computer; in the game the owner has seen the fonts and the bars over the real units, not the rest. The owner approved the look on the page of K2.2 on 2026-12-27, and the values here are those, with the
[colours of a player's bars](adr/0004-the-rules-of-the-look.md#the-colours-of-a-players-bars) chosen the same day.*

- [Colours](#colours): [groups](#the-groups), [palettes](#palettes-and-high-contrast), [contrast](#contrast), [Comet beside Warden](#comet-beside-warden)
- [States](#states), [sizes](#sizes), [spaces and shapes](#spaces-and-shapes), [fonts](#fonts), [icons](#icons), [the bars of who is on the screen](#the-bars-of-who-is-on-the-screen)
- [Room for what comes later](#room-for-what-comes-later): new groups, components, extra themes
- [What an addon gives: KitSettings](#what-an-addon-gives-kitsettings)
- [Every value](#every-value), [where the values come from](#where-the-values-come-from), [names of today](#the-names-of-today)

## Colours

The look a player sees is **a theme × a palette × high contrast**. A component asks for a colour by the name of its **token**, never by its value.

There are three themes, in this order: **Nebula** (dark, violet and orange, the default), **Aurora** (light, blue and teal), **Comet** (dark green, gold and mint). A theme is one table
in `themes` with a value for every token. A fourth one is one more table, and nothing else changes. It cannot leave a token out, add one, or change a shared one.

**A token is named by its role, never by a component**: `accent-text` is for every link, whoever draws it. So the 138 components of the [catalogue](catalogue.md) find their colours here, and not only the 55 of the first version.

### The groups

| Group | What it is for | Rule |
|---|---|---|
| `surface` | grounds, from the lowest: `bg` page, `surface-1` card and window, `surface-2` card in a card and field that is only read, `surface-3` menu and tooltip, `raised` what is above all; `scrim` behind a dialog | a thing on another is one step higher |
| `line` | `border-subtle` between rows, `border` around a card and a window, `border-strong` where the edge must be seen more, `outline` around a control, `highlight` the light on the top edge | only `outline` is enough to say "here is a control" |
| `text` | `text-1` texts, `text-2` second texts, `text-3` captions and hints | a text that is needed is never `text-3` |
| `accent` | `accent` ground of the main button, with `on-accent` on it; `accent-text` links and titles; `accent-hover`; `accent-2` ornament | one main button for each view. Never for "on" |
| `glow` | `neon`, `neon-core` and the gradient `grad-1` to `grad-4` | ornament: at most one glow in a view, none in compact windows, none with the effects off. Its strength is in `glow` of the data file: 45 % behind things, 55 % around the letters of a title, where only a dark theme has it (the value of Accord, Threatwarden and Unspoken today; it was not on the approved page) |
| `container` | `secondary-container` chosen row and tab, with `on-secondary-container` on it; `inverse-surface` snackbar | inside a chosen row the colours of outcomes give way to `on-secondary-container` |
| `control` | `control-active`: **whatever is on**, in every control: switch, checkbox, radio, slider, chosen segment, ring of the focus. Teal, or [the colour of the theme](#the-colour-of-what-is-on) when the player chooses it | the text or the tick on it is `surface-1` |
| `outcome` | `success`, `warning`, `danger`: how something went | always with its icon |
| `outcome-ink` | `on-danger`, the text on a button that destroys | |
| `level` | six steps from "nothing for you" to "too hard": quests, recipes, enemies | next to it the number, the word or the dots |
| `alert` | what calls the player from the corner of the screen | the same dark ground also in Aurora: it lies over the game |
| `graph` | nine colours for the points of a graph | with a name or a legend |
| `graph-canvas` | ground, lines and texts of a graph | |
| `series` | six lines of one chart; the player is always `series-1` | with a legend, and names at the end of the lines |
| `voice` | the six voices that speak to the player | with the name or the icon of the voice |
| `near` | an estimate about enemies near you: `near-careful`, `near-may`, `near-ghost` | far from the colours of the threat on purpose |
| `state` | the threat: `state-safe`, `state-warning`, `state-danger`, `state-unknown`, `state-ward` | **the same in every theme**, always with its shape |
| `plate` | bars over the enemies: the fill `plate-hostile`, `plate-boss`, `plate-neutral`, `plate-tapped`, `plate-unknown`, what they cast, and the level of anybody beside yours, `plate-level-1` to `plate-level-6`, each with the inside of its square (`-back`); the other `-back` are the discs under the sign of who it is | the same in every theme: they lie over the game |
| `call` | twelve signs for calling a target | the same in every theme; each has its own drawing |
| `over-the-game` | `on-state` text on the threat, `plate-back` and `plate-disc` grounds over the game | |
| `vital` | the bars under the health, and those of a player: `vital-mana`, `vital-rage`, `vital-energy`, `vital-experience`, `vital-shield`, on the trough `vital-back`; and, lighter, `vital-mana-text`, `vital-rage-text`, `vital-energy-text` for a resource written as a number | **the same in every theme**, on `vital-back` also in Aurora |
| `health` | the health bar of you, `health-self`, and of a friend, `health-ally`, with the disc under their sign; `health-edge` around square and bars; `health-worth` what a long mark is worth; `health-trough` the empty part of it in the frame of a unit, `health-text` the words there, `health-dead` the health of who is dead; `health-absorb`, white, the part of any health a shield still absorbs | **the same in every theme and palette**. An enemy takes `plate` |
| `class` | the health of a player in the colour of the class, when the player of the game chooses it: `class-warrior` to `class-druid` | the same in every theme. The game's own colours, but the priest, a light grey in place of white (*proposed*). Only in [the frame of a unit](#the-frame-of-a-unit) |
| `wound` | the health by how much of it is left, when the player of the game chooses it: `wound-none`, `wound-light`, `wound-serious`, `wound-grave` | the same in every theme; the length of the bar says the same. Read with `ns.Kit.WoundScale` |
| `harm` | the four kinds of harmful effects: `harm-magic`, `harm-curse`, `harm-poison`, `harm-disease` | the same in every theme. Each with a sign on it, in `on-state` |
| `loss` | the sign of a control: `loss-control` the character is not controlled, `loss-action` something cannot be used, `loss-move` it cannot move well, `loss-none` good for it; on `loss-disc` | the same in every theme. The shape says which one |
| `guard` | what protects: `guard-magic` from magic, `guard-full` from all and from death, `guard-return` comes back to life | the same in every theme. An edge and a shape |
| `mark` | more armour `mark-armour`, more magic resistance `mark-magic`, less of any `mark-less` | the same in every theme. A full shape is more, a cut one is less |
| `role` | tank, healer, damage, on the dark disc `plate-disc` | close to the game's own colours of the roles; `on-role` is the sign on them |
| `family` | five families of badges, and their edge | |
| `celebration` | the big moment when something is won | only there; no text but `cel-text`, `cel-text-2`, `cel-gold` |

The colours of the quality of an item, and those of the classes on a name, are the game's: the kit reads them from the client, and no theme changes them. On a health bar a class has the token of the group `class`.

### The colour of what is on

The player chooses it, in every addon (`activeColour`): **teal**, as always and as the first value, or **the colour of the theme**, which is its `accent` (*proposed*: orange in Nebula, blue in Aurora, gold in Comet).

- **It is the token that changes**, `control-active`, and nothing else: everything painted with it follows at once, open windows too. That is switches, ticks, radio buttons, sliders, chosen segments and chips, the ring of the keyboard, the line under the chosen tab, the mark and the veil of a chosen line of a menu, a text selected in a field, the spinner, the lines of what is chosen or moved, a scroll bar or a window while pulled (*proposed*). No component reads the choice.
- What lies on it is still `surface-1`.
- Every pair of [contrast](#contrast) passes with both. Aurora in red-green is too near `success`, and three themes have a class near their colour: [the numbers and the reasons](adr/0004-the-rules-of-the-look.md#the-colour-of-what-is-on).

*Not seen in the game.*

### Palettes and high contrast

- `standard` is the theme as it is. `red-green` is for protanopia and deuteranopia, `blue-yellow` for tritanopia. In a palette the groups `outcome`, `level`, `graph`, `near`, `state`, `plate`, `call`, `vital`, `loss`, `guard`, `class`, `wound` and `harm` take other
  values; everything else stays.
- **A colour is never alone**, in any palette: `signs` in the data file says which icon goes with it. A player does not have to turn a palette on to get the icon.
- **High contrast** is a choice apart, and works with each theme and palette. It changes the token that is asked for, by one step: `text-2` becomes `text-1`, `text-3` becomes `text-2`, each line takes the next
  stronger one, `outline` becomes `text-2`. Bars are 2 points thicker.

### Contrast

`contrast` in the data file is the list of what may lie on what: 456 pairs, measured in each theme and palette, with high contrast off and on. **A pair that is not in the list is not allowed.**

| | At least | With high contrast |
|---|---|---|
| `text-1`, `text-2` on every surface | 4.5 | 7 |
| `text-3` on every surface | 4.5 | 6.5 |
| Every other text, also `success`, `warning`, `danger`, a level and a voice | 4.5 | 4.5 |
| Edge of a control, icon that means something, bar, point of a graph, line of a chart | 3 | 3; `outline` 6.5 |
| A text that is disabled | 3 | 3 |

Limits to know when a component is made: under the pointer, `success`, `warning` and `danger` are allowed on `bg` and `surface-1` only; levels go on every surface and on a chosen row; voices and the `near` colours go on `bg`, `surface-1` and `surface-2`.

- **Nothing with an edge in `outline` lies on `raised`** (it would be 2.8 in Nebula): a dialog is on `surface-3`.
- The line under the chosen tab is `control-active` beside `secondary-container`: a pair of the list, as an edge (3).
- **No text lies on the colour of a bar.** A number is beside the bar, or on a ground of its own in `surface-1`. Two exceptions, in the drawing the owner approved: the words of [the frame of a unit](#the-frame-of-a-unit) and of [the bar of the cast](#the-bar-of-the-cast), white with a dark line around each letter, which is what they are read on.
- Every bar of a health, a resource, an experience or a shield is drawn on `vital-back` and on no other ground; in the frame of a unit the empty part is `health-trough`, so that it is told from the strips. Mana, rage, energy, experience and shield have the colours known from the game; a health says [whose it is](#the-bars-of-who-is-on-the-screen).
- **A toast says how something went with its icon and its words**, the icon in `alert-accent`. `success`, `warning` and `danger` are not read on `alert-surface`: in Aurora they would be dark on dark.

How far apart the colours of a group are, and the exceptions, is in [ADR 0004](adr/0004-the-rules-of-the-look.md#the-least-distances). `python -X utf8 Tests/test_look.py --measures` prints what each one reaches.

### Comet beside Warden

Comet starts from the theme *Warden*. Here is what changed, so that the page of K2.2 can show both.

| Token | Warden | Comet |
|---|---|---|
| `bg` | `#06141A` | `#030F0F` |
| `surface-1` | `#0B1D22` | `#0E1E1E` |
| `surface-2` | `#11272B` | `#142928` |
| `surface-3` | `#173135` | `#193231` |
| `raised` | `#1E3B3E` | `#1F3B39` |
| `accent-text` | `#D9B57A` | `#D8B67D` |
| `scrim` | `#02090C` 72 % | `#020908` 72 % |
| `danger`, red-green | `#DC8C81` | `#D58F89` |
| `success`, blue-yellow | `#31E1C7` | `#45E7CE` |
| `warning`, blue-yellow | `#F3BEE6` | `#FDC9F5` |

Every other token of the theme *Warden* is the same in Comet. Notices, graph, levels, voices and the snackbar have no value in *Warden*: they are new.

| Measure | Warden | Comet |
|---|---|---|
| One surface from the next | 1.08, 1.11, 1.13, 1.15 | 1.13, 1.13, 1.12, 1.13 |
| Tone of the surfaces (180 green, 240 blue) | 186 to 198 | 176 to 180 |
| `accent` from `warning`: standard, red-green, blue-yellow | 10.5, 17.5, 14.1 | 10.5, 17.5, 16.7 |
| `accent` from `danger`: the same | 25.3, **8.3**, 11.8 | 25.3, 10.8, 11.8 |
| `accent-text` from `warning`: the same | 9.7, 15.0, **8.2** | 10.3, 15.3, 10.1 |
| `success` from `control-active`: the same | 14.3, 14.8, 10.1 | 14.3, 14.8, 11.4 |
| The two closest of `success`, `warning`, `danger`: the same | 31.1, 22.8, 21.7 | 31.1, 24.7, 24.2 |

The first row is contrast, the others but the tone are CIEDE2000, the worst of the eyes each palette is for. The [comparison](comparison/theme-and-media.md#the-third-theme-accord-against-warden) says 7.7 and 4.3 for `accent` and `success` seen by a tritanope: those are
the *standard* colours. With the palette made for them they were already far enough.

## States

A state lays a layer of `text-1` over the component, or changes its tokens. The list is open, and a component names the ones it has (`stateOrder`, `states`). When two states would give two grounds, the higher row wins; the ring of the focus
and the edge of an error are added to any of them.

| State | How it shows |
|---|---|
| `disabled` | text and icon in `text-1` at 55 %, ground `text-1` at 12 %, no colour, no click. The tooltip still works and says why |
| `loading` | the icon turns, the width does not change, no click |
| `error` | edge of 2 points in `danger`, and under it a message with the icon |
| `focus` | ring of 2 points in `control-active`, 2 points outside, and a layer of 10 %. Only when the keyboard is used |
| `dragged` | layer of 16 % |
| `pressed` | layer of 10 %, and the component shrinks to 97 % if the animations are on |
| `hover` | layer of 8 % |
| `on` | ground `control-active`, tick or text `surface-1` |
| `selected` | ground `secondary-container`, text `on-secondary-container` |
| `indeterminate` | like `on`, with a line and not a tick |
| `readonly` | ground `surface-2`, edge `border`: it can be read and copied |
| `normal` | nothing |

The ground of `disabled` is for what is a box to press or to fill: a button, an icon button, a chip, a field, a slot of an icon, a switch. They take it also when they have none at rest, as a text button: what
cannot be used is seen at once. A checkbox, a radio button, a row, a tab and a line of a menu only fade.

These veils are not states: the ground of a badge is its own colour at 16 % on a solid `surface-1`; the chosen line of a menu has `control-active` at 24 %; a text selected in a field has it at 40 %; in a chart, while the pointer is on a name of the legend the other series are at 20 %, and the name of a hidden series is at 55 %; the dots that join the two sides of a hole of a line are at 70 %; an area under a line is at 16 %, one of a pile at 45 %, and one that fades goes from 75 % to 5 %; a part of a polar area is at 88 %; a bubble and its ring are at 80 %, the light under a pointed point is at 35 %, the four zones of a chart of points are at 3 % and 9 %, and a cell of a heatmap goes from 12 % to 95 %.

## Motion

The same in every theme (`motion` in the data file). With the setting *animations* off, everything is at its end at once.

| What | How | How long |
|---|---|---|
| a state, a button | fade; a pressed one shrinks to 97 % | 0.12 s (`fast`) |
| a tab, a chip, a handle that moves | fade, slide | 0.20 s (`base`) |
| a panel that enters, an arrow that turns | rise from 12 points below while it grows visible; rotate | 0.32 s (`slow`) |
| a placeholder that waits | pulse down to 35 % of its opacity and back | 0.9 s each way |
| a ring that waits | turns, always at the same speed; still with the animations off | 1 s a turn (`turn`) |
| the columns of a chart, at its entry | each grows from its line, one x after the other; once | 0.32 s each (`slow`), 0.06 s apart, the last at most 0.5 s after the first (`grow`) |
| the lines of a chart, at its entry | they draw themselves from the left, at an even speed or fast first and softly at the end; once | 0.7 s (`wipe`) |
| a round chart, at its entry | it grows from its centre, fast first and softly at the end; once | 0.5 s (`pop`) |

## Sizes

`sm` is for the compact windows over the game, `md` for every other window, `lg` for the one main action of a page. The list is open (`sizeOrder`), and a component names the ones it has. Measures are in
points of the interface. The table has the measures that components share, and those of the first ones; a later component brings its own in its description.

| | `sm` | `md` | `lg` |
|---|---|---|---|
| `badge` | height 16, dot 6, font label-small, icon 12, padding 4 | height 20, dot 6, font label-small, icon 14, padding 8 | — |
| `checkbox` | height 14, click 24, icon 12 | height 18, click 32, icon 16 | — |
| `control` | height 24, click 24, font label-medium, gap 4, icon 14, padding 12, paddingIcon 8 | height 32, click 32, font label-large, gap 8, icon 18, padding 16, paddingIcon 12 | height 40, click 40, font body-large, gap 8, icon 20, padding 24, paddingIcon 16 |
| `dialog` | padding 16, width 280 | padding 24, width 420 | — |
| `healthBar` | height 10, above 11, font level-number, guard 25, loss 20, lossIcon 15, mark 10.5, percent 14, resource 3, ring 1.5, ruler 12, square 20, who 10.5, width 120 | height 16, above 14, font level-number, guard 35, loss 28, lossIcon 21, mark 13, percent 18, resource 5, ring 2, ruler 14, square 28, who 13, width 150 | — |
| `iconButton` | height 24, click 24, icon 16 | height 32, click 32, icon 20 | — |
| `iconSlot` | height 24, icon 22 | height 36, icon 34 | — |
| `menuRow` | height 24, click 24, font body-medium, icon 14, padding 8 | height 32, click 32, font body-medium, icon 18, padding 12 | — |
| `progress` | height 3 | height 4 | — |
| `progressRing` | width 96 | width 180 | — |
| `range` | height 24, click 24, filled 4, handle 12, track 2 | height 32, click 32, filled 6, handle 16, track 2 | — |
| `row` | height 20, click 20, font body-medium, icon 14, padding 8 | height 32, click 32, font body-medium, icon 18, padding 12, twoLines 44, withButton 36 | — |
| `spinner` | height 16 | height 24 | — |
| `statusBar` | height 10 | height 16, font number-small | — |
| `switch` | height 16, click 24, clickWidth 32, handle 10, handleOn 12, width 28 | height 20, click 32, clickWidth 40, handle 12, handleOn 14, width 40 | — |
| `tab` | height 24, click 24, font tab, icon 14, indicator 2, padding 8 | height 48, click 48, font tab, icon 18, indicator 3, padding 16, secondLevel 36 | — |
| `tableHeader` | height 24, click 24, font label-small | height 32, click 32, font label-medium | — |
| `titleBar` | height 28, font title-small, logo 18 | height 52, font display, logo 32 | — |
| `window` | padding 8 | padding 16 | — |

- `click` is the area that answers to the mouse, also when what is drawn is smaller: **32** in `md`, **24** in `sm`; only the rows of a compact list have 20, because they are one above the other and as wide as the window.
- A row of a list is 36 high when it has a button in it and 44 when it has two lines. A tab of the second level is 36 high.
- One value for each: toast 360 wide, side panel at most 400, tooltip at most 280 with 12 inside, a scroll bar 6 wide. A dialog is as wide as its text needs, from 280 to 560.
- **A window made smaller by a small screen goes back to the size the player chose** as soon as there is room: the size it had to take is never saved.

## Spaces and shapes

- Every distance is a step of the grid: 4, 8, 12, 16, 24, 32. Margin of a page 16, between two cards 12, inside a card 16.
- Corners: 0, 4, 8, 12, 16, 28 and *full* (half the height). No other radius.

| Radius | What |
|---|---|
| 0 | text box, text area, select, menu, choice chip, checkbox, row, bar |
| 4 | snackbar, chosen row, the end of a column |
| 8 | header of a table, tooltip, compact window |
| 12 | card, window |
| 16 | side panel, toast |
| 28 | dialog |
| full | button, icon button, segments, badge, switch, radio, scroll bar, bubble of a chart |

- In short: **what you press is round, what you fill in or choose from is square.**
- An edge is one real pixel of the screen, at every scale. An error and a chosen thing have 2.
- The line of a round thing is a drawing: 1 point, or 2, at every height. *Full* is a true half circle also in the lowest thing: the client draws a picture cut in nine smaller
  when it is larger than its place ([facts](client-facts.md), G13), so each height a round thing has is drawn for itself ([media](../Media/README.md)). A new height of a round control is a new drawing.
- A window has the line `border`, one pixel wide, a light on its top edge, no second line, no ornament and no band (`frame`).
- A shadow is under a window, a dialog, a tooltip, a toast and a side panel. A menu has an edge in `outline` and no shadow, a card an edge in `border` and no shadow.

## Fonts

| Name | File | Used for |
|---|---|---|
| `text`, `text-medium`, `text-strong` | Outfit Regular, Medium, SemiBold | texts, labels, titles of a part |
| `number`, `number-medium` | JetBrains Mono Regular, Medium | numbers in columns, times, percentages: the digits have one width |
| `title` | Orbitron Bold | title of a window or a page and big words, in capitals. It lacks some signs, like the middle dot and the arrows: there `text-strong` takes its place |

Two other sets of fonts take the place of some of those above, in every theme (`readableFonts` and `narrowFonts` in the data):

| Name | With the player's choice `readable` | In a table in the size `sm`, with the kit's fonts |
|---|---|---|
| `text` | Atkinson Hyperlegible Next Regular | Roboto Condensed Regular |
| `text-medium` | Atkinson Hyperlegible Next Medium | Roboto Condensed Medium |
| `text-strong`, `title` | Atkinson Hyperlegible Next SemiBold | no other |
| `number` | no other | Roboto Condensed Regular |
| `number-medium` | no other | Roboto Condensed Medium |

- **Easier to read** (`readable`) is a choice of the player: letters that are hard to mistake for one another. Numbers stay in JetBrains Mono, because the digits of Atkinson Hyperlegible Next do not have one width. The sizes are the same.
- **Narrow** is not a choice: a table in the size `sm` writes its titles and its cells in it, so that more fits in a column. With the font of the game or the readable one, those win.
- **A letter a font lacks:** the whole text is written in the usual font (a title in `text-strong`), never one letter alone. A secret, whose letters nobody can read, stays in the font it has, except in a title. The readable font lacks some rare Latin letters and the arrows, the narrow one the arrows and the triangles.
- **A letter the usual font lacks too**, as in a name in Korean or in Russian: the whole text is written in the font of [its alphabet](#a-name-in-any-alphabet).
- An arrow or a triangle is **an icon** in the kit, never a letter.

*Approved by the owner, 2026-12-28 (K3.16): the name `readable` and its text `KIT_FONT_READABLE`; titles in the readable font too; numbers kept; the narrow font in the size `sm` of a Table, with no new option.*

Other alphabets use Noto Sans, in one weight, in a part an addon may leave out ([ADR 0002](adr/0002-one-look-for-the-whole-family.md)). With the font of the game, sizes stay the same.

| Text | Font | Points | In `sm` |
|---|---|---|---|
| `big-word` | `title`, capitals | 34 | 28 |
| `display-large` | `title`, capitals | 28 | — |
| `display` | `title`, capitals | 22 | 12 |
| `unit-level` | `text-strong` | 22 | 14 |
| `display-medium` | `title`, capitals | 18 | — |
| `title-large` | `text-strong` | 18 | — |
| `title-medium` | `text-strong` | 16 | — |
| `display-small` | `title`, capitals | 15 | — |
| `body-large` | `text` | 14 | — |
| `level-number` | `text-strong` | 14 | 10 |
| `tab` | `text-medium` | 14 | 11 |
| `title-small` | `text-strong` | 14 | 12 |
| `body-medium` | `text` | 13 | 11 |
| `label-large` | `text-medium` | 13 | 11 |
| `number` | `number-medium` | 13 | 11 |
| `body-small` | `text` | 12 | 10 |
| `label-medium` | `text-medium` | 12 | 10 |
| `label-small` | `text-medium` | 12 | 10 |
| `number-small` | `number` | 12 | 10 |
| `unit-name` | `text-medium` | 12 | 10 |
| `worth-number` | `text-strong` | 12 | 10 |
| `bar-number` | `number` | 11 | 10 |

- Least size: **12**, and **10** in `sm`. One exception, chosen by the owner: `bar-number`, the numbers under your bar and your target's, is 11. After the size of the text and the scale of the window are counted, nothing is drawn under 10: it is drawn at 10. **This holds from a scale of 80 % up** (`leastText.from`). Under it, which only an addon with [wider limits](#what-an-addon-gives-kitsettings) has, a text shrinks with its window: a window at 50 % is the window of 100 % drawn half as large, every text in its place (*proposed*, [why](adr/0004-the-rules-of-the-look.md#the-scale-of-the-windows)).
- A text that does not fit is cut with "…" and shows whole in a tooltip. It never shrinks.

### A name in any alphabet

A player can have a name in any alphabet, whatever the language of the interface. **Every text written with `Theme.SetText` takes a font that draws it**, at the size, with the outline and in the colour of its kind, and goes back to its own font at the next usual text.
No component and no addon says that a text may hold a name ([why](adr/0004-the-rules-of-the-look.md#the-font-of-a-name)).

The font is the first that draws the whole text: the one of the kind, the usual one, then that of the alphabet:

| The text has | Font |
|---|---|
| Latin letters: English, German, Polish, Czech, Hungarian, Turkish, Romanian and the like | that of its kind |
| Vietnamese and rarer Latin letters, Greek, Cyrillic | Noto Sans |
| Hangul | Noto Sans KR |
| kana, alone or with Han characters | Noto Sans JP; SC when only that one has them all |
| Han characters | Noto Sans SC; TC, then JP, when SC lacks one. On a Traditional Chinese client TC is first |

- **A mixed text** ("60 가온누리 (12)", a title with a name inside) is in one font, whole. When no font draws all of it, the alphabet that wins is, in this order, Hangul, kana, Han, Cyrillic, Greek, Latin; the letters that font lacks are boxes. So `Łucja 가온` has a box for the `Ł`, and Hangul with Han characters has one for each of these.
- **Not drawn by any font of the kit:** Arabic, Hebrew, Thai, emoji, and the Han characters outside the lists of everyday use (6,763 simplified, 5,403 traditional, 6,358 Japanese). They do not change the font.
- **The player's choice of the font:** `kit` and `readable` as above. With `game`, Latin letters are in the font of the game, and so is the alphabet of a client in Russian, Korean or Chinese; any other alphabet is in the kit's, because the game's font was seen to draw boxes there (*proposed*).
- **Without the alphabets in the addon**, the font of the game draws them, as well as it can, and nothing is said of it in the report.
- **A hidden name** (a secret) is never read. It has the font of its kind, whatever was written there before, and `text-strong` in a title. So a hidden name in Korean is boxes: nobody can know that it is Korean.
- **Size:** the same points. The line of these fonts is higher (1.45 of the size, Outfit 1.26), and a letter of Hangul or Han is as wide as high, so a name can be wider: it is measured after it has its font, and is cut with "…" as any text. What is seen of the letters stays in the line of a usual text, but for some accents that pass it by a tenth of the size at most.

| Where | Does it do it? |
|---|---|
| Text, Button, Badge, Chip, Checkbox, Tabs, Nav, Select, Table, List, the menus, the tooltips, windows and messages, the legend and the words of a chart, UnitFrame, CastBar | yes, each text by itself |
| What the player writes: TextBox, TextArea, CopyBox, the search of a menu | **no**, the box keeps its font: nobody saw what another font does to the cursor, or to the keyboard of Korean and Chinese, while somebody writes |
| The numbers the kit writes: seconds of a cast, how many, the worth of a mark | no need: only figures |
| A text an addon writes with `SetText` or `SetFormattedText` of the client | no: nothing tells the kit. Write it with `Theme.SetText` |

*Not seen in the game.*

### A size of its own

Some texts have a size that the player chooses with a slider of the addon, like the words of a narrator or of a dialogue. It is asked in two ways:

```lua
ns.Kit.Theme.Font(text, "body-medium", 18)                          -- any text, edit box or message frame: the third value, in points
local send = ns.Kit.Widgets.Button(parent, { text = L["SEND"], fontSize = 18 })   -- a component
send:Set("fontSize", 22)                                            -- another size; nil: that of its kind again
```

- The kind stays as it is: its font, its weight, its capitals, its outline, the readable font or that of the game when the player chose it, and the usual font for a letter that its font lacks. In a column of a table it is not in the narrow font.
- It is from **12**, the least of a text, **to 34**, the size of the largest kind, in whole points. A number outside is held at the nearest of the two, with no error: the text is drawn at 12 or at 34.
- The size of the text the player chose (`textSize`: 115 % or 130 %) counts on it as on every text, and so does the least that is drawn at a small scale of the window.
- `fontSize` is in **Text, Button, Badge, Select, TextBox and TextArea**. A control is as much higher as its words are drawn larger than those of its kind: never lower than its size says, and with the size of the kind exactly as high as without one. A TextArea is still three of them high, when no `height` is said. The icons keep their size.
- In a TextBox and a TextArea it is the size of what is written, of the placeholder and of the words before and after it. The counter and the words of an error are one point under it, as their kinds are under `body-medium`.
- A Select writes only its closed words so: the menu keeps the sizes of a menu.
- A round control that grew has a height that may not be in the list of the drawn ones: its edge takes the nearest drawing, and its line is a little thinner or thicker.

*Proposed, with the name `fontSize` and the limits 12 and 34 (K3.33). Not seen in the game.*

## Icons

One name, one icon, one meaning, in every addon. The drawings are [Material Symbols Rounded](https://fonts.google.com/icons) (Apache 2.0) at weight 400, in one atlas; what Material does not have is drawn in the same style and enters the same
atlas (K2.4). Outlined at rest, filled when it says "this one". An icon without a word always has a tooltip.

282 icons, and room for more: a new one is a line here, with a meaning no other has. The meaning is a general idea, and an addon uses the icon for that idea only: `menu_book` is for something to read, so it is the page *Handbook* and not a voice.

### Doing something

| Icon | Meaning |
|---|---|
| `add` | A new item, or one step more |
| `remove` | One step less |
| `check` | Yes, done, chosen |
| `close` | Close, no, take away a choice |
| `cancel` | Take back something you asked for |
| `edit` | Change the text or the fields |
| `delete` | Delete one thing |
| `delete_sweep` | Delete everything in a list |
| `save` | Save |
| `content_copy` | Copy |
| `select_all` | Select all |
| `undo` | One change back |
| `refresh` | Load again |
| `restart_alt` | Back to the first values |
| `search` | Search for a word |
| `manage_search` | Scan: search many things, one after the other |
| `filter_alt` | Filter |
| `share` | Share with others |
| `link` | Two things tied together |
| `file_export` | Take data out as a text |
| `upload_file` | Bring data in from a text |
| `download` | Get what is newer |
| `upload` | Bring old data over |
| `backup` | A copy kept safe |
| `open_in_new` | Open in a window of its own |
| `close_fullscreen` | Put it back in the main window |
| `push_pin` | Keep in place, keep for good |
| `play_arrow` | Play, go on |
| `pause` | Pause |
| `skip_previous` | To the start, or the one before |
| `skip_next` | To the end, or the next one |
| `arrow_forward` | One step forward |
| `arrow_back` | Back; one step back |
| `done_all` | All done, all read |
| `redo` | One change forward again, after an undo |
| `content_paste` | Paste |
| `sort` | Choose the order |
| `send` | Send a message |
| `reply` | Answer a message |
| `sync` | Make two copies the same |
| `stop` | Stop |
| `fast_forward` | Go forward fast |
| `fast_rewind` | Go back fast |

### Parts of a component

| Icon | Meaning |
|---|---|
| `chevron_right` | There is more this way: a branch, a page, a menu that opens |
| `chevron_left` | The page before |
| `expand_more` | Open: click to close; also the arrow of a select |
| `arrow_upward` | Rising order |
| `arrow_downward` | Falling order |
| `south_east` | The corner that changes the size of a window |
| `drag_indicator` | Hold here to move |
| `more_vert` | More actions |
| `view_column` | Columns |
| `check_indeterminate_small` | Some of them, not all |
| `fiber_manual_record` | A dot: on, present |
| `radio_button_unchecked` | An empty dot: off, nothing known |
| `progress_activity` | Working, wait a moment |
| `keyboard` | A key of the keyboard |
| `menu` | Open the menu at the side |
| `unfold_more` | Open every row |
| `unfold_less` | Close every row |

### How something went or is

| Icon | Meaning |
|---|---|
| `check_circle` | It worked; all good |
| `warning` | Careful |
| `error` | It did not work; urgent |
| `info` | Something to know; also what shows for a name that does not exist |
| `help` | Help; not sure |
| `dangerous` | Harmful on purpose |
| `report` | Unusual, to be looked at |
| `block` | Not allowed; blocked |
| `lock` | Locked; only you see it |
| `lock_open` | Unlocked |
| `power_settings_new` | Switched off |
| `hourglass_top` | Still to come; on trial |
| `pending_actions` | Waiting for someone to act |
| `notifications` | Notices |
| `notifications_off` | No notices |
| `volume_off` | Silent |
| `release_alert` | Something new |
| `volume_up` | Sound on |
| `bedtime` | Away from the keyboard |
| `do_not_disturb_on` | Busy: do not disturb |
| `verified` | Checked: it is genuine |
| `wifi_off` | Not connected |

### Time

| Icon | Meaning |
|---|---|
| `schedule` | Hours, a time of the day |
| `timer` | A time that runs down |
| `calendar_month` | The calendar |
| `calendar_add_on` | Put an event in the calendar |
| `event` | One event with a date |
| `event_available` | I will be there |
| `event_busy` | I will not be there |
| `event_repeat` | It comes again |
| `history` | What happened before |
| `timeline` | A log, in order of time |
| `alarm` | A reminder |

### Numbers

| Icon | Meaning |
|---|---|
| `analytics` | Statistics |
| `leaderboard` | A ranking |
| `show_chart` | How a number changed over time |
| `trending_up` | It rises; a level gained |
| `trending_flat` | It stays the same |
| `trending_down` | It falls |
| `military_tech` | A rank or an honour that was earned |
| `emoji_events` | A season, a competition |
| `crown` | A record; the first of all |
| `workspace_premium` | A public profile, a certificate |
| `diamond` | A precious thing, a collection |
| `star` | A favourite, the main one; on a bar, an elite enemy |
| `kid_star` | A star that others gave |

### People

| Icon | Meaning |
|---|---|
| `person` | One person; you |
| `group` | Some people together |
| `groups` | A guild |
| `person_add` | Add a person |
| `person_off` | Remove or hide a person |
| `person_check` | Accept or invite a person; it suits you |
| `person_cancel` | Refuse a person |
| `person_search` | Look for a person |
| `group_add` | Make a group; join a group |
| `group_remove` | Leave a group; close it |
| `group_eye` | Look for a group |
| `shield_person` | An officer |
| `switch_account` | The account behind the characters |
| `contacts` | Contacts |
| `badge` | Who a character is: name and title |
| `handshake` | A relationship |
| `hub` | Who knows whom: a graph |
| `school` | Learn; a guide, a mentor |
| `swap_horiz` | One in the place of another |
| `swap_vert` | A change of rank |
| `sensors` | Online now |
| `sports_esports` | Plays with a controller |
| `mouse` | Plays with mouse and keyboard |
| `supervisor_account` | Who leads the group or the raid |

### Talking

| Icon | Meaning |
|---|---|
| `chat` | Write to one person |
| `forum` | A conversation, a dialogue |
| `campaign` | Say it to everyone |
| `record_voice_over` | A voice that speaks |
| `ink_pen` | Write a line of your character |
| `mood` | Emotes and feelings |
| `waving_hand` | A greeting |
| `favorite` | Liking, love; the support to the addon |
| `heart_broken` | A like taken back |
| `volunteer_activism` | Thanks given to a person |
| `celebration` | A party, the community |
| `how_to_vote` | Vote |
| `ballot` | A poll with its answers |
| `quiz` | A quiz |
| `mail` | The mail of the game |
| `mark_chat_unread` | Messages not read yet |
| `thumb_up` | Praise or recommend a person |
| `theater_comedy` | Roleplay |

### Places and dangers of the game

| Icon | Meaning |
|---|---|
| `home` | The first page; a house |
| `explore` | Quests, the open world |
| `location_on` | A place on the map |
| `flag` | A goal, a milestone |
| `swords` | Damage; a fight between players |
| `shield` | Tank; protection |
| `medical_services` | Healer; healing, potions and bandages |
| `skull` | A dungeon, a strong enemy |
| `dragon` | A raid (own drawing) |
| `visibility` | See, show; on its colour, a curse |
| `visibility_off` | Hide |
| `security` | The safety of a guild |
| `privacy_tip` | Privacy, consent |
| `map` | The map |
| `my_location` | Where you are now |
| `flight` | A flight between two places |
| `pets` | An animal: a pet or a mount |
| `directions_run` | Run away, move off |
| `castle` | A city or a fortress |
| `target` | The target |
| `front_hand` | A cast that can be interrupted |

### Things and work

| Icon | Meaning |
|---|---|
| `apparel` | Equipment |
| `construction` | Professions |
| `handyman` | A craft that is asked for |
| `build` | A kit of equipment |
| `account_tree` | A build of talents, saved |
| `park` | A tree of talents |
| `local_cafe` | Taking it easy; food and rest |
| `paid` | Coins and points |
| `send_money` | Give money |
| `account_balance` | A bank |
| `savings` | Money put aside |
| `money_bag` | A lot of money |
| `storefront` | A market |
| `gavel` | An auction |
| `shopping_cart` | The shopping list |
| `add_shopping_cart` | Put in the shopping list |
| `remove_shopping_cart` | Take out of the shopping list |
| `shopping_cart_off` | Empty the shopping list |
| `shopping_bag` | Bags; gathering |
| `receipt_long` | What came in and went out |
| `redeem` | A gift |
| `inbox` | What arrived and waits |
| `inventory_2` | Archive, closed things |
| `back_hand` | A hand that takes |
| `eco` | A beginner; something that grows |
| `train` | A train |
| `auto_fix_high` | An enchantment on an item |
| `home_repair_service` | Repair; the durability of equipment |
| `casino` | A roll of the dice |
| `move_to_inbox` | A deposit: put something in |
| `outbox` | A withdrawal: take something out |
| `sell` | A price; for sale |

### Pages and texts

| Icon | Meaning |
|---|---|
| `menu_book` | Something to read: a handbook, a catalogue |
| `history_edu` | A journal that is written for you |
| `auto_stories` | Stories |
| `library_books` | Packs of texts |
| `queue_music` | A book of songs |
| `music_note` | Music, a song |
| `list` | A list of everyone |
| `list_alt` | A list with details |
| `checklist` | Things to do |
| `assignment` | A task given to somebody |
| `fact_check` | Who was there: a check of a list |
| `edit_note` | A note that was changed |
| `bookmark` | A model kept to be used again |
| `difference` | Two versions of one thing |
| `grid_view` | A grid, a bingo card |
| `view_kanban` | People put in columns |
| `psychology` | Character and traits |
| `folder` | A group of things kept together |
| `newspaper` | News: what has changed |

### Settings

| Icon | Meaning |
|---|---|
| `settings` | Settings |
| `tune` | Options of this page |
| `palette` | Colours and appearance |
| `format_size` | Size of the text and of the window |
| `language` | Language |
| `speed` | How much and how often |
| `extension` | Addons and modules |
| `database` | Saved data |
| `key` | A key that proves who you are |
| `bug_report` | Report a problem; on its colour, a disease |
| `accessibility_new` | Accessibility |
| `contrast` | High contrast |

### What harms

The signs of the kinds of harmful effects, filled and always on the colour of the kind ([the frame of a unit](#the-frame-of-a-unit)). Three of them are icons that mean something else in a page (*proposed*).

| Icon | Meaning |
|---|---|
| `water_drop` | A poison |

### Threat and other own drawings

| Icon | Meaning |
|---|---|
| `state_safe` | Safe: a shield with a tick (own drawing) |
| `state_warning` | Close to the limit: a triangle (own drawing) |
| `state_danger` | You have the enemy: an octagon (own drawing) |
| `state_unknown` | Not known: a dashed circle (own drawing) |
| `state_ward` | A tank holds the enemy: a magnet (own drawing) |
| `near_far` | An enemy that is far (own drawing) |
| `near_careful` | An enemy near you: careful (own drawing) |
| `near_may` | An enemy that may attack you (own drawing) |
| `near_ghost` | Where an enemy was seen last (own drawing) |
| `near_unknown` | An enemy that cannot be judged (own drawing) |
| `predict` | What will happen if nothing changes (own drawing) |
| `stale` | A number that is no longer fresh (own drawing) |
| `pull` | The start of a fight (own drawing) |
| `coach` | A piece of advice (own drawing) |
| `school_holy` | Holy damage (own drawing) |
| `school_fire` | Fire damage (own drawing) |
| `school_nature` | Nature damage (own drawing) |
| `school_frost` | Frost damage (own drawing) |
| `school_shadow` | Shadow damage (own drawing) |
| `school_arcane` | Arcane damage (own drawing); on its colour, a harmful magic |
| `school_mixed` | Damage of more than one kind (own drawing) |

### On the bars of who is on the screen

| Icon | Meaning |
|---|---|
| `rare` | A rare enemy: a full diamond (own drawing) |
| `pvp` | A player flagged for PvP: a flag with a cut end (own drawing) |
| `ruler` | What a mark of a bar is worth (own drawing) |
| `mark_armour_more` | More armour: a shield (own drawing) |
| `mark_armour_less` | Less armour: a shield with a cut (own drawing) |
| `mark_magic_more` | More magic resistance: a disc (own drawing) |
| `mark_magic_less` | Less magic resistance: a disc with a cut (own drawing) |
| `mark_both_more` | More of both: a shield with a disc (own drawing) |
| `mark_both_less` | Less of both: a shield with a disc and a cut (own drawing) |
| `guard_magic` | Protected from magic: the square without its corners (own drawing) |
| `guard_full` | Nothing can hurt it: the square as a shield (own drawing) |
| `guard_undying` | It cannot die: a shield with a heart (own drawing) |
| `guard_return` | It can come back to life: two wings (own drawing) |
| `loss_stunned` | Stunned: a spiral (own drawing) |
| `loss_afraid` | Afraid: a ghost (own drawing) |
| `loss_charmed` | Charmed: a heart (own drawing) |
| `loss_asleep` | Asleep: two Z (own drawing) |
| `loss_changed` | Changed into something: a sheep (own drawing) |
| `loss_disoriented` | Disoriented: an arrow that makes a loop (own drawing) |
| `loss_unknown` | Not in control, and why is not known: a chain (own drawing) |
| `loss_silenced` | Silenced: a bubble with a slash (own drawing) |
| `loss_locked` | A school of magic is locked: a padlock (own drawing) |
| `loss_disarmed` | Disarmed: a broken sword (own drawing) |
| `loss_taunted` | Taunted: two angry eyes (own drawing) |
| `loss_rooted` | It cannot move from there: an anchor (own drawing) |
| `loss_slowed` | It moves slowly: a snail (own drawing) |
| `loss_immune` | No control works on it: a broken chain (own drawing) |
| `loss_rising` | It is coming back to life: a person who gets up (own drawing) |

`guard_magic` and `guard_full` have two forms: the edge, and the ground under it. The marks and `ruler` have a third, `under`, a little larger and drawn dark beneath them, because they lie on the game with no ground of their own.

The twelve signs of the group `call` are drawings of their own, with the name of their token, and are not icons of the interface. The icons of spells, items and classes are the game's. Logos belong to the addons.

## The bars of who is on the screen

One look for the health of you, a friend and an enemy: over a head, in a monitor, in a raid frame. Why it is so is in [ADR 0004](adr/0004-the-rules-of-the-look.md#the-bars-of-who-is-on-the-screen); `python -X utf8 tools/bars_page.py` draws
every case in `build/bars.html`. The components are StatusBar and, for a member of a group, yourself, a target and a pet, [UnitFrame](#the-frame-of-a-unit).

| Who | Fill, sign of who it is | Small disc under the sign |
|---|---|---|
| You | `health-self` | `health-self-back` |
| A friend | `health-ally` | `health-ally-back` |
| An enemy | `plate-hostile` | `plate-hostile-back` |
| A boss that can be fought, hostile or neutral | `plate-boss` | `plate-boss-back` |
| A neutral enemy, until it fights you | `plate-neutral` | `plate-neutral-back` |
| An enemy taken by others | `plate-tapped` | `plate-other-back` |
| Not known | `plate-unknown` | `plate-other-back` |

**The number of the level and the inside of the square** say another thing: how many levels are between you and them (`levelScale`; the owner, 2026-12-29, with the limits of 2027-01-02, [why](adr/0004-the-rules-of-the-look.md#the-level-beside-yours)).

| Their level less yours | Colour, in the normal colours | Number | Inside of the square |
|---|---|---|---|
| -7 and less | grey | `plate-level-1` | `plate-level-1-back` |
| -6 to -3 | green | `plate-level-2` | `plate-level-2-back` |
| -2 to +2 | yellow | `plate-level-3` | `plate-level-3-back` |
| +3, +4 | orange | `plate-level-4` | `plate-level-4-back` |
| +5, +6 | red | `plate-level-5` | `plate-level-5-back` |
| +7 and more; "??", when the game does not tell it (*proposed*); **a boss, always** | violet | `plate-level-6` | `plate-level-6-back` |
| It cannot be read, or yours cannot (*proposed*) | grey-blue | `plate-unknown` | `plate-other-back` |

**A boss is always violet** (the owner, 2027-01-02): whatever its level, also a boss of a dungeon that has a number, which stays written, and also when its level or yours cannot be read. A friendly boss and one taken by others too: the bar says what they are to you, the number that they are a boss.
A dead unit keeps the neutral number it has on its [frame](#the-frame-of-a-unit).

It is so for everybody else, friends and players too (*proposed*). **Your own number is always yellow**, `health-self`, here and on every bar (the owner, 2026-12-29), on `health-self-back` (*proposed*). When your level changes, every bar is drawn again. `ns.Kit.LevelScale` ([the file](../UI/Game/LevelScale.lua)) gives the answer, the same in every addon.

- **A boss** is who the game calls so, also in a dungeon, and has the skull in the same moment as the violet. The bar of a friendly one is blue and that of one taken by others grey, with the skull and a violet number ([why](adr/0004-the-rules-of-the-look.md#a-boss-and-a-shield-that-absorbs); the three cases are *proposed*).
- **The square** with the level touches the bars at their left and is centred on their height; an edge of 1 point in `health-edge` is around both. An unknown level, or a boss, is "??". The bar of the resource touches the health from below, with
  a line of 1 point in `vital-back` between them. Without a resource the square is centred on the health.
- **On the bottom edge** of the square, who it is: a player `person`, a player flagged for PvP `pvp` in its place, every rare `rare`, also an elite one, an elite `star`, every boss `skull`, also in a raid; a normal or an unknown one nothing. The filled form, with the edge open around it. A sign for who carries the flag of a battleground, if a bar ever shows it, must not look like `pvp`.
- **On the top edge**: it cannot die (`guard_undying`), it can come back to life (`guard_return`). If both are true, the first.
- **The square changes its shape** when magic does not hurt (`guard_magic`) or nothing does (`guard_full`), and the edge of the bar takes the same colour, 2 points wide. If both are true, the second. The inside of the shape is that of the level. **The health keeps the colour of who it is**, also when they are invulnerable (the owner, 2026-12-29).
- **Above the square**, more and less armour and magic resistance, with a dark line around them and no ground: less at the left, more at the right.
- **Along the health**, short and long marks on everybody (`healthMarks`). Up to 100 of greatest health a short one every 20. Over it a short one every 200 and a long one every 1,000 up to 10,000; then ten times as much for each ten times. So never more than 9 long and 40 short, and from 101 to 200 there is none, by choice: no mark, no ruler and no number. In `sm` there are short ones only up to 1,000 (*proposed*). A mark at the very end of the bar is its edge. No two marks are nearer than 2.9 points.
- **At the end of the health**, `health-absorb` for as much as a shield can still absorb, after a line of 1 point in `vital-back`. A shield larger than the health covers all of it, with no line, and nothing is drawn on the empty part. The marks are over the white, the numbers stay as they are, and a square or an edge of a protection can be there with it. The white is solid, not a veil (the owner, 2026-12-29). In a StatusBar it is the option [`absorb`](components.md#statusbar).
- **Under the square**, what the smallest mark drawn is worth: `ruler` and the number, short: "20", "200", "2k", "20k", "200k", "2m" ("1k", "10k" where only long marks are drawn). The number is a text of the translations. It goes first after the numbers when there is no room. In a StatusBar of the kit, which has no square, it is under the bar at its left (approved by the owner, 2026-12-28).
- **The numbers**, only on your own bar and on your target's: one line under the bars. At the left, from the inner edge of the bar, the health now and in all, "5.9K / 9.1K"; at the right the resource now, for who has one, in its colour made lighter. `bar-number`, with a dark outline. They are written by the game from what may be hidden (`AbbreviateNumbers`); when it refuses, there is no number and nothing is guessed. When the target changes the line leaves the old bar at once. Beside the line the worth of a mark ends before the inner edge of the bar (*proposed*).
- **Over the bar**, rows centred on the health bar, which is the middle of the nameplate: the square is not counted (`healthRows`). From the bar upwards: the name, 2 points over it; the advice of an addon, 1 point over the name, 12 high (its mark, short words, then the icon and the name of the spell); the icon of a call of an addon, 14, 2 points over the advice. A row with nothing takes no room, so a call alone comes down to where the advice would be. Each row is one line, as wide as the health bar less 4 points at each end (140 in `md`, 110 in `sm`), so a long one does not reach the signs of armour and resistance; what does not fit is cut with "…" by the game, also when it is hidden and nobody can measure it. The raid marker has no place yet. The measures are *proposed*.
- **The name** is name and surname for a player, as on WoW Forever, and only the name for a creature or a pet. No realm is written.
- **A control** has one sign across the right end of the bar, half inside, on `loss-disc`, as large as the square. A ring around it empties with the time left. In a monitor it is in a column at the left of the name; in a raid frame it is inside,
  at the right. When there is more than one, the one the game puts first.
- **The percentage** beside an enemy starts 18 points after the bar, 14 in `sm`, also with no sign, so it does not move.
- **When two bars would cover each other** they lose, in this order, `healthCrowded`: the numbers (*proposed*), the advice (*proposed*), the worth of a mark, the short marks, more and less armour, the resource, the name (*proposed*). A call stays, as a control does.
- **What the game hides** is not guessed: a control of an unknown kind is `loss_unknown`, a health whose greatest value is hidden has its marks and their worth placed by the game, without anybody reading it, an unknown level is "??".

## A chart with axes

*Proposed with K3.24; the drawing the owner approved on 2026-12-31 has it so. Not seen in the game.*

- **The title** at the left, in line with the plot: `title-small` in `text-1`, and under it `note` in `body-small`, `text-2`.
- **Behind the data** a line of one real pixel in `border` at each value that is written, and nothing else: no line around, no line at the words under it. The values are in `number-small`, `text-3`.
- **The name of an axis** in `body-small`, `text-2`: under the words of the axis at the bottom, in the middle of the plot; at the left it goes upwards.
- **A goal** is a dashed line, 6 points and 4 of ground, of two real pixels in `text-2`, over the data. It is in no colour of a series: it is not one. Its name is at its end like that of a line, and its number is in the legend.
- **Names at the end of the lines never lie on each other**: they are moved apart, the highest first.
- **Fills that touch have 2 points of ground between them**, for the charts that have fills: two colours beside each other are never the only thing that parts them ([ADR 0004](adr/0004-the-rules-of-the-look.md#the-least-distances)). Between two stacked [areas](#areas) it is the line of the lower one that parts them.

## The legend, the tooltip and the wait of a chart

*Proposed with K3.25; the drawing the owner approved on 2026-12-31 has the cases so. Not seen in the game.*

- **A name of the legend** is the mark of its series (a line of 16 points, or a square for a part and a column), 4 points, the name in `body-small`, `text-2`, and with `legendValues` 4 points and its number in `number-small`, `text-1`. Names are 8 points apart; rows 4.
- **Under or over** the chart they go on as many rows as they take; over it, under the title. **At a side** they are one column in the middle of the height of the plot, at most a third of the chart wide.
- **A name that can be pressed** has the layer of the pointer and the ring of the focus of a row, 2 points around it. Hidden, it has a line of one real pixel through it and everything at 55 %: the colour never says it alone.
- **The pointer on a name** leaves the lines, the points and the names at their end of the other series at 20 %. No fade: at once.
- **The tooltip** is the one of the kit, beside the pointer: the words of that x as its title, a line "name: value" for each series, then that of the addon. With the whole x there is a line of one pixel down the chart and a point of 8 on each series; with `tip = "point"` only the point.
- **Waiting**: `KIT_LOADING` in `body-small`, `text-2`, and 8 points under it a bar 220 wide (less in a narrower chart), in the middle of the chart under the title.

## Columns and bars

*Proposed with K3.26; the drawing the owner approved on 2026-12-31 has the cases so. Not seen in the game.*

- **A column is at most 24 wide**, and the columns of one x take 72 % of its room, 2 points apart. Two parts of a pile have 2 points of ground between them too.
- **Only the end of the value is round** (the radius `column`, 4, at most half the width); the end on the line of zero is square. In a pile only the last part of each side is round. A column from a value to another is round at both ends. A theme with radius 0 has them square.
- **The line of zero** is one real pixel in `border-strong`, under the columns. A value of zero is a column one point high, which the pointer finds; in a pile it takes no room.
- **A column is in the colour of its series**, or in the token `tokenOf` gives for its value. The colour never says it alone: the number is in the tooltip, and with `values` at the end of the column.
- **A line over the columns** is that of a LineChart, with 6 points of `surface-1` around it, and a point of 8 on each value when they are 24 or more apart. In the legend it has a line, a column a square.
- **The numbers of `values`** are in `number-small`, `text-2`: over a column, under one that goes down, past the end of a bar. A pile has its total. One that has no room is left out, never cut.
- **Under the pointer**: a layer (that of a hover) over the whole x, and the tooltip over its highest column; with `tip = "point"` the layer is over the one column.
- **More x than room**: those that are near are drawn as one, at least a point wide: of each series what goes furthest from zero on each side.

## More lines

*Proposed with K3.27; the drawing the owner approved on 2026-12-31 has the cases so. Not seen in the game.*

- **A curve** never goes over or under the two values it joins, and passes through every point. **Steps** keep a value until the next x, then go up or down.
- **A dashed line** is 6 points and 4 of ground, **a dotted one** 2 and 5. A goal of `lines` keeps its own dashes, and is in no colour of a series.
- **A hole** is empty. Where the series says how long one may be and still be joined, it is crossed by dots, 3 and 6, at 70 %: nothing is known there.
- **A part of a line in another colour** is in dashes of 5 and 4 too: the colour never says it alone.
- **The shapes of the points** are a circle (8), a square (8), a diamond (11), a triangle (10) and a star (12), each with 1 point of `surface-1` around it; they are at least 16 points apart along the line, and the last point always has one. A value alone shows its shape.
- **In the legend** the shape of a series takes the place of its line. **In the tooltip** each line "name: value" has the shape of its series before it, or a short line for a series without one, or a square for a column.
- **A small line** (`spark`) is 120 by 24 without a size: only the lines, from zero, and the last value of each with its mark. No title, no axis, no legend, no goal.

## Areas

*Proposed with K3.28; the drawing the owner approved on 2026-12-31 has the 4 cases so. Not seen in the game.*

- **An area** is in the colour of its series at 16 %, **under every line** and over the lines of the ground, which are read through it. It ends exactly on its line, curved or in steps, and never goes over it.
- **To zero**, what is over goes down to it and what is under goes up to it: two shapes, that meet where the line crosses. When zero is not on the scale it goes to the nearest edge. **To the bottom** or **to the top** it goes to that edge of the plot, whatever is zero. An area never changes the scale.
- **A band** fills between two lines, not down to zero, and its two lines are 1 point thick. Where they cross it is two shapes. It goes as far as both lines do.
- **Stacked**, each series stands on the one before it, at 45 %, and its line is its upper border. The scale and the total are those of stacked columns; what is under zero goes down, apart. No border crosses another because of a curve.
- **One that fades** is at 75 % at its highest point and at 5 % at its lowest, the same at one height everywhere. With the effects off it is plain, at 16 %.
- **Under a hole there is no area**, joined with dots or not, nor under a value alone. In a pile the others stand on what is left.
- **The pointer on a name** of the legend leaves the areas of the other series at 20 % of what they are, with their lines. The colour never says it alone: the line, its name and its shape are there as without an area.

## Round charts

*Proposed with K3.29; the drawing the owner approved on 2026-12-31 has the 7 cases so. Not seen in the game.*

- **The parts go clockwise from the top**, in the order they are given, each in its colour. **Two parts have 2 points of what is behind them between them**, as wide at the centre as at the rim; one part alone has none. The hole shows what is behind the chart too: nothing is painted over it.
- **A ring** has a hole of 65 % of its radius, **a pie** none, **two rings** 65 % and 45 % of the whole, with 3 points between them; three are thinner.
- **The middle of a ring** is a number in the largest title that fits, `text-1`, with a line in `body-small`, `text-2`, under it.
- **A tiny part** is at least 2 points wide on the rim, and the pointer finds it from 8 points away.
- **An empty ring** is one whole ring in `surface-3` with the words of the addon in its middle, and no legend. It does not enter: there is nothing to look at.
- **A polar area** has parts as wide as each other and as long as their value, at 88 %, over two or more rings in `border` with their numbers in `text-1`, which are read over the colours.
- **A radar** has a web of lines in `border` with as many corners as names, the names around it in `body-small`, `text-2`, each profile a line of 2 with its points and its inside at 16 %. A profile with a value that is not known is open there, and not filled.
- **A half ring** goes from the left to the right over the top, `accent` or the tone of its variant on `surface-3`, with the number in the middle and the name under it. It is thicker with high contrast.
- **Under the pointer** a part has a layer over it and says its name, its value and its share. A name of the radar has a line from the centre and a point on each profile. **The pointer on a name** of the legend leaves the others at 20 %.
- The colour never says it alone: the legend names each part, and in a radar each profile can have its own shape and dashes.

## Points, bubbles and the heatmap

*Proposed with K3.30; the drawing the owner approved on 2026-12-31 has the 5 cases so. Not seen in the game.*

- **Two axes of numbers**: the lines of the grid are those of the left axis; under the plot the words of the bottom one, over a line in `border-strong`.
- **A point** is the shape of its series, as on a line, with its ground around it. Under the pointer it has a light of `text-1` at 35 % around it.
- **A bubble** is round, its area that of its size, at 80 %, with a ring of 2 points in `surface-1` around it at 80 % too. The smaller lie on the larger. With more than one series it has its shape in the middle, in `surface-1`. Under the pointer it has a ring in `text-1`.
- **Four zones** are `text-1` at 3 % (top left and bottom right) and 9 % (the other two), each with its name in `label-small`, `text-2`, in its outer corner.
- **A cell of a heatmap** is a square, as large as the room takes, and the grid is in the middle of that room, with its words beside it. It is one colour over `surface-2`, from 12 % for the least to 95 % for the greatest, with 2 points between two cells and round corners when both its sides are 16 or more. A cell without a value has a short line in `text-3` in its middle and nothing else.
- **The scale of its colour** stands where a legend does: five steps of 16 by 10 with square corners, the least and the greatest written at its ends. Under or over the chart it is at the right, at a side the greatest is on top.
- **Under the pointer** a cell has a layer over it, and says its column, its row and its value.
- The colour never says it alone: a series of points has its shape, a bubble its size and its number in the tooltip, a cell its value in the tooltip, and the scale says what faint and full are.

## The frame of a unit

The component [UnitFrame](components.md#unitframe): a member of a group, the larger one of yourself, your target and your focus, the small one of a pet. The owner approved its drawing on 2026-12-29
([what was approved](roadmap/K3-widgets.md#the-frames-of-the-units-what-the-owner-approved)); why it is so is in [ADR 0004](adr/0004-the-rules-of-the-look.md#the-frame-of-a-unit). Nothing of it was seen in the game. The measures are *proposed*.

| Variant | Without `width` and `height` | What it has |
|---|---|---|
| `member` | 112 × 72 | from the top: the strip of what harms, the health with the marks along its top and the words at its bottom, the resource, the strip of what helps |
| `main` | 275 × 86 | the same, after a square as high as the frame, with the numbers of health and resource |
| `pet` | 112 × 26 | the health with a `pets` sign and the name, and the resource. No strip, no mark, no role |

- **There are no sizes**: the player chooses width and height, and every measure follows. From 64 high, 23 for a pet, words and lines are the larger ones.
- **The square** has the filled icon of who it is, large and with nothing behind it, and under it the level, `unit-level`. Its ground is the colour of the icon over `vital-back` at 16 % (`square`; the drawing had 22 %, where a level was hard to read on some grounds). The number has the colours of
  [the steps of a level](#the-bars-of-who-is-on-the-screen), and yours is always yellow. One that cannot be judged, or of who is dead, is `health-worth`. A flagged player has `pvp` also when the game hides it: it shows the right one of the two by itself.
- **Three ways to colour the health** (`colours`), for the player to choose:

| `colours` | The health of you and of a friend |
|---|---|
| `relation` | whose it is, as on every bar: `health-self`, `health-ally` |
| `class` | the token of the class |
| `wounds` | how much is left (`woundScale`): `wound-grave` up to 20 %, `wound-serious` at 40 %, `wound-light` at 65 %, `wound-none` from 90 %, blended between two of them |

- **An enemy keeps the colour of who it is** in all three (*proposed*), and so does a friend whose class or health nobody can read. The white of a shield is over all of them.
- **The sign of the role**, before the name, is **white and filled** on a disc of its colour. It is **only an outline** for who is dead or farther than 100 yards (the owner, 2026-12-29).
- **The number** (`number`): nothing, what is missing, "-1.2K", what there is, or what there is and in all. The name gives way to it and the client cuts it.
- **Dead**: the health is full in `health-dead`, the disc too, no white and no resource, `KIT_DEAD` in place of the number, all of it at 50 % (`dead`). **Far**, out of the range of a spell: all of it at 45 % (`far`). Dead wins.
- **The chosen one** has the line `control-active` around it, 2 pixels wide, as everything that is chosen.
- **What harms and can be taken away** is in the strip over the health, from the left: a filled sign in `on-state` on the colour of the kind, a dark line around it, as high as the strip, 1 point from one to the next.

| Kind | Colour | Sign |
|---|---|---|
| magic | `harm-magic` | `school_arcane` |
| curse | `harm-curse` | `visibility` |
| poison | `harm-poison` | `water_drop` |
| disease | `harm-disease` | `bug_report` |

- **The player may see the pictures of the spells instead** (`harmIcons`, *proposed*): the picture of the game with a line of 1.5 points in the colour of the kind, and in its top left quarter the sign of the kind in that colour on a dark square, because a colour is never alone. In a fight the change waits for its end on a frame that follows a unit.
- **An effect that is there more than once says how many**, from 2, at the bottom right of its square, harmful or not, also your heals: white, outlined, 10 points. The client writes it on what it draws.
- **What helps** is in the strip under the resource, from the left, each with its picture of the game. **The heals you cast** are in the same strip from the right: a dark hand, `vital-back` at 66 % (`gone`), covers the part of their time that has passed, from the top and clockwise. Where there is no room the heals win. No number and no tooltip.
- **What is lacking** (an effect you can give and they do not have) is before the others: its picture with a line in gold, `guard-full`, that pulses. With `lackingEdge` a gold line of 2 pixels goes around the whole frame too, under the line of the chosen one. It is said only when it is sure ([the rules](adr/0004-the-rules-of-the-look.md#the-effects-on-a-unit)).
- **The heals on their way** follow the health on its bar, in the colour the health has now at 50 % (`incoming`; the owner, 2026-12-29), and are cut at the end of the bar. The white of a shield goes the other way from the same point, so the two touch where the health ends and never lie one on the other.
- `ns.Kit.Units` asks the game who somebody is and gives it to the frame, the same in every addon. What the game hides goes to the client as it is.

## The bar of the cast

The component [CastBar](components.md#castbar): what somebody is casting, under the frame of yourself, your target and your focus, or alone. It is in the drawing the owner approved on 2026-12-29; why it is so is in [ADR 0004](adr/0004-the-rules-of-the-look.md#the-bar-of-a-cast). Nothing of it was seen in the game. The measures are *proposed*.

From the left: the picture of the spell, the fill with the name in its middle and the seconds left at its end, and a square with a sign. Fill and square have the same colour:

| It can be interrupted | Colour | Sign |
|---|---|---|
| yes | `plate-cast` | `front_hand` |
| yes, but nothing of yours is ready | `plate-cast-cooling` | `timer` |
| no | `plate-cast-locked` | `lock` |
| the game does not say | `plate-cast-unknown` | `help` |
| it is your own, or of who cannot be attacked | `plate-cast` | none, and no square |

- **A cast grows, a channel goes down.** The client moves the fill and writes the time by itself.
- **It is 18 high**, more with high contrast, on `vital-back` with a line `health-edge`. Without a width it is as wide as its anchors, else 190. Under a frame it is 2 points below, from side to side: for the larger frame, as wide as square and frame together.
- **The words** are `unit-name`, the smaller ones under a height of 16. The name gives way to the time and the client cuts it. The time has a tenth under 10 seconds, "1.3", with a point in every language (*proposed*), and none over it.
- **The sign** is an outline in `on-state`. The two that the game chooses between lie one on the other, and one is seen.
- **When nobody casts, nothing is seen and the place stays**, so that what is under it does not move. When a cast ends, in any way, it goes away at once.
- `ns.Kit.Casts` asks the game and follows a unit, the same in every addon. What the game hides goes to the client as it is.

## The frames on the screen

Where [the frames of the units](#the-frame-of-a-unit) stand, `ns.Kit.UnitSet` ([how to use it](components.md#unitframe)): yours, your target's and your focus's, each with [the bar of its cast](#the-bar-of-the-cast) under it, the group, and the pets. They are in the drawing the owner approved on 2026-12-29. Nothing of them was seen in the game. The measures, the usual places and the names are *proposed*.

- **Each of the five is turned on and off alone**, and while one is on, that of the game is hidden. With your own go the frame of your pet and the bars of your class, with the target's its combo points, because the game holds them there.
- **A line has five**, in a row or in a column (`columns`), 2 points from one to the next and 6 between two lines. In a raid a line is a group and keeps its place also when one before it is empty.
- **A frame gets smaller the more they are**, unless the player says width and height:

| In the group | A member | A pet |
|---|---|---|
| up to 5 | 112 × 72 | 112 × 26 |
| up to 10 | 100 × 66 | 100 × 24 |
| up to 20 | 90 × 58 | 90 × 21 |
| up to 40 | 82 × 50 | 82 × 18 |

- **The pets are a group of their own**, never under the players, as wide as a member and in rows or columns as the group is.
- **The usual places**: yours 60 to the left of the middle of the screen and 140 under it, the target's 245 to the right of the middle and at the same height, the focus's 150 over the target's, all counted to the top left corner; the group 20 from the left edge and 40 from the top; the pets 20 from the left, with their top 80 over the bottom.
- **Unlocked**, each has a line around it, `control-active`, 3 points outside and 2 pixels wide, and at its corner its name, `surface-1` on `control-active`; also one with nobody in it. It is dragged with the mouse, or clicked and moved by 5 points with the arrows; Escape leaves the arrows to the game again. The line of those that the arrows do not move is at 55 % (the drawing had dashes).
- **Locked, nothing moves and nothing of this is seen.** A fight locks by itself, a move that was going on is undone, and they stay locked after it.
- **The place is kept for each**, `frame.<id>` of [what the player chooses](#what-the-player-chooses). Where it does not fit in the screen it is shown inside, and what was kept does not change.
- **A click** makes the unit the target, one with the right button opens its menu.

## Room for what comes later

What comes later enters as data. `Tests/test_look.py` proves it with a made-up group, a made-up component and a made-up extra theme.

### A new group of colours

A component takes the tokens there are. When a new family has to say something that no group says (a heat, a rarity, a kind of place), it adds a group. Every group has:

1. an `id` and tokens named by role;
2. **a value in every theme**, or `shared` and one value for all of them;
3. for each token, a rule in `contrast` that says on what it may lie, or its name in `decoration` when nothing is read on it or by it;
4. `palette`, when its colours must be told apart: then a value in every palette, and a rule in `distance`;
5. a line in [the groups](#the-groups).

The test names the token, the theme and the palette of what is missing. Groups stay in the data file, also those of a family few addons load: so a theme is always one whole table.

### A new component

Its description names states of `stateOrder`, sizes of `sizeOrder`, and pairs of `contrast`. It brings its own measures, on the grid of 4 points. Nothing in the data file changes for it. The form of a description is at the head of [`UI/Registry.lua`](../UI/Registry.lua), and how one is written in [UI/README.md](../UI/README.md#a-component).

### Extra themes

Nebula, Aurora and Comet are the three themes of the family. After the gate there may be **extra** ones ([ADR 0002](adr/0002-one-look-for-the-whole-family.md), point 10; [K5](roadmap/K5-more.md)): `extra = true`, after the others, listed apart, never the default.
None is made now. An extra theme has every token and passes the same tests. Besides its colours it may set only this:

| Field | What it may change | When it does not |
|---|---|---|
| `shape` | the radius of any kind of thing, among the radii there are | `radius`: [spaces and shapes](#spaces-and-shapes) |
| `frame` | the window: token and width of its `line`, a second line `inner`, the light on the top edge (`highlight`), the ornament of the corners (`corner`), the band at the top (`band`) | `frame`: a line in `border` and nothing else |
| `font` | the file, and the font of the game that takes its place, for any of the six [fonts](#fonts) | `fonts` |
| `ambient` | what moves slowly behind a window: its `layers` ([below](#what-moves-behind-a-window)) | `ambient`: nothing |

- It writes only what differs. A key that does not exist is refused by name.
- `corner` and `band` are drawings of the kit, white and painted with a token: file, size in points, colour. They lie under everything; a text never lies on them without a ground of its own, because a contrast on a drawing cannot be measured.
- A compact window shows the lines only.
- **Not** in a theme: sizes, spaces, states, signs, icons and sizes of the texts. A window keeps its measures when the theme changes, and a player finds things where they were.

### What moves behind a window

A theme may name drawings that move slowly behind a window ([K5.2](roadmap/K5-more.md)): data only, in `ambient.layers`, one table for each layer. The three themes of the family have none.

| Key of a layer | What it says |
|---|---|
| `file` | which drawing of the kit, in `Media/Frames`, white and painted with a token |
| `size` | how big, in points |
| `colour` | the token it is painted with |
| `opacity` | how strong, up to 1 |
| `move` | `drift` from side to side and back, `rise` upwards and then again from below, `pulse` stronger and weaker where it is (`ambientMoves`) |
| `seconds` | how slow: how long one movement takes |
| `count` | how many of it |

- **It does not move** with the setting *animations* off, in a fight, or when the window is closed. **A compact window has none.**
- It lies behind everything, and a text never lies on it without a ground of its own.

## What an addon gives: KitSettings

The addon writes one table, `ns.KitSettings`, before it loads the kit ([ADR 0001](adr/0001-how-the-kit-reaches-an-addon.md)). The names are these, and no others: an unknown one stops the loading, like a needed one that is missing.

| Name | What | Needed |
|---|---|---|
| `name` | the name of the addon, for the title of a window | yes |
| `prefix` | how the names of its frames begin | yes |
| `path` | folder of the kit in the addon: `Interface\\AddOns\\<addon>\\Libs\\AzerothKit\\`, with the bar at the end | yes |
| `get(key)` | the value the player chose, or nothing | yes |
| `set(key, value)` | keeps a value | yes |
| `watch(callback)` | the addon calls `callback(key)` when a value changes without the kit: another profile, a command, a reset. Without a key it means that anything may have changed. It is called once, when the kit is first used | yes |
| `text(key)` | [the text the kit asks](#the-texts-the-kit-asks), in the language of the player, or nothing | yes |
| `style` | `"full"` (as when it is missing) or `"compact"`: the size `md` or `sm` when a component does not say its own | no |
| `logo` | path of the logo for the title of the window | no |
| `alphabets` | folder of the fonts of the other alphabets: without it [a name in Korean](#a-name-in-any-alphabet) is in the font of the game, which may draw boxes | no |
| `scale` | the limits of [the scale of the windows](#the-scale-an-addon-asks): `{ least = 50, most = 200, step = 5 }` (*proposed*) | no |

The message names all that is wrong at once. An addon gives no theme, colour, font or icon.

#### The scale an addon asks

Without `scale` the player has 80 to 150 %, by 10. An addon whose players had other sizes gives its own (*proposed*):

- `least`, `most` and `step`, three whole numbers, in percent, and no other name;
- `least` is 50 or more and `most` 200 or less (`scaleLimits`, what the kit was tried with), `most` is over `least` and a whole number of steps from it;
- **100 is one of the values**: it is the first, and what a value that is none counts as.

The row of the page of the look and the windows follow them. Under 80 % see [the least size of a text](#fonts).

**A value the player saved before** is read as every value: one between two steps, or outside the limits, **counts as 100 %**. So an addon that takes the kit converts what it saved, once, before the kit is first used or in its `get`: to a whole percentage (a factor of 1.25 is 125), to the nearest step, inside `least` and `most`.

### The texts the kit asks

Words that are the same everywhere are not an option of each component: the kit asks them to `text`. **It writes none of its own**: without one, what stands in the last column is shown.

| Key | Where | In English | Without it |
|---|---|---|---|
| `KIT_MORE` | the last tab, which opens a menu with those that do not fit | More | its arrow alone |
| `KIT_CHOSEN` | a Select with more than one chosen; `%d` is how many | %d chosen | the names, one after the other |
| `KIT_SEARCH` | the field over the choices of a menu, while it is empty | Search | nothing |
| `KIT_NOTHING_FOUND` | a search that finds nothing | Nothing found | an empty line |
| `KIT_COPY` | the tooltip of the button of a copy box | Copy | no tooltip |
| `KIT_COPY_ALL` | the button of a copy box of many lines | Copy all | its icon alone |
| `KIT_REQUIRED` | after the label of a field that cannot stay empty | required | an asterisk |
| `KIT_WORTH_THOUSANDS` | what a mark along a health is worth, in thousands; `%d` is how many | %dk | the whole number |
| `KIT_WORTH_MILLIONS` | the same, in millions | %dm | the whole number |
| `KIT_DEAD` | the frame of a unit that is dead, in place of the number (*proposed*) | Dead | nothing |
| `KIT_PLACE_PLAYER`, `KIT_PLACE_TARGET`, `KIT_PLACE_FOCUS`, `KIT_PLACE_GROUP`, `KIT_PLACE_PETS` | the name of each of the frames on the screen while they are unlocked (*proposed*) | Player, Target, Focus, Party or raid, Pets | the line with no name |
| `KIT_TIME_HOUR` | a chart with `scale = "time"`: how an hour is written, as a pattern of `date` (*proposed*) | %H:%M | `%H:%M` |
| `KIT_TIME_DAY` | the same, for a day (*proposed*) | %m/%d | `%m-%d` |
| `KIT_TIME_MONTH` | the same, for a month (*proposed*) | %m/%Y | `%Y-%m` |
| `KIT_ALL_HIDDEN` | a chart whose series the player has all hidden (*proposed*) | Everything is hidden | nothing |
| `KIT_LOADING` | a chart that waits for its data (*proposed*) | Loading… | only the bar |
| `KIT_TOTAL` | a stacked chart: the line of the total in its tooltip, before the number (*proposed*) | Total | no line |
| `KIT_OTHERS` | a ring or a pie with more than six parts: the name of the last, which is all the others together (*proposed*) | Others | that part has no name |
| `KIT_THEME` | the page of the look: the label of the themes | Theme | no label |
| `KIT_PALETTE` | the page of the look: the label of the palettes | Colours | no label |
| `KIT_PALETTE_NOTE` | under that label | For those who see some colours badly | no note |
| `KIT_PALETTE_STANDARD` | the palette `standard` | Standard | its value |
| `KIT_PALETTE_RED_GREEN` | the palette `red-green` | Red-green | its value |
| `KIT_PALETTE_BLUE_YELLOW` | the palette `blue-yellow` | Blue-yellow | its value |
| `KIT_CONTRAST` | the page of the look: the label of high contrast | High contrast | no label |
| `KIT_CONTRAST_NOTE` | under that label | Stronger texts and lines, thicker bars | no note |
| `KIT_ANIMATIONS` | the page of the look: the label of the animations | Animations | no label |
| `KIT_GLOWS` | the page of the look: the label of `effects` | Glows | no label |
| `KIT_TEXT_SIZE` | the page of the look: the label of the size of the text | Size of the text | no label |
| `KIT_FONT` | the page of the look: the label of the font | Font | no label |
| `KIT_FONT_KIT` | the font `kit` | Of the kit | its value |
| `KIT_FONT_GAME` | the font `game` | Of the game | its value |
| `KIT_FONT_READABLE` | the font `readable` | Easier to read | its value |
| `KIT_SCALE` | the page of the look: the label of the scale | Size of the windows | no label |
| `KIT_ACTIVE_COLOUR` | the page of the look: the label of `activeColour` (*proposed*) | Colour of what is on | no label |
| `KIT_ACTIVE_COLOUR_NOTE` | under that label (*proposed*) | Switches, ticks, sliders and chosen tabs | no note |
| `KIT_ACTIVE_COLOUR_TEAL` | the value `teal` (*proposed*) | Teal | its value |
| `KIT_ACTIVE_COLOUR_THEME` | the value `theme` (*proposed*) | Of the theme | its value |
| `KIT_HARM_ICONS` | the page of the look: the label of `harmIcons` (*proposed*) | Harmful effects | no label |
| `KIT_HARM_ICONS_NOTE` | under that label (*proposed*) | In a fight the change waits until it ends | no note |
| `KIT_HARM_ICONS_SIGNS` | the value `signs` (*proposed*) | Signs | its value |
| `KIT_HARM_ICONS_SPELLS` | the value `spells` (*proposed*) | Spell icons | its value |
| `KIT_YES` | the yes of the page of the look | Yes | a tick, with a cross for no (both texts are needed) |
| `KIT_NO` | its no | No | a cross, with a tick for yes |

*Approved by the owner, 2026-12-28: the first four keys (K3.4), the two of a copy box (K3.8), the others (K3.9), `KIT_FONT_READABLE` (K3.16) and the two of the worth (K3.14).*

### What the player chooses

The keys the kit asks to `get` and `set`. The values are in `choices` in the data file. An unknown value counts as the first one.

| Key | Values | First |
|---|---|---|
| `theme` | the `id` of a theme | `nebula` |
| `palette` | `standard`, `red-green`, `blue-yellow` | `standard` |
| `highContrast` | yes, no | no |
| `effects` | yes, no: glow and gradients | yes |
| `animations` | yes, no | yes |
| `font` | `kit`, `game`, `readable` | `kit` |
| `textSize` | 100, 115, 130 % | 100 |
| `scale` | 80 to 150 %, by 10, or [what the addon asks](#the-scale-an-addon-asks) | 100 |
| `activeColour` | `teal`, `theme`: [the colour of what is on](#the-colour-of-what-is-on) | `teal` |
| `harmIcons` | `signs`, `spells`: what harms on [a unit](#the-frame-of-a-unit), its sign or the picture of the spell (*proposed*) | `signs` |
| `window.<id>` | place and size of a window, as the player left it: `{ x, y, width, height }`, the last two only if the player pulled it ([ADR 0008](adr/0008-where-a-window-is.md)) | — |
| `frame.<id>` | where the player put the frames of a unit: `{ x, y }`, the top left corner from the middle of the screen. The `id` is `player`, `target`, `focus`, `group` or `pets` | — |
| `table.<id>` | the order the player chose in a table: `{ column, descending }`, the `id` of the column and yes or no | — |

The addon keeps the look **for the whole account**, and the places of the windows and of the frames and the orders of the tables **for each character**.

## Every value

Made by `python -X utf8 Tests/test_look.py --tables`. A percentage is the opacity.

#### Of each theme

| Token | Nebula | Aurora | Comet |
|---|---|---|---|
| `bg` | `#0B0612` | `#F5F8FA` | `#030F0F` |
| `surface-1` | `#110A1A` | `#FFFFFF` | `#0E1E1E` |
| `surface-2` | `#170F22` | `#EAF0F4` | `#142928` |
| `surface-3` | `#1E142C` | `#E1E9EF` | `#193231` |
| `raised` | `#2A1D3B` | `#FFFFFF` | `#1F3B39` |
| `scrim` | `#05020A` 72 % | `#0B1B2B` 45 % | `#020908` 72 % |
| `border-subtle` | `#F3EEF7` 8 % | `#0B1B2B` 7 % | `#EFE8D8` 8 % |
| `border` | `#F3EEF7` 14 % | `#0B1B2B` 13 % | `#EFE8D8` 14 % |
| `border-strong` | `#F3EEF7` 26 % | `#0B1B2B` 24 % | `#EFE8D8` 26 % |
| `outline` | `#6D637D` | `#748493` | `#86806C` |
| `highlight` | `#FFFFFF` 6 % | `#FFFFFF` 60 % | `#FFFFFF` 6 % |
| `text-1` | `#F3EEF7` | `#0B1B2B` | `#EFE8D8` |
| `text-2` | `#C3B8D1` | `#3C4E60` | `#CFC5AE` |
| `text-3` | `#9A8FAB` | `#526476` | `#A8A18D` |
| `accent` | `#FC7E46` | `#0054B6` | `#C89B58` |
| `accent-hover` | `#FDA877` | `#003F8A` | `#DDB676` |
| `accent-text` | `#FC8C46` | `#0054B6` | `#D8B67D` |
| `on-accent` | `#1A0710` | `#FFFFFF` | `#221605` |
| `accent-2` | `#EE4662` | `#00766C` | `#5FAE86` |
| `neon` | `#C45BC4` | `#008F84` | `#9BEBC0` |
| `neon-core` | `#9A2A9A` | `#009A9A` | `#4FA37C` |
| `grad-1` | `#FC8C46` | `#0054B6` | `#D9B57A` |
| `grad-2` | `#EE4662` | `#007EA8` | `#A8D9A0` |
| `grad-3` | `#9A2A9A` | `#00A89A` | `#5FAE86` |
| `grad-4` | `#702AA8` | `#70C446` | `#1F6B5C` |
| `secondary-container` | `#3B2A52` | `#C8DAF0` | `#4A3D24` |
| `on-secondary-container` | `#EBDDF8` | `#0A2A4F` | `#F3E4C3` |
| `inverse-surface` | `#E9E2F0` | `#24303D` | `#EDE6D3` |
| `inverse-on-surface` | `#251B30` | `#EEF3F7` | `#13241F` |
| `control-active` | `#36B7AE` | `#00695F` | `#39B8AA` |
| `success` | `#46C28F` | `#156A44` | `#5CCB8D` |
| `warning` | `#F2B33D` | `#835300` | `#F2B33D` |
| `danger` | `#FF6369` | `#B02329` | `#FC7C6B` |
| `on-danger` | `#3D0509` | `#FFFFFF` | `#3D0702` |
| `level-1` | `#A59BB4` | `#4F5D6B` | `#B3AC98` |
| `level-2` | `#4FD08F` | `#146440` | `#62D694` |
| `level-3` | `#F7E34F` | `#665800` | `#F7E34F` |
| `level-4` | `#FF9A3D` | `#973B00` | `#FF9A3D` |
| `level-5` | `#FF737A` | `#B01F26` | `#FF9189` |
| `level-6` | `#D36FFF` | `#8B0F9E` | `#D98BFF` |
| `alert-surface` | `#251735` | `#182636` | `#133833` |
| `alert-text` | `#F8F2FC` | `#F2F7FB` | `#F4F1E6` |
| `alert-accent` | `#FC8C46` | `#FF9A3D` | `#FF9A3D` |
| `on-alert-accent` | `#1A0710` | `#1F0E00` | `#231000` |
| `graph-1` | `#E0676B` | `#C9474C` | `#E0676B` |
| `graph-2` | `#D4A857` | `#A97E22` | `#D4A857` |
| `graph-3` | `#A6D46A` | `#729D30` | `#A6D46A` |
| `graph-4` | `#5CC45F` | `#159B36` | `#5CC45F` |
| `graph-5` | `#55D0AE` | `#1E9C7D` | `#55D0AE` |
| `graph-6` | `#5AAEDB` | `#2A7FB0` | `#5AAEDB` |
| `graph-7` | `#7D74E6` | `#4A40C4` | `#7D74E6` |
| `graph-8` | `#A55DE0` | `#8737C3` | `#A55DE0` |
| `graph-9` | `#DB5DA7` | `#B83A84` | `#DB5DA7` |
| `graph-bg` | `#1E1E1E` | `#FAFAFA` | `#1E1E1E` |
| `graph-line` | `#FFFFFF` 13 % | `#000000` 16 % | `#FFFFFF` 13 % |
| `graph-text` | `#A0A0A0` | `#5C5C5C` | `#A0A0A0` |
| `graph-text-hi` | `#EDEDED` | `#111111` | `#EDEDED` |
| `graph-accent` | `#9B7BF7` | `#7A55E8` | `#9B7BF7` |
| `series-1` | `#4CD7F6` | `#007EC7` | `#4CD7F6` |
| `series-2` | `#B79CFF` | `#7C2BD9` | `#B79CFF` |
| `series-3` | `#FF79C6` | `#B61A7B` | `#FF79C6` |
| `series-4` | `#D4E157` | `#5C6B00` | `#D4E157` |
| `series-5` | `#4A6CFF` | `#1B2F90` | `#4A6CFF` |
| `series-6` | `#F1F1F1` | `#0F1720` | `#F1F1F1` |
| `voice-narrator` | `#C4B0FF` | `#4B2BB3` | `#C4B0FF` |
| `voice-inner` | `#7FD4FF` | `#005F8F` | `#7FD4FF` |
| `voice-character` | `#FFE08A` | `#935E00` | `#FFE08A` |
| `voice-npc` | `#5BBF66` | `#0E5A28` | `#5BBF66` |
| `voice-bard` | `#FF8FB8` | `#9C1F5E` | `#FF8FB8` |
| `voice-romance` | `#FF7F6E` | `#A3301F` | `#FF7F6E` |
| `near-careful` | `#C7A6FF` | `#6B35C9` | `#C7A6FF` |
| `near-may` | `#FF7CC4` | `#B0106F` | `#FF7CC4` |
| `near-ghost` | `#8FD3FF` | `#0B6290` | `#8FD3FF` |

#### Of each theme, in the palettes for colour blindness

| Token | Nebula, red-green | Nebula, blue-yellow | Aurora, red-green | Aurora, blue-yellow | Comet, red-green | Comet, blue-yellow |
|---|---|---|---|---|---|---|
| `success` | `#268AF5` | `#19EBBF` | `#065BB5` | `#0C4C38` | `#6DABDF` | `#45E7CE` |
| `warning` | `#FBC837` | `#FAA7DE` | `#7D4D05` | `#9F0F80` | `#FFD404` | `#FDC9F5` |
| `danger` | `#CA765F` | `#FE431E` | `#845144` | `#B12307` | `#D58F89` | `#F87962` |
| `level-1` | `#9D9C8E` | `#9D9C8E` | `#3F3E32` | `#423C31` | `#B8B9AA` | `#B8B9AA` |
| `level-2` | `#5E99FD` | `#19EBBF` | `#044CB6` | `#045B48` | `#4AB8FD` | `#1BEDC2` |
| `level-3` | `#FBF51B` | `#F2BCE3` | `#676004` | `#AB0C94` | `#B8B40B` | `#FCC6ED` |
| `level-4` | `#FEBB71` | `#FC809C` | `#5F4307` | `#642D39` | `#FECB74` | `#FF9CB2` |
| `level-5` | `#F67621` | `#FB6F49` | `#804839` | `#B9050E` | `#F4967D` | `#FF8A67` |
| `level-6` | `#CD7FCB` | `#D66DFF` | `#6F3473` | `#591173` | `#E091CC` | `#B59CFF` |
| `graph-1` | `#1E74AF` | `#279C94` | `#1870AA` | `#308877` | `#1E74AF` | `#279C94` |
| `graph-2` | `#ECA204` | `#D78CB0` | `#3A95B9` | `#D769A2` | `#ECA204` | `#D78CB0` |
| `graph-3` | `#D4651C` | `#D9353C` | `#D26707` | `#DB173D` | `#D4651C` | `#D9353C` |
| `graph-4` | `#1EE2D6` | `#F1BE27` | `#9E4454` | `#AF832B` | `#1EE2D6` | `#F1BE27` |
| `graph-5` | `#239382` | `#3367E6` | `#209890` | `#8685C9` | `#239382` | `#3367E6` |
| `graph-6` | `#5EA8F9` | `#38EB6E` | `#6178EF` | `#52721A` | `#5EA8F9` | `#38EB6E` |
| `graph-7` | `#9ED79C` | `#797120` | `#AD3A00` | `#79519A` | `#9ED79C` | `#797120` |
| `graph-8` | `#C2455E` | `#85C8F9` | `#EA4980` | `#AD5010` | `#C2455E` | `#85C8F9` |
| `graph-9` | `#E87DA7` | `#EE7924` | `#A72B7F` | `#0B9CC8` | `#E87DA7` | `#EE7924` |
| `near-careful` | `#95A4F6` | `#D9A0FF` | `#3D4FD0` | `#7A2BC0` | `#95A4F6` | `#D9A0FF` |
| `near-may` | `#F5B5CE` | `#FF6FA0` | `#8A0A5C` | `#B01250` | `#F5B5CE` | `#FF6FA0` |
| `near-ghost` | `#8FD3FF` | `#7FDCD6` | `#0B6290` | `#00696A` | `#8FD3FF` | `#7FDCD6` |

#### The same in every theme

| Token | standard | red-green | blue-yellow |
|---|---|---|---|
| `state-safe` | `#299159` | `#0D7FF2` | `#00908B` |
| `state-warning` | `#B07309` | `#A67B00` | `#D24DA6` |
| `state-danger` | `#E5473C` | `#D35B4E` | `#F43427` |
| `state-unknown` | `#6F819A` | `#828282` | `#828282` |
| `state-ward` | `#9474A3` | `#DB4B78` | `#9474A3` |
| `plate-hostile` | `#E8483C` | `#E8483C` | `#E8483C` |
| `plate-boss` | `#9D60F2` | `#C0599F` | `#9D60F2` |
| `plate-neutral` | `#FF9A3C` | `#E6E2D0` | `#FF9A3C` |
| `plate-tapped` | `#9E9E9E` | `#9E9E9E` | `#9E9E9E` |
| `plate-unknown` | `#6F819A` | `#828282` | `#828282` |
| `plate-cast` | `#6FA8FF` | `#6FA8FF` | `#6FA8FF` |
| `plate-cast-locked` | `#9E9E9E` | `#9E9E9E` | `#9E9E9E` |
| `plate-cast-cooling` | `#FFD84D` | `#D8B448` | `#FCE43C` |
| `plate-cast-unknown` | `#B79CFF` | `#A884CC` | `#B79CFF` |
| `plate-hostile-back` | `#2C0A06` | `#2C0A06` | `#2C0A06` |
| `plate-boss-back` | `#170A24` | `#170A24` | `#170A24` |
| `plate-neutral-back` | `#2A1706` | `#22211B` | `#2A1706` |
| `plate-other-back` | `#14171B` | `#14171B` | `#14171B` |
| `plate-level-1` | `#A59BB4` | `#9D9C8E` | `#9D9C8E` |
| `plate-level-2` | `#4FD08F` | `#5E99FD` | `#19EBBF` |
| `plate-level-3` | `#F7E34F` | `#FBF51B` | `#F2BCE3` |
| `plate-level-4` | `#FF9A3D` | `#FEBB71` | `#FC809C` |
| `plate-level-5` | `#FF737A` | `#F67621` | `#FB6F49` |
| `plate-level-6` | `#D36FFF` | `#CD7FCB` | `#D66DFF` |
| `plate-level-1-back` | `#2C2E37` | `#2A2E2F` | `#2A2E2F` |
| `plate-level-2-back` | `#19392F` | `#1C2D47` | `#0D3F3A` |
| `plate-level-3-back` | `#3E3E21` | `#3F4216` | `#3D3542` |
| `plate-level-4-back` | `#402E1D` | `#403528` | `#3F2832` |
| `plate-level-5-back` | `#40252A` | `#3E2617` | `#3F2420` |
| `plate-level-6-back` | `#362448` | `#35283C` | `#372448` |
| `call-flame` | `#DC5F00` | `#DC5F00` | `#DC5F00` |
| `call-wave` | `#0069F5` | `#7850FA` | `#0069F5` |
| `call-leaf` | `#009B00` | `#009B00` | `#009B00` |
| `call-bolt` | `#789100` | `#789100` | `#789100` |
| `call-bell` | `#787332` | `#787332` | `#787332` |
| `call-key` | `#C837EB` | `#C837EB` | `#C837EB` |
| `call-feather` | `#009696` | `#009696` | `#009B69` |
| `call-hammer` | `#786E64` | `#417891` | `#417891` |
| `call-tower` | `#C37364` | `#9B6450` | `#C37364` |
| `call-horn` | `#A55582` | `#A55582` | `#A55582` |
| `call-rose` | `#FF009B` | `#FF009B` | `#FF009B` |
| `call-snow` | `#0091D2` | `#0091D2` | `#0091D2` |
| `on-state` | `#0A0F14` | same | same |
| `plate-back` | `#0A0F14` 80 % | same | same |
| `plate-disc` | `#0A0F14` 92 % | same | same |
| `vital-mana` | `#3C86F6` | `#3C86F6` | `#3C86F6` |
| `vital-rage` | `#E8483C` | `#E8483C` | `#E8483C` |
| `vital-energy` | `#F5D13B` | `#F5D13B` | `#F5D13B` |
| `vital-experience` | `#B062E6` | `#A766B6` | `#B062E6` |
| `vital-shield` | `#DDE6EE` | `#DDE6EE` | `#DDE6EE` |
| `vital-back` | `#0A0F14` | `#0A0F14` | `#0A0F14` |
| `vital-mana-text` | `#94BCFA` | `#94BCFA` | `#94BCFA` |
| `vital-rage-text` | `#F29A94` | `#F29A94` | `#F29A94` |
| `vital-energy-text` | `#FAE693` | `#FAE693` | `#FAE693` |
| `health-self` | `#F5D13B` | same | same |
| `health-ally` | `#3C86F6` | same | same |
| `health-self-back` | `#1F1D06` | same | same |
| `health-ally-back` | `#06182C` | same | same |
| `health-edge` | `#7F7F7E` | same | same |
| `health-worth` | `#C6D2DC` | same | same |
| `health-absorb` | `#FFFFFF` | same | same |
| `health-trough` | `#1A2026` | same | same |
| `health-text` | `#FFFFFF` | same | same |
| `health-dead` | `#6B6B6B` | same | same |
| `class-warrior` | `#C69B6D` | `#C69B6D` | `#C69B6D` |
| `class-paladin` | `#F48CBA` | `#F48CBA` | `#F48CBA` |
| `class-hunter` | `#AAD372` | `#AAD372` | `#AAD372` |
| `class-rogue` | `#FFF468` | `#FFF468` | `#FFF468` |
| `class-priest` | `#B9C1CC` | `#D0D8E1` | `#B9C1CC` |
| `class-shaman` | `#0070DD` | `#0070DD` | `#0070DD` |
| `class-mage` | `#3FC7EB` | `#3FC7EB` | `#3FC7EB` |
| `class-warlock` | `#8788EE` | `#8788EE` | `#8788EE` |
| `class-druid` | `#FF7C0A` | `#FF7C0A` | `#FF7C0A` |
| `wound-none` | `#3FB950` | `#3C86F6` | `#3FB950` |
| `wound-light` | `#F5D13B` | `#F5D13B` | `#F5D13B` |
| `wound-serious` | `#FF9A3C` | `#F28A3A` | `#FF9A3C` |
| `wound-grave` | `#E8483C` | `#D8362C` | `#E8483C` |
| `harm-magic` | `#63C7FF` | `#63C7FF` | `#63C7FF` |
| `harm-curse` | `#A873F5` | `#A873F5` | `#A873F5` |
| `harm-poison` | `#3FBF5B` | `#3FBF5B` | `#3FBF5B` |
| `harm-disease` | `#F5D13B` | `#F5D13B` | `#F5D13B` |
| `loss-control` | `#F06BFF` | `#D8B8EA` | `#C566FF` |
| `loss-action` | `#FFA98A` | `#D89579` | `#E7AB9F` |
| `loss-move` | `#3FE8A0` | `#93F3AB` | `#2BF070` |
| `loss-none` | `#F2F6FA` | `#F2F6FA` | `#F2F6FA` |
| `loss-disc` | `#0F1520` | `#0F1520` | `#0F1520` |
| `guard-magic` | `#CDB8FF` | `#C39FF3` | `#CDB8FF` |
| `guard-full` | `#F2C14E` | `#F2C14E` | `#F2C14E` |
| `guard-return` | `#F2F6FA` | `#F2F6FA` | `#F2F6FA` |
| `mark-armour` | `#F2C14E` | same | same |
| `mark-magic` | `#6FB0FF` | same | same |
| `mark-less` | `#FF6F63` | same | same |
| `role-tank` | `#337AEB` | same | same |
| `role-healer` | `#2CA94B` | same | same |
| `role-damage` | `#DB3833` | same | same |
| `on-role` | `#FFFFFF` | same | same |
| `family-forge` | `#F4F4F4` | same | same |
| `family-noble` | `#3DBE4E` | same | same |
| `family-crystal` | `#2F7BE0` | same | same |
| `family-myth` | `#9B4FE0` | same | same |
| `family-ascension` | `#F58A1F` | same | same |
| `family-outline` | `#101418` | same | same |
| `cel-scrim` | `#02060A` | same | same |
| `cel-surface` | `#0B1518` | same | same |
| `cel-text` | `#F6F1E4` | same | same |
| `cel-text-2` | `#CFC6AE` | same | same |
| `cel-gold` | `#E8C46A` | same | same |
| `cel-flash` | `#FFFFFF` | same | same |
| `cel-legend-1` | `#FF7AD9` | same | same |
| `cel-legend-2` | `#7AD7FF` | same | same |
| `cel-legend-3` | `#9BFFB0` | same | same |
| `cel-legend-4` | `#FFE27A` | same | same |
| `cel-demote` | `#7D8A90` | same | same |
| `cel-spark` | `#FFD27A` | same | same |
| `cel-ember` | `#FF6A1A` | same | same |
| `cel-heat` | `#FF8A2A` | same | same |
| `cel-steam` | `#E8EEF0` | same | same |
| `cel-rune` | `#7FE3B4` | same | same |
| `cel-shard` | `#BFE3FF` | same | same |
| `cel-refract-1` | `#FF6B9A` | same | same |
| `cel-refract-2` | `#7CFFB2` | same | same |
| `cel-refract-3` | `#7AB8FF` | same | same |
| `cel-star` | `#FFF6D8` | same | same |
| `cel-dust` | `#C9C2B0` | same | same |

## Where the values come from

The five addons have one owner and are under GPL-3.0. Read on 2026-12-27, at the commits named in the [comparison](comparison.md).

| What | From |
|---|---|
| Nebula and Aurora: all but what is below | Accord, the same in the other addons |
| `control-active` of Nebula; `series`, `near`, `level-6`; every `state`, `plate`, `call`, `on-state` | Threatwarden |
| `voice` | Unspoken |
| `family`, `celebration` | Prestige |
| Comet | Threatwarden's *Warden*; notices, graph and levels start from Accord |
| `role` | the kit: colours like those of the game's own signs |

What changed in Nebula and Aurora, and why:

| Theme, palette | Token | Was | Is | Why |
|---|---|---|---|---|
| Nebula | `control-active` | `#2EC4A6` | `#36B7AE` | farther from `success` |
| Nebula | `level-6` | `#CC66FF` | `#D36FFF` | readable on a chosen row |
| Nebula, red-green | `level-6` | `#BE6DC7` | `#CD7FCB` | the same |
| Nebula, blue-yellow | `level-4`, `level-6` | `#FE6C8F`, `#D056F5` | `#FC809C`, `#D66DFF` | `level-4` was 4.1 from `level-5`; readable on a chosen row |
| Nebula, blue-yellow | `graph-2`, `graph-6`, `graph-8`, `graph-9` | `#E87DA7`, `#39EA6C`, `#83CAFB`, `#E67A2A` | `#D78CB0`, `#38EB6E`, `#85C8F9`, `#EE7924` | the closest two were 7.5 apart, now 10.3 |
| Aurora, blue-yellow | `graph-1`, `graph-2`, `graph-4`, `graph-9` | `#2A9887`, `#CF6BA1`, `#B48427`, `#3A95B9` | `#308877`, `#D769A2`, `#AF832B`, `#0B9CC8` | the closest two were 4.0 apart, now 10.3 |
| Aurora | `success` | `#176A46` | `#156A44` | K2.2: `control-active` was 9.6 from it, now 10.2 |
| Aurora | `graph-3`, `graph-4`, `graph-8` | `#6E9F2E`, `#2E9A35`, `#8037C2` | `#729D30`, `#159B36`, `#8737C3` | K2.2: the closest two were 8.8 apart, now 10.3 |
| Aurora | `series-3`, `series-5` | `#B5127B`, `#1A2F8F` | `#B61A7B`, `#1B2F90` | K2.2: with red-green they were 6.6 apart, now 7.3 |
| Aurora, blue-yellow | `success` | `#146350` | `#0C4C38` | K2.2: "on" and "it worked" were 2.6 apart, now 10.2 |

The colours over the enemies, the same in every theme, changed with K2.8:

| Token | Was: standard, red-green, blue-yellow | Is | Why |
|---|---|---|---|
| `plate-hostile` | `#D8402F`, `#D55E00`, `#E8392B` | `#E8483C` in all three | one red, and the level can be read on its ground |
| `plate-neutral` | `#E3B91C`, `#F0E442`, `#F2C94C` | `#FF9A3C`, `#E6E2D0`, `#FF9A3C` | far from your yellow |
| `vital-health` | `#2FB84C`, `#4BC76E`, `#2FB84C` | no more | a health says whose it is |

### The names of today

For the steps that change the addons (K4).

| Name in the kit | Names today |
|---|---|
| `level-1` to `level-5` | `quest-gray`, `quest-green`, `quest-yellow`, `quest-orange`, `quest-red`; `diff-grey`, `diff-green`, `diff-yellow`, `diff-orange`, `diff-red` |
| `level-1` to `level-4` | `prof-gray`, `prof-green`, `prof-yellow`, `prof-orange` |
| `level-6` | `diff-purple` |
| `alert-surface`, `alert-text`, `alert-accent`, `on-alert-accent` | `toast-surface`, `toast-text`, `toast-accent`, `toast-on-accent` |
| theme `comet` | `accord`, `warden`, `prestige`, `drago`: the addon changes the saved value once, or the player would find Nebula ([ADR 0002](adr/0002-one-look-for-the-whole-family.md), point 2) |
| palette `standard`, `red-green`, `blue-yellow` | `normal`, `rg`, `by`; `standard`, `redgreen`, `blueyellow` |
| `highContrast`, `effects`, `animations` | the choices of accessibility, *Neon effects*, *Animations* |
| `states` | the table `STATE` of opacities. The threat colours that one addon calls `STATE` are the group `state` |
| `series-1` to `series-6` | the older list `SERIES`, made of `accent`, `neon`, `success`, `warning` and others, is not used any more: a line of a chart must not look like an outcome |
| icons | the short names (`cross`, `gear`, `eye`) are not used any more: the name is Material's |
