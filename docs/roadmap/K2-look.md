# K2 — The look

**Goal:** themes, palettes, media, motion and keyboard, five copies today, come from one place.

**Exit criterion:** the gallery shows every common theme and palette in the game, and a test computes that every text can be read on every surface.

*State (2026-12-27): K2.1 and K2.4 done. K2.2 done: the owner approved the page, and the accepted corrections of Aurora are in the data. The colours of a player's bars are decided too: those known from the game, the same in every theme ([decision](../adr/0004-the-rules-of-the-look.md#the-colours-of-a-players-bars)).*

### K2.1 — The rules of the look
- Depends on: K1.1, the [comparison](../comparison.md). It starts from the interface Accord has today; the new mockups of Accord stay out (the owner, 2026-12-27)
- Scope: one page with the tokens and what each is for; the three themes of the family, Nebula, Aurora and Comet, which starts from the values of *Warden*
  ([ADR 0002](../adr/0002-one-look-for-the-whole-family.md)); the palettes *standard*, *red-green* and
  *blue-yellow*, and high contrast; every group of colours the addons use today; the states and the three sizes ([ADR 0003](../adr/0003-how-a-component-is-described.md)); spaces and shapes; the
  fonts and their scale; the list of the icons, one meaning each; the contrast to reach. The
  values in one Lua data file, which the page of K2.2 and the theme engine both read. The exact names of `ns.KitSettings`.
- Proposed: Opus, high effort. This is the design everything else follows.
- Done when:
  - [x] An ADR and the page of the rules are written, and each contradiction between the five specifications of today has one answer.
    [ADR 0004](../adr/0004-the-rules-of-the-look.md), [the rules](../look.md).
  - [x] The surfaces of Comet are greener than those of *Warden*, and its colours are measured again; the page of K2.2 shows both side by side.
    The surfaces are greener and everything is measured; the values of both are [side by side](../look.md#comet-beside-warden). The page of K2.2 draws both.
  - [x] The data file has every token in every theme and palette, checked by a test. A fourth theme, made up for the test, is added with a table and nothing else.
  - [x] A test computes the contrast of every permitted pair of text and surface, in every theme and palette, and the distance of the colours for colour
    blindness with the published matrices.

### K2.2 — The page the owner approves
- Depends on: K2.1
- Scope: a page to open in the browser, **drawn from the data file** and not by hand: every theme, every palette, every component of the [first version](../catalogue.md) in
  every variant, state and size, with short and long texts, in the fonts of the kit. The players of three addons have probably never seen those fonts
  ([comparison](../comparison.md#defects-of-today), 1), so the page also shows the font of the game beside them.
- Proposed: Opus, high effort. The owner decides on it, and the widgets are built to look like it.
- Done when:
  - [x] Each widget of [K3](K3-widgets.md) is there in every state, in every theme and palette.
    `python -X utf8 tools/look_page.py` writes `build/look.html`, and a test compares it with the catalogue. The font of the game is not in it: it is Blizzard's, and it is seen beside
    the others in the gallery (K2.7).
  - [x] The owner approved it. What was approved is written, with the date. **No widget is written before.**
    On 2026-12-27 the owner approved the page as a whole, with its five recommended choices: fields, selects, choice chips and menus square, buttons round; `control-active` for all that is on; least text 12, and 10
    in `sm`, with a disabled text at 55 %; a window goes back to the size of the player; the corrections of Aurora in [ADR 0004](../adr/0004-the-rules-of-the-look.md), now written
    in `UI/ThemeData.lua`.

### K2.3 — The theme engine
- Depends on: K2.2, K1.4
- Scope: the ground and the services of [ADR 0006](../adr/0006-how-the-code-is-built.md) it needs: access to the client, settings, signals, classes. `ns.Kit.Theme`: reading the settings, painting, change of theme or palette while the windows are open, glow, lines of one real pixel, text sizes. Fonts
  through K2.4; a title with a letter Orbitron does not have is written in `text-strong` ([media](../../Media/README.md#to-know-before-using-them)). A theme may set `shape`, `frame`, `font` and what moves behind a window ([K5.2](K5-more.md)): the engine reads them from the start, also if the three themes set none.
- Proposed: Opus, high effort. It is the piece with most users, and its cost at each change is felt in the game.
- Done when:
  - [x] After a change of theme no object keeps an old colour, and the time for 2,000 objects is measured.
    `Tests/test_theme.lua`: after each of sixteen changes, a scene painted in every way there is looks like one painted new in that look. For 2,000 objects the kit takes from 1.5 to 3 ms, with Lua 5.1 on the
    computer and stand-ins for the objects: the time of the game to paint them is not in it, and is looked at with the gallery (K2.7).
  - [x] A new theme is a table of data: no line of code changes. One with a missing token is refused with the name of the token.
    The test adds one that also sets `shape`, `frame`, `font` and `ambient`.
  - [x] The memory of one copy is measured and written in [ADR 0001](../adr/0001-how-the-kit-reaches-an-addon.md).
    About 225 KB, measured in the same way.

### K2.4 — Media
- Depends on: K2.1
- Scope: fonts, icons and shapes with the tools that make them, and the fonts of other alphabets as a part that an addon may leave out.
- Proposed: Sonnet, high effort. The tools exist in the addons.
- Done when:
  - [x] Each file has source, author and licence in `Media/README.md`, and the tools make it again with the same bytes.
    [The media](../../Media/README.md); `Tests/test_media.py` and `test_media_alphabets.py` make them again from the pinned sources.
  - [x] A font that does not load falls back to one of the game, with a line in the report and no error.
    `ns.Kit.Media`, tried with stand-ins for the frames. Not seen in the game: it is, with the gallery (K2.7).
  - [x] An icon has one name, the same in every addon.
    The names are those of [the rules](../look.md#icons), and a test compares the page, the tool and `UI/IconData.lua`.

### K2.5 — Motion
- Depends on: K2.3
- Scope: fade, rise, slide, press, pulse, rotate. All off with the setting *animations*. A panel opened twice in a row stays in its place.
  Room for slow movements behind a window, named by a theme as data, off in a fight and when the window is closed: none is made now ([K5.2](K5-more.md)).
- Proposed: Sonnet, medium effort. A small file.
- Done when:
  - [ ] Tests cover an animation stopped in the middle, begun twice, and switched off while it runs.

### K2.6 — Escape and the keyboard
- Depends on: K1.4
- Scope: one press of Escape closes one thing, the topmost. Tab and Enter in a form. No protected call when a fight starts with something open, and the
  game keeps its keys.
- Proposed: Opus, high effort. Keyboard and combat are where the client punishes a mistake.
- Done when:
  - [ ] Tests cover a menu over a dialog over a window, and a fight that starts with each of them open.

### K2.7 — The gallery in the game
- Depends on: K2.3 to K2.6, K1.8
- Scope: the gallery shows themes, palettes, texts, icons, shapes and motion, with a command that walks through them and a report that can be copied. It takes the place of
  the pilot in Prestige, which comes after the gate ([K4](K4-addons.md)).
- Proposed: Sonnet, high effort.
- Done when:
  - [ ] The owner ran it in the game, in less than ten minutes, with one character: every theme and palette, a change of scale, Escape, and a fight with a
    window open.
  - [ ] What differs from the approved page is corrected or accepted.

### K2.R — Release
- Depends on: K2.7
- Scope: `v0.2.0`, after the owner's yes.
- Done when:
  - [ ] The owner said yes, and the gallery works with the tag.
