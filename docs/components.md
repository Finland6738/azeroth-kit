# The components and their options

*State (2026-12-28): the names below were fixed in K3.1 for the components of the first version (55, with `ChipGroup` of K3.13, `UnitFrame` of K3.20, `CastBar` of K3.21, `BarChart` of K3.26, and `DonutChart`, `RadarChart` and `ProgressRing` of K3.29, and `ScatterPlot` and `Heatmap` of K3.30), and **the owner approved them on 2026-12-28**. Those of `UnitFrame`, `CastBar`, `BarChart`, the three of K3.29 and the two of K3.30 came with their steps and are *proposed*. The components under [What is built](#what-is-built) are
in the code; of the others only the names are here. Nothing was seen in the game.*

One thing has one name, the same in every component. What a component is, its variants and its sizes are in [the catalogue](catalogue.md); how it is described in
[ADR 0003](adr/0003-how-a-component-is-described.md); how it is written in [UI/README.md](../UI/README.md#a-component).

## How a component is used

```lua
local title = ns.Kit.Widgets.Text(parent, { variant = "title", text = L["GUILD"] })
title:Set("text", L["BANK"])                          -- one option
title:Set({ text = L["BANK"], width = 200 })          -- more than one, drawn once
title:Set("width", nil)                               -- the usual value again
title:Get("text")
title:Release()                                       -- hidden, and used again by the next one that is made
```

- **`Set`, `Get` and `Release` are in every component**, and an option is changed with `Set` only: there is no `SetText` here and `SetLabel` there. What a component does beside that (`Text:IsCut`, `Layout:Add`) is in its file.
- **`Set` tells nobody.** `onChange` and the others speak only of what the player did. This ends the four meanings that `Select`, `Set` and `silent` have today.
- **A wrong name or value** (a variant, a size, an option that is not there) is an error in the tests. In the game it is one line in the report of the kit, and the option stays as it was.
- The table that is given is read and not kept. The list of `children`, `choices` or `rows` too: after a change it is given again.
- **Over a nameplate**, on something whose size the game hides (the fill of a bar with a hidden health), a Text, an Icon or a Layout works as if its anchors gave it no room: say its `width`, or it is as large as its content. Its own
  `GetWidth()` is hidden there too: an addon does not compare it or count with it.
- A component is a frame: `SetPoint`, `Show` and `Hide` are those of the client. Its size is an option, `width` and `height`, where it has one.

## The options

*Takes* is a kind of `UI/Options.lua`: `space` is a distance, a name such as `"sm"` or a number of points; `flag` is true or false; `call` is a function; `duration` is the object of the client that counts a time, of `UnitCastingDuration` or `C_DurationUtil.CreateDuration`; `ids` is the `id` of a choice, or a list of them; `tip` is what a tooltip says: a text, or a list of lines, each a text or `{ text, token }`, with `title` when it has one. *Today* says how the same thing is called now: A Accord, T Threatwarden, U Unspoken,
P Prestige, F FDCP; "by place" is an argument without a name.

### How it looks

| Option | Takes | What it is | Components | Today |
|---|---|---|---|---|
| `variant` | choice | which kind it is | all | A T P F `style`; U `kind`; `outlined`, `filled` (A U P), `secondary` (P), `flat` (U), `search` (A U); the tone of a badge, by place |
| `size` | choice | `sm`, `md`, `lg`; without it the one of the addon's windows | all those with a size | A `dense`, `compact`, `size`; T `compact`, `small`, `large`; U `compact`, `size`; P `dense`, `size` |
| `fontSize` | number | the size of its words in points, [chosen by the player](look.md#a-size-of-its-own): from 12 to 34, in place of that of the kind. What is written keeps its font, and the component is as much higher | Text, Button, Badge, Select, TextBox, TextArea | U `SetTextSize`, `W.SetFontSize` |
| `width` | number | in points | Text, Icon, Divider, Layout, Placeholder, Button, Card, ChipGroup, Progress, ProgressRing, Range, Select, Tabs, Menu, TextBox, TextArea, ScrollArea, List, Tooltip, Dialog, Drawer, Window, Nav, Table, Sheet, CopyBox, LineChart, BarChart, DonutChart, RadarChart, StatusBar, AppearanceForm, Field, Form, Toolbar, UnitFrame, CastBar, ScatterPlot, Heatmap | `width` in all; by place in Skeleton, Slider (U), Window (U) |
| `height` | number | in points | Divider, Layout, Placeholder, Card, TextArea, ScrollArea, Dialog, Window, Table, Sheet, CopyBox, LineChart, BarChart, DonutChart, RadarChart, StatusBar, UnitFrame, CastBar, ScatterPlot, Heatmap | `height` in all; T `h` |
| `align` | choice | `start`, `center`, `end` across the line, and `stretch` in a Layout; for a text, where its letters are | Text, Layout, Table | `justify`, by place; `align` of a column (A U P F) |
| `justify` | choice | `start`, `center`, `end`, `between`: where the room that is left goes | Layout | none |
| `gap` | space | between two things | Layout, Toolbar | A P F `gap`; by place in `Flow` (A U) |
| `padding` | space | from the edge to what is inside | Layout, Card, ScrollArea | A U P F `pad` |
| `perRow` | number | how many things in a line | Layout, ButtonGroup | U `Columns(width, most)`, by place; T `wrap` |
| `token` | token | the colour of the thing itself, by its role; of a Heatmap, the one colour that goes from faint to full | Text, Icon, Divider, Spinner, Progress, ProgressRing, Heatmap | `ink` (A U P), `token` (A U), `hue` (A); by place in `Text`, `Icon`, `Divider` |
| `font` | font | the kind of text, when the variant has another | Text | `font` (A U P F); by place in `Text` |

### What it says and shows

| Option | Takes | What it is | Components | Today |
|---|---|---|---|---|
| `text` | text or tip | the main words: of a button, beside a box, over a field; of a Tooltip, all its lines | Text, Icon, Button, Badge, Chip, Checkbox, Switch, Message, Toast, Alert, EmptyState, Tooltip, Dialog, Drawer, Field, StatusBar, Sheet, CopyBox, LineChart, BarChart, DonutChart, RadarChart, UnitFrame, CastBar, ProgressRing, ScatterPlot, Heatmap | A T U P F `text`; A P `label`; `SetLabel` (A T P F), `SetText` (U) |
| `title` | text | the words over other words | Card, Accordion, Tooltip, Dialog, Drawer, EmptyState, TitleBar, Window, Alert | A T U P F `title` |
| `note` | text | a second line, weaker | Card, TitleBar, Window, EmptyState, LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap | A T U P F `subtitle`; `note` of a choice (A T U); U `desc`, `sub` |
| `hint` | text | the help under a field | Field | U `desc` |
| `placeholder` | text | what an empty field shows | TextBox, TextArea, Select | A T P F `placeholder`; U `hint`; A `filterHint` |
| `icon` | icon | the icon beside or over the words | Icon, Button, IconButton, Badge, Chip, Card, EmptyState, TitleBar, Window, TextBox | A U P `icon`; A U `emptyIcon` |
| `texture` | text | a picture of the game | IconSlot, Card, CastBar | by place |
| `badge` | text | a word or a number after the words | Chip | the `badge` of a choice (A T U) |
| `count` | number | how many | Badge, IconSlot | A F `count`; `SetBadge` (all), by place |
| `prefix` | text | before what is written | TextBox | none |
| `suffix` | text | after it: a unit | TextBox, Range | A `unit` |
| `format` | call | a number into words | Range, Progress, ProgressRing, StatusBar, LineChart, BarChart, DonutChart, RadarChart, UnitFrame, ScatterPlot, Heatmap | T `format`; A `yText` |
| `tooltip` | tip | what the pointer reads, also of a disabled one, and what is read with the keyboard on it | Button, IconButton, Chip, Checkbox, Switch, ButtonGroup, Select, TextBox, Range, IconSlot | A P `tooltip`; A U `tip` |
| `actions` | list | the buttons at the end: `{ text, variant, onClick }` | Card, Dialog, Drawer, Alert, EmptyState, Message, Toast | `SetActions` (A P); A U `emptyAction`; U `buttons`; A `act` |
| `children` | children | the things in it | Layout, Card, Accordion, ScrollArea, Dialog, Drawer, Window, Field, Form, Toolbar | `items` of `Flow` (A U), by place |

### What the player chooses or writes

| Option | Takes | What it is | Components | Today |
|---|---|---|---|---|
| `value` | text, number, flag or ids | what is chosen, written or measured now; where more than one can be chosen, a list of ids | Checkbox, RadioGroup, ChipGroup, Switch, ButtonGroup, Range, Tabs, Select, TextBox, TextArea, CopyBox, List, Table, Nav, Progress, ProgressRing, StatusBar, UnitFrame, CastBar | A T U P F `value`, `on`; A P `default`; F U `selected`; `Select`, `SetOn`, `SetFraction` |
| `choices` | list | what can be chosen: `{ id, text, icon, note, disabled, badge, new }` | RadioGroup, ChipGroup, ButtonGroup, Tabs, Menu, Select, List, Nav | A T U P F `choices`; A U P `items`; by place in `Tabs`, `Segmented` |
| `multiple` | flag | more than one can be chosen | Select, List, ButtonGroup, ChipGroup | none |
| `min` | number | the least value | Range, TextBox, StatusBar, LineChart, BarChart, ScatterPlot, Heatmap | A T P F `min`; U `least`, by place |
| `max` | number | the greatest | Range, TextBox, Progress, ProgressRing, StatusBar, LineChart, BarChart, RadarChart, UnitFrame, CastBar, ScatterPlot, Heatmap | A T P F `max`; U `most`, by place |
| `step` | number | from one value to the next; of a chart, from one line behind it to the next | Range, TextBox, LineChart, BarChart, RadarChart, ScatterPlot | A T U P F `step` |
| `stepButtons` | flag | a button for less and one for more | Range, TextBox | U `buttons` |
| `maxLetters` | number | how long a text may be | TextBox, TextArea | A T P F `maxLetters`; U `letters` |
| `maxBytes` | number | the same, as the game counts it | TextBox, TextArea | A `maxBytes` |
| `search` | flag | a field that filters the choices | Select, Menu, Table | A U `filter` |
| `confirm` | text | asks for a second click, with these words | Button | A `confirm`; U `ask`; F `confirm` |
| `menu` | list | what a button opens | Button, IconButton, Table | A U P `menu` |

Of a choice, a RadioGroup draws `text`, ButtonGroup `text` or `icon`, and ChipGroup `text`, `icon` and `badge`; all three pass over one with `disabled`. The other words are kept and not drawn by them.
A Menu, a Select and the `menu` of a button draw all of it: `note` is a second line, and for one with `disabled` it says why. Tabs draw `text`, `icon`, `badge` and `new`, and all of it for those in the menu at the end.

**Three more words of a choice** (K3.4, approved by the owner, 2026-12-28), only where it is in a menu. A menu has no `value` and no `onChange`, because its choices are things to do, so each says these by itself:

| Word | What it is | Where the same name is already |
|---|---|---|
| `onClick` | what it does: `(widget, id)`; `widget` is the Menu or the button | an option of a Button |
| `chosen` | it is marked: a check, or the arrow of a menu for sorting | an option of a Button |
| `descending` | `false`: the arrow of a menu for sorting goes up | `sort` of a Table |

**A title among the choices** (approved by the owner, 2026-12-28): `{ header = true, text = L["GROUP"] }` is a title over the choices after it. **Only a menu** (a Menu, and the `menu` of a Button, an IconButton and a Table) **and a Nav** have it;
a Select, a RadioGroup, ButtonGroup, Tabs, a List and the others pass over the word `header`, and such a choice is one as the others there.

- It is only words: of it nothing else is read, and it needs no `id`. It is not pressed, neither the pointer nor the keys reach it, it is never the chosen one and it does not change under the pointer.
- It is not a choice: a menu of only titles does not open, as an empty one. A title with no choice under it is not drawn, and so one that a search leaves with nothing.
- In a menu it is a row with small weak words. In a `side-menu` it is the same, between the pages. In `icons-only` there is no room for words: **it is a thin line**, which still says where a group ends and a blank would not; over the first page there is none, for it would part nothing.

### How it is now

| Option | Takes | What it is | Components | Today |
|---|---|---|---|---|
| `chosen` | flag | the addon says it is the chosen one | Button, IconButton, Chip, Card, UnitFrame | A P `isSelected`; U F `selected`; T `state` |
| `disabled` | flag | it answers to nothing | all those that are pressed or written in | `SetEnabled` (all), the other way round; F `enabled` |
| `loading` | flag | it waits, and answers to nothing | Button, Table, List, EmptyState, LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap | none |
| `error` | error | something is wrong; the words that say what, where there is a place for them | Checkbox, RadioGroup, ChipGroup, Chip, Select, TextBox, TextArea, Field | none |
| `readonly` | flag | it can be read and copied, not changed | TextBox, TextArea | T U `readOnly` |
| `indeterminate` | flag | some yes and some no | Checkbox | none |
| `required` | flag | a mark: it cannot stay empty | Field | none |
| `open` | flag | its content is seen | Accordion, Drawer, Dialog, Select, Menu | `Open`, `Close` |

### How it behaves

| Option | Takes | What it is | Components | Today |
|---|---|---|---|---|
| `wrap` | flag | goes to a new line where it has no room | Text, Tabs, ButtonGroup, Sheet | T `wrap` |
| `maxLines` | number | how many lines at most | Text, Tooltip | T `maxLines` of its tooltip |
| `visibleRows` | number | how many rows are seen without scrolling | List, Select, Menu, Table | A T U P F `rows`; A P `defaultRows` |
| `closable` | flag | has a button that closes it | Dialog, Drawer, Alert, Toast, Chip, Window | `closeLabel` (A T P), `closeTip` (U) |
| `backdrop` | flag | what is under it is covered and does not answer | Dialog, Drawer | T `veil`; U `free`, the other way round |
| `seconds` | number | how long it stays | Toast, Message | U `duration` |
| `placement` | choice | where it opens: `left`, `right`, `top`, `bottom` | Tooltip, Menu | A T U P `anchor` |
| `movable` | flag | the player can move it | Window, Dialog | none |
| `resizable` | flag | the player can change its size | Window | none |
| `locked` | flag | for now neither of the two | Window | by place (T) |
| `minWidth` | number | how narrow it can be made | Window, Button | by place |
| `minHeight` | number | how low | Window | by place |
| `id` | id | its name in the saved places | Window, Table | A U P `memory`; by place in `Dialog` |
| `form` | form | the order of Tab it is in (`Keys.Form`) | all those that take the keyboard | `FormKeys` (A U), by place |

### Rows and data

| Option | Takes | What it is | Components | Today |
|---|---|---|---|---|
| `rows` | list | the data, one for each row | List, Table, Sheet | `SetData` (A U P F), `lines` (F) |
| `columns` | list | `{ id, title, width, align, sortable, value, text }` | Table | by place; `name`, `title` |
| `rowHeight` | number | when the size is not enough | List, Table | A T U P F `rowHeight` |
| `sort` | list | `{ column, descending }` | Table | A U P `sort` |
| `tree` | call | the rows under a row | Table | A `tree`, `level` |
| `makeRow` | call | makes what a row holds, once | List, Table | A U P F `rowSetup` |
| `fillRow` | call | fills it with one of the data | List, Table | A U P F `rowUpdate` |
| `empty` | text | what is said when there are no rows | List, Table, LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap | A P `emptyText`; A `empty` |
| `series` | list | the series of a chart: `{ id, text, token, points }`; a line also `dash`, `gaps` and `point`; of a LineChart also `area`, `band` and `fade`; `line` and `group` in a BarChart and in what is `stacked`; a point of a ScatterPlot is `{ x, y, size, text, id }`, and a series of a Heatmap is a row, its points the cells | LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap | A `points`, `alts` |
| `atLeast` | number | the end its axis has at the least: a value under it still widens it | LineChart, BarChart, ScatterPlot | none |
| `atMost` | number | the same, at the other end | LineChart, BarChart, RadarChart, ScatterPlot | none |
| `scale` | choice | what the values, or the x, are when they are not plain numbers: `log`, `names`, `time` | LineChart, BarChart, ScatterPlot | none |
| `xText` | text | the name of the axis under the chart | LineChart, BarChart, ScatterPlot, Heatmap | none |
| `yText` | text | the name of the axis at its left | LineChart, BarChart, ScatterPlot, Heatmap | none (the `yText` of A is `format` here) |
| `lines` | list | the goals: `{ value, text }`, a dashed line for each | LineChart, BarChart, ScatterPlot | none |
| `xMin` | number | the least value of the axis under the chart, as `min` is of that at its left | ScatterPlot | none |
| `xMax` | number | the greatest | ScatterPlot | none |
| `xAtLeast` | number | `atLeast` of the axis under the chart | ScatterPlot | none |
| `xAtMost` | number | `atMost` of the same | ScatterPlot | none |
| `xStep` | number | `step` of the same | ScatterPlot | none |
| `xScale` | choice | `scale` of the same: `log`, `names`, `time` | ScatterPlot | none |
| `xFormat` | call | `format` of the same: a number of x into words | ScatterPlot | none |
| `sizeText` | text | what the size of a bubble is, in the tooltip | ScatterPlot | none |
| `sizeFormat` | call | a size into words | ScatterPlot | none |
| `zones` | list | four parts of the plot with a name: `{ x, y, topLeft, topRight, bottomLeft, bottomRight }` | ScatterPlot | none |
| `legend` | choice | where the names of the series are: `bottom`, `top`, `left`, `right`, `none` | LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap | none |
| `legendValues` | flag | beside each name its last value; of a part, its value | LineChart, BarChart, DonutChart, RadarChart | none |
| `toggle` | flag | the player hides a series with a press on its name, and brings it back | LineChart, BarChart, DonutChart, RadarChart, ScatterPlot | none |
| `off` | ids | the series that are hidden, by `id`, else name, else place | LineChart, BarChart, DonutChart, RadarChart, ScatterPlot | none |
| `tip` | choice | what the pointer reads: `all` the series at that x or at that name, only the nearest `point`, or `none`. A part of a ring is one, so there the two are the same | LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap | none |
| `middle` | text | the words in the middle of a ring. Without it, the total | DonutChart | none |
| `middleText` | text | a smaller line under them | DonutChart | none |
| `tipText` | call | one more line in that, of the addon: `(at)` | LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap | none |
| `progress` | number | how far the gathering of the data is, from 0 to 1, while `loading` | LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap | none |
| `stacked` | flag | the series one on the other: over zero they go up, under zero down | LineChart, BarChart | none |
| `range` | flag | each point goes from a value to another, `{ from, to }`, and the scale need not hold zero | BarChart | none |
| `values` | flag | at the end of each column its number, of each pile its total | BarChart | none |
| `tokenOf` | call | the colour of a column by its value: `(value, id, x, to)` gives a token; of a point of a line, `(value, id, x)`; of a ScatterPlot, `(y, id, x, size, point)` | LineChart, BarChart, ScatterPlot | none |
| `tokenBetween` | call | the colour of the part of a line from a value to the next: `(value, id, x, to)` gives a token | LineChart | none |
| `curve` | choice | the way between two points: `straight`, `smooth`, `step` | LineChart | none |
| `entry` | choice | the lines draw themselves from the left, once: at an `even` speed, or `slowing` at the end | LineChart | none |
| `power` | choice | whose bar it is, and of what: the colours follow | StatusBar, UnitFrame | T `fill`, `state` |
| `marks` | flag | the marks along the health, and what the smallest one is worth | StatusBar, UnitFrame | none |
| `large` | flag | a hidden health may be over 100,000, as that of an elite or a boss | StatusBar, UnitFrame | none |
| `absorb` | number | the damage a shield on this health can still absorb: the end of the health is white | StatusBar, UnitFrame | none |
| `incoming` | number | the health the heals on their way will give: after the end of the health, in its colour at half strength | StatusBar, UnitFrame | none |
| `missing` | number | what is missing of a hidden health, as the game gives it | UnitFrame | none |
| `resource` | choice | which resource it has: `mana`, `rage`, `energy`; without it there is no bar for it | UnitFrame | none |
| `resourceValue` | number | how much of it there is now | UnitFrame | none |
| `resourceMax` | number | its greatest | UnitFrame | none |
| `number` | choice | the number on the health: `none`, `missing`, `current`, `both` | UnitFrame | none |
| `colours` | choice | how the health is coloured: `relation`, `class`, `wounds` (what is left of it) | UnitFrame | none |
| `class` | choice | the class of a player, for that colour | UnitFrame | none |
| `byCurve` | call | gives the colour of a hidden health on a curve: `(curve)`, three numbers the game may hide | UnitFrame | none |
| `role` | choice | the sign before the name: `tank`, `healer`, `damage` | UnitFrame | none |
| `who` | choice | the sign in the square: `player`, `pvp`, `rare`, `elite`, `boss` | UnitFrame | none |
| `flagged` | flag | whether a player is flagged for PvP, where the game hides it | UnitFrame | none |
| `level` | number | the level; -1 or 0 when the game does not tell it | UnitFrame | none |
| `ownLevel` | number | that of the player, to compare with | UnitFrame | none |
| `inRange` | flag | near enough for a spell; false fades the frame, and it may be hidden | UnitFrame | none |
| `away` | flag | farther than 100 yards: the sign of the role is only an outline | UnitFrame | none |
| `dead` | flag | grey and faded, with the sign of the role as an outline | UnitFrame | none |
| `harmful` | list | what harms and can be taken away, by its kind: `magic`, `curse`, `poison`, `disease` | UnitFrame | none |
| `helpful` | list | what helps: a picture of the game for each | UnitFrame | none |
| `heals` | list | the heals of the player on it: `{ texture, duration }` for each | UnitFrame | none |
| `lacking` | text | the picture of an effect it should have and has not | UnitFrame | none |
| `lackingEdge` | flag | a gold line around the frame too, for what is lacking | UnitFrame | none |
| `casting` | choice | what is going on: `cast` grows, `channel` goes down; without it nothing is seen | CastBar | T `cast` |
| `duration` | duration | the client's own object that counts the time of it; `value` of `max` seconds is a bar that stands still | CastBar | none |
| `notInterruptible` | flag | it cannot be interrupted, as the game says it: it may be hidden, and nothing is "not known" | CastBar | T `lock` |
| `cooling` | flag | it could be, but nothing of the player is ready to do it: the addon says it | CastBar | T `cooling` |
| `sign` | flag | whether to say that at all: false for the player's own | CastBar | none |

### What it tells

The first thing they receive is the component, then what is new.

| Option | Takes | When | Components | Today |
|---|---|---|---|---|
| `onClick` | call | it was pressed, with the mouse or a key: `(widget, button)` | Button, IconButton, Chip, Card, IconSlot | A T U P F `onClick`; A P `press` |
| `onChange` | call | the player chose or wrote another value: `(widget, value)`. Never after a `Set` | Checkbox, RadioGroup, ChipGroup, Switch, ButtonGroup, Range, Tabs, Select, TextBox, TextArea, List, Table, Nav, LineChart, BarChart, DonutChart, RadarChart, ScatterPlot | A T U P F `onChange`, `onSelect` (or by place); A `onToggle` |
| `onCommit` | call | the player ended: let go of the slider, pressed Enter | Range, TextBox | A T U P `onEnter`; T `commit` |
| `onOpen` | call | it was opened | Accordion, Select | none |
| `onClose` | call | it was closed | Accordion, Dialog, Drawer, Select, Menu, Window, Toast, Alert, Chip | A T U P F `onClose`; U `onHide` |
| `onFocus` | call | the keyboard came or went: `(widget, on)` | TextBox, TextArea | U `onFocus`, `onBlur` |
| `onRowClick` | call | a row was pressed: `(widget, row, button)` | Table, List | A U P F `onRowClick` |
| `onSort` | call | the player chose another order | Table | A P `onSort`, `onSorted` |
| `onResize` | call | it has another size | Window | A P `onResize` |

### What has no option any more

| Today | Why |
|---|---|
| `fill`, `shadow`, `shadowAlpha`, `border`, `radius`, `alpha`, `highlight`, `layer` | the look says them, by token and by kind of thing ([docs/look.md](look.md)) |
| `hover`, `hit` | the states and the sizes say them |
| `silent`, by place | `Set` never tells |
| `moreText`, `more`, `newText`, `clearLabel`, `clearTip`, `closeLabel`, `closeTip`, `words` | words that are the same everywhere: the kit asks them to the addon with `KitSettings.text` |
| `iconOnly`, `noCheck`, `bare`, `framed` | variants |
| `wheelStep`, `noScrollbar`, `scrollbar`, `headerHeight`, `pool`, `maxPool` | the same for all, in the kit |

## Not there yet

Options of the tables above that a component here does not have yet, because what they need comes with a later step. Until then it refuses
them as any option it does not have; the step that brings them takes its line away.

| Option | Components | Step |
|---|---|---|

**A Menu, a Dialog, a Drawer and a Window have no `onOpen`** (approved by the owner, 2026-12-28). Only the addon opens one, with `Set("open", true)` or `window:Open()`: there is no other moment to tell. The menu of a button tells
`onClick` before it opens.

**What appears over the page (K3.6), approved by the owner, 2026-12-28.**

- **A Tooltip has one method, `Attach(frame)`** (approved by the owner, 2026-12-28): it becomes the tooltip of that frame. For a component of the kit the option `tooltip` is enough.
- **A Toast has no `title`** (the table has none for it): the first of several lines of `text` is the title.
- **A Toast made on `UIParent`** is in the pile at the bottom left of the screen, three at most, and the kit releases it when it is gone. Made on anything else it lies there.
- **An Alert does not go away by itself** (the table gives `seconds` only to Toast and Message, and the approved page shows it in the page).
- **A Dialog with no `closable`** has no cross and closes with Escape; `true` adds the cross; `false` leaves only its buttons. A button closes it unless its `onClick` gives `false`; a button of a Drawer leaves it open.
- **A Drawer has `text`** (approved by the owner, 2026-12-28), as a Dialog has: words over its `children`, on more lines when they are long.
- **A Drawer has no `placement`** (approved by the owner, 2026-12-28): its variants `left` and `right` say it.

**The window (K3.7), approved by the owner, 2026-12-28.**

- **A Window has methods, not only options** (approved by the owner, 2026-12-28): `Open`, `Close`, `IsOpen`, `Content`, `Above`, `TitleBar`, `Form`. A TitleBar has `Add`, `Remove`, `Arrange`.
- **It is a real window only on `UIParent`.** In a page it lies as a part of it, as the gallery shows it.
- **The first place is the middle of the screen.** Without `width` and `height` a `full` one is 760 × 520 and not less than 480 × 320, a `compact` one 320 × 240 and not less than 200 × 120.
- **A TitleBar without `title` says the name of the addon** (`KitSettings.name`), and without `icon` it has its logo.
- **The edge of a window that is pulled is a full line** (approved by the owner, 2026-12-28). The approved page has it dashed; there is no dashed shape among the media.
- **A press brings a window over those of the other addons too.**
- **A Nav has groups** by [titles among its choices](#what-the-player-chooses-or-writes) (approved by the owner, 2026-12-28), and no levels.
- **Between a Nav and the page there is no line**: who wants one puts a Divider there.
- **`id` takes a text or a number**, as the `id` of a choice.

**The data (K3.8), approved by the owner, 2026-12-28.**

- **A column can also say `minWidth`** (approved by the owner, 2026-12-28), the least it is when it has no `width` (48 points without it). It is the only new word of a column.
- **Columns are shown or hidden by the ones given** (approved by the owner, 2026-12-28): in the first version only the addon does it, not the player, who cannot resize them either. A button with a `menu` of ticks can change `columns`.
- **A click on a header sorts, another turns the order**; `onSort` is `(widget, column, descending)`. With `id` the order is kept under the setting `table.<id>`.
- **The `menu` of a Table is that of a row**, at the right button, after `onRowClick`; a choice's `onClick` is `(widget, id, datum)`, one argument more than elsewhere.
- **`value` of a Table is chosen only with `onChange`**, as the rows of a List; a click chooses one.
- **A tree starts closed**, and right and left of the keyboard open and close it. **The numbers of a column at the `end`** are in the font of numbers.
- **`makeRow` and `fillRow` draw over the cells**; `fillRow` also gets `places`, where each column is: `places[id] = { left, width }`.
- **A Sheet is a text that is read**, as the approved page and the catalogue say, not a grid of cells that are written in (an editable table is for later in the catalogue). A row is a text, `{ title }`, `{ text, token }` or `{ text, value }`.
- **A CopyBox asks two more texts** (approved by the owner, 2026-12-28): `KIT_COPY` for the tooltip of its button and `KIT_COPY_ALL` for the button of many lines.
- **A point of a LineChart** is a number, or `{ x, y, text }`, `text` the words under the axis; `false` is a hole. There is no option for the words under the axis.
- **A BarChart takes the same series and points** (K3.26, *proposed*). With `range` a point is `{ from, to, x, text }`. Two words of a series are its own: **`line = true`** draws it as a line over the columns, and **`group`** names its pile, so that with `stacked` there are piles side by side.
- **What is filled under a line is a word of its series** (K3.28, *proposed*): `area` (`zero`, `bottom` or `top`), `band` (the `id`, the name or the place of the series it goes to) and `fade` (true). **`stacked` is of the chart**: it says how the series stand to each other. Then `area`, `band` and `fade` of what is stacked are not heard, and a series with `line = true` is a line over the piles. A line over the columns of a BarChart fills nothing.

**More lines (K3.27), proposed.** How they look is in [the rules](look.md#more-lines).

- **`dash`, `gaps` and `point` are words of a series**, `curve`, `tokenOf`, `tokenBetween` and `entry` of the chart. A line over the columns of a BarChart takes the three words too, and has no curve.
- **`dash`** is `true` for dashes, or `"dots"`. **`gaps`** is a distance in x: a hole whose two values are at most that far apart is joined with weak dots; longer, or without it, it stays empty. **`point`** is `circle`, `square`, `diamond`, `triangle` or `star`.
- **A curve never goes beyond the two values it joins**, and passes through every point. With `step` a value holds until the next x; the step in the middle of the two is not made.
- **`tokenOf(value, id, x)`** colours the points, and the dot of a value alone; with it, a series without a `point` has circles. **`tokenBetween`** colours a part of a line, which is then in dashes too. Neither is asked of a hidden value; an answer that is no token is the colour of the series.
- **`entry`** happens at the first drawing that is seen, never for new data, and not with the animations off.
- **`tip = "none"`** takes away the tooltip and the pointer.
- **The variant `spark`** is a line in a row: no axes, legend, title or goals, 120 by 24 without a size, its own `min` and `max` or from zero. The pointer says the values, and a press goes to the row under it.

**Compositions and pieces of the game (K3.9), approved by the owner, 2026-12-28.**

- **`width` for Field, Form and Toolbar** (approved by the owner, 2026-12-28), added in the table above.
- **The variant of Field, Form, Toolbar and AppearanceForm is `plain`**: [the catalogue](catalogue.md) gives them none.
- **A row of a Form that depends on another** (approved by the owner, 2026-12-28) is an entry of `children` with three more words:

| Word | What it is |
|---|---|
| `needs` | the control it depends on, or a Field: its first control |
| `is` | the value, the list of values or the function of the value for which the row is on; without it, any value but `false` and an empty one |
| `hide` | flag: a row that is off is not shown, instead of disabled |

- **A Form follows the values at the next frame**, whoever changes them; it calls no `onChange` and keeps the values of a row that is off.
- **`power` of a StatusBar** is `self`, `ally` (a friend), `neutral`, `hostile`, `boss` (one that can be fought: a friendly boss is `ally`, one taken by others `tapped`), `tapped` or `unknown` for health, `mana`, `rage` or `energy` for a resource. Its colours are those the owner chose for the bars of a player
  ([ADR 0004](adr/0004-the-rules-of-the-look.md)).
- **The scale of the AppearanceForm is applied when the slider is let go**, not while it is dragged: the window under the hand does not change size.
- **An IconSlot has no cooldown** (no option says it). A buff and a debuff differ by the colour of the line, and by their sign only in an empty slot: a picture the client does not have is the question mark of the game.
- **The word of a required field** is the text `KIT_REQUIRED` (approved by the owner, 2026-12-28), else an asterisk ([the texts the kit asks](look.md#the-texts-the-kit-asks)).

**The bar of a cast (K3.21), proposed.**

- **A CastBar has one method, `Under(frame)`**: it puts it under that frame, from side to side. It is no part of a UnitFrame: the addon makes both, and hides it to turn it off.
- **`ns.Kit.Casts.Follow(bar, unit)`** shows what a unit casts from then on, `Casts.Leave(bar)` ends it. `Casts.Give(bar, unit)` asks once, for an addon that hears the events by itself. They never touch `cooling`.
- **`notInterruptible`** has the word of the game, though it says a no: a value the game hides cannot be turned round, and `locked` is of a window.
- **`text`, `texture`, `duration` and `notInterruptible` may be hidden**; `value` and `max` not: they are for made-up casts.

**A menu has no separators**: the approved page has none, and [a title](#what-the-player-chooses-or-writes) parts its choices.

**The marks along the health (K3.14).** The option `marks` of a StatusBar was approved by the owner on 2026-12-28, with [the look and the scale of the marks](look.md#the-bars-of-who-is-on-the-screen), and so was the rest here.

- **`marks` draws short and long marks along the health**, also when the game hides `max`: then the game places them itself, a frame or more later, and nobody reads the value. The bar draws none for a variant that is not `health`, for a `min` that is not 0, and without `max`.
- **What the smallest mark is worth is under the bar, at its left**, because a StatusBar has no square with the level. So the bar is higher by 17 points in `md` and 15 in `sm`; always when `max` is hidden, because nobody knows whether there are marks.
- **`large`**: a hidden health has marks up to 100,000, and with `large` up to 1,000,000. The marks of every scale are made ready, so it costs half as much again. Over the limit there is no mark and no worth.
- **On a short bar** the short marks go away first, then all of them, when two would be nearer than the 2.9 points of the rules.
- **Give `max` when it changes, not together with each `value`.** Nobody can say whether a hidden `max` is the one of before, so each one takes the marks away until the game has placed them again.
- **Two texts**, `KIT_WORTH_THOUSANDS` and `KIT_WORTH_MILLIONS`, for "2k" and "2m" ([the texts the kit asks](look.md#the-texts-the-kit-asks)).

**What a shield absorbs (K3.18).** The owner asked for the white on 2026-12-29; the name of the option, `absorb`, and the value `boss` of `power` are proposed.

- **`absorb` makes the end of the health white**, as long as what the shield can still take, up to all of the health. The number and the height of the bar do not change. Only for the variant `health`, with a `min` of 0; 0 or nothing draws nothing.
- **It takes hidden values as they are**, as `value` and `max` do. Give it at `UNIT_ABSORB_AMOUNT_CHANGED`; the variant `shield` is another thing, a bar that measures the shield alone.
- **Give it by its name when it may be `nil`**, `bar:Set("absorb", UnitGetTotalAbsorbs(unit))`: a `nil` in the table given to `Set` is not seen, and the white of before would stay.

**The frame of a unit (K3.20).** Its look is in [the rules](look.md#the-frame-of-a-unit). The names of its options, `colours`, `number`, `resource`, `who` and the others, are proposed.

- **It is told everything and asks the game nothing.** `ns.Kit.Units.Give(frame, unit)` asks for it and gives it, all or only what moves: `"health"`, `"resource"`, `"range"`. Give all of it when the unit, its greatest health or its level changes.
- **It cannot be pressed.** It lies on the protected button of the addon, which chooses the unit; `chosen` draws the line around it.
- **It takes hidden values as they are**: `value`, `max`, `missing`, `absorb`, `incoming`, `resourceValue`, `resourceMax`, `inRange`, `flagged`. A name, a level or a class that is hidden is not known.
- **The effects are lists for made-up people, and the client's own rows for real ones** (K3.22, below). A `pet` has none.

**The charts with axes (K3.24), proposed.** Every option but `series` is the same in each of them, because it belongs to [the part they stand on](../UI/README.md#a-chart-with-axes). How they look is in [the rules](look.md#a-chart-with-axes).

- **The second line of the title is `note`**, and not `detail` as the roadmap had it: `note` is that in a Card and a Window already, and one thing has one name.
- **`min` and `max` hold an end, `atLeast` and `atMost` advise it.** An advised end takes the place of the zero the axis has otherwise, is rounded out to a step, and gives way to a value beyond it. A held end does not: what is out is drawn on the edge.
- **`step`** counts from zero. Where its lines have no room they are 2, 5, 10… times as far, so hundreds are never drawn and each is still a multiple of what was asked. With `log` it says nothing.
- **`scale` says one thing**: `log` and `names` are of the values, `time` of the x.
  - `log`: each power of ten is as far from the next. A value of zero or less has no place on it: it is drawn on the lower edge, never decides where the scale begins, and under the pointer its true number is read. A goal of zero or less is not drawn.
  - `names`: the values are whole numbers and `format` gives the name of each; one for which it gives nothing has no line. It goes from the least to the greatest value, with no zero.
  - `time`: `x` is a moment, in seconds since 1970, as `time()` and `GetServerTime()` give it. Round moments of the player's computer are written, from the second to the year, in the words of [`KIT_TIME_…`](look.md#the-texts-the-kit-asks), and not the `text` of the points. Two points are as far as they really are: a missing day leaves its room, and a day of 23 or 25 hours is a hair narrower or wider, with its word still at midnight.
- **`lines`**: a goal is on the axis, so it widens it, unless `min` or `max` holds it out: then it is not drawn. Its name is at the end of the line, its number after its name in the legend. It is in no tooltip.
- **Words that do not fit**: a number at the left is never cut; a name there is cut at a third of the chart. Under the chart some are left out, never the last. The title and the names of the axes are cut where the chart ends.

**The legend and the tooltip of a chart (K3.25), proposed.** The same in every chart, because they belong to [the parts it holds](../UI/README.md#a-chart-with-axes). How they look is in [the rules](look.md#the-legend-the-tooltip-and-the-wait-of-a-chart).

- **Without any of these options a chart is as it was**: the names under it, and in the tooltip every series at that x.
- **A name is pressed only with `toggle`.** The one that is hidden is struck through and weaker, and keeps its colour, as every other does. The scale is made again from what is drawn; the x stay those of all the series. The pointer on a name, or the keyboard, leaves the other lines faint. All hidden, the chart says `KIT_ALL_HIDDEN` over the scale of all.
- **What is hidden is remembered by `id`**, else by the name, else by the place (a name the game hides cannot be compared, and a name that comes twice is the second's place). So new data keep the choice, also when a series is missing for a while.
- **`onChange(chart, off)`** tells the list of what the player hid, after each press. Never after a `Set`. Save it and give it back with `off`.
- **A goal of `lines` cannot be hidden**: it is no series, it is where the series are measured against, so it stays on the scale.
- **With the keyboard** the names are one stop of Tab of `form`: the arrows move along them and Space presses one.
- **`legendValues`** writes the last value that is there, with `format`; a hole is passed over and a value the game hides is one. A number is never cut: without room it is left out.
- **At a side** the names are one column of at most a third of the chart, cut where they are longer. A column higher than the chart goes under it instead.
- **`tip = "point"`** says the point within 12 of the pointer, with those at the very same place; far from all, nothing. There is no line down the chart.
- **`tipText(at)`** receives `{ x, text, values = { { id, text, value }, ... } }` of what is said, without the holes and the hidden series, and gives a text (with new lines for more), `{ text, token }`, or nothing. An error in it goes to the game, and the chart says the rest.
- **`loading`** puts `KIT_LOADING` and a bar in place of the drawing, the title stays: a Progress when `progress` says how far, else a Placeholder.

**Round charts (K3.29), proposed.** How they look is in [the rules](look.md#round-charts), what they are made of in [UI/README.md](../UI/README.md#round-charts).

- **A `DonutChart` takes the points of a series as its parts**: `{ y, text, id, token }`. Each has the colour of its place, or its own `token`. `ring` and `pie` take one series, `rings` up to three, the first outside, each with a total of its own; a part has the name and the colour of its place in all of them. More series is an error of the addon.
- **At most 6 parts.** Of more, the first five stay and the others are one part, called by the text `KIT_OTHERS` of the addon. Without that text it has no name.
- **A part of zero** has no slice and stays in the legend. **One part alone** goes all the way round, with no gap. **When nothing is over zero** the ring is empty, with `empty` in its middle and no legend.
- **A value that is hidden, missing or under zero is a hole**: no slice, and then the chart says neither the total nor any share, because nobody can know them. A readable one under zero is still written by `legendValues`.
- **`middle` and `middleText`** are for `ring`. Without `middle` it is the total, by `format`. Smaller where it does not fit, never cut: without room it is left out.
- **The share** in the tooltip is a whole percent: `<1%` for less than a half, and never 100 % when there is another part.
- **`toggle`** hides a part, and the others share the whole. `off` and `onChange` have the parts, by `id`, else name, else place.
- **A `RadarChart`** has one scale for all, from zero, or from the least when it is under it; `min`, `max`, `atMost` and `step` as on an axis. `radar` takes up to 3 profiles, `polar` one series of up to 6 parts: more is an error of the addon. The names around are the `text` of the points, never out of the chart: cut, or left out where they lie on another.
- **A `radar` with a hole** has its line open there and is not filled: a shape closed over a value that nobody knows would say one. `dash` and `point` of a series are as in a LineChart.
- **A `polar`** answers in the whole room of a part, up to the edge of the chart, so a small one is easy to find.
- **A `ProgressRing`** has the options of `Progress`, and `text`, its name under the number. Without `format` the number is the percent, rounded down: 100 % is said only when the goal is reached, and more when it is passed. With a hidden value or no goal the ring is empty, and only `format` can write something.

**Points, bubbles and the heatmap (K3.30), proposed.** How they look is in [the rules](look.md#points-bubbles-and-the-heatmap), what they are made of in [UI/README.md](../UI/README.md#points-bubbles-and-the-heatmap).

- **A `ScatterPlot` has two axes of numbers.** That at the left is told as in a LineChart; that at the bottom has the same words with an x before them. The goals of `lines` are on the left axis only. `scale` and `xScale` are `log`, `names` or `time`; a moment is of x.
- **A point is `{ x, y, size, text, id }`.** Without a value in `x` or in `y`, or with one the game hides, it is not drawn. With more series than one, those without a `point` take circle, triangle, square, diamond and star in turn.
- **`size` is for bubbles**: the area follows it. The greatest size of all the series is the largest bubble (18 from its centre, or a tenth of the chart when that is less), and none is smaller than 4. Zero, under zero, hidden or missing: no bubble, and it decides no scale.
- **The larger bubbles lie under the smaller**, at most 11 deep: the smallest of more lie at the same depth. A bubble at an end of a scale is whole.
- **`zones`** part the plot at `x` and `y`, which widen the scales unless their ends are held. A parting out of a held end leaves only the side it is on. A name that does not fit is cut, and left out in a zone narrower than 24.
- **`tokenOf(y, id, x, size, point)`** has the words of the other charts, in its own order: `id` is that of the series, `point` that of the point.
- **Under the pointer**: the nearest point within 12, or the smallest bubble it is over. All those at the same place are said, ten of them by name, then `+3`.
- **A ScatterPlot has no `legendValues`**: a set of points has no last value. It has no entry.
- **The cells of a `Heatmap` are squares**, so its grid can be narrower or lower than its room: it is then in the middle of it, and the title stays where it was.
- **A series of a `Heatmap` is a row**, the first at the top; `x` of its points says the column, without it their place. The words under a column are the `text` of its points.
- **The colour goes from zero to the greatest value**, or from the least when it is under zero: there are no two colours for under and over zero. `min` and `max` hold the ends.
- **A cell without a value has a short line and no colour**, and the tooltip says an en dash. There are no numbers in the cells, and no entry.
- **When there is less room than cells**, those next to each other are drawn as one, with the value furthest from zero, and the tooltip says the cell that value is of.
- **`legend`** of a Heatmap is the scale of its colour, with the least and the greatest written. It has no series to hide.

**The effects on a unit and the heals on their way (K3.22), proposed.** Their look is in [the rules](look.md#the-frame-of-a-unit).

- **`ns.Kit.Effects.Follow(frame, unit, how)`** shows the effects of a unit from then on, `Effects.Leave(frame)` ends it, and so does releasing the frame. `how.heals` is the list of the numbers of the spells that go to the right when the player cast them; `how.lacking` what the unit should have, `{ { spells = { ... }, texture = file }, ... }`: any number of `spells` will do, and the first of the list that lacks is shown. Without `how` only what harms and what helps.
- **The kit has no list of spells.** Which effects the player can give, with their ranks and what takes their place, and which of their spells are heals, is of the addon. It gives `lacking` only for who should have them, and calls `Follow` again when the player learns a spell.
- **Call it out of a fight.** The rows are made there, about 40 small frames for each unit. In a fight a frame that has them can go to another unit; one that has not waits for the end.
- **`harmful`, `helpful` and `heals` also take tables** (*proposed*): `{ kind = "poison", count = 3, texture = file }` for what harms, `{ texture = file, count = 5 }` for what helps, and `count` with a heal. A count is written from 2. `texture` of what harms is seen when the player chose the pictures of the spells.
- **Stylized signs or the spells' own pictures** is the player's setting `harmIcons` ([the rules](look.md#what-the-player-chooses)), not an option of the frame: every frame follows it, and the AppearanceForm has its row.
- **Do not set `lacking` on a frame that follows a unit**: `Effects` does. `lackingEdge` is of the addon, a choice of the player.
- **`incoming`** has the rules of `absorb`. `Units.Give(frame, unit, "health")` gives both: call it at `UNIT_HEAL_PREDICTION` too.
- **`frame:Strip(name)`**, of K3.20, is no more there: the frame fills its strips by itself.

**The frames on the screen: groups, pets, and moving them (K3.23), proposed.** `ns.Kit.UnitSet` is no component: it puts together the frames and the bars of the casts above, on protected buttons, in place of those of the game. Its look is in [the rules](look.md#the-frames-on-the-screen).

- **`UnitSet.Set(id, options)`** for `"player"`, `"target"`, `"focus"`, `"group"` or `"pets"`: `on`, and how. The table is all that is wanted of it, so give all of it each time. Without a call nothing is made and the frames of the game stay.

| Options | Of |
|---|---|
| `on`, `name` (false: not shown), `colours`, `number`, `format`, `lackingEdge`, `heals`, `lacking` | all; the meanings are those of a UnitFrame and of `Effects.Follow` |
| `width`, `height` | all but the pets, which take them from the group; for the group without them, by how many they are |
| `casts` (false: no bar of the cast) | player, target, focus |
| `columns`, `role` (false: not shown), `solo` (alone, you see yourself in it) | the group; the pets take `columns` from it |

- **The kit keeps only the places**, `frame.<id>` of the settings. What is on and how is saved by who uses it, and given at each login.
- **`UnitSet.Unlock()`, `Lock()`, `Home(id)`** move them, stop it, and put one or all back. `Unlock` gives false in a fight. `UnitSet.Changed` says that they were unlocked or locked, also by a fight.
- **Call it when you like, also in a fight.** What the frames look like changes at once; what the client forbids, turning on and off, sizes, places, is done when the fight ends. `UnitSet.Waits()` says whether something is left.
- **Who comes, leaves or changes place in a fight is put in order by the client.** The kit made the buttons, the frames and the rows of effects before. A group of a raid that nobody was in and that somebody enters in a fight is seen at its end, unless it is the first after those with somebody.
- **`lacking` of the group is for everybody in it**: one list that says "of a mage" or "of who has mana" is not there. Leave it out when not all should have it.
- **`ns.Kit.Units.Follow(frame, unit, how)`** has a UnitFrame of your own follow a unit, with its health, its resource, its distance and whether it is the target, and `Units.Leave(frame)` ends it. `how.without` lists the options it does not give, `{ "role", "text" }`. `UnitSet` uses it.
- **`ns.Kit.Movable`** and **`ns.Kit.UnitGroup`** are its two parts, a place that is moved and a group. An addon needs them only for a frame of its own that is moved in the same way.

**A row of chips, and the words of a field at its left (K3.13).** The component `ChipGroup` and the variant `horizontal` of a Field were approved by the owner on 2026-12-28, and so was the rest here.

- **A ChipGroup** is one [Chip](#chip) for each choice, `choice` or `filter`, in a row that goes to a new line where it has no room. It is as wide as `width` says or its anchors, else all on one line; a chip wider than that is cut, and a `badge` that does not fit in it is not shown. Without `multiple` a click on the chosen one leaves it chosen, as in a RadioGroup. It is one stop of Tab, as a ButtonGroup.
- **A choice cannot be taken away** from a ChipGroup: that would need a new option. A chip of its own with `closable` does it.
- **`badge` and `error` of a Chip**, which the group needs: the number of a choice after its words, and the red line of a group with `error` (a `filter` chip has no line: its square turns red).
- **A `horizontal` Field** has its label at the left, and the control with the hint and the error at the right; where there is no room for both, the label goes over. In a Form the labels of the `horizontal` fields have one column, as wide as the widest of them, also of a row that is hidden now. A word of a required field goes under the label when the column has no room for both.
- **The AppearanceForm keeps its own layout**: its controls are at the right edge of the page, each with its words and its note at the left of it and in the middle. A Field would put them after the column of the labels, with the note under the control: another look.

The owner's rule for a name (2026-12-28): **Bootstrap's when Bootstrap has one for the same thing, else the one we propose.** A name is Bootstrap's as [its documentation](https://getbootstrap.com/docs/6.0/) writes it, and a new one enters with the owner's yes. Names only: structure and behaviour are ours. The names that changed for it ([K3.12](roadmap/K3-widgets.md#k312--the-names-of-bootstrap)), for who reads older notes:

| What | Old | New |
|---|---|---|
| component | `SidePanel` | `Drawer` |
| component | `Slider` | `Range` |
| component | `SegmentedButtons` | `ButtonGroup` |
| component | `ProgressBar` | `Progress` |
| component | `Skeleton` | `Placeholder` |
| component | `Notice` | `Alert` |
| component | `Disclosure` | `Accordion` |
| component | `FormField` | `Field` |
| component | `Navigation` (the family keeps the name) | `Nav` |
| outcome: variants, tokens, signs | `ok`, `warn`, `err` | `success`, `warning`, `danger` |
| token | `on-error` | `on-danger` |
| option | `veil` | `backdrop` |
| variant of Dialog | `without-veil` | `without-backdrop` |
| option (also of `Kit.Popup`, `Kit.Tip.Attach`, `Kit.Place.Beside`) | `side` | `placement` |

## What is built

<!-- begin: tools/components_page.py -->

A usual value of — is decided by the variant, or by what is in the component.

### Text

Family Base; variants `body`, `title`, `heading`, `caption`, `label`, `number`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `body`, `title`, `heading`, `caption`, `label`, `number` | `body` |
| `size` | `sm`, `md` | `md` |
| `align` | `start`, `center`, `end` | `start` |
| `font` | font | — |
| `fontSize` | number from 0 | — |
| `maxLines` | number from 0 | — |
| `text` | text | needed |
| `token` | token | — |
| `width` | number from 0 | — |
| `wrap` | flag | — |

### Icon

Family Base; variants `outlined`, `filled`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `outlined`, `filled` | `outlined` |
| `size` | `sm`, `md` | `md` |
| `icon` | icon | needed |
| `text` | text | — |
| `token` | token | `text-2` |
| `width` | number from 0 | — |

### Divider

Family Base; variants `horizontal`, `vertical`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `horizontal`, `vertical` | `horizontal` |
| `height` | number from 0 | — |
| `token` | token | `border-subtle` |
| `width` | number from 0 | — |

### Layout

Family Base; variants `row`, `column`, `flow`, `grid`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `row`, `column`, `flow`, `grid` | `row` |
| `align` | `start`, `center`, `end`, `stretch` | — |
| `children` | children | needed |
| `gap` | space | `sm` |
| `height` | number from 0 | — |
| `justify` | `start`, `center`, `end`, `between` | `start` |
| `padding` | space | `0` |
| `perRow` | number from 1 | `3` |
| `width` | number from 0 | — |

### Placeholder

Family Base; variants `line`, `block`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `line`, `block` | `line` |
| `size` | `sm`, `md` | `md` |
| `height` | number from 0 | — |
| `width` | number from 0 | — |

### Spinner

Family Base; variants `ring`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `ring` | `ring` |
| `size` | `sm`, `md` | `md` |
| `token` | token | `control-active` |

### ScrollArea

Family Base; variants `with-its-bar`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `with-its-bar` | `with-its-bar` |
| `children` | children | needed |
| `height` | number from 0 | — |
| `padding` | space | `xs` |
| `width` | number from 0 | — |

### Button

Family Actions; variants `secondary`, `primary`, `outline`, `text`, `danger`; sizes `sm`, `md`, `lg`; states `disabled`, `loading`, `focus`, `pressed`, `hover`, `on`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `secondary`, `primary`, `outline`, `text`, `danger` | `secondary` |
| `size` | `sm`, `md`, `lg` | `md` |
| `chosen` | flag | `false` |
| `confirm` | text | — |
| `disabled` | flag | `false` |
| `fontSize` | number from 0 | — |
| `form` | form | — |
| `icon` | icon | — |
| `loading` | flag | `false` |
| `menu` | list | — |
| `minWidth` | number from 0 | — |
| `onClick` | call | — |
| `text` | text | needed |
| `tooltip` | tip | — |
| `width` | number from 0 | — |

### IconButton

Family Actions; variants `plain`, `filled`, `close`; sizes `sm`, `md`; states `disabled`, `focus`, `pressed`, `hover`, `on`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `plain`, `filled`, `close` | `plain` |
| `size` | `sm`, `md` | `md` |
| `chosen` | flag | `false` |
| `disabled` | flag | `false` |
| `form` | form | — |
| `icon` | icon | needed |
| `menu` | list | — |
| `onClick` | call | — |
| `tooltip` | tip | — |

### ButtonGroup

Family Actions; variants `text`, `icon`; sizes `sm`, `md`; states `disabled`, `focus`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `text`, `icon` | `text` |
| `size` | `sm`, `md` | `md` |
| `choices` | list | needed |
| `disabled` | flag | `false` |
| `form` | form | — |
| `multiple` | flag | `false` |
| `onChange` | call | — |
| `perRow` | number from 1 | — |
| `tooltip` | tip | — |
| `value` | ids | — |
| `wrap` | flag | `true` |

### Toolbar

Family Actions; variants `plain`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `plain` | `plain` |
| `children` | children | needed |
| `form` | form | — |
| `gap` | space | `sm` |
| `width` | number from 0 | — |

### Progress

Family Feedback; variants `accent`, `success`, `warning`, `danger`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `accent`, `success`, `warning`, `danger` | `accent` |
| `size` | `sm`, `md` | `md` |
| `format` | call | — |
| `max` | number from 0 | `100` |
| `token` | token | — |
| `value` | number | `0` |
| `width` | number from 0 | — |

### LineChart

Family Charts; variants `one-or-more-lines`, `spark`; sizes `md`; states `loading`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `one-or-more-lines`, `spark` | `one-or-more-lines` |
| `size` | `md` | `md` |
| `atLeast` | number | — |
| `atMost` | number | — |
| `curve` | `straight`, `smooth`, `step` | `straight` |
| `empty` | text | — |
| `entry` | `even`, `slowing` | — |
| `form` | form | — |
| `format` | call | — |
| `height` | number from 0 | — |
| `legend` | `bottom`, `top`, `left`, `right`, `none` | `bottom` |
| `legendValues` | flag | `false` |
| `lines` | list | — |
| `loading` | flag | `false` |
| `max` | number | — |
| `min` | number | — |
| `note` | text | — |
| `off` | ids | — |
| `onChange` | call | — |
| `progress` | number from 0 to 1 | — |
| `scale` | `log`, `names`, `time` | — |
| `series` | list | — |
| `stacked` | flag | `false` |
| `step` | number from 0 | — |
| `text` | text | — |
| `tip` | `all`, `point`, `none` | `all` |
| `tipText` | call | — |
| `toggle` | flag | `false` |
| `tokenBetween` | call | — |
| `tokenOf` | call | — |
| `width` | number from 0 | — |
| `xText` | text | — |
| `yText` | text | — |

### BarChart

Family Charts; variants `columns`, `bars`; sizes `md`; states `loading`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `columns`, `bars` | `columns` |
| `size` | `md` | `md` |
| `atLeast` | number | — |
| `atMost` | number | — |
| `empty` | text | — |
| `form` | form | — |
| `format` | call | — |
| `height` | number from 0 | — |
| `legend` | `bottom`, `top`, `left`, `right`, `none` | `bottom` |
| `legendValues` | flag | `false` |
| `lines` | list | — |
| `loading` | flag | `false` |
| `max` | number | — |
| `min` | number | — |
| `note` | text | — |
| `off` | ids | — |
| `onChange` | call | — |
| `progress` | number from 0 to 1 | — |
| `range` | flag | `false` |
| `scale` | `log`, `names`, `time` | — |
| `series` | list | — |
| `stacked` | flag | `false` |
| `step` | number from 0 | — |
| `text` | text | — |
| `tip` | `all`, `point`, `none` | `all` |
| `tipText` | call | — |
| `toggle` | flag | `false` |
| `tokenOf` | call | — |
| `values` | flag | `false` |
| `width` | number from 0 | — |
| `xText` | text | — |
| `yText` | text | — |

### DonutChart

Family Charts; variants `ring`, `pie`, `rings`; sizes `md`; states `loading`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `ring`, `pie`, `rings` | `ring` |
| `size` | `md` | `md` |
| `empty` | text | — |
| `form` | form | — |
| `format` | call | — |
| `height` | number from 0 | — |
| `legend` | `bottom`, `top`, `left`, `right`, `none` | `bottom` |
| `legendValues` | flag | `false` |
| `loading` | flag | `false` |
| `middle` | text | — |
| `middleText` | text | — |
| `note` | text | — |
| `off` | ids | — |
| `onChange` | call | — |
| `progress` | number from 0 to 1 | — |
| `series` | list | — |
| `text` | text | — |
| `tip` | `all`, `point`, `none` | `all` |
| `tipText` | call | — |
| `toggle` | flag | `false` |
| `width` | number from 0 | — |

### RadarChart

Family Charts; variants `radar`, `polar`; sizes `md`; states `loading`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `radar`, `polar` | `radar` |
| `size` | `md` | `md` |
| `atMost` | number | — |
| `empty` | text | — |
| `form` | form | — |
| `format` | call | — |
| `height` | number from 0 | — |
| `legend` | `bottom`, `top`, `left`, `right`, `none` | `bottom` |
| `legendValues` | flag | `false` |
| `loading` | flag | `false` |
| `max` | number | — |
| `note` | text | — |
| `off` | ids | — |
| `onChange` | call | — |
| `progress` | number from 0 to 1 | — |
| `series` | list | — |
| `step` | number from 0 | — |
| `text` | text | — |
| `tip` | `all`, `point`, `none` | `all` |
| `tipText` | call | — |
| `toggle` | flag | `false` |
| `width` | number from 0 | — |

### ScatterPlot

Family Charts; variants `points`, `bubbles`; sizes `md`; states `loading`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `points`, `bubbles` | `points` |
| `size` | `md` | `md` |
| `atLeast` | number | — |
| `atMost` | number | — |
| `empty` | text | — |
| `form` | form | — |
| `format` | call | — |
| `height` | number from 0 | — |
| `legend` | `bottom`, `top`, `left`, `right`, `none` | `bottom` |
| `lines` | list | — |
| `loading` | flag | `false` |
| `max` | number | — |
| `min` | number | — |
| `note` | text | — |
| `off` | ids | — |
| `onChange` | call | — |
| `progress` | number from 0 to 1 | — |
| `scale` | `log`, `names`, `time` | — |
| `series` | list | — |
| `sizeFormat` | call | — |
| `sizeText` | text | — |
| `step` | number from 0 | — |
| `text` | text | — |
| `tip` | `all`, `point`, `none` | `all` |
| `tipText` | call | — |
| `toggle` | flag | `false` |
| `tokenOf` | call | — |
| `width` | number from 0 | — |
| `xAtLeast` | number | — |
| `xAtMost` | number | — |
| `xFormat` | call | — |
| `xMax` | number | — |
| `xMin` | number | — |
| `xScale` | `log`, `names`, `time` | — |
| `xStep` | number from 0 | — |
| `xText` | text | — |
| `yText` | text | — |
| `zones` | list | — |

### Heatmap

Family Charts; variants `grid`; sizes `md`; states `loading`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `grid` | `grid` |
| `size` | `md` | `md` |
| `empty` | text | — |
| `format` | call | — |
| `height` | number from 0 | — |
| `legend` | `bottom`, `top`, `left`, `right`, `none` | `bottom` |
| `loading` | flag | `false` |
| `max` | number | — |
| `min` | number | — |
| `note` | text | — |
| `progress` | number from 0 to 1 | — |
| `series` | list | — |
| `text` | text | — |
| `tip` | `all`, `point`, `none` | `all` |
| `tipText` | call | — |
| `token` | token | `series-1` |
| `width` | number from 0 | — |
| `xText` | text | — |
| `yText` | text | — |

### Range

Family Choices; variants `free`, `with-steps`; sizes `sm`, `md`; states `disabled`, `focus`, `dragged`, `pressed`, `hover`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `free`, `with-steps` | `free` |
| `size` | `sm`, `md` | `md` |
| `disabled` | flag | `false` |
| `form` | form | — |
| `format` | call | — |
| `max` | number | `100` |
| `min` | number | `0` |
| `onChange` | call | — |
| `onCommit` | call | — |
| `step` | number from 0.001 | `1` |
| `stepButtons` | flag | `false` |
| `suffix` | text | — |
| `tooltip` | tip | — |
| `value` | number | — |
| `width` | number from 0 | — |

### TextBox

Family Inputs; variants `text`, `number`, `search`, `with-prefix-or-suffix`; sizes `sm`, `md`; states `disabled`, `error`, `focus`, `pressed`, `hover`, `readonly`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `text`, `number`, `search`, `with-prefix-or-suffix` | `text` |
| `size` | `sm`, `md` | `md` |
| `disabled` | flag | `false` |
| `error` | error | `false` |
| `fontSize` | number from 0 | — |
| `form` | form | — |
| `icon` | icon | — |
| `max` | number | — |
| `maxBytes` | number from 0 | — |
| `maxLetters` | number from 0 | — |
| `min` | number | — |
| `onChange` | call | — |
| `onCommit` | call | — |
| `onFocus` | call | — |
| `placeholder` | text | — |
| `prefix` | text | — |
| `readonly` | flag | `false` |
| `step` | number from 1e-06 | `1` |
| `stepButtons` | flag | `false` |
| `suffix` | text | — |
| `tooltip` | tip | — |
| `value` | text | — |
| `width` | number from 0 | — |

### TextArea

Family Inputs; variants `text`, `read-only`; sizes `md`; states `disabled`, `error`, `focus`, `pressed`, `hover`, `readonly`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `text`, `read-only` | `text` |
| `size` | `md` | `md` |
| `disabled` | flag | `false` |
| `error` | error | `false` |
| `fontSize` | number from 0 | — |
| `form` | form | — |
| `height` | number from 0 | — |
| `maxBytes` | number from 0 | — |
| `maxLetters` | number from 0 | — |
| `onChange` | call | — |
| `onFocus` | call | — |
| `placeholder` | text | — |
| `readonly` | flag | `false` |
| `value` | text | — |
| `width` | number from 0 | — |

### CopyBox

Family Inputs; variants `one-line`, `text`; sizes `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `one-line`, `text` | `one-line` |
| `size` | `md` | `md` |
| `form` | form | — |
| `height` | number from 0 | — |
| `text` | text | — |
| `value` | text | — |
| `width` | number from 0 | — |

### Field

Family Inputs; variants `plain`, `horizontal`; states `error`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `plain`, `horizontal` | `plain` |
| `children` | children | needed |
| `error` | error | `false` |
| `form` | form | — |
| `hint` | text | — |
| `required` | flag | `false` |
| `text` | text | — |
| `width` | number from 0 | — |

### Form

Family Inputs; variants `plain`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `plain` | `plain` |
| `children` | children | needed |
| `form` | form | — |
| `width` | number from 0 | — |

### AppearanceForm

Family Inputs; variants `plain`; sizes `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `plain` | `plain` |
| `size` | `md` | `md` |
| `form` | form | — |
| `width` | number from 0 | — |

### Badge

Family Feedback; variants `neutral`, `accent`, `success`, `warning`, `danger`, `number`, `dot`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `neutral`, `accent`, `success`, `warning`, `danger`, `number`, `dot` | `neutral` |
| `size` | `sm`, `md` | `md` |
| `count` | number from 0 | — |
| `fontSize` | number from 0 | — |
| `icon` | icon | — |
| `text` | text | — |

### Chip

Family Feedback; variants `choice`, `filter`, `label`; sizes `sm`, `md`; states `disabled`, `error`, `focus`, `pressed`, `hover`, `on`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `choice`, `filter`, `label` | `choice` |
| `size` | `sm`, `md` | `md` |
| `badge` | text | — |
| `chosen` | flag | `false` |
| `closable` | flag | `false` |
| `disabled` | flag | `false` |
| `error` | error | `false` |
| `form` | form | — |
| `icon` | icon | — |
| `onClick` | call | — |
| `onClose` | call | — |
| `text` | text | needed |
| `tooltip` | tip | — |

### Checkbox

Family Choices; variants `with-text`; sizes `sm`, `md`; states `disabled`, `error`, `focus`, `pressed`, `hover`, `on`, `indeterminate`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `with-text` | `with-text` |
| `size` | `sm`, `md` | `md` |
| `disabled` | flag | `false` |
| `error` | error | `false` |
| `form` | form | — |
| `indeterminate` | flag | `false` |
| `onChange` | call | — |
| `text` | text | — |
| `tooltip` | tip | — |
| `value` | flag | `false` |

### RadioGroup

Family Choices; variants `group`; sizes `sm`, `md`; states `disabled`, `error`, `focus`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `group` | `group` |
| `size` | `sm`, `md` | `md` |
| `choices` | list | needed |
| `disabled` | flag | `false` |
| `error` | error | `false` |
| `form` | form | — |
| `onChange` | call | — |
| `value` | text | — |

### ChipGroup

Family Choices; variants `choice`, `filter`; sizes `sm`, `md`; states `disabled`, `error`, `focus`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `choice`, `filter` | `choice` |
| `size` | `sm`, `md` | `md` |
| `choices` | list | needed |
| `disabled` | flag | `false` |
| `error` | error | `false` |
| `form` | form | — |
| `multiple` | flag | `false` |
| `onChange` | call | — |
| `value` | ids | — |
| `width` | number from 0 | — |

### Switch

Family Choices; variants `with-words`; sizes `sm`, `md`; states `disabled`, `focus`, `pressed`, `hover`, `on`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `with-words` | `with-words` |
| `size` | `sm`, `md` | `md` |
| `disabled` | flag | `false` |
| `form` | form | — |
| `onChange` | call | — |
| `text` | text | — |
| `tooltip` | tip | — |
| `value` | flag | `false` |

### Select

Family Choices; variants `one`, `more-than-one`, `with-search`; sizes `sm`, `md`; states `disabled`, `error`, `focus`, `pressed`, `hover`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `one`, `more-than-one`, `with-search` | `one` |
| `size` | `sm`, `md` | `md` |
| `choices` | list | needed |
| `disabled` | flag | `false` |
| `error` | error | `false` |
| `fontSize` | number from 0 | — |
| `form` | form | — |
| `multiple` | flag | `false` |
| `onChange` | call | — |
| `onClose` | call | — |
| `onOpen` | call | — |
| `open` | flag | `false` |
| `placeholder` | text | — |
| `search` | flag | `false` |
| `tooltip` | tip | — |
| `value` | ids | — |
| `visibleRows` | number from 1 | — |
| `width` | number from 0 | — |

### Card

Family Content; variants `plain`, `outlined`, `with-title`, `with-number`; states `disabled`, `focus`, `pressed`, `hover`, `selected`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `plain`, `outlined`, `with-title`, `with-number` | `plain` |
| `actions` | list | — |
| `children` | children | — |
| `chosen` | flag | `false` |
| `disabled` | flag | `false` |
| `form` | form | — |
| `height` | number from 0 | — |
| `icon` | icon | — |
| `note` | text | — |
| `onClick` | call | — |
| `padding` | space | `card` |
| `texture` | text | — |
| `title` | text | — |
| `width` | number from 0 | — |

### Accordion

Family Content; variants `one`, `accordion`; states `disabled`, `focus`, `pressed`, `hover`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `one`, `accordion` | `one` |
| `children` | children | — |
| `disabled` | flag | `false` |
| `form` | form | — |
| `onClose` | call | — |
| `onOpen` | call | — |
| `open` | flag | `false` |
| `title` | text | needed |

### List

Family Content; variants `plain`, `with-icons`; sizes `sm`, `md`; states `disabled`, `loading`, `focus`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `plain`, `with-icons` | `plain` |
| `size` | `sm`, `md` | `md` |
| `choices` | list | — |
| `disabled` | flag | `false` |
| `empty` | text | — |
| `fillRow` | call | — |
| `form` | form | — |
| `loading` | flag | `false` |
| `makeRow` | call | — |
| `multiple` | flag | `false` |
| `onChange` | call | — |
| `onRowClick` | call | — |
| `rowHeight` | number from 1 | — |
| `rows` | list | — |
| `value` | ids | — |
| `visibleRows` | number from 1 | — |
| `width` | number from 0 | — |

### Sheet

Family Content; variants `text`, `list`, `name-and-value`; sizes `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `text`, `list`, `name-and-value` | `text` |
| `size` | `md` | `md` |
| `height` | number from 0 | — |
| `rows` | list | — |
| `text` | text | — |
| `width` | number from 0 | — |
| `wrap` | flag | `true` |

### Table

Family Data; variants `plain`, `tree`; sizes `sm`, `md`; states `disabled`, `loading`, `focus`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `plain`, `tree` | `plain` |
| `size` | `sm`, `md` | `md` |
| `align` | `start`, `center`, `end` | `start` |
| `columns` | list | — |
| `disabled` | flag | `false` |
| `empty` | text | — |
| `fillRow` | call | — |
| `form` | form | — |
| `height` | number from 0 | — |
| `id` | id | — |
| `loading` | flag | `false` |
| `makeRow` | call | — |
| `menu` | list | — |
| `onChange` | call | — |
| `onRowClick` | call | — |
| `onSort` | call | — |
| `rowHeight` | number from 1 | — |
| `rows` | list | — |
| `search` | flag | `false` |
| `sort` | list | — |
| `tree` | call | — |
| `value` | ids | — |
| `visibleRows` | number from 1 | — |
| `width` | number from 0 | — |

### Tooltip

Family Feedback; variants `text`, `title-and-lines`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `text`, `title-and-lines` | `text` |
| `maxLines` | number from 1 | — |
| `placement` | `left`, `right`, `top`, `bottom` | — |
| `text` | tip | needed |
| `title` | text | — |
| `width` | number from 0 | — |

### Message

Family Feedback; variants `info`, `success`, `warning`, `danger`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `info`, `success`, `warning`, `danger` | `info` |
| `actions` | list | — |
| `seconds` | number from 0 | — |
| `text` | text | needed |

### Toast

Family Feedback; variants `info`, `success`, `warning`, `danger`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `info`, `success`, `warning`, `danger` | `info` |
| `actions` | list | — |
| `closable` | flag | `true` |
| `onClose` | call | — |
| `seconds` | number from 0 | — |
| `text` | text | needed |

### Alert

Family Feedback; variants `info`, `success`, `warning`, `danger`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `info`, `success`, `warning`, `danger` | `info` |
| `actions` | list | — |
| `closable` | flag | `true` |
| `form` | form | — |
| `onClose` | call | — |
| `text` | text | needed |
| `title` | text | — |

### EmptyState

Family Feedback; variants `empty`, `error`, `offline`, `no-permission`; states `loading`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `empty`, `error`, `offline`, `no-permission` | `empty` |
| `actions` | list | — |
| `form` | form | — |
| `icon` | icon | — |
| `loading` | flag | `false` |
| `note` | text | — |
| `text` | text | — |
| `title` | text | — |

### ProgressRing

Family Feedback; variants `accent`, `success`, `warning`, `danger`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `accent`, `success`, `warning`, `danger` | `accent` |
| `size` | `sm`, `md` | `md` |
| `format` | call | — |
| `max` | number from 0 | `100` |
| `text` | text | — |
| `token` | token | — |
| `value` | number | `0` |
| `width` | number from 0 | — |

### StatusBar

Family Game; variants `health`, `resource`, `experience`, `shield`, `plain`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `health`, `resource`, `experience`, `shield`, `plain` | `health` |
| `size` | `sm`, `md` | `md` |
| `absorb` | number | — |
| `format` | call | — |
| `height` | number from 1 | — |
| `incoming` | number | — |
| `large` | flag | `false` |
| `marks` | flag | `false` |
| `max` | number | `100` |
| `min` | number | `0` |
| `power` | `self`, `ally`, `neutral`, `hostile`, `boss`, `tapped`, `unknown`, `mana`, `rage`, `energy` | — |
| `text` | text | — |
| `value` | number | — |
| `width` | number from 0 | — |

### IconSlot

Family Game; variants `item`, `ability`, `buff`, `debuff`; sizes `sm`, `md`; states `disabled`, `focus`, `pressed`, `hover`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `item`, `ability`, `buff`, `debuff` | `item` |
| `size` | `sm`, `md` | `md` |
| `count` | number from 0 | — |
| `disabled` | flag | `false` |
| `form` | form | — |
| `onClick` | call | — |
| `texture` | text | — |
| `tooltip` | tip | — |

### UnitFrame

Family Game; variants `member`, `main`, `pet`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `member`, `main`, `pet` | `member` |
| `absorb` | number | — |
| `away` | flag | `false` |
| `byCurve` | call | — |
| `chosen` | flag | `false` |
| `class` | `warrior`, `paladin`, `hunter`, `rogue`, `priest`, `shaman`, `mage`, `warlock`, `druid` | — |
| `colours` | `relation`, `class`, `wounds` | `relation` |
| `dead` | flag | `false` |
| `flagged` | flag | — |
| `format` | call | — |
| `harmful` | list | — |
| `heals` | list | — |
| `height` | number from 1 | — |
| `helpful` | list | — |
| `inRange` | flag | — |
| `incoming` | number | — |
| `lacking` | text | — |
| `lackingEdge` | flag | `false` |
| `large` | flag | `false` |
| `level` | number | — |
| `marks` | flag | `true` |
| `max` | number | `100` |
| `missing` | number | — |
| `number` | `none`, `missing`, `current`, `both` | — |
| `ownLevel` | number | — |
| `power` | `self`, `ally`, `neutral`, `hostile`, `boss`, `tapped`, `unknown` | `self` |
| `resource` | `mana`, `rage`, `energy` | — |
| `resourceMax` | number | `100` |
| `resourceValue` | number | — |
| `role` | `tank`, `healer`, `damage` | — |
| `text` | text | — |
| `value` | number | — |
| `who` | `player`, `pvp`, `rare`, `elite`, `boss` | — |
| `width` | number from 1 | — |

### CastBar

Family Game; variants `plain`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `plain` | `plain` |
| `casting` | `cast`, `channel` | — |
| `cooling` | flag | `false` |
| `duration` | duration | — |
| `height` | number from 1 | — |
| `max` | number from 0 | — |
| `notInterruptible` | flag | — |
| `sign` | flag | `true` |
| `text` | text | — |
| `texture` | text | — |
| `value` | number from 0 | — |
| `width` | number from 1 | — |

### Menu

Family Navigation; variants `from-button`, `from-right-click`, `for-sorting`; sizes `sm`, `md`; states `disabled`, `focus`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `from-button`, `from-right-click`, `for-sorting` | `from-button` |
| `size` | `sm`, `md` | `md` |
| `choices` | list | needed |
| `disabled` | flag | `false` |
| `form` | form | — |
| `onClose` | call | — |
| `open` | flag | — |
| `placement` | `left`, `right`, `top`, `bottom` | — |
| `search` | flag | `false` |
| `visibleRows` | number from 1 | — |
| `width` | number from 0 | — |

### Tabs

Family Navigation; variants `text`, `icon`, `second-level`; sizes `sm`, `md`; states `disabled`, `focus`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `text`, `icon`, `second-level` | `text` |
| `size` | `sm`, `md` | `md` |
| `choices` | list | needed |
| `disabled` | flag | `false` |
| `form` | form | — |
| `onChange` | call | — |
| `value` | ids | — |
| `width` | number from 0 | — |
| `wrap` | flag | `false` |

### Nav

Family Navigation; variants `side-menu`, `icons-only`; sizes `md`; states `disabled`, `focus`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `side-menu`, `icons-only` | `side-menu` |
| `size` | `md` | `md` |
| `choices` | list | needed |
| `disabled` | flag | `false` |
| `form` | form | — |
| `onChange` | call | — |
| `value` | ids | — |
| `width` | number from 0 | — |

### Dialog

Family Windows; variants `message`, `confirmation`, `question-with-text`, `without-backdrop`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `message`, `confirmation`, `question-with-text`, `without-backdrop` | `message` |
| `size` | `sm`, `md` | `md` |
| `actions` | list | — |
| `backdrop` | flag | — |
| `children` | children | — |
| `closable` | flag | — |
| `height` | number from 0 | — |
| `movable` | flag | `false` |
| `onClose` | call | — |
| `open` | flag | — |
| `text` | text | — |
| `title` | text | — |
| `width` | number from 0 | — |

### Drawer

Family Windows; variants `right`, `left`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `right`, `left` | `right` |
| `actions` | list | — |
| `backdrop` | flag | `false` |
| `children` | children | — |
| `closable` | flag | `true` |
| `onClose` | call | — |
| `open` | flag | — |
| `text` | text | — |
| `title` | text | — |
| `width` | number from 0 | — |

### TitleBar

Family Windows; variants `full`, `compact`; sizes `sm`, `md`; states `dragged`.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `full`, `compact` | `full` |
| `size` | `sm`, `md` | `md` |
| `icon` | icon | — |
| `note` | text | — |
| `title` | text | — |

### Window

Family Windows; variants `full`, `compact`; sizes `sm`, `md`; no state.

| Option | Takes | Usual |
|---|---|---|
| `variant` | `full`, `compact` | `full` |
| `size` | `sm`, `md` | `md` |
| `children` | children | — |
| `closable` | flag | `true` |
| `height` | number from 1 | — |
| `icon` | icon | — |
| `id` | id | — |
| `locked` | flag | `false` |
| `minHeight` | number from 1 | — |
| `minWidth` | number from 1 | — |
| `movable` | flag | `true` |
| `note` | text | — |
| `onClose` | call | — |
| `onResize` | call | — |
| `resizable` | flag | `true` |
| `title` | text | — |
| `width` | number from 1 | — |

<!-- end -->

The component [**Keyboard**](catalogue.md#the-first-version) is a behaviour of all of them: the option `form`.
