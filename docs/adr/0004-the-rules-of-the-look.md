# 0004. The rules of the look

- Status: Accepted. Points marked **(K2.2)** were proposals: the owner accepted them on the page of K2.2 on 2026-12-27, with the corrections of Aurora ([K2.2](../roadmap/K2-look.md)). One part is still [proposed](#the-colours-of-a-players-bars-proposed): the colours of a player's bars
- Date: 2026-12-27

## Context

Five addons describe their look in five documents that disagree on fourteen points
([comparison](../comparison/theme-and-media.md#5-contradictions-between-the-five-specs-owner-to-settle)). The third theme, Comet, starts from *Warden*, which has no colours for what only Accord shows. Two tools checked the
blue-yellow colours with a wrong matrix, so some of them are too close. [ADR 0002](0002-one-look-for-the-whole-family.md) wants one look, and a new theme that is only data.

## Decision

### How the look is written

1. **One Lua file of data**, [UI/ThemeData.lua](../../UI/ThemeData.lua): colours, contrast and distance to reach, states, sizes, shapes, fonts, choices. The page of K2.2 and the theme engine both read it. What each thing is for is in
   [the rules of the look](../look.md).
2. **A theme is one table.** A missing token is refused with the names of the theme, the palette and the token, and so is a token that does not exist.
3. **Colours known by their value, or drawn over the game, are the same in every theme**: threat, enemy bars, calls, roles, families of badges, celebration. A theme cannot change them. This keeps the choice of Threatwarden and Prestige.
4. **Quests, recipes and enemies share one scale**, `level-1` to `level-6`: they say the same thing, from "nothing for you" to "too hard". There were three groups with nearly the same colours.
5. **What may lie on what is a list**, with the contrast of each pair. A pair that is not there is not allowed, so a component cannot choose one nobody measured.
6. **Nothing is made for the first 46 components only.** Tokens are named by role and never by a component; groups, states, sizes and icons are open lists. Every group keeps the same five rules
   ([a new group](../look.md#a-new-group-of-colours)), written in the data and not in a test, so a new one needs no code. A component brings its own measures.
7. **Room for extra themes.** A theme may be `extra`, and may set `shape`, `frame`, `font` and `ambient`, what moves behind a window, besides its colours ([what each one changes](../look.md#extra-themes)). The three of the family set none: the defaults are what they
   look like. Sizes, spaces, states and icons are never of a theme, or each theme would need its own check of every window. Nothing is built or taken from another addon now.

### One answer to each contradiction

| Topic | Answer | Why |
|---|---|---|
| Contrast of a muted text | 4.5 on every surface | the three themes reach it |
| Colours of outcomes on `surface-3` and `raised` | 4.5 | they are texts there too |
| Smallest text | 12, and 10 in the size `sm`; never drawn under 10 (K2.2) | 9 and 10 in a large window are hard to read |
| What is disabled | 55 %, in `text-1` on a ground at 12 % (K2.2) | at 38 % a text of Aurora has a contrast near 2; now it is 3 or more everywhere |
| Layer of what is pressed | 10 % | four of five addons |
| Shape of fields, selects, choice chips, menus | square; buttons round (K2.2) | the owner's choice for Accord |
| What "on" looks like | teal `control-active` in every control and theme; the player does not choose (K2.2) | "on" must not look like a button, nor change from one addon to another |
| Value of `control-active` | Nebula takes `#36B7AE`, of Threatwarden | the other was too close to `ok`. Aurora keeps its own |
| Third theme, and the default | Comet; Nebula is the default | ADR 0002 |
| Palettes and accessibility | `standard`, `red-green`, `blue-yellow`; high contrast, effects and animations are choices apart | words the player understands, and any mix is possible |
| Where the look is kept | for the whole account; places of the windows for each character | the eyes are of the player, not of the character |
| Scale of the interface | 80 to 150 %, by 10; size of the text 100, 115, 130 % | the widest of the ranges, so nobody loses a value |
| Icons | Material Symbols; own drawings in the same style for what it lacks | ADR 0002 |
| Area to click | 32 points; 24 in `sm`, 20 for a row of a compact list | compact windows cannot give 32 to each row |

And two more that the comparison left open: a window made smaller by a small screen goes back to the player's size (K2.2); `STATE` is the name of the opacities, and the threat is the group `state`.

### The least distances

How far apart two colours must be, as CIEDE2000: with normal eyes, and in a palette also with the eyes it is for, simulated with the matrices of Machado, Oliveira and Fernandes (2009). 10 is "clearly different". Under it, the thing always has another
sign beside its colour. This table and the data file must say the same: **a minimum is never lowered in the file alone**, and a test compares the two.

| Colours | At least | Exceptions |
|---|---|---|
| `ok` to `err` | 10 | none |
| `accent` from `warn`, `err` | 10 | none |
| `accent-text` from `warn` | 9 | none |
| `control-active` from `ok` | 10 | none |
| `control-active` from `state-safe` | 10 | none |
| `level-1` to `level-6` | 7 | none |
| `graph-1` to `graph-9` | 10 | none |
| `series-1` to `series-6`, normal eyes | 10 | none |
| `series-1` to `series-6` | 7 | none |
| `voice-narrator` to `voice-romance`, normal eyes | 10 | none |
| `near-careful` to `near-ghost` | 7 | none |
| `near-careful` to `near-may` from `state-warning`, `state-danger` | 7 | none |
| `near-careful` from `level-6` | 7 | none |
| `state-safe` to `state-danger` | 7 | none |
| `plate-hostile` to `plate-unknown` | 7 | none |
| `plate-cast` to `plate-cast-unknown` | 7 | none |
| `plate-cast-cooling` from `plate-neutral` | 7 | none |
| `call-flame` to `call-snow`, normal eyes | 10 | none |
| `role-tank` to `role-damage`, normal eyes | 10 | none |
| `family-forge` to `family-ascension`, normal eyes | 10 | none |

Why the smaller numbers:

- **7, not 10**: a scale of six steps, or a group that lies on the narrow band of lightness a text can have, does not fit in 10 for colour-blind eyes. These always have a number, a shape or a word beside. The six lines of a chart keep 10 with normal eyes, and only there go down to 7.
- **9** for `accent-text` from `warn`: in Nebula a link and a warning are both orange and the owner wants to keep the theme. A warning always has its triangle.
- **Aurora has no exception any more.** It was kept as it is in use, and these pairs were already too close before the kit: `control-active` and `ok` (9.6, and 2.6 for a tritanope, who sees teal and green as one),
  two greens of the graph (8.8), two lines of a chart for a protanope (6.6). On the page of K2.2 the owner accepted the small changes that end them: `ok` `#156A44`; `graph-3` `#729D30`, `graph-4` `#159B36`, `graph-8` `#8737C3`;
  `series-3` `#B61A7B`, `series-5` `#1B2F90`; and, in blue-yellow, a darker `ok` `#0C4C38`. The values before are in [the rules](../look.md#where-the-values-come-from).

### Comet

8. The surfaces turn from blue-green to green, and each is at least 1.115 from the next, as in the older green theme and more than in *Warden*.
9. `accent-text`, and some outcomes of the palettes, move until no accent looks like a warning or an error, and "on" does not look like "it worked".
10. The groups it lacked take the values of the dark themes, measured on its own surfaces. The values of *Warden* stay written [beside those of Comet](../look.md#comet-beside-warden).

### The colours of a player's bars (proposed)

**Not accepted yet: these colours are not in the data file.** The page of K2.2 shows them beside the other way, and the owner chooses.

Health, resource (mana, rage, energy), experience and shield have no colour in the rules, and the page borrowed those of outcomes and of chart lines. The proposal is one group, `vital`, the same in every theme because
these bars are known by their colour, with its own dark trough, `vital-back`, in every theme.

| Token | standard | red-green | blue-yellow |
|---|---|---|---|
| `vital-health` | `#2FB84C` | `#4BC76E` | same |
| `vital-mana` | `#3C86F6` | same | same |
| `vital-rage` | `#E8483C` | same | same |
| `vital-energy` | `#F5D13B` | same | same |
| `vital-experience` | `#B062E6` | `#A766B6` | same |
| `vital-shield` | `#DDE6EE` | same | same |
| `vital-back` | `#0A0F14` | same | same |

What was read, not seen in the game, on 2026-12-27:

- The game (WoW Forever 1.60.1, build 71619, [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), `PowerBarColorUtil.lua`) has mana `0 0 1`, rage `1 0 0`, energy `1 1 0`. For health and experience the files that were read
  give no number: a picture, or a colour they only name. Green for health and purple for experience are what the game is known for, not checked.
- None of the addons of the owner draws a bar of the player today.

Why not the numbers of the game: its blue has a contrast of 2.2 on the trough, under 3. Why a dark trough also in Aurora: on its `surface-3` the yellow of energy would be at 1.2 and a light shield at 1.0. The game, the bars over
the enemies and the alerts have a dark ground too.

The rules it would have: each colour on `vital-back` at 3 at least, as a bar; the six at 10 at least from each other, in each palette with the eyes it is for. A test checks these colours as if they were in the data file.
A bar still says what it is with its place and its number, never with its colour alone.

The other way, without new colours: health `ok`, mana `series-1`, rage `err`, energy `warn`, experience `accent`, shield `series-2`, on the trough of every other bar. The colours would change with the theme and the palette.

### What an addon gives

11. The names of `ns.KitSettings` are fixed in [the rules of the look](../look.md#what-an-addon-gives-kitsettings). It gives no colour, font or icon.

## Alternatives considered

- **Themes in JSON, turned into Lua by a tool.** Easier to read for the page, but one more step that can be forgotten. The page reads Lua through the same library as the tests.
- **A colour computed from a few base ones.** A theme would be shorter, but a computed colour can fail a measure, and nobody chose it.
- **A group of colours in the files of its family.** An addon would load only what it uses, but a theme would be in pieces, and nobody would notice one that is missing.
- **Keeping Aurora as it was, with its exceptions.** It is in use and approved, so only what the wrong matrix hid was corrected at first; the owner then accepted the rest on the page.

## Consequences

- A new theme, or a new value, is measured before anybody looks at it. A look that measures well can still be ugly: that is what K2.2 is for.
- A group of colours that a later component needs is added with a value in each theme and palette; the test names what is missing.
- The extra themes *Polestar* and *OneForAll* of K5 need no change to the form of the data; *Finland*, added later, has the field it needs, `ambient`, for what moves behind a window ([K5.2](../roadmap/K5-more.md)). The engine (K2.3) and the window (K3) have to read `shape`, `frame`, `font` and `ambient` from the start, also if the three themes set none.
- Groups of all the families stay in one file, so an addon also loads colours it does not use. The whole file takes
  about 120 KB for each addon, measured with Lua 5.1 on the computer, and 97 without `contrast` and `distance`, which the engine can let go after loading. K2.3 measures it in the game.
- Threatwarden, Prestige and FDCP change more than the others: square fields, teal for "on", other sizes. [The names of today](../look.md#the-names-of-today) help the steps of K4.
- Nothing here was seen in the game. How the colours look on the real screen, and how the fonts read at 10 and 12 points, is seen with the gallery.
