# K2 — The look

**Goal:** themes, palettes, media, motion and keyboard, five copies today, come from one place.

**Exit criterion:** the gallery shows every common theme and palette in the game, and a test computes that every text can be read on every surface.

*State (2026-12-31): K2.1, K2.3 to K2.6 and K2.8 done. Seen in the game: the fonts and the bars over the real units on 2026-12-27, the walk through the look on 2026-12-28 (19 of 19). What is still to be seen is in K2.7. K2.2 done: the owner approved the page, and the accepted corrections of Aurora are in the data. The colours of a player's bars are decided too: those known from the game, the same in every theme; the one of health says whose it is, on a page the owner approved with K2.8 ([decision](../adr/0004-the-rules-of-the-look.md#the-colours-of-a-players-bars)).*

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
  - [x] Tests cover an animation stopped in the middle, begun twice, and switched off while it runs.
    `Tests/test_motion.lua`, on the mock client. Nothing was seen in the game: it is, with the gallery (K2.7).

### K2.6 — Escape and the keyboard
- Depends on: K1.4
- Scope: one press of Escape closes one thing, the topmost. Tab and Enter in a form. No protected call when a fight starts with something open, and the
  game keeps its keys.
- Proposed: Opus, high effort. Keyboard and combat are where the client punishes a mistake.
- Done when:
  - [x] Tests cover a menu over a dialog over a window, and a fight that starts with each of them open.
    `ns.Kit.Keys`, `Tests/test_keys.lua`, also with two copies of the kit. What is different in a fight is in [ADR 0007](../adr/0007-escape-and-the-keyboard.md#what-is-different-in-a-fight). Not seen in the game.

### K2.7 — The gallery in the game
- Depends on: K2.3 to K2.6, K1.8
- Scope: the gallery shows themes, palettes, texts, icons, shapes and motion, with a command that walks through them and a report that can be copied. It takes the place of
  the pilot in Prestige, which comes after the gate ([K4](K4-addons.md)).
  Added by the owner on 2026-12-27, who wants to see the new bars in the game first: the page of the bars has a command of its own (`/kitg plates`),
  and the gallery draws the same bars over the real units (`/kitg plates on` and `off`, off at every start), hung on the nameplates, with the game's own
  bar made transparent only while they are on. It is a trial of the look: nothing enters `UI/`.
- Proposed: Sonnet, high effort.
- Done when:
  - [ ] The owner ran it in the game, in less than ten minutes, with one character: every theme and palette, a change of scale, Escape, and a fight with a
    window open.
  - [ ] What differs from the approved page is corrected or accepted.
- Written and tried on the mock client: [the pages and the walk](../../Gallery/README.md#the-look) are in the gallery. Seen in the game on 2026-12-27: the fonts of the kit and the bars over the real units; on 2026-12-28 the walk, 19 of 19, with `kit-e397e21`. The boxes stay open until
  the owner says that a change of scale, Escape and a fight with a window open are right too.

### K2.8 — The bars of who is on the screen, and their signs
- Depends on: K2.3. It comes before StatusBar (K3.9); where it stands among the other steps of K2 is free
- Scope: the look of a health bar for yourself, a friend and an enemy, and the signs of what is happening to them, the same in every addon: bars, monitors, raid frames. Data, icons and **a page the owner approves**, as in K2.2.
  No component: they are StatusBar (K3.9) and, later, UnitFrame.
- The idea comes from the conventions of another game (League of Legends). Its drawings are not ours: every sign is drawn again by the tools of the kit, or is an icon it has.
- **Chosen by the owner on 2026-12-27:**
  - Yourself yellow, **in every palette**, friends blue, enemies red. This takes the place of the green of choice A for the health; rage, mana, energy, experience and shield stay. What says a special state is the border and the sign, not the colour of the bar.
  - Everybody has a square with the level, not a circle, that touches the bars at their left, with a thin edge of a neutral grey, the same for all three. There are marks along the health, and the bar of the resource touches it from
    below. An enemy of the game keeps the pill of the threat, left of the square.
  - On the bottom edge of the square there is a sign that says who it is: `person` for a player (not the controller, which stays "plays with a controller"), a full diamond of our own for every rare, elite or not (no more the eye), `star` for an elite, `skull` for every boss, also in a raid,
    nothing for a normal or an unknown one. Added later on 2026-12-27: a player flagged for PvP has `pvp`, a flag with a cut end, in place of `person` ([ADR 0004](../adr/0004-the-rules-of-the-look.md#the-bars-of-who-is-on-the-screen), point 19). That a rare elite and the boss of a raid have no sign of their own was chosen after the first drawing, and confirmed on the page, which said what is lost: a rare elite is harder than a plain rare. The disc at the left of the bar goes away, and the level leaves the line of the name.
  - The drawing of the bars, approved as it is, large and small, with these values:

    | | Yourself | A friend | An enemy |
    |---|---|---|---|
    | Health, and the number of the level | `#F5D13B` | `#3C86F6` | `#E8483C` |
    | Inside of the square | `#1F1D06` | `#06182C` | `#2C0A06` |

    Edge `#7F7F7E`, 1 point, around square and bars. Large: health 16, resource 5; small: 10 and 3. A dark line of 1 point (`vital-back`) between health and resource, because the two can have the same colour.
  - **The marks along the health are amounts of it: a short one every 200, a long one every 1,000.** Over a certain health the scale is larger, chosen from the amount, so a boss has marks too. This takes the place of the parts of the whole in the first drawing.
  - Neutral enemies, `plate-neutral`, are orange and no more yellow, because that yellow is too near yours: `#FF9A3C` in *standard* and *blue-yellow*, and ivory `#E6E2D0` in *red-green*, where the orange too is near the yellow.
  - A neutral enemy that is attacked, and in a fight with you, becomes red as an enemy: fill, number and inside of the square together.
  - The scales of the marks: 200 and 1,000 up to 10,000 of health, then ten times as much at each ten times: 2,000 and 10,000 up to 100,000, and so on. A long one is always five short ones, and there are never more than 9 long and 40 short.
    The owner had this table before them when they chose the text of the next line; they were not asked about it apart.
  - Over 10,000 of health there is what a long mark is worth, "10k", "100k", "1M", **under the square of the level**, with a ruler before it, heavier than the one of the icon font. Up to 10,000 there is nothing.
  - The square keeps the proportions of the drawing approved above: about 1.2 times the height of the two bars together, with the number **in its middle**. A sign can lie on its top edge (cannot die, can come back to life) and one on its bottom edge (who it is).
  - The signs of more and less armour and magic resistance are **above the square, with no ground and no border**. This takes the place of an earlier choice, the top edge of the bar.
  - Shield for armour, disc for magic resistance, shield with a disc for both. The full shape is more, always at the right; the shape with a cut across it is less, always at the left: a sign on the top edge has its place between them.
    A dark line of about 1 point around the marks, or they are lost on a light ground.
  - Magic shield: the square loses its corners and has lilac lines at them. Invulnerable: the square becomes a shield, with a gold edge. The edge of the bar takes the same colour. Cannot die: a gold shield with a heart. Can come back to life:
    two wings.
  - A sign of control lies across the **right end of the bar**, half inside and half outside, centred on its height and as large as the square of the level; the same size where there is no square.
  - The 15 signs, new drawings made for the kit: stunned (spiral), afraid (ghost), charmed (heart), asleep (two Z), changed into something (sheep), disoriented (looping arrow), under control of an unknown kind (chain); silenced (bubble with
    a slash), a school of magic locked (padlock), disarmed (broken sword), taunted (angry eyes); rooted (anchor), slowed (snail); immune to control (broken chain), coming back to life (person rising).
- **Proposed on the page, and approved with it:**
  - Short marks nearer than 4 points are not drawn, and in the small size there are only the long ones.
  - The red of a neutral enemy goes back to orange when the fight with it ends, and the grey of an enemy taken by others wins over the red.
  - The measures, read from that drawing, in points. The signs are in the colour of the bar, with the edge open around them.

    | | Large | Small |
    |---|---|---|
    | Health, resource, width | 16, 5, 150 | 10, 3, 120 |
    | Square | 28 | 20 |
    | Number of the level | 14 | 10 |
    | Sign on the bottom edge, on the top edge | 13, 14 | 10.5, 11 |
    | Marks above | 13 | 10.5 |

  - On the page of the signs the owner approved, but not asked about one by one; two of the colours are corrected in this step, because they were too near others:
    - The colour of a sign says its group, on a dark disc `#0F1520`; the shape says which sign.

      | Group | Standard | Red-green | Blue-yellow |
      |---|---|---|---|
      | The character is not controlled | `#F06BFF` | `#D8B8EA` | `#C566FF` |
      | Something cannot be used | `#FFA98A` | `#D89579` | `#E7AB9F` |
      | It cannot move well | `#3FE8A0` | `#93F3AB` | `#2BF070` |
      | Good for it | `#F2F6FA` | `#F2F6FA` | `#F2F6FA` |

    - A ring around the sign empties with the time left. The percentage beside an enemy starts 18 points after the bar, also with no sign, so that it does not jump.
    - In a monitor the sign has its own column, left of the name. In a raid frame it is inside, at the right: half outside it would cover the next one.
  - A sign is told by its shape, never by its colour alone.
- **Changed by the owner on 2026-12-27, after the first look in the game** ([ADR 0004](../adr/0004-the-rules-of-the-look.md#the-bars-of-who-is-on-the-screen), points 20 and 21):
  - Short and long marks on everybody, also where the health is hidden. Up to 100 of health a short one every 20.
  - What the smallest mark drawn is worth is always written under the square, short: "20", "200", "2k", "20k", "200k", "2m". This takes the place of writing it over 10,000 only.
  - A line of numbers under your bar and your target's: health now and in all, resource now in its colour made lighter.
  - From 101 to 200 of health no mark, so no ruler and no number: chosen, not a fault.
  - *Proposed, not approved:* in the small size short marks up to 1,000; marks 3 points apart at least; the line of numbers goes away first; the worth beside the line. The page of the bars shows them as choices 9 to 11.
- **To solve in the step:**
  - One icon has one meaning ([icons](../look.md#icons)). `star` is a favourite: the rule names what it
    means on a bar, and `visibility` loses "a rare one was seen". `person` and `skull` already mean what they say there. `crown`, a record, and `dragon`, a raid, are not used on the bars.
  - The diamond of the rare enemy is a new drawing of `tools/own_glyphs.py` with its own name (`rare`, for example) and meaning, so `diamond` stays as it is: a polygon on the grid of 24, (6.4, 3.2) (17.6, 3.2) (22, 9.6) (12, 21.6) (2, 9.6).
  - One red for enemies. On its dark ground the number of the level has a contrast of 4.7 with `#E8483C`, and 4.1 with today's `plate-hostile`, under the 4.5 of a text.
  - The new `plate-neutral` is measured by a test, in the three palettes, from yourself, friends, enemies, the other bars over the enemies, the colours of a cast and the pill of the threat beside it. Its inside of the square is
    approved with the page: `#2A1706` with the orange, `#22211B` with the ivory.
  - The colours of health are a group of their own, with a rule of their own: the resource under them can be the same. What becomes of `vital-health` is decided here, with [ADR 0004](../adr/0004-the-rules-of-the-look.md#the-colours-of-a-players-bars).
  - Who works out the relation: the kit, or the addon that gives it to the bar. The bars of the game (`CompactUnitFrame.lua`) say red when you are on the threat list of the unit (`UnitDetailedThreatSituation`), an answer that can be secret. Then
    `UnitAffectingCombat` of both is left, less exact: an enemy that fights somebody else while you are in another fight is red too.
  - With every sign it is much higher than a bar with its name today, about 25 points: enemies near each other can cover each other. Say what goes away first.
  - The lilac proposed for the edge of a magic shield (`#CDB8FF`) is too near the first group in *red-green* (4.4): another one.
  - "Coming back to life" and "can come back to life" must not look alike: both have something that goes up.
  - A sign of control covers the last 12 points of the bar, 6 to 8 % of it. Say how a bar almost full is still read.
  - The greatest health can be secret. **In the game it is secret for every other unit, players too** (V3, 2026-12-27): only yourself, and perhaps your
    pet and your group, keep the short marks. When it can be read, a mark is at its part of the width. When not, a way read in the documentation: for each mark a bar that is not seen, with the secret as its greatest value (`SetMinMaxValues`), and the
    mark anchored to the end of its fill. To try in the game: whether it works, and what so many bars cost. The scale cannot be chosen by reading it either: from the level and the
    class of the unit, which is a guess, or with a hidden bar that is full only over the limit.
  - The worth of a long mark is a text the player reads: it comes from the translations, not from the bar. Centred on the square, under the sign of who it is; symbol 14 and text 12, in the small size 12 and 10,
    the smallest text of the rules; `#C6D2DC` with a dark line around, as the marks above. It takes about 15 points more below the bar.
  - The ruler is a new drawing of `tools/own_glyphs.py` with its own name (`ruler`, for example) and meaning, what a long mark of a bar is worth. The shape is approved with the page: on the grid of 24 a full rectangle (1, 5.5) to (23, 18.5) with
    corners of 2, and three cuts 2.2 wide from its top, at x 6.5, 12 and 17.5, that go down 5.5, 8 and 5.5; a dark line of 1 point around it.
- **What the game allows is not known.** Read in its documentation, not tried: the kind of a control is always secret, and the auras, the armour and the resistances of others can be secret. First of all, a short check in the game,
  with one character: what can be read, whether a neutral animal turns red when attacked and orange again after, and whether a texture takes a path made with a secret value, which would show the right sign without anybody reading it. If it does, the colour is in the file, one file for each sign and palette, because it cannot depend
  on a secret value. What cannot be told gets one sign, the chain, with the icon of the spell and the time if the game draws them. The game may also give one kind for changed, asleep and disoriented.
- Proposed: Opus, high effort. It is design, and many colours are near each other.
- Done when:
  - [ ] The check in the game is done and its answers are in [the facts of the client](../client-facts.md).
    On 2026-12-27 the owner found the marks of a hidden health right in the game, as a whole, and asked for what lies over a bar to be centred on it; then they found the names centred as wanted. The times are measured and the game took the numbers. Still to see: a control and an enemy player.
  - [x] Every colour keeps the rules of [ADR 0004](../adr/0004-the-rules-of-the-look.md) in each palette, beside the threat, the bars over the enemies and the resources.
  - [x] The owner approved the page, also at the real size.
    On 2026-12-27 they approved it as a whole, with the seven recommended choices: the inside of the square of a neutral enemy dark in its own colour; four signs for who it is; the magic shield lilac, more violet in *red-green*; a person rising for "coming back
    to life" and two wings for "can come back to life"; with no room, the worth of a mark goes away first, then the short marks, armour and resistance, the resource; the shape of the ruler; and the small rules: short marks not nearer than 4 points, the red of
    a neutral one that goes back to orange, the number of the level 10 in the small size and the worth of a mark 12 and 10, the place of the percentage, the control the game puts first.

### K2.R — Release
- Depends on: K2.7, K2.8
- Not a release of its own: the owner chose one for K1 to K3, `v1.0.0` (2027-01-01). Its conditions are in [K3.R](K3-widgets.md#k3r--release).
- Done when:
  - [x] The owner chose the release it goes out with.
