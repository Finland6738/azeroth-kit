# UI

The Lua files an addon loads: theme, motion, keyboard, widgets. Empty until milestone K2.

Every file gets the addon's own namespace and writes only in `ns.Kit`. No global, no LibStub, no name of an addon, no text and no colour written
in a widget ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).
