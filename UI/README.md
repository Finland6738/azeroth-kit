# UI

The Lua files an addon loads: theme, motion, keyboard, widgets.

| File | What it is |
|---|---|
| `ThemeData.lua` | the look as data: colours, states, sizes, shapes, fonts, choices ([the rules of the look](../docs/look.md)). The theme engine that reads it comes with K2.3 |
| `IconData.lua` | the place of each icon in the two sheets. Made by `tools/make_icons.py`, not edited |
| `MediaData.lua` | the folders of the [media](../Media/README.md), the fonts of the other alphabets, the shapes there are |
| `Media.lua` | `ns.Kit.Media`: sets a font, gives an icon or a shape, from `ns.KitSettings.path`. After the three files above |

`Media.SetFont(object, "text", 13)` sets the kit's font, or the game's when the file does not load: then one line enters `ns.Kit.Report`,
and nothing fails. `Media.Icon("star", true, 16)` gives the sheet and the cell; `Media.Shape("fill", "full", 32)` the texture and its margin.

Every file gets the addon's own namespace and writes only in `ns.Kit`. No global, no LibStub, no name of an addon, no text and no colour written
in a widget ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).
