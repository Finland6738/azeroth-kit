# UI

The Lua files an addon loads: theme, motion, keyboard, widgets.

| File | What it is |
|---|---|
| `ThemeData.lua` | the look as data: colours, states, sizes, shapes, fonts, choices ([the rules of the look](../docs/look.md)). The theme engine that reads it comes with K2.3 |

Every file gets the addon's own namespace and writes only in `ns.Kit`. No global, no LibStub, no name of an addon, no text and no colour written
in a widget ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).
