# UI

The Lua files an addon loads: theme, media, motion, keyboard, components. An addon includes [`Kit.xml`](../Kit.xml), which names them in their order: each file uses only those above it
([the layers](../docs/adr/0006-how-the-code-is-built.md#layers)). After it, it names the list of each family of components it uses: [how](#the-families-in-an-addon).

| Layer | File | What it is |
|---|---|---|
| 0, data | `Version.lua` | `ns.Kit.version`: the number of the kit, which a family in another folder asks of the core ([below](#a-family-in-a-folder-of-its-own)) |
| | `ThemeData.lua` | the look as data: colours, states, sizes, shapes, fonts, choices ([the rules of the look](../docs/look.md)) |
| | `ThemeCheck.lua` | runs once: a theme that is not whole stops the loading, with the names of theme, palette and token |
| | `IconData.lua` | the place of each icon in the two sheets. Made by `tools/make_icons.py`, not edited |
| | `MediaData.lua` | the folders of the [media](../Media/README.md), the fonts of the other alphabets, the shapes there are |
| | `LetterData.lua` | which letters each font draws. Made by `tools/make_letters.py`, not edited |
| 1, ground | `Class.lua` | `ns.Kit.Class`: a class with its behaviours, given to a frame (`Put`) or to a table (`Object`) |
| | `Signal.lua` | `ns.Kit.Signal`: who listens is held weakly, and an error of one stops nobody else |
| | `Client.lua` | `ns.Kit.Client`: what differs between versions or may be missing in the game: events, safe calls, real pixels, fonts that load |
| | `ClientAuras.lua` | more of `ns.Kit.Client`: the effects on a unit, read when they can be, and the rows that the client draws by itself |
| | `ClientSecure.lua` | more of `ns.Kit.Client`: what the client moves by itself in a fight: the button of a unit, the lines of a group, and hiding the frames of the game |
| | `Settings.lua` | `ns.Kit.Settings`: `ns.KitSettings` checked (with [the limits of the scale](../docs/look.md#the-scale-an-addon-asks) the addon asks), and the choices of the player with their first values |
| 2, services | `Media.lua` | `ns.Kit.Media`: sets a font, gives an icon or a shape, from `ns.KitSettings.path` |
| | `Painter.lua` | `ns.Kit.Painter`: remembers how each object was painted, without keeping it alive |
| | `Letters.lua` | `ns.Kit.Letters`: which fonts draw a text, and in which alphabet it is; only `ThemeText.lua` asks it |
| | `Theme.lua`, `ThemeShape.lua`, `ThemeText.lua` | `ns.Kit.Theme`, the theme engine: colours; corners, edges, glow and lines; texts |
| | `Keys.lua` | `ns.Kit.Keys`: one Escape for one thing, Tab and Enter in a form, in a fight too |
| | `Motion.lua` | `ns.Kit.Motion`: how things come, go and [move](#moving) |
| | `MotionWipe.lua` | more of `ns.Kit.Motion`: a step at each frame, for what the client has no animation for |
| 3, base of the components | `Pool.lua` | `ns.Kit.Pool`: what is used again |
| | `Options.lua` | `ns.Kit.Options`: the kinds of value an option takes, and what is wrong with one |
| | `States.lua` | `ns.Kit.States`: the flags of a component, and what they draw |
| | `Drag.lua` | `ns.Kit.Drag`: what is dragged, the line of a slider and the thumb of what scrolls |
| | `Scroll.lua` | `ns.Kit.Scroll`: what scrolls, with its bar; `Scroll.Reveal` brings into sight what the keyboard goes on |
| | `Rows.lua` | `ns.Kit.Rows`: rows of which only those in sight are made, for a list, a menu and a table |
| | `Behaviours.lua` | `ns.Kit.Behaviours`: pressable, focusable, selectable, confirm, disableable; and `Part`, a pressed part of a component |
| | `Field.lua` | `ns.Kit.Field`: what a field where the player writes does, around an edit box |
| | `Place.lua` | `ns.Kit.Place`: where a thing goes that opens over the page beside another, inside the screen at every scale |
| | `Tip.lua` | `ns.Kit.Tip`: the one tooltip over the page, and the behaviour `tooltip`, the option of the components |
| | `MenuPanel.lua` | `ns.Kit.MenuPanel`: the choices of a menu, with their keys and their search |
| | `Popup.lua` | `ns.Kit.Popup`: the one menu that is open over the page, and how it closes; the behaviour `opensMenu`, the option `menu` of a button |
| | `Slices.lua` | `ns.Kit.Slices`: the slices of a ring or a pie. **Only this file knows how a slice is drawn** ([below](#round-charts)) |
| | `RoundSheet.lua` | `ns.Kit.RoundSheet`: the square sheet they are on, how it enters, a number that fits in the hole, a part as a percent |
| | `Registry.lua` | `ns.Kit.Registry` and `ns.Kit.Widgets`: a component enters, is made, set, released |
| 4, components | `Base/` | Text, Icon, Divider, Layout, Placeholder, Spinner, ScrollArea. One folder for each family, with its list, `<Family>/<Family>.xml` |
| | `Actions/` | Button, IconButton, ButtonGroup, Toolbar |
| | `Choices/` | Checkbox, RadioGroup, ChipGroup, Switch, Range, Select; the Range is a part with a list of its own, `Range.xml` |
| | `Feedback/` | Badge, Chip, Progress, Tooltip, Message, Toast, Alert, EmptyState, ProgressRing; the Chip with its Badge is a part with a list of its own, `Chip.xml`, and so is the Progress, `Progress.xml`, with `ProgressValue.lua`, what it shares with its ring; under them `Passing.lua`, what goes away by itself |
| | `Content/` | Card, Accordion, List, Sheet (a text that is read; not `ns.Kit.Sheet` of `Windows/Sheet.lua`, which is what a Dialog and a Drawer draw) |
| | `Inputs/` | TextBox, TextArea, CopyBox, Field, Form, AppearanceForm |
| | `Data/` | Table |
| | `Charts/` | LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap; the LineChart, with what every chart stands on, is a part with a list of its own, `LineChart.xml`; under them what every chart with axes stands on, [below](#a-chart-with-axes): `ChartData.lua`, `ChartTime.lua`, `ChartScale.lua` and `ChartGround.lua`; what every chart holds, with axes or not: `ChartLegend.lua`, `ChartTip.lua` and `ChartWait.lua`; what lines and columns [share and are made of](#columns-and-bars): `ChartLines.lua`, `ChartParts.lua`, `ChartColumns.lua`, `ChartPiles.lua`, `ChartPlaces.lua` and `ChartNumbers.lua`; what is [filled under the lines](#areas): `ChartAreas.lua`, `ChartFill.lua` and `ChartStack.lua`; what the [round ones](#round-charts) stand on: `ChartHead.lua`, `ChartRound.lua`, `ChartAngles.lua` and `ChartShares.lua`; what [points and the grid](#points-bubbles-and-the-heatmap) are made of: `ChartScatter.lua`, `ChartBubbles.lua`, `ChartZones.lua`, `ChartCells.lua` and `ChartRamp.lua` |
| | `Game/` | StatusBar, IconSlot, UnitFrame, CastBar; under them `MarkScale.lua`, the scale of the marks along a health in plain numbers, and `Marks.lua`, `ns.Kit.Marks`: how they are drawn, also when the game hides the health; and `Absorb.lua`, `ns.Kit.Absorb`: the white of a shield on any health bar of the client; `Incoming.lua`, `ns.Kit.Incoming`: the heals on their way, after it; `EffectStrips.lua`, what a UnitFrame has in its two strips; and `LevelScale.lua`, `ns.Kit.LevelScale`: which colours a level has beside the player's own; `WoundScale.lua`, `ns.Kit.WoundScale`: the colour of a health by how much is left, also hidden; `Units.lua`, `ns.Kit.Units`: who a unit is and what a UnitFrame is told of it; `Casts.lua`, `ns.Kit.Casts`: what a unit casts and a CastBar that follows it; `Effects.lua`, `ns.Kit.Effects`: the effects of a unit, and what surely lacks. These three are the only files of the family that ask the game who a unit is. Over them, the frames on the screen: `Movable.lua`, `ns.Kit.Movable`, a place the player moves; `UnitGroup.lua`, `ns.Kit.UnitGroup`, a group in lines of five; `UnitSet.lua`, `ns.Kit.UnitSet`, all of them in place of those of the game |
| | `Navigation/` | Menu, Tabs, Nav |
| | `Windows/` | Dialog, Drawer, TitleBar, Window; under the first two `Overlay.lua`, what covers a window, and `Sheet.lua`, what the two draw; under Window `Home.lua`, the numbers of its place, `Stand.lua`, how it is moved and pulled, and `Order.lua`, which window is over which ([ADR 0008](../docs/adr/0008-where-a-window-is.md)) |

## The families in an addon

The `.toc` names each family the addon uses **and those they need, each once and after what it needs**. The client shows the player an error for a list it loads twice, so no list of the kit loads another. All of them, in a good order:

```
Libs\AzerothKit\Kit.xml
Libs\AzerothKit\UI\Base\Base.xml
Libs\AzerothKit\UI\Actions\Actions.xml
Libs\AzerothKit\UI\Feedback\Progress.xml
Libs\AzerothKit\UI\Charts\LineChart.xml
Libs\AzerothKit\UI\Charts\Charts.xml
Libs\AzerothKit\UI\Choices\Range.xml
Libs\AzerothKit\UI\Inputs\Inputs.xml
Libs\AzerothKit\UI\Feedback\Chip.xml
Libs\AzerothKit\UI\Choices\Choices.xml
Libs\AzerothKit\UI\Content\Content.xml
Libs\AzerothKit\UI\Data\Data.xml
Libs\AzerothKit\UI\Feedback\Feedback.xml
Libs\AzerothKit\UI\Game\Game.xml
Libs\AzerothKit\UI\Navigation\Navigation.xml
Libs\AzerothKit\UI\Windows\Windows.xml
```

An addon that uses only some takes away the others: `python tools/kit.py check-addon` names each line that is missing, in the order to write them, and each that is in the wrong place. `Range.xml`, `Chip.xml`, `Progress.xml` and `LineChart.xml` are parts of a family that
are taken without the rest: by another family, or by an addon that wants that one thing. In a test, `Mock.LoadFamily(path, name, ns)` loads a family after those it needs.

### A family in a folder of its own

A family that is not always used, tables and charts of reports for one, can be in a second folder of the addon that the game loads when it is asked ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md), point 16).
[`Tests/example_two_folders/`](../Tests/example_two_folders/) is a whole addon to copy. What the second folder adds:

1. In `.pkgmeta`, one external for each family, `<Second>/Libs/AzerothKit<Family>` with `path: UI/<Family>`, at the tag of the core, and in `move-folders` one line for each folder of the addon.
2. In its `.toc`: `## Dependencies: <First>`, `## LoadOnDemand: 1`, the file below, then the lists, `Libs\AzerothKit<Family>\<List>.xml`, but those the first folder names already.
3. That file, which hands it the kit:

   ```lua
   local _, ns = ...
   ns.Kit = _G.ExampleAddonCore and _G.ExampleAddonCore.Kit   -- the global is the addon's own; the kit writes none
   ```

The first folder loads it with `C_AddOns.LoadAddOn("<Second>")`. The media and the settings are those of the first. Without the line above, or with families of another version, the files stop and say why.

## A component

How one is used, and the name of every option, is in [the page of the components](../docs/components.md). How one is **written**:

1. `UI/<Family>/<Name>.lua`, one `Kit.Registry.Add(description, methods, how)`: the head of [`Registry.lua`](Registry.lua) says each field. One line in `UI/<Family>/<Family>.xml`, under `<!-- components -->`.
   When it uses a component of another family, the list says so in its one line `<!-- needs: Base -->`, and never includes a list ([ADR 0003](../docs/adr/0003-how-a-component-is-described.md), point 14). It is the only place that says
   what a family needs, and `check_structure.py` says when it is not true.
   The first file of a **new** list begins with the lines that look for the core, `GUARD` of `tools/check_structure.py` with the list's name ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md), point 16); the check says when they are not there.
2. The names of its options are those of the page. A new name enters its tables first.
3. `python -X utf8 tools/components_page.py` writes its part of the page.
4. What only it does is tested in `Tests/test_family_<family>.lua`. What every component does is tested already, and the gallery shows it already: both take their cases from the description.

| To | Do |
|---|---|
| have a ground, a line, the layer of the pointer and the ring | `States.Box(self, "button", height)` in `build`; the colours are in the variant (`fill`, `text`, `ink`, `line`) |
| have texts and icons that take the colour of the state | put them in `self.kit.parts.texts` and `self.kit.parts.icons` |
| draw the ring around one part of it | `States.Box(self, "row", height, region)`; without a ground, set `parts.shape`, `parts.height` and `parts.area` |
| say under it what is wrong | `local width, height = States.Under(self, words, top, room, left)`; `left` when they do not begin at the edge |
| be one of several things that are pressed by themselves | `Behaviours.Part(self, look, paint, onClick)`: it is drawn by `States`, and is no component. `Behaviours.Rest` puts one away |
| answer to nothing when disabled, without being pressed as a whole | the kind `"Button"`, the behaviour `disableable`, and `Behaviours.Enable(self, can)` in `fill` |
| pass its form of the keyboard to what it holds | `Registry.GiveForm(list, form, given)`, and `Registry.TakeForm(given, form)` before another one and in `clear` |
| know where the things beside it are | `how.placed`, called by a Layout after it placed what it holds |
| draw a state in another way here | `look = { disabled = { fill = false } }` in the description, or in one variant |
| give its options to a component inside it | `Registry.Pass(options, self.kit.label, "text", "width")`. **Not `label:Set({ width = options.width })`**: when it is `nil` the table is empty, and the old width stays |
| be as large as its content | `Registry.Resize(self, width, height)`: who holds it hears of it |
| have its holder lay it again when its size is the same | `Registry.Retell(self)` |
| know how large a thing is | `Registry.Size(thing)`, `Registry.Room(self)`: never `GetWidth` alone, which is hidden for what hangs on a hidden value ([V13](../docs/client-facts.md)) |
| hold other components | `Registry.Hold(self, child)`, and `how.arrange`, `how.drop`; `Registry.Walk(list, fn)` visits them, through what they hold |
| be made of other components, each a part of it | make them with `Kit.Widgets`, without a form; say their width with a method of theirs (`Chip:Arrange(width)`), draw their ring with `States.Put(part, "focus", on)`, release them in `clear` |
| scroll a part of it | `Kit.Scroll.New(self)` in `build`, then `pane:Place` and `pane:Length`: what is scrolled goes on `pane.content`. `pane:Rest` in `clear` |
| show many rows | `Kit.Rows.New(self, pane, make, fill)`, `rows:Set(count, height)`, with a list of heights when they differ; `Kit.Rows.Next` for the keyboard |
| open a menu | `Kit.Popup.Show(self, spec)`, `Popup.Shut(self, told)`, `Popup.Of(self)`: it closes by itself, and `spec.turned(self, on)` says when. For a button, the behaviour `opensMenu` |
| put something else over the page, beside a thing | `Kit.Place.Beside(...)`, in the units `Place.Of(region, scale)` gives. The frame is a child of `UIParent` with the scale of the thing, and is never anchored to it |
| say something under the pointer | the behaviour `tooltip`; for a part that takes the mouse by itself, `Kit.Tip.Part(self, region)` in `build`, after its own scripts |
| cover its window, with the keyboard inside | `Kit.Overlay.New(self, hooks)` in `build`, then `Overlay.Open(layer, backdrop, closable)`, `Overlay.Keyboard(layer, target, wanted)` and `Overlay.Close(layer)` |
| move, size, show or hide what may hold something protected | `if Client.Locked(self) then return Client.AfterFight(self, fn) end` first: `fn(self)` runs once when the fight ends |
| give a frame another level, with what is in it | `Client.SetLevel(frame, level)` |
| say a word that is the same everywhere | `Kit.Settings.Text("KIT_MORE")`, or nothing when the addon has none: [the keys](../docs/look.md#the-texts-the-kit-asks) |
| have a text to copy, chosen whole at a click | `field.kit.whole = true` on the `TextBox` inside, as `CopyBox` does |
| have a field that enters its form again when it changes | `Kit.Behaviours.Again(widget)` |
| have a field to write in | `Kit.Field.Build(self, edit, hooks)`, with `Field.states`, `Field.options`, `Field.look`, `Field.scripts`; or put a `TextBox` inside, and `Field.Within(field, keys)` for its Escape and arrows |
| do something at a click | `how.click`; else the addon hears `onClick`. Neither is called when it is disabled or waits |
| ask for a second click | the behaviour `confirm`, which brings the option; the component draws its armed face in `how.armed` |
| be pressed only when the addon wants it | `plainWithoutClick = true` in the description: without `onClick` it does not answer to the pointer |
| not shrink when pressed | `still = true` in the description |
| not take an option of a behaviour | `name = false` in the options of the description |

- **The `kind` of a pressable one is `"Button"`.** Nobody sets a script on a component: they go in `how.scripts`, put together with those of the behaviours.
- **`clear` leaves nothing for the next one.** The common tests make each case out of each other one and compare it with a new one.
- What is wrong is said with `Client.Wrong`: an error in the tests, one line in the report in the game.

## A chart with axes

A chart is a component that holds the ground, `Kit.ChartGround`, and draws its data over it. The heads of the four files say every word; in short:

```lua
options = Ground.Options({ series = { kind = "list" } })                 -- those of every chart, and yours
kit.ground = Ground.New(self)                                             -- in `build`; what you draw goes on ground.plot

local width, height = ground:Room()                                       -- each time it is drawn
local goals = Scale.Goals(options, "BarChart")
local range = Data.Range(series, goals)                                   -- nothing: ground:Empty(options.empty, width)
local g = ground:Lay({ width = width, height = height, goals = goals, names = series, room = { bottom = legendHeight },
    left = { name = options.yText, grid = true, goals = true, make = function(length, apart) return Scale.Values(options, range, length, apart) end },
    bottom = { name = options.xText, words = true, make = function() return Scale.Along(columns) end } })
-- g.x(value), g.y(value): points from the lower left corner of the plot; g.wide, g.tall
ground:Names(ends)                                                        -- always, with {} when there are none
```

| For | Do |
|---|---|
| bars that lie | give the axis of the values, with `grid` and `goals`, as `bottom`, and the other as `left` with `short = true` |
| columns, rows of a heatmap | a scale of your own for that side: `{ ticks = { { x, text } }, Over = function(length) return function(x) ... end end }` |
| stacked, from a value to another, a band | widen the range with what is really drawn, `Data.Widen(range, total)`, before `Scale.Values` |
| values on both axes, as points have | `Scale.Values` on both, each with a range of its own; the options are those of one axis, so give the other a table of its own |
| a plot of another shape than its room, as a grid of squares | `fit = function(wide, tall)` gives the two it takes, never more; the plot is in the middle of the room |
| a legend | measure it first (below), and say what it takes, with 8 points of air, in `room.bottom` or `top` (its height), `left` or `right` (its width) |
| a title, when there is no ground | `ground:Titles(width)` writes it and says how high it is |
| words in place of the data | `ground:Empty(words, width)` with no drawing at all; `ground:Say(words)` over the plot, when there is one |
| the names at the end of the lines | `ground.ends[i]` is that of `ends[i]` of `ground:Names` |
| pieces used again | `Ground.Take(pool, i, make)` and `Ground.Rest(pool, from)`; a text with `ground:Text` |
| a size that changes | in `OnSizeChanged`, draw again only `if ground:Resized()` |
| release | `ground:Clear()` in `clear` |

Two fills that touch have 2 points of ground between them. `Client.Date` and `Client.Moment` are the calendar of the player's computer.

### The legend, the tooltip and the wait

Three parts a chart holds, with axes or not. A chart takes their options and calls them; it has nothing else to do for them.

```lua
options = Ground.Options(Legend.Options(ChartTip.Options(Wait.Options({ series = { kind = "list" } }))))
states = { "loading" }

kit.legendPart = Kit.ChartLegend.New(self, told)     -- told.pick(owner, key), told.over(owner, key or nil)
kit.tip = Kit.ChartTip.New(plot, hover)              -- in `build`, after the scripts of `hover`
kit.wait = Kit.ChartWait.New(self)

local visible, gone = Data.Visible(series, options.off)                  -- each drawing: the range is of `visible`, the colours of `series`
local side, wide, tall = kit.legendPart:Measure(items, options.legend, width, height, options.toggle)
kit.legendPart:Place(x, y)                                               -- after the plot is laid
kit.legendPart:Keys(options.form, options.toggle and tall > 0)
kit.tip:Say(options, { x = at, text = words, values = { { id, text, value } } }, px, py)    -- px, py from the lower left of the plot
kit.wait:Show(width, height, titles, options.progress)                   -- and `Hide` when the data are drawn
```

| For | Do |
|---|---|
| a part, a column | `mark = "square"` in the item of the legend |
| what cannot be hidden | `fixed = true` in its item |
| the number beside a name | `said`, a text already written; `Data.Last(series[i])` is the last value of a line |
| the nearest point | `Kit.ChartTip.Near(series, gone, ground.geometry, x, y)`; a shape of its own says for itself which part is under the pointer |
| the player's press on a name | toggle the key in a copy of `off`, `self:Set("off", copy)`, then `onChange` |
| fainter series | `D.veils.faint` on all but the one of `told.over` |

### Columns and bars

`BarChart` is the ground, the three parts above and these. Their heads say every word.

| Part | What it has | Who holds it |
|---|---|---|
| `ChartParts.lua` | what a chart does with the parts above: the press on a name of the legend and the pointer on it, the room the legend takes and its place, the frame that takes the pointer, the nearest x, a value of the tooltip | LineChart, BarChart |
| `ChartLines.lua` | the lines and the dots of the series, the runs thinned where there are more points than room, and a mark on a point | LineChart, BarChart |
| `ChartColumns.lua` | the rectangles: round where it is asked, used again, faded, and grown at the entry | BarChart |
| `ChartPiles.lua` | numbers only: who stands beside whom, how high each pile goes, what goes on the scale, what is drawn when some x are drawn as one | BarChart, `ChartStack` |
| `ChartPlaces.lua` | where each x is, evenly or in time, which are drawn together, and a point of the drawing changed over for bars that lie | BarChart |
| `ChartNumbers.lua` | the numbers at the ends | BarChart |

**Bars that lie are not a second drawing**: all of it is worked out along the x and along the values (`a` and `c`), and `Places.Screen` changes them over at the end.

### More lines

What a LineChart can be told, and where it is drawn. Their heads say every word; how it looks is in [the look](../docs/look.md#more-lines).

| Of | Option | For |
|---|---|---|
| a series | `dash` (true or `"dots"`), `gaps` (the longest hole in x joined with dots), `point` (`circle`, `square`, `diamond`, `triangle`, `star`) | telling lines apart without colour, and saying where nothing is known. A line of a BarChart takes them too |
| the chart | `curve` (`straight`, `smooth`, `step`) | the way between two points |
| the chart | `tokenOf(value, id, x)`, `tokenBetween(value, id, x, to)` | the colour of a point by its value, and of a part of a line |
| the chart | `entry` (`even`, `slowing`) | the lines draw themselves once, when the chart is first seen |
| the chart | `variant = "spark"` | a small line for a row, with no axes |
| every chart | `tip = "none"` | no tooltip, and no pointer |

| Part | What it has | Who holds it |
|---|---|---|
| `ChartPaths.lua` | numbers only: the way of a curve or of steps, and the cut of a line into dashes | `ChartLines` |
| `ChartPoints.lua` | the shapes on the points, their ground, and those there is room for | `ChartLines`, LineChart, BarChart |
| `ChartEntry.lua` | the sheet on which the lines are drawn while they enter | LineChart |
| `ChartSpark.lua` | the variant `spark` | LineChart |

A small line in a row of a `Table` or a `List` is made on the frame of the row, once, and filled with each datum (`makeRow`, `fillRow`):

```lua
local function sparkRow(_, frame) frame.spark = Widgets.LineChart(frame, { variant = "spark", series = {} }) end
local function sparkFill(_, frame, datum, _, places)
    frame.spark:SetPoint("LEFT", frame, "LEFT", places.trend.left, 0)
    frame.spark:Set({ width = places.trend.width, min = 0, max = 1000, series = { { text = datum.who, points = datum.points } } })
end
```

`min` and `max` give the lines of all the rows one measure; without them each has its own.

### Areas

What a LineChart fills under its lines. How it looks is in [the look](../docs/look.md#areas).

| Of | Option | For |
|---|---|---|
| a series | `area` (`zero` or true, `bottom`, `top`) | what is between the line and zero, or an edge of the plot |
| a series | `band` (the `id` of another series, else its name, else its place) | what is between the two lines. One of the two says it |
| a series | `fade` (true) | the area is weaker downwards; alone, it goes to zero |
| the chart | `stacked`, with `group` and `line` of a series | each series on the one before it, with the scale, the holes and the total of a stacked BarChart |

| Part | What it has | Who holds it |
|---|---|---|
| `ChartAreas.lua` | numbers only: what lies between two ways, cut where they cross, in as few pieces as the eye needs | `ChartLines` |
| `ChartStack.lua` | numbers only: where each line of a pile is and what it stands on, on the piles of `ChartPiles` | LineChart, `ChartLines` |
| `ChartFill.lua` | the pieces on the screen, each a picture with its corners moved. **Only this file knows how a piece is drawn** ([G16](../docs/client-facts.md)) | `ChartLines` |

- **The entry** draws the area on its sheet, with the line. **`spark`** takes all of them. **A line over the columns** of a BarChart fills nothing: the words are not heard.
- **A band between lines with different x** keeps the points of each, and goes as far as both do. With one of the two hidden there is none.
- **In a pile an x where a series has no value is a hole for it**, also when it does not name that x. Between a value over zero and one under it the series goes straight from one side of the pile to the other: with a curve it can pass
  there over another, or leave a thin part empty.

### Round charts

DonutChart, RadarChart and, in the family Feedback, ProgressRing. How they look is in [the look](../docs/look.md#round-charts), what each option says in [the names](../docs/components.md#rows-and-data).

| Part | What it has | Who holds it |
|---|---|---|
| `ChartHead.lua` | what every chart has, with axes or not: title, note, room of the legend, words in place of the data, pools of texts | `ChartGround`, `ChartRound` |
| `ChartRound.lua` | the middle and the radius, circles, straight lines, words around and in the middle | DonutChart, RadarChart |
| `ChartAngles.lua` | numbers only: a point at an angle, the angle of a point, the part under it, the nearest name | the same, `Slices` does not need it |
| `ChartShares.lua` | numbers only: the parts of a series, six at most, how much of the whole each is, and whether the whole is known | DonutChart |
| `Slices.lua` | the pieces on the screen, each a quarter of a ring with its corners moved ([G17](../docs/client-facts.md)) | DonutChart, RadarChart, ProgressRing |
| `RoundSheet.lua` | the sheet that grows from its centre at the entry | `ChartRound`, ProgressRing |

- **Angles are in radians, from the top and clockwise**, everywhere.
- `slices:Begin(side)`, a `Put` for each part, `End()`. `Put` takes a hole of a picture there is: `Slices.Hole(.7)` gives the nearest. `Fade` leaves some of them faint.
- **A legend, a tooltip and a wait** are those of [every chart](#the-legend-the-tooltip-and-the-wait), given parts in place of series.
- **To draw a slice another way** (a picture filled by the client, say) only `Slices.lua` changes: its calls say angles, radius, hole and colour, and nothing of pieces.

### Points, bubbles and the heatmap

`ScatterPlot` and `Heatmap` stand on [the ground with axes](#a-chart-with-axes). How they look is in [the look](../docs/look.md#points-bubbles-and-the-heatmap), what each option says in [the names](../docs/components.md#rows-and-data).

| Part | What it has | Who holds it |
|---|---|---|
| `ChartScatter.lua` | numbers only: the points that can be drawn, the radius of a bubble, which lie under which, the point under the pointer, the four zones | ScatterPlot |
| `ChartBubbles.lua` | the discs, their rings, the shape in their middle, the one that is pointed at | ScatterPlot |
| `ChartZones.lua` | the four parts of the plot with their names | ScatterPlot |
| `ChartCells.lua` | numbers only: the ends of the colour, how strong a value is, which cells are drawn as one, the side of their squares, the cell under a point | Heatmap |
| `ChartRamp.lua` | how a cell is painted, and the scale of the colour where another chart has its legend | Heatmap |

- **A scale of your own for a side** is what the grid does: `Kit.ChartPlaces.Even` puts rows and columns, and passes over names in even steps.
- **A held scale** (`ScatterPlot`) has its ends some points in from those of the plot, so that what is at one is whole.
- **The points of a series of your own shape**: `Data.Series(list, name, false, read)`, where `read(points)` gives them; then there are no columns.

## Painting

A component asks by token and paints through `ns.Kit.Theme`. Then it has nothing to do when the player changes the look.

| To | Call |
|---|---|
| colour a white picture, an icon or an edge | `Theme.Tint(texture, "accent")`; `Theme.Ink` when somebody else moves its opacity |
| a plain square colour | `Theme.Fill(texture, "surface-1")` |
| the shape of a point of a chart, in a colour | `Theme.Mark(texture, "diamond", "series-1")`: gives how wide it is (`D.marks`) |
| a round one | `Theme.Shape(texture, "fill", "card")`, then `Theme.Tint`; what is round to half its height also says it: `Theme.Shape(texture, "fill", "button", 32)` |
| a border | `Theme.Edge(frame, "field", "outline")`; `edge:SetPixels(2)` |
| an icon of the kit | `Theme.Icon(texture, "star", 16, filled)`: from the sheet that fits its size in pixels, chosen again when that changes |
| a line of one real pixel | `Theme.Line(texture)`, then `Theme.Fill` |
| the layer of a state | `Theme.Layer(texture, "hover")` |
| a gradient, a glow | `Theme.Gradient(texture, "grad-1", "grad-2")`; `Theme.Glow(frame, "glow_s")`, `Theme.TextGlow(fontString)` |
| a text | `Theme.Font(fontString, "body-medium")`, `Theme.Text(fontString, "text-2")`, `Theme.SetText(fontString, text)` |
| a text at a size the player chose | `Theme.Font(fontString, "body-medium", 18)`: points in place of `sm` or `md`; the same call changes them ([the rules](../docs/look.md#a-size-of-its-own)) |
| a colour of the game: a class, a quality | `Theme.GameText(fontString, r, g, b)`: darker in a light theme |
| what was painted, once more: the game wrote over it | `Theme.Again(object)`, [on a frame of the game](#on-a-frame-that-is-not-of-the-kit) |
| what a call cannot say | `Theme.Changed:Listen(frame, Class.OnTheme)`: the function receives the frame and what changed |
| a value | `Theme.Colour`, `Theme.Size`, `Theme.State`, `Theme.Radius`, `Theme.Frame`, `Theme.Ambient`, `Theme.Now` |

- **`Theme.Font` before the text is set, and every text that may change with `Theme.SetText`**: it puts a title in capitals and looks at the letters. A text with a letter its font lacks is written whole in the usual one
  ([the rules](../docs/look.md#fonts)); this works only on what is written with `Theme.SetText`. A Turkish title comes in capitals from the addon.
- `Theme.Font(fontString, kind, size, true)` for a text of a column of a table: in the size `sm` it is in the narrow font.
- **A component whose words the player may want larger** has the option `fontSize`: it gives `options.fontSize or options.size` to `Theme.Font`, and where it has one, `Theme.Grown(fontString, kind, options.size, height)` is the height it takes. A small text that goes with those words (a counter, an error) takes `States.SmallSize(options)`.
- A token that does not exist is an error that names the theme, the palette and the token.
- An edge with square corners is of real pixels; a round one is a drawn ring, of 1 or 2 points.
- A shape needs room for its file, or the client draws it smaller with its corners ([facts](../docs/client-facts.md), G13): 16 points for the radii 4 and 8, 32 for 12 and 16, 64 for 28. *Full* has a drawing for each height, and is for what is at least as wide as high.
- An opacity goes to the client by `Client.Colour(texture, r, g, b, opacity)`, never as the fourth value of `SetVertexColor`, which can be lost while a window enters (G14).
- **A name in another alphabet** (Korean, Chinese, Russian…) is given a font that draws it by the same `Theme.SetText`, and the next usual text has its own font again ([the rules](../docs/look.md#a-name-in-any-alphabet)). So measure a text after it is written, and always write a text in the same way:
  the engine writes again what it was given last when the player changes the font. `Media.SetAlphabetFont` is for a text whose alphabet is known beforehand, as a sample of a language.
- An object that will show a picture of the game: `Theme.Forget(texture)` first.

## On a frame that is not of the kit

`Theme` and `Media` paint a texture or a text of anybody: no component and no window of the kit is needed ([ADR 0002](../docs/adr/0002-one-look-for-the-whole-family.md), point 11). They write no field on it and paint
it again when the player changes the look. The three cases below are in the gallery, `/kitg frames` ([Frames.lua](../Gallery/AzerothKitGallery/Frames.lua)); tested on the mock client, not seen in the game.

**A frame of the addon**: a bar, a row, the frame of a unit.

```lua
local back = frame:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints()
Theme.Tint(Theme.Shape(back, "fill", "compactWindow"), "surface-1")
Theme.Edge(frame, "compactWindow", "border")
Theme.Text(Theme.Font(name, "label-medium"), "text-1")
Theme.SetText(name, words)
Theme.Fill(bar:GetStatusBarTexture(), "health-ally")   -- a StatusBar of the client, after its SetStatusBarTexture
```

Once, when it is made, and the value of a bar after its paint: nothing is to be done when the look changes. The first `Theme.Fill` or `Theme.Shape` of a texture shows its picture whole, whatever piece of another one was there; who wants a piece says it after
(`SetTexCoord`), and keeps it when the look changes. A component of the kit can be put in it too.

**The frame of a unit that is clicked** is protected, and that part is the addon's:

- it is made with `SecureUnitButtonTemplate`, with the attributes `unit` and `type1` ([facts](../docs/client-facts.md), K9 and K10). What follows a click goes in `PostClick`: `SetScript("OnClick")` would take the work of the template away;
- making, placing, sizing, showing and hiding it is done out of a fight, else with `Client.AfterFight(owner, fn)`;
- **what holds it and what it is anchored to is protected with it** (K3): anchor it to the screen, or to a frame made for that, never to a window of the kit;
- what is painted on it and put in it is not protected: colours, texts, edges and the `StatusBar` of the kit change in a fight too.

**A frame of the game**, a skin:

- **Leave the pictures of the game alone and make a ground of your own**, a texture and an edge on the same frame; make the game's transparent with `SetAlpha(0)`. A picture put in the place of the game's cannot be given back surely: its cut, its
  coordinates and its atlas would have to be known.
- Before the first paint keep what the game had: `GetFontObject`, `GetTextColor`, `GetAlpha`.
- **The game paints again**, when the pointer comes, when a zone changes. Hear it with `frame:HookScript` or `hooksecurefunc` on a function of the game; there keep what the game wrote, then `Theme.Again(text)`, and `SetAlpha(0)` on its
  pictures. `Theme.Again` puts back the picture, whole, the colour and the glow, not the font: call `Theme.Font` again if the game changed that. `hooksecurefunc(frame, "Method", fn)` writes a field on the frame of the game: prefer the other two.
- A hook cannot be taken away: it asks first whether the skin is on.
- The game writes its words with its own `SetText`, which does not look at the letters: `Theme.SetText(text, text:GetText())` after it, where the language may need another font.
- To give it back: hide the ground and the edge, `Theme.Forget(text)`, then the font, the colour and the opacities **the game wanted last**. After `Theme.Forget` the kit writes there no more.
- A frame that is protected, or forbidden (`IsForbidden`), is moved, sized, shown and hidden by the game alone. Painting on it is free, but for a forbidden one, which is left alone.

## Escape, Tab, Enter

How it works, and what is different in a fight, is in [ADR 0007](../docs/adr/0007-escape-and-the-keyboard.md).

| To | Call |
|---|---|
| say that something is open, over the rest | `Keys.Opened(frame, close)`, each time it is shown: Escape calls `close(frame)`, which hides it or opens a question over it |
| say that it is open, and leave Escape to what is under it | `Keys.Opened(frame, false)`; `Keys.Closes(frame, close)` changes it later |
| bring it over the rest again, with what is open in it | `Keys.Front(frame)` |
| hear other keys while it is the topmost | `Keys.Opened(menu, close, { UP = fn, DOWN = fn })`: `fn(menu)`. Out of a fight only |
| say that it goes away with a fade | `Keys.Closed(frame)`. When it is hidden at once, nothing. `Keys.Closed(frame, true)` when a click elsewhere closed it: no control gets the keyboard back |
| give a window its order of Tab | `local form = Keys.Form(window, confirm)`, then `form:Add(widget, options)` in order. The component keeps `form` in its private values |
| know that a key opened it, and not a click | `Keys.On()`: a control has the keyboard |
| keep one control the last, whatever comes after | `form:Last(widget)` |
| begin | `form:Focus()`, or `form:Focus(widget)`. Without it Tab stays the game's |

- For a control that is not a field, `options.focus(widget, on)` draws the focus and `options.keys` are its keys: a box `{ SPACE = fn }`, a button `{ SPACE = fn, ENTER = fn }`. Enter confirms the form when the control does not take it.
- An edit box is added **after** its scripts and `SetMultiLine`: `SetScript` would remove what the form adds, and in a text of several lines Enter stays a new line.
- **The functions receive the frame and are not made around it**, or it would never be let go.
- Nothing of the kit goes in `UISpecialFrames`.
- `form:Remove(widget)` takes one out, with its keys: a component does it when it is released.

## Moving

A component moves things through `ns.Kit.Motion`, never with an animation of its own. A call puts the region where it ends **at once**, and the animation only draws the way there: no anchor is written, so a panel opened twice,
or closed while it opens, stays in its place. With the setting *animations* off everything reaches its end at once, also what is running.

| To | Call |
|---|---|
| go to an opacity | `Motion.Fade(region, to, speed, done)`; `speed` is `"fast"`, `"base"` or `"slow"` (`ThemeData.motion`) |
| come and go | `Motion.FadeIn(region)`, `Motion.FadeOut(region, speed, done)`: hidden at its end |
| a panel that enters | `Motion.Rise(frame)` |
| the handle of a switch, the line under the tabs | `Motion.Slide(region, dx, dy, place)`: `place()` anchors it at once |
| the arrow of a menu | `Motion.Rotate(texture, radians)` |
| the mouse down and up | `Motion.Press(frame)`, `Motion.Release(frame)` |
| a placeholder that waits | `Motion.Pulse(region)`, `Motion.StopPulse(region)` |
| a sign that turns while one waits | `Motion.Turn(texture)`, `Motion.StopTurn(texture)`: `Finish` leaves it going, as a pulse |
| a step at each frame, where the client has no animation | `Motion.Wipe(region, seconds, slowing, step)`, `Motion.EndWipe(region)`, `Motion.DropWipe(region)` ([MotionWipe.lua](MotionWipe.lua)) |
| end what goes once | `Motion.Finish(region)` |
| what moves behind a window | `Motion.Behind(window, draw, compact)`, `Motion.Update(window)` |

- **A thing whose opacity is moved is painted with `Theme.Ink`, never with `Theme.Tint`**: Tint writes its own opacity again at each change of look.
- **Motion sets no script on a region.** The base of the components calls `Press` and `Release` from the mouse and `Finish` when the region is hidden; a window calls `Update` when it is shown or hidden.
- `done(region)` receives the region and runs once. A call that takes the place of a movement drops its `done`.
- A fade that takes the place of one still running (a panel closed while it opens) begins from the opacity seen at that moment.
- **In a fight** the animations are free. `FadeIn` and `Rise` show and `FadeOut` hides: fine on an ordinary frame of the addon, not on a secure frame, nor on one that holds it or that it is anchored to.

## Fonts, icons, shapes

`Media.SetFont(object, "text", 13)` sets the kit's font, or the game's when the file does not load: then one line enters `ns.Kit.Report`,
and nothing fails. `Media.Icon("star", true, 16)` gives the sheet and the cell; `Media.Shape("fill", "full", 32)` the texture and its margin.

Every file gets the addon's own namespace and writes only in `ns.Kit`. No global, no LibStub, no name of an addon, no text and no colour written
in a widget ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).
