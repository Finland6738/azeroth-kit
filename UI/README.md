# UI

The Lua files an addon loads: theme, media, and later motion, keyboard, widgets. An addon includes [`Kit.xml`](../Kit.xml), which names them in their order: each file uses only those above it
([the layers](../docs/adr/0006-how-the-code-is-built.md#layers)).

| Layer | File | What it is |
|---|---|---|
| 0, data | `ThemeData.lua` | the look as data: colours, states, sizes, shapes, fonts, choices ([the rules of the look](../docs/look.md)) |
| | `ThemeCheck.lua` | runs once: a theme that is not whole stops the loading, with the names of theme, palette and token |
| | `IconData.lua` | the place of each icon in the two sheets. Made by `tools/make_icons.py`, not edited |
| | `MediaData.lua` | the folders of the [media](../Media/README.md), the fonts of the other alphabets, the shapes there are, the letters of the font of the titles |
| 1, ground | `Class.lua` | `ns.Kit.Class`: a class with its behaviours, given to a frame (`Put`) or to a table (`Object`) |
| | `Signal.lua` | `ns.Kit.Signal`: who listens is held weakly, and an error of one stops nobody else |
| | `Client.lua` | `ns.Kit.Client`: what differs between versions or may be missing in the game: events, safe calls, real pixels, fonts that load |
| | `Settings.lua` | `ns.Kit.Settings`: `ns.KitSettings` checked, and the choices of the player with their first values |
| 2, services | `Media.lua` | `ns.Kit.Media`: sets a font, gives an icon or a shape, from `ns.KitSettings.path` |
| | `Painter.lua` | `ns.Kit.Painter`: remembers how each object was painted, without keeping it alive |
| | `Theme.lua`, `ThemeShape.lua`, `ThemeText.lua` | `ns.Kit.Theme`, the theme engine: colours; corners, edges, glow and lines; texts |

## Painting

A component asks by token and paints through `ns.Kit.Theme`. Then it has nothing to do when the player changes the look.

| To | Call |
|---|---|
| colour a white picture, an icon or an edge | `Theme.Tint(texture, "accent")`; `Theme.Ink` when somebody else moves its opacity |
| a plain square colour | `Theme.Fill(texture, "surface-1")` |
| a round one | `Theme.Shape(texture, "fill", "card")`, then `Theme.Tint` |
| a border | `Theme.Edge(frame, "field", "outline")`; `edge:SetPixels(2)` |
| a line of one real pixel | `Theme.Line(texture)`, then `Theme.Fill` |
| the layer of a state | `Theme.Layer(texture, "hover")` |
| a gradient, a glow | `Theme.Gradient(texture, "grad-1", "grad-2")`; `Theme.Glow(frame, "glow_s")`, `Theme.TextGlow(fontString)` |
| a text | `Theme.Font(fontString, "body-medium")`, `Theme.Text(fontString, "text-2")`, `Theme.SetText(fontString, text)` |
| a colour of the game: a class, a quality | `Theme.GameText(fontString, r, g, b)`: darker in a light theme |
| what a call cannot say | `Theme.Changed:Listen(frame, Class.OnTheme)`: the function receives the frame and what changed |
| a value | `Theme.Colour`, `Theme.Size`, `Theme.State`, `Theme.Radius`, `Theme.Frame`, `Theme.Ambient`, `Theme.Now` |

- **`Theme.Font` before the text is set, and a title always with `Theme.SetText`**: it puts the title in capitals and looks at its letters. A Turkish title comes in capitals from the addon.
- A token that does not exist is an error that names the theme, the palette and the token.
- An edge with square corners is of real pixels; a round one is a drawn ring, of 1 or 2 points.
- A text in another alphabet (Korean, Chinese, Russian…) is not given another font by the engine yet: `Media.SetAlphabetFont` does it, for who calls it.
- An object that will show a picture of the game: `Theme.Forget(texture)` first.

## Fonts, icons, shapes

`Media.SetFont(object, "text", 13)` sets the kit's font, or the game's when the file does not load: then one line enters `ns.Kit.Report`,
and nothing fails. `Media.Icon("star", true, 16)` gives the sheet and the cell; `Media.Shape("fill", "full", 32)` the texture and its margin.

Every file gets the addon's own namespace and writes only in `ns.Kit`. No global, no LibStub, no name of an addon, no text and no colour written
in a widget ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).
