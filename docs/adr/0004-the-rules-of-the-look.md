# 0004. The rules of the look

- Status: Accepted. Points marked **(K2.2)** were proposals: the owner accepted them on the page of K2.2 on 2026-12-27, with the corrections of Aurora ([K2.2](../roadmap/K2-look.md)). The [colours of a player's bars](#the-colours-of-a-players-bars) and [the bars of who is on the screen](#the-bars-of-who-is-on-the-screen) were chosen on the same day
- Date: 2026-12-27
- Changed on 2027-01-01 by the owner, in two points: [the colour of what is on](#the-colour-of-what-is-on) may be chosen by the player, and an addon may ask [wider limits for the scale](#the-scale-of-the-windows) ([K3.34](../roadmap/K3-widgets.md#k334--wider-windows-and-the-colour-of-what-is-on))

*Names since K3.12 ([the table](../components.md)): the tokens `ok`, `warn` and `err` are `success`, `warning` and `danger`. The table of the least distances, which a test reads, has the new names; the text keeps those of its day.*

## Context

Five addons describe their look in five documents that disagree on fourteen points
([comparison](../comparison/theme-and-media.md#5-contradictions-between-the-five-specs-owner-to-settle)). The third theme, Comet, starts from *Warden*, which has no colours for what only Accord shows. Two tools checked the
blue-yellow colours with a wrong matrix, so some of them are too close. [ADR 0002](0002-one-look-for-the-whole-family.md) wants one look, and a new theme that is only data.

## Decision

### How the look is written

1. **One Lua file of data**, [UI/ThemeData.lua](../../UI/ThemeData.lua): colours, contrast and distance to reach, states, sizes, shapes, fonts, choices. The page of K2.2 and the theme engine both read it. What each thing is for is in
   [the rules of the look](../look.md).
2. **A theme is one table.** A missing token is refused with the names of the theme, the palette and the token, and so is a token that does not exist.
3. **Colours known by their value, or drawn over the game, are the same in every theme**: threat, enemy bars, calls, roles, the bars of a player, families of badges, celebration. A theme cannot change them. This keeps the choice of Threatwarden and Prestige.
4. **Quests, recipes and enemies share one scale**, `level-1` to `level-6`: they say the same thing, from "nothing for you" to "too hard". There were three groups with nearly the same colours.
5. **What may lie on what is a list**, with the contrast of each pair. A pair that is not there is not allowed, so a component cannot choose one nobody measured.
6. **Nothing is made for the first 55 components only.** Tokens are named by role and never by a component; groups, states, sizes and icons are open lists. Every group keeps the same five rules
   ([a new group](../look.md#a-new-group-of-colours)), written in the data and not in a test, so a new one needs no code. A component brings its own measures.
7. **Room for extra themes.** A theme may be `extra`, and may set `shape`, `frame`, `font` and `ambient`, what moves behind a window, besides its colours ([what each one changes](../look.md#extra-themes)). The three of the family set none: the defaults are what they
   look like. Sizes, spaces, states and icons are never of a theme, or each theme would need its own check of every window. Nothing is built or taken from another addon now.

### One answer to each contradiction

| Topic | Answer | Why |
|---|---|---|
| Contrast of a muted text | 4.5 on every surface | the three themes reach it |
| Colours of outcomes on `surface-3` and `raised` | 4.5 | they are texts there too |
| Smallest text | 12, and 10 in the size `sm`; never drawn under 10 (K2.2), from a scale of 80 % up (*proposed*, [K3.34](#the-scale-of-the-windows)) | 9 and 10 in a large window are hard to read |
| What is disabled | 55 %, in `text-1` on a ground at 12 % (K2.2) | at 38 % a text of Aurora has a contrast near 2; now it is 3 or more everywhere |
| Layer of what is pressed | 10 % | four of five addons |
| Shape of fields, selects, choice chips, menus | square; buttons round (K2.2) | the owner's choice for Accord |
| What "on" looks like | teal `control-active` in every control and theme; since 2027-01-01 [the player may choose the colour of the theme](#the-colour-of-what-is-on), in every addon (the owner; K2.2 had no choice) | "on" must not look like a button, nor change from one addon to another: teal is the first value |
| Value of `control-active` | Nebula takes `#36B7AE`, of Threatwarden | the other was too close to `ok`. Aurora keeps its own |
| Third theme, and the default | Comet; Nebula is the default | ADR 0002 |
| Palettes and accessibility | `standard`, `red-green`, `blue-yellow`; high contrast, effects and animations are choices apart | words the player understands, and any mix is possible |
| Where the look is kept | for the whole account; places of the windows for each character | the eyes are of the player, not of the character |
| Scale of the interface | 80 to 150 %, by 10; size of the text 100, 115, 130 %. Since 2027-01-01 [an addon may ask others](#the-scale-of-the-windows), from 50 to 200 % | the widest of the ranges, so nobody loses a value |
| Icons | Material Symbols; own drawings in the same style for what it lacks | ADR 0002 |
| Area to click | 32 points; 24 in `sm`, 20 for a row of a compact list | compact windows cannot give 32 to each row |

And two more that the comparison left open: a window made smaller by a small screen goes back to the player's size (K2.2); `STATE` is the name of the opacities, and the threat is the group `state`.

### The least distances

How far apart two colours must be, as CIEDE2000: with normal eyes, and in a palette also with the eyes it is for, simulated with the matrices of Machado, Oliveira and Fernandes (2009). 10 is "clearly different". Under it, the thing always has another
sign beside its colour. This table and the data file must say the same: **a minimum is never lowered in the file alone**, and a test compares the two.

| Colours | At least | Exceptions |
|---|---|---|
| `success` to `danger` | 10 | none |
| `accent` from `warning`, `danger` | 10 | none |
| `accent-text` from `warning` | 9 | none |
| `control-active` from `success` | 10 | with `theme`: Aurora red-green 1.7 |
| `control-active` from `state-safe` | 10 | none |
| `level-1` to `level-6` | 7 | none |
| `graph-1` to `graph-9` | 10 | none |
| `series-1` to `series-6`, normal eyes | 10 | none |
| `series-1` to `series-6` | 7 | none |
| `voice-narrator` to `voice-romance`, normal eyes | 10 | none |
| `near-careful` to `near-ghost` | 7 | none |
| `near-careful` to `near-may` from `state-warning`, `state-danger` | 7 | none |
| `near-careful` from `level-6` | 7 | none |
| `state-safe` to `state-ward` | 7 | none |
| `health-self` to `plate-neutral` | 10 | none |
| `health-self` to `plate-unknown` | 7 | none |
| `plate-neutral` from `plate-cast`, `plate-cast-cooling`, `plate-cast-locked`, `plate-cast-unknown`, `state-safe`, `state-warning`, `state-danger`, `state-unknown`, `state-ward` | 10 | none |
| `plate-hostile` from `plate-cast`, `plate-cast-cooling`, `plate-cast-locked`, `plate-cast-unknown` | 10 | none |
| `plate-boss` from `plate-cast`, `plate-cast-cooling`, `plate-cast-locked`, `plate-cast-unknown` | 7 | none |
| `plate-cast` to `plate-cast-unknown` | 7 | none |
| `plate-level-1` to `plate-level-6` | 7 | none |
| `plate-level-1` to `plate-level-6` from `plate-unknown` | 7 | none |
| `call-flame` to `call-snow`, normal eyes | 10 | none |
| `role-tank` to `role-damage`, normal eyes | 10 | none |
| `vital-mana` to `vital-shield` | 10 | none |
| `loss-control` to `loss-none` | 10 | none |
| `loss-control` to `loss-none` from `health-self`, `health-ally`, `plate-hostile`, `plate-boss`, `plate-neutral`, `plate-tapped`, `plate-unknown` | 7 | none |
| `guard-magic` from `health-self`, `health-ally`, `plate-hostile`, `plate-boss`, `plate-neutral`, `plate-tapped`, `plate-unknown`, `health-edge`, `guard-full`, `loss-control`, `loss-action`, `loss-move`, `loss-none` | 7 | none |
| `health-absorb` from `health-self`, `health-ally`, `plate-hostile`, `plate-boss`, `plate-neutral`, `plate-tapped`, `plate-unknown` | 7 | none |
| `class-warrior` to `class-druid`, normal eyes | 10 | none |
| `class-warrior` to `class-druid` | 7 | none |
| `health-absorb` from `class-warrior`, `class-paladin`, `class-hunter`, `class-rogue`, `class-priest`, `class-shaman`, `class-mage`, `class-warlock`, `class-druid` | 7 | none |
| `wound-none` to `wound-grave` | 10 | none |
| `health-absorb` from `wound-none`, `wound-light`, `wound-serious`, `wound-grave` | 10 | none |
| `harm-magic` to `harm-disease` | 10 | none |
| `mark-armour` to `mark-less` | 10 | none |
| `mark-less` from `plate-hostile` | 7 | none |
| `family-forge` to `family-ascension`, normal eyes | 10 | none |

A range goes by the order of the data file: `plate-boss` stands between `plate-hostile` and `plate-neutral`, so the two rows that begin with `health-self` hold it too.

What the table of the bars leaves out on purpose:

- **A resource from a health.** Rage is the red of an enemy, mana the blue of a friend, energy your yellow: they are the colours of the game. A dark line of 1 point is between the two bars, and the health is always the high one.
- **Your yellow from a cast that cools down** (2.1 at the least), and **the gold of a shield from your yellow** (3.6): a cast is another bar, under an enemy and with its name; the gold is an edge and a shape.
- **The violet of a boss from experience** (4.4 at the least): the bar of experience is yours, long and low, with no name, no level and no skull.
- **The white of a shield from `loss-none`** (2.8) **and from `vital-shield`** (6.7): the first is a disc with a sign on the end of the bar, the second a bar of its own.
- **The number of a level from the colour of a bar.** They are two scales, in two places: the number is in the square, the other colour on the bar and on the sign under the square. Some are nearly the same: the orange of +3 from a neutral enemy (0.2), the grey from one taken by others (3.0),
  the yellow of +1 from your own (5.4), the green, blue in red-green, from a friend (5.4). The violet of +7 is 10.2 at the least from that of a boss.
- **The inside of one square from another** (3.6 at the least): it says what its number says, and the number is there.
- **The red of an enemy from `state-danger`** (0.7): both say danger. The pill of the threat has its shape and its word.

Why the smaller numbers:

- **7, not 10**: a scale of six steps, or a group that lies on the narrow band of lightness a text can have, does not fit in 10 for colour-blind eyes. These always have a number, a shape or a word beside. The six lines of a chart keep 10 with normal eyes, and only there go down to 7.
- **The six lines when they are fills that touch** (measured again on 2026-12-31, for K3.24, every pair in every theme, palette and contrast): the nearest pair for normal eyes is `series-2` and `series-5` of Aurora in blue-yellow, 16.9 where 10 is asked;
  for the eyes a palette is made for it is `series-3` and `series-5` of Aurora in red-green, 7.3 for a protanope where 7 is asked. Violet and pink, which a drawing had measured another way as the closest, are 20.7 apart at the least. **No colour changes.** Two fills that touch also have 2 points of ground between them, and a legend, a name or a shape says who each is.
- **9** for `accent-text` from `warn`: in Nebula a link and a warning are both orange and the owner wants to keep the theme. A warning always has its triangle.
- **Aurora has no exception any more.** It was kept as it is in use, and these pairs were already too close before the kit: `control-active` and `ok` (9.6, and 2.6 for a tritanope, who sees teal and green as one),
  two greens of the graph (8.8), two lines of a chart for a protanope (6.6). On the page of K2.2 the owner accepted the small changes that end them: `ok` `#156A44`; `graph-3` `#729D30`, `graph-4` `#159B36`, `graph-8` `#8737C3`;
  `series-3` `#B61A7B`, `series-5` `#1B2F90`; and, in blue-yellow, a darker `ok` `#0C4C38`. The values before are in [the rules](../look.md#where-the-values-come-from).

### Comet

8. The surfaces turn from blue-green to green, and each is at least 1.115 from the next, as in the older green theme and more than in *Warden*.
9. `accent-text`, and some outcomes of the palettes, move until no accent looks like a warning or an error, and "on" does not look like "it worked".
10. The groups it lacked take the values of the dark themes, measured on its own surfaces. The values of *Warden* stay written [beside those of Comet](../look.md#comet-beside-warden).

### The colours of a player's bars

Decided by the owner on 2026-12-27: **the colours known from the game, the same in every theme, on a dark trough, also in Aurora**.

Resource (mana, rage, energy), experience and shield have a group of their own, `vital`, with the trough `vital-back`. No theme can change it, so an extra theme has it without writing it. Red-green
changes experience; blue-yellow changes nothing. Each colour is on `vital-back` at 3 at least, as a bar, and the five are at 10 at least from each other. A bar still says what it is with its
place and its number, never with its colour alone.

What was read, not seen in the game, on 2026-12-27:

- The game (WoW Forever 1.60.1, build 71619, [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), `PowerBarColorUtil.lua`) has mana `0 0 1`, rage `1 0 0`, energy `1 1 0`. For health and experience the files that were read
  give no number: a picture, or a colour they only name. Purple for experience is what the game is known for, not checked.
- The health was green here for some hours, `vital-health`. That token is no more: a health bar says whose it is ([below](#the-bars-of-who-is-on-the-screen)).
- None of the addons of the owner draws a bar of the player today.

Why not the numbers of the game: its blue has a contrast of 2.2 on the trough, under 3. Why a dark trough also in Aurora: on its `surface-3` the yellow of energy would be at 1.2 and a light shield at 1.0. The game, the bars over
the enemies and the alerts have a dark ground too.

Not chosen: the colours each theme already has (`ok`, `series-1`, `err`, `warn`, `accent`, `series-2`) on the trough of every other bar. They would change with the theme and the palette.

### The bars of who is on the screen

Decided by the owner on 2026-12-27 with [K2.8](../roadmap/K2-look.md), and approved on the page of that step the same day. How each part looks is in [the rules](../look.md#the-bars-of-who-is-on-the-screen).

**The colour of a health bar says who it is, and nothing else** (the number in the square says the level, [since 2026-12-29](#the-level-beside-yours)): you yellow, a friend blue, an enemy red, a boss you can fight violet ([since 2026-12-29](#a-boss-and-a-shield-that-absorbs)), in every theme and palette. A special state is an edge and a sign;
only what a shield still absorbs is on the bar itself, in white.

12. `vital-health` is gone. A bar takes `health-self`, `health-ally`, or one of the enemies: `plate-hostile`, `plate-boss` (point 26), `plate-neutral`, `plate-tapped`, `plate-unknown`. Your own health is yellow also in a window. **The mark of a bar is its place and its icon**, so
    health and energy, both yellow, are never told by the colour.
13. **One red for enemies**, `#E8483C`, in every palette: with the reds of before, the number of the level on its dark ground had 4.1, under the 4.5 of a text. The old values are in [the rules](../look.md#where-the-values-come-from).
14. The groups `health` and `mark` have one value for every palette, because they pass in each one as they are. `loss` and `guard` change.
15. **The kit works out the relation, in one place**, and the bar is only told the answer, so every addon says the same of the same enemy. In this order: taken by others, grey; you or your pet are on its list of threat, or, when that is secret,
    it and you are both in a fight, red; else what the client says of its reaction. When the fight ends the orange comes back by itself, because nothing is remembered. The function is `ns.Kit.Units.Tone`, which came with UnitFrame (point 43).
16. **What the game hides is not guessed.** An unknown control has the chain, an unknown level "??". A hidden greatest health is the case of every unit but yourself (V3): there the game places the marks, short and long, and the worth of
    one, as it alone can (V2), picks the scale, and cuts at the end of the bar (point 20). **Proposed, not decided:** where the game gives the icon of the spell of a control, the icon is in the disc and the chain small beside it. What each answer
    of the game changes is in [the facts of the client](../client-facts.md#what-the-answers-on-the-bars-change).
17. **When there is no room**, what goes away first is what helps least in a fight: the line of numbers (*proposed*), the advice of an addon (*proposed*), the worth of a mark, the short marks, more and less armour, the resource, the name (*proposed*).
    The bar, the level, who it is, a control, a protection and a call (*proposed*) always stay.
18. **A bar almost full under the sign of a control** is read from the percentage beside it, which is always there on an enemy, and from the edge of the bar. The sign does not move with the health: the health is always secret, so nothing can depend on it.
19. **Five signs say who it is**: a player, a player flagged for PvP, a rare, an elite, a boss. A rare elite is a rare, and the boss of a raid is a boss. What is lost: a rare elite is harder than a plain rare, and the sign does not say it.
    The sign of a flagged player was added by the owner on 2026-12-27, after the page: `pvp`, a flag with a cut end, in the colour of the bar and as large as the others, in place of `person`, for yourself, friends and enemies. It was chosen from
    three drawings (crossed swords, the flag, the figure on a full disc) as the clearest. Known and accepted: in a battleground it can look like who carries the flag. So a sign for that, if a bar ever shows it, must not look like this one.
    The icons `flag` (a goal) and `swords` (damage, a fight) keep their meaning. **Proposed, not decided:** free-for-all PvP has the same flag.

20. **Short and long marks on everybody** (the owner, 2026-12-27, after the first look in the game; this takes the place of the parts of point 16 and of K2.8 that left short marks off some bars). Up to 100 of greatest health a short one every 20; over
    it 200 and 1,000 up to 10,000, then ten times as much at each ten times. What the smallest mark drawn is worth is always written under the square, short so that it takes little room: "20", "200", "2k", "20k", "200k", "2m". From 101 to 200 of greatest health there is **no mark**, so no ruler and no number either: it is a choice of the owner and not a fault. The limit of 100 of the small scale is one number of the data. **Proposed, not
    decided:** in the small size short marks only up to 1,000 of greatest health; marks down to 3 points apart, where K2.8 had 4. A hidden health has the marks of each scale in a group of their own, seen only
    inside its limits: a StatusBar full over the limit holds frames that cut. The StatusBars are made and filled a few bars at each frame. The owner looked at the bars in the game on 2026-12-27 and found the marks
    right, as a whole. There was no answer on each of the four samples, on the 2.9 points or on the small size, so what is proposed above stays proposed.
21. **The numbers, only on your own bar and on your target's** (the owner, 2026-12-27). One line under the bars: at the left the health now and in all, "5.9K / 9.1K", at the right the resource now, for who has one, in its colour made 45 % lighter
    (tokens `vital-mana-text`, `vital-rage-text`, `vital-energy-text`). 11 points, 10 in the small size, with a dark outline: 11 is under the least size of point 8, and is the one exception. The game writes them from what may be hidden, without the
    kit reading it; when it refuses there is no number. **Proposed, not decided:** beside the line, the worth of a mark ends before the inner edge of the bar.
22. **What lies over a bar is centred on it** (the owner, 2026-12-27, who asked for the way of Threatwarden, because the addons that show much over a bar will use this one). The middle of each row is the middle of the health bar, not of the bar with its
    square. The rows are places of the look (`healthRows`), so every addon puts the same thing in the same place: the name, the advice, the call. A row with nothing takes no room. **Proposed, not decided:** the measures, and the 4 points left free
    at each end of a row, so that a long name does not reach the signs of armour and resistance. A hidden name cannot be measured, so its room is fixed and the game cuts it. Seen in the game the same day: the owner found the names centred as wanted. Advice and call come from an addon, so their places are not seen yet.

Corrected with the measures, on the page beside what was there:

| Token | Was | Is | Why |
|---|---|---|---|
| `loss-move`, red-green | `#A3FFC2` | `#93F3AB` | 5.3 from the ivory of a neutral enemy |
| `loss-action`, blue-yellow | `#E08F7E` | `#E7AB9F` | 3.0 from the orange of a neutral enemy |
| `guard-magic`, red-green | `#CDB8FF` | `#C39FF3` | 4.4 from `loss-control` |
| `mark-less` | `#FF6A5A` | `#FF6F63` | 6.7 from the red of an enemy in blue-yellow |

### A boss, and a shield that absorbs

The owner asked for both on 2026-12-29, and chose from a drawing the first of the tones shown, the cold violet ([K3.18](../roadmap/K3-widgets.md#k318--the-violet-bar-of-a-boss-and-the-white-of-a-shield)).

26. **A boss that can be fought is violet**: `plate-boss`, `#9D60F2`, and `#C0599F` for red-green, where the cold one is too near the blue of a friend; `plate-boss-back`, `#170A24`, inside the square. It does not break the rule above: the colour still says
    **who it is**, and a boss is a kind of who, as you or a friend are. It says nothing of a state. The skull stays, so nobody has to tell it by the colour. **Proposed, not decided:**
    - it is violet when it is hostile **or neutral**, before the fight and in it;
    - a friendly boss stays blue: there is nothing to fight (the bar; the number of its level is violet, point 33);
    - one taken by others stays grey, as every enemy: that you get nothing from it matters more.
27. **Who is a boss is asked once, and the colour and the skull come from the same answer**, so they never disagree. It is one when its classification is `worldboss`, else when `UnitIsBossMob` says a plain `true`: a boss of a dungeon is only `elite` for the first.
    A client without that function, one that raises or a secret answer is "not known", and the classification decides ([facts](../client-facts.md), V14). A boss of a dungeon keeps its level as a number, when the game gives one, and since 2027-01-02 in violet as every boss (point 33): the number comes from the same answer too, and a change of what the unit is to you asks who it is again.
    So a boss of a dungeon has the skull too, where it had the star of an elite. The function is `ns.Kit.Units.IsBoss`, and `Units.Power` puts it together with point 15 (point 43).
28. **The end of the health is white for as much as a shield can still absorb.** It covers the health that is there and nothing else: a shield larger than the health makes all of it white, and nothing is drawn on the empty part or outside the bar. The marks stay over it,
    the numbers do not change. What protects from magic, from blows or from everything keeps its square, its edge and its sign, and can be there together with the white. **The white is solid**, and not a veil
    that lets the colour of the bar through: decided by the owner on 2026-12-29 ("sì, bianco pieno per lo scudo"). It reads the same on all seven colours; a veil on the ivory of a neutral one would hardly be seen.
29. **A line of 1 point in `vital-back` parts the white from the health.** White on the ivory of a neutral enemy has a contrast of 1.3, and 2.1 on its orange: the line does what the colour cannot. It is not there when all the health is white.
30. **The white is a token of its own**, `health-absorb`, `#FFFFFF`, and not `vital-shield` (`#DDE6EE`). That one is the fill of a bar that measures a shield alone, this one a part of the health of somebody: two things, and one must be able to change without the other. And white is what the owner asked for and saw.
    It has one value for every palette, as the rest of its group: 9.9 at the least from the seven colours of a bar (the ivory, red-green), 7 asked.
31. **Nothing is read to draw it.** Health, greatest health and shield are hidden for the others, and the shield for yourself too (V15), so the client does the sum: a bar as long as the first, filled from its right end, hangs on the end of the health, and what is over the left end is cut
    (V16, [`UI/Game/Absorb.lua`](../../UI/Game/Absorb.lua)). A hidden 0 and a `nil` both draw nothing.
32. **Who is invulnerable keeps the colour of their health bar**, and so does who is protected from magic: yellow, blue, red, orange, or violet for a boss. Decided by the owner on 2026-12-29 ("quando sono invulnerabili non cambiare il colore della barra hp"). Only the square and the edge change, as
    approved: the gold of `guard_full`, the lilac of `guard_magic`. The white of point 28 is still drawn over it when there is a shield that absorbs: it says an amount, not the protection. The examples of the page and of the gallery are on you, a friend and an enemy, because on your yellow bar alone the
    colour seems made by the protection.

### The level beside yours

Decided by the owner on 2026-12-29 ([K3.19](../roadmap/K3-widgets.md#k319--the-colours-of-a-level)), correcting what was approved with K2.8: the number of the level and the inside of its square had the colour of who it is, which the bar beside them already says. The limits and the rule of a boss were decided again by the owner on 2027-01-02
([K3.37](../roadmap/K3-widgets.md#k337--other-limits-of-a-level-and-a-boss-always-violet)): points 33, 34 and 37 say what holds now.

33. **The number of the level and the inside of the square say how many levels are between you and them**, on the six steps of point 4. The limits are the owner's (2027-01-02), the unit's level less yours: -7 and less grey, -6 to -3 green, -2 to +2 yellow, +3 and +4 orange, +5 and +6 red, +7 and more violet.
    **A boss is always violet**, whatever its level, also in a dungeon where the game gives a number, and also when its level or yours cannot be read (the owner, 2027-01-02). It holds for a friendly boss and one taken by others: their bar keeps its colour (point 26).
    The inside is a dark form of the same colour. **What says who it is does not change**: the health bar, the sign on the bottom edge with its small disc, the violet of a boss (point 26), the white of a shield (28), the health of who is invulnerable (32). `guard_magic` and `guard_full` keep their edge, and only
    their inside is of the level.
34. **They are the limits of Threatwarden too**, where the rule comes from (`Data/LevelColour.lua`): the owner wants the same ones in every addon (2027-01-02, in place of those of 2026-12-29, where equal was green). The one difference left is the grey: there it began where the game says that an enemy gives nothing, a number that changes with your level.
    It is now fixed here and there, at -7 and less, and nothing is asked of the game. Threatwarden takes them with the kit.
35. **Twelve tokens of their own**, `plate-level-1` to `plate-level-6` and their `-back`, in the group `plate`. The `level` ones change with the theme, and those of Aurora are dark, for a light page: a bar is on a dark ground and has the same colours in every theme (point 3). The numbers have the values of Nebula in each palette;
    the inside is 22 % of the number over `vital-back`. On it each number has 4.9 at the least, 4.5 asked.
36. **One pure function has the rule**, `ns.Kit.LevelScale`, and its limits are data, `levelScale`, so every addon says the same of the same enemy. It is given both levels, and whether the unit is a boss (a plain `true`; a hidden answer or none says nothing and the level decides), and asks the game nothing. The frame of a unit takes the boss from `who`, or from a `power` of `boss` when it is told only that. Your own is read once for each change and not for each bar: at the entry in the world and at `PLAYER_LEVEL_CHANGED`,
    whose second value is the new level, because `UnitLevel` may still say the old one. Then every bar is drawn again.
37. **Your own number is always yellow**, `health-self`, on every bar and frame: decided by the owner on 2026-12-29, in place of the green the steps of that day would give; the steps now give yellow for your level too, and your own stays yellow also were you told to be a boss. You are never above or below yourself, so the steps say nothing there, and yellow is you. It is `levelScale.own` in the data. **Proposed, not decided:**
    - the inside of your own square is `health-self-back`, a dark form of the same yellow;
    - the steps hold for everybody else, friends and players too;
    - a level the game says is unknown, -1 or a `worldboss`, shown "??", is violet, as in Threatwarden, also when yours is not known;
    - when their level or yours is hidden or cannot be read nothing is guessed: `plate-unknown` on `plate-other-back`.

### The frame of a unit

The owner approved its drawing on 2026-12-29 ([K3.20](../roadmap/K3-widgets.md#k320--the-frame-of-a-unit)). How it looks is in [the rules](../look.md#the-frame-of-a-unit). What is new here is that a health may say something else than who it is, for the player who wants it.

38. **The colour of a health says who it is, and the player may choose another meaning for their own side only**: the class, or how much is left. It is a choice of the player, `colours`, never of an addon, and the usual one stays `relation`. **Proposed, not decided:** an enemy keeps its colour in all three, because there red, violet and
    orange say whether it can be fought.
39. **The nine classes are tokens**, group `class`, with the values the game gives them, because players know them; in place of asking the client, so that they can be measured. At the least 16.3 from each other with normal eyes, and 9.0 for colour-blind ones (warrior and hunter, red-green), 7 asked: the sign of the role, the name and the place are there too.
    **The priest is a light grey**, `#B9C1CC`, and `#D0D8E1` for red-green, not the white of the game (*proposed*): on white the white of a shield would not be seen. It is 9.5 at the least from it.
40. **Green, yellow, orange, red** as health is lost: group `wound`, 11.2 at the least from each other, 10 asked. For red-green the green is a blue. Between two stops the colour is blended, so the scale has no steps to jump. The length of the bar says the same, so the colour is never alone. When the health is hidden the client picks the colour on a curve
    ([facts](../client-facts.md), V17 and V18): the kit reads nothing. The curve is in the documentation of the client, and that a texture takes its hidden colour is a guess: neither was tried. **Proposed, not decided:** the four stops, 20, 40, 65 and 90 %.
41. **The four kinds of harmful effects** are the owner's colours: magic azure, curse violet, poison green, disease yellow; group `harm`, 10.8 at the least from each other, 10 asked, the same in every palette. Each has a sign on it, in `on-state`. Which signs is in point 49.
42. **Dead and far are for the whole frame**, not a colour of the health: dead at 50 % and in greys, far at 45 %, so that the frame leaves the eye. A light name there has 3 on the dark ground, as a thing that is disabled. The ground of the square is the colour of the icon at 16 %, and not at the 22 % of the drawing: there a level had 3.9 on one ground of the red-green palette, 4.5 asked.
    **The sign of the role is white and filled, and only an outline for who is dead or farther than 100 yards**: decided by the owner on 2026-12-29 ("facciamo che le icone dei ruole le fai piene e bianche, se qualcuno è oltre le 100y oppure morto icona outlined"). The distance is the one the game measures, and when it says it did not, whether it still sees them
    ([facts](../client-facts.md), V21; read, not tried).
43. **The questions to the game are in one file**, `ns.Kit.Units`: what a unit is to you (point 15), whether it is a boss (points 26 and 27), its class, role, resource, level and distance. They were in the gallery, where the owner saw them over the real units, and are no more there. `UnitFrame` asks nothing itself: it is told, so made-up people and real ones are drawn by the same code,
    and an addon that knows better can say so.

### The bar of a cast

It is in the drawing the owner approved on 2026-12-29 ([K3.21](../roadmap/K3-widgets.md#k321--the-bar-of-the-cast)). How it looks is in [the rules](../look.md#the-bar-of-the-cast).

44. **The colour and the sign say one thing: whether it can be interrupted, and with what.** Four answers, each with a sign, as the bars of Threatwarden have them: it can, it can but nothing of yours is ready, it cannot, the game does not say. "It cannot" wins over "nothing is ready", because no waiting changes it. "The game does not say" has a look of its own, and
    is never drawn as a yes or as a no.
45. **When the game hides the answer, the client chooses the look**, and the kit does not know which one is seen: the colour by `SetVertexColorFromBoolean`, the sign by the opacity of two signs that lie one on the other. The owner said yes to this for the bars of Threatwarden (its question Q70, 2026-12-26). Where the client refuses, it is "not known".
46. **Whether your own interrupt is ready is never guessed**: it is an option, `cooling`, of the addon. Which spells interrupt, of which class and at which level, is knowledge of an addon, and a list in the kit would be wrong for all of them at once.
47. **No sign for your own cast** (approved), **nor for who cannot be attacked** (*proposed*): a friend's cast is not to be interrupted, and a hand on it would say the contrary.
48. **An end is only an end** (*proposed*): the bar goes away at once, with no red flash for "interrupted". Nothing in the drawing says one, and what does not stay cannot be of the wrong target.

### The effects on a unit

The two strips of the approved drawing ([K3.22](../roadmap/K3-widgets.md#k322--the-effects-on-a-unit)). How they look is in [the rules](../look.md#the-frame-of-a-unit).

49. **The signs of what harms** (*proposed*): `school_arcane` for magic, `visibility` for a curse (the evil eye), `water_drop` for poison, `bug_report` for disease, all filled, in `on-state` on the colour of the kind. `water_drop` is new. The other three mean something else in a page, and "one icon, one meaning" bends here: they are read only on these four colours, and never
    alone. A filled shape is asked because the sign is about 10 points high: an outline of 1 point is lost there. `Tests/test_look.py` measures each on its colour.
50. **What harms and has no kind is not shown** (*proposed*): a wound or a blow cannot be taken away by anybody, the drawing has four kinds, and the strip is for what someone can do something about.
51. **That something is lacking is said only when it is sure.** The game hides the effects in a fight, and says nothing both for "not there" and for "hidden": so nothing is said in a fight, nor of who is dead, offline, out of sight, too far or cannot be helped, nor when one effect of the list cannot be read. What the game does not say counts as a no. And it is said at the second look, half a second
    after the first (*proposed*): an effect that is given again goes away and comes back. A true lack said late costs little, a false one is not believed the next time.
52. **Its gold is a token there is**, `guard-full`, 9.8 at the least on its grounds, and not a new one (*proposed*). The line around the frame has no glow, where the drawing has one: the rules allow one glow at a time, and that of what is chosen can be there too. It pulses; with the animations off it stands whole.
53. **The heals on their way** are the colour of the health at 50 %: decided by the owner on 2026-12-29. Over the empty part they have 1.7 at the least, and 1.9 from the health, 1.6 asked: they say an amount, and nothing is read on them. They go forwards from the end of the health and the white of a shield backwards (point 28), so the two never lie one on the other, and what goes over the end of the
    bar is cut (*proposed*).
54. **How many times an effect is there is written from 2** (*proposed*), at the bottom right, in `health-text` with an outline, on all three kinds of effects. The client counts and writes on its own rows (`SetApplicationCount`), so it is there in a fight too.
55. **The player may see the pictures of the spells in place of the signs of what harms** (the owner asked for the choice on 2027-01-01; `harmIcons`, `signs` first, *proposed*). The line around the picture says the kind, and a small sign in a corner says it again: the line alone would be a colour alone, which the rules of the look do not allow. A button of the client is dressed once, so each look has a row of its own, made when it is first chosen out of a fight; until then the row there is stays.

### The colour of what is on

The owner, 2027-01-01, for Threatwarden, whose players have this choice today (its ADR 0032): **the player keeps it, and the kit offers it in every addon**.

56. **A choice of the player, `activeColour`**, with `teal` first, as always, and `theme`, the colour of the theme.
57. **The colour of the theme is `accent`**, the ground of the main button (*proposed*): it is what those players see today, and it is farther from the classes than `accent-text`. Every pair of contrast of `control-active` passes with it, in each theme, palette and high contrast:
    as a text on a surface it has 4.18 at the least (Comet, on a chosen row, where 3 is asked for the line under a tab) and 4.75 elsewhere (Comet, `raised`, 4.5 asked); `text-1` on its veils has 6.0 at the least. What is on the teal, `surface-1`, stays on it too: no second token.
58. **One rule: the choice changes the token, not a component** (*proposed*). Whatever is painted with `control-active` follows at once: switch, checkbox, radio, slider, chosen segment and chip, the ring of the keyboard, the line under the chosen tab, the mark and the veil of a chosen line of a menu, a text selected in a field, the spinner, the line of the chosen unit and of a frame being moved,
    a scroll bar or a window being pulled. No component reads the choice, and the theme engine is the one place that knows about it (`activeColours` in the data). Threatwarden kept its tabs and the marks of a chosen row in the accent with both: here they follow, because "on" is one colour.
59. **With `teal` nothing changes**, value by value.

What cannot pass is here, and in the data where a rule is (`exceptOn`, for that colour only: the teal keeps its 10). The player who chooses `theme` asks for the colour; nothing is read from the colour alone, because a thing that is on also says it with a place or a shape (the thumb of a switch, the tick, the dot, the line, the fill of a segment).

- **Aurora in red-green, from `success`: 1.7 for a protanope, 10 asked.** The colour of Aurora is a blue, and so is `success` in that palette. Every other pair of `control-active` from `success` and from `state-safe` passes (14.6 at the least).

#### The theme's colour beside the classes

The teal is 15 or more from the colour of every class, so that "on" is not mistaken for a name. Three colours of a theme are not, with normal eyes:

| Theme | Class | Distance |
|---|---|---|
| Nebula | druid | 7.7 |
| Aurora | shaman | 10.4 |
| Comet | warrior | 4.9 |

They are the reason the teal is first: a warrior's name in Comet is nearly the colour of a switch that is on. A class is never said by its colour alone either: it is on a name or a bar.

### The scale of the windows

The owner, 2027-01-01: the windows of Threatwarden keep 50 to 200 %, so that no player sees their size change.

60. **An addon may ask its own limits**, `scale = { least, most, step }` in `ns.KitSettings` (*proposed*): three whole numbers, inside 50 to 200 (`scaleLimits`, what was tried), with 100 among the values. An addon that asks nothing has 80 to 150 by 10, as before. Anything else is refused when the kit is loaded, with what is wrong.
61. **Under 80 % a text shrinks with its window** (*proposed*), as Threatwarden does today, and the least size of 10 points holds from 80 % up (`leastText.from`). With it at every scale, at 50 % a text of 12 would be drawn twice as large as its place: on the mock client a table then cuts 7 or 8 of its 23 texts. Without it a window at 50 or 75 % is exactly the window of 100 %, drawn smaller.
    The player chose that size. What it costs: at 75 % a text of 10 is drawn at 7.5; and from 80 to 75 % a text of 10 goes from 10 points as drawn to 7.5, with no step between.
62. **The limit is on what is drawn, not on the screen**: a window that does not fit at 200 % on a small screen takes the largest scale at which its smallest size fits, as before.

### The fonts that take the place of others

The owner chose two more families on 2026-12-28 ([K3.16](../roadmap/K3-widgets.md#k316--the-icons-and-fonts-the-owner-chose)). How they are used was approved by the owner the same day (K3.16):

23. **Atkinson Hyperlegible Next is a third value of the player's `font`, `readable`**, for texts, labels and titles, in every theme, also over a theme's own font. **Numbers stay in JetBrains Mono**: the digits of Atkinson do
    not have one width, and a column would move. The sizes are the same.
24. **Roboto Condensed is not a choice**: a table in the size `sm` uses it, with the kit's own fonts. A component brings no new option.
25. **A text with a letter its font lacks is written whole in the usual font**, never one letter alone. It is decided where the text is set (`ThemeText.lua`), from lists a test compares with the files, so no component and no
    addon has to think of it. A secret, which nobody can read, keeps its font, except in a title. An arrow or a triangle is an icon, never a letter.

### The font of a name

K3.35. Asked by Threatwarden, whose players saw boxes in place of names, and by Accord.

63. **Every text looks at its own letters**, in `Theme.SetText`, and nobody says that one may hold a name. A name comes into a button, a menu, a tooltip or a title without the one who wrote it thinking of it, and Threatwarden, where each place calls a function of its own, needs three files of tests to
    find a forgotten one. It costs a usual text one search, about a microsecond with the rest of the call ([measures](0006-how-the-code-is-built.md#what-k335-taught)).
64. **The first font that draws the whole text wins**: that of the kind, the usual one, then that of the alphabet. What each font draws is read from the files by a tool, Han characters one by one, so a name in traditional characters takes the traditional font. The order of the alphabets in a text no font draws whole is that of Threatwarden.
65. **With the player's choice `game`**, the alphabets the font of the game is not made for are in the fonts of the kit (*proposed*). The player chose how letters look, not boxes: Accord saw the game's own fonts draw them on a client in a Latin language. In a client of that language the choice holds for its alphabet too.
66. **A secret has the font of its kind**, always the same one. Keeping the font of the text before, as Threatwarden does, would draw two equal rows in two ways. It is not put in the font of an alphabet either: none has them all, and a usual name would change for nothing.
67. **Not a font of several files** (`CreateFontFamily`, as in Accord, its ADR 0050). It would choose letter by letter, hidden names too, and need none of this. But nobody has seen that this client does it, the names of its alphabets are guessed, and there is none for kana or Greek. If the game shows that it works, it can take the place of points 63 to 66 inside `ThemeText.lua` without a change in the addons.

### What an addon gives

11. The names of `ns.KitSettings` are fixed in [the rules of the look](../look.md#what-an-addon-gives-kitsettings). It gives no colour, font or icon.

## Alternatives considered

- **Themes in JSON, turned into Lua by a tool.** Easier to read for the page, but one more step that can be forgotten. The page reads Lua through the same library as the tests.
- **A colour computed from a few base ones.** A theme would be shorter, but a computed colour can fail a measure, and nobody chose it.
- **A group of colours in the files of its family.** An addon would load only what it uses, but a theme would be in pieces, and nobody would notice one that is missing.
- **A bar of the shield over or beside the health**, or white drawn after the end of the health, on the empty part. The first takes room that small bars do not have; the second says "more health than there is", and at full health there is no empty part. The owner asked for a part of the health.
- **Keeping Aurora as it was, with its exceptions.** It is in use and approved, so only what the wrong matrix hid was corrected at first; the owner then accepted the rest on the page.

## Consequences

- A new theme, or a new value, is measured before anybody looks at it. A look that measures well can still be ugly: that is what K2.2 is for.
- A group of colours that a later component needs is added with a value in each theme and palette; the test names what is missing.
- The extra themes *Polestar* and *OneForAll* of K5 need no change to the form of the data; *Finland*, added later, has the field it needs, `ambient`, for what moves behind a window ([K5.2](../roadmap/K5-more.md)). The engine (K2.3) and the window (K3) have to read `shape`, `frame`, `font` and `ambient` from the start, also if the three themes set none.
- Groups of all the families stay in one file, so an addon also loads colours it does not use. The whole file takes
  about 120 KB for each addon, measured with Lua 5.1 on the computer, and 97 without `contrast` and `distance`, which the engine lets go once it has read them. The memory of a whole copy is in [ADR 0001](0001-how-the-kit-reaches-an-addon.md#consequences).
- Threatwarden, Prestige and FDCP change more than the others: square fields, teal for "on", other sizes. [The names of today](../look.md#the-names-of-today) help the steps of K4.
- Nothing here was seen in the game. How the colours look on the real screen, and how the fonts read at 10 and 12 points, is seen with the gallery.
