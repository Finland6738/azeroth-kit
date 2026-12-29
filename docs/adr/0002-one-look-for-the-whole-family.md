# 0002. One look for the whole family

- Status: Accepted (the owner's decision, 2026-12-27). Amends point 6 of
  [ADR 0001](0001-how-the-kit-reaches-an-addon.md)
- Date: 2026-12-27

## Context

The addons are one ecosystem, and a player who uses two of them should see it. Today they share two themes, Nebula and Aurora, but each has a third one of its own
(*Accord*, also in Unspoken; *Warden*; *Prestige*; *Drago*), its own list of icons, different palettes for colour blindness or none, and different shapes for the same control
([comparison](../comparison.md)). ADR 0001 let an addon bring a theme of its own. The owner wants themes, fonts, icons, palettes and components to be the same everywhere, and more
themes to come later.

## Decision

1. **The same three themes in every addon: Nebula, Aurora and Comet**, in this order and with the same default, Nebula. An addon does not bring a theme.
2. **Comet is the green theme** (id `comet`): dark green surfaces, with gold and mint. Its name is of the sky, like the other two, and of no addon: many comets shine green and have a golden
   tail. It starts from the values of Threatwarden's *Warden*, with the surfaces moved a little from blue towards green, and takes the place of *Accord*, *Warden*, *Prestige* and
   *Drago*. A player who had chosen one of the four finds the new one. The owner thought *Warden* more correct than *Accord*, and the measures say so
   ([comparison](../comparison/theme-and-media.md#the-third-theme-accord-against-warden)).
3. **A new theme is data, not code.** It is one table in the kit with every token and every palette. A test refuses it when a token is missing, a text cannot be read or two colours are too
   close. Every addon gets it when it raises its tag.
4. **The same palettes for colour blindness in every addon**: *standard*; *red-green*, for protanopia and deuteranopia; *blue-yellow*, for tritanopia. High contrast is one more
   choice, beside them. Each theme has a value for each palette, computed with the published matrices.
5. **Every group of colours lives in the kit**, also one that a single addon uses (threat, quests, professions, graphs, voices of the narrator, families of badges). Otherwise a new theme, or a
   palette, would be missing in that addon.
6. **The same fonts**: Outfit for text, JetBrains Mono for numbers, Orbitron for titles, Noto Sans for the other alphabets, with one scale of sizes. The fonts of the other alphabets are a part
   that an addon may leave out of its package. Since K3.16 the player may choose a font that is easier to read, and a narrow table has a
   narrow one ([ADR 0004](0004-the-rules-of-the-look.md#the-fonts-that-take-the-place-of-others)): the same in every addon too.
7. **The same icons**: one atlas, Material Symbols, and one meaning for each icon in every addon. A sign that Material does not have, such as those of the threat, is drawn in the same style and
   enters the same atlas.
8. **The same components**, described as in [ADR 0003](0003-how-a-component-is-described.md). The compact windows over the game use a smaller size of the same components, not another look.
9. What still differs from one addon to another: name, logo, languages, contents, the groups of colours it uses, compact or full windows.

10. **Extra themes, later.** After the gate, three more themes can be chosen: one in the look of *Polestar: UI* and one in the look of *OneForAll - Forever*, for a player who likes all the addons to look alike, and *Finland*, in the dark and
    animated look of the owner's site (added on 2026-12-27). They are in
    every addon too, listed apart from the three of the family, and never the default. Such a theme changes more than colours, so a theme may also set, as data, the line of the window, the ornaments
    of its corners, the band at the top, the shape of the corners and the font, and what moves behind a window, which the setting *animations* always turns off. What they need is in [K5](../roadmap/K5-more.md).
11. **The look is for any frame, not only for the windows of the kit** (added on 2026-12-29, the owner's decision). Colours, fonts, textures and shapes of the theme can be put on a frame that the addon or the game made: the frame of a unit
    in a party or a raid, a bar, a skin of a frame of the game.
    - **What the kit promises.** `Theme` and `Media` take a texture or a text of anybody. They need no component and no window of the kit, write no field on what they are given, and paint it again when the player changes the look. A change that
      breaks this is a defect.
    - **What stays with the addon.** What the game protects in a fight: the button that is clicked to choose or heal somebody, its place, and when it is shown. So does a frame of the game that the game paints again: the addon hears it and
      asks the kit for the same paint once more.
    - **The same rules hold there**: a colour is asked by its token and never written in the addon, and the frame of a unit follows [the bars of who is on the screen](../look.md#the-bars-of-who-is-on-the-screen).
    - *Proved on the mock client, not in the game* ([K3.17](../roadmap/K3-widgets.md#k317--the-look-on-frames-that-are-not-of-the-kit)): the frame of a unit, a bar of the client alone and the name of the zone over the minimap follow every change of
      the look, in a fight too, and the last is given back as the game wanted it. The engine lacked two things: `Theme.Again`, the same paint once more, and a `Theme.Forget` that leaves nothing behind. How to do it is in
      [the page of the interface](../../UI/README.md#on-a-frame-that-is-not-of-the-kit).

Finland Dragon Credit Points belongs to the family and gets the same look. Its name is not touched by this decision.

## Alternatives considered

- **The values of *Accord* for the third theme**, already the same in two released addons. Its gold is too close to the colour of a warning, and two of its colours are under the contrast to reach.
- **A common base and a theme of its own for each addon**, as in ADR 0001. Each addon keeps a face, but every new palette or group of colours is work for each of them, and one is always behind.
- **One choice of theme for all the addons at once.** It needs something shared between the addons in the game, which ADR 0001 rules out. Each addon keeps its own setting. It can be looked at again
  after the gate.

## Consequences

- *Warden* has no colours for quests, recipes, the graph and the notices, which only Accord uses. K2.1 brings them in and measures them on its surfaces.
- Threatwarden, FDCP and Prestige will look different after they take the kit: that is wanted, and it goes in their changelogs. Prestige opens with Nebula and not with its own theme, unless the player
  chose otherwise.
- The addons look the same only when they use the same version of the kit. A table with the tag of each addon is kept from the first adoption on.
- `KitSettings` no longer accepts a theme. The colours of today's addons are gathered in K2.1.
