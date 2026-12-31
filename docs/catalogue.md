# The catalogue of components

The owner's catalogue has 955 names, and **the kit is built with room for all of them**, not only for those in use today. Each name has a family, a component and a role in it, with the six
things of [ADR 0003](adr/0003-how-a-component-is-described.md). The whole list is in [catalogue.csv](catalogue.csv).

| When | Names | Components |
|---|---|---|
| First version | 363 | **55 components**, built in [K3](roadmap/K3-widgets.md) |
| Later | 140 | **22 more components**, and additions to the first ones, when an addon asks |
| Future | 452 | **61 more components**, and more uses of the others |

*When* is an order of work, not a limit: any name can be moved forward. The place of each was given by reading the names and the interfaces of today, and the owner can change it.

The column `note` says what to know before one is built:

| Note | Names | What it means |
|---|---|---|
| `view of an addon` | 57 | one addon needs it today and can build it with the kit; it moves here when a second one asks |
| `the game has one` | 46 | the game already draws it: a new one takes its place or stands beside it |
| `the client may not allow it` | 71 | it needs files, the network, video, a microphone, a payment or a sign-in. The look can be drawn; what the client really allows is checked before its step. Not tried |

## The families

A family is a folder of the kit, and an addon loads only the families it uses. A family with nothing in the first version is a name kept for later, without an empty folder.

| Family | First version | Later | Future |
|---|---|---|---|
| **Base** | Text, Icon, Divider, Layout, Placeholder, Spinner, ScrollArea, Keyboard | — | Image, Announcer |
| **Actions** | Button, IconButton, ButtonGroup, Toolbar | — | MinimapButton, ActionPrompt |
| **Choices** | Checkbox, RadioGroup, ChipGroup, Switch, Select, Range | RangeSlider, NumberStepper, Rating, TransferList, IconGrid | Knob, XYPad, ColorPicker |
| **Inputs** | TextBox, TextArea, CopyBox, Field, Form, AppearanceForm | TagInput | CodeInput, RichEditor, CommandLine, QueryBuilder |
| **Navigation** | Nav, Menu, Tabs | Breadcrumb, Stepper, Wizard, Pagination, CommandPalette, Tree | MenuBar, Dock |
| **Feedback** | Badge, Chip, Message, Toast, Alert, EmptyState, Progress, ProgressRing, Tooltip | Popover, CoachMark, Guide | NotificationCenter |
| **Windows** | Window, TitleBar, Dialog, Drawer | SplitView | Workspace, Dashboard, Splash |
| **Content** | Card, Accordion, List, Sheet | Avatar, Timeline, News | DiffView, Logo, Carousel |
| **Data** | Table | — | — |
| **Charts** | LineChart, BarChart, DonutChart, RadarChart, ScatterPlot, Heatmap | — | BoxPlot, Treemap, SankeyDiagram, NodeGraph, CandlestickChart, WordCloud, Plot3D |
| **Dates** | — | Calendar, DatePicker | Scheduler, RecurrencePicker, Clock |
| **Media** | — | — | ImageViewer, MediaPlayer, MediaRecorder, Gallery, ImageEditor, Waveform, FileBrowser, FileUpload |
| **Editors** | — | — | Canvas, NodeEditor, PropertyEditor, CurveEditor, KeyframeEditor, Gizmo, Viewport3D |
| **Social** | — | — | Chat, Feed, Thread, Poll |
| **Game** | StatusBar, IconSlot, UnitFrame, CastBar | Cooldown | ActionBar, Meter, FloatingText, Tracker, Paperdoll, TalentTree, DialogueBox, Compass, Reticle, Map, Hud, Monitor |

## The first version

`sm` is for the compact windows, `md` for the others, `lg` for the main action; the exact measures are decided in K2.1. The states *rest, pointer over, focus, pressed, disabled* belong to everything that can be
clicked and are not repeated.

| Component | Variants | More states and behaviour | Sizes | Step |
|---|---|---|---|---|
| **Text** | title, heading, body, caption, label, number | cut with a tooltip | by role | K3.1 |
| **Icon** | outlined, filled | with a text beside it | sm, md | K3.1 |
| **Divider** | horizontal, vertical | — | — | K3.1 |
| **Layout** | row, column, flow, grid | goes to a new line when narrow | — | K3.1 |
| **Placeholder**, **Spinner** | line, block; ring | — | sm, md | K3.1 |
| **Button** | primary, secondary, outline, text, danger | loading, chosen; click twice to confirm; opens a menu | sm, md, lg | K3.2 |
| **IconButton** | plain, filled, close | chosen | sm, md | K3.2 |
| **Badge** | neutral, accent, success, warning, danger, number, dot | — | sm, md | K3.2 |
| **Chip** | filter, choice, label | chosen, removable, error | sm, md | K3.2 |
| **Card** | plain, outlined, with title, with a number | clickable | — | K3.2 |
| **Accordion** | one, accordion | open, closed | — | K3.2 |
| **Progress** | accent, success, warning, danger | value | sm, md | K3.2 |
| **ProgressRing** | accent, success, warning, danger | value | sm, md | K3.29 |
| **Checkbox**, **RadioGroup** | with text, group | chosen, half chosen, error | sm, md | K3.3 |
| **Switch** | with words | on, off | sm, md | K3.3 |
| **ButtonGroup** | text, icon | chosen; more rows | sm, md | K3.3 |
| **ChipGroup** | choice, filter | chosen, more than one, error | sm, md | K3.13 |
| **Range** | free, with steps | value shown | sm, md | K3.3 |
| **Tabs** | text, icon, second level | chosen, new; a menu for those that do not fit | sm, md | K3.4 |
| **Menu** | from a button, from a right click, for sorting | chosen, disabled with its reason; scroll, keys | sm, md | K3.4 |
| **Select** | one, more than one, with search | open, error | sm, md | K3.4 |
| **TextBox** | text, number, search, with prefix or suffix | error, read only; counter, clear | sm, md | K3.5 |
| **TextArea** | text, read only | error; scroll | md | K3.5 |
| **ScrollArea** | with its bar | — | — | K3.5 |
| **List** | plain, with icons | chosen, disabled; thousands of rows | sm, md | K3.5 |
| **Tooltip** | text, title and lines | — | — | K3.6 |
| **Dialog** | message, confirmation, question with a text, without backdrop | — | sm, md | K3.6 |
| **Drawer** | right, left | open, closed | — | K3.6 |
| **Message**, **Toast**, **Alert** | info, success, warning, danger | pause under the pointer, close | — | K3.6 |
| **EmptyState** | empty, error, offline, no permission | with an action | — | K3.6 |
| **TitleBar** | full, compact | — | sm, md | K3.7 |
| **Window** | full, compact | moved, resized, locked, scaled | sm, md | K3.7 |
| **Nav** | side menu, icons only | chosen, new, groups | md | K3.7 |
| **Table** | plain, tree | sorted, filtered, chosen row; columns shown or hidden; header always visible | sm, md | K3.8 |
| **Sheet** | text, list, name and value | long lines go to a new line | md | K3.8 |
| **CopyBox** | one line, text | — | md | K3.8 |
| **LineChart** | one or more lines, spark | tooltip on a point; areas under the lines | md | K3.8 |
| **BarChart** | columns, bars | stacked, in groups, from a value to another, a line over them; waiting | md | K3.26 |
| **DonutChart** | ring, pie, rings | a number in the middle, no data; waiting | md | K3.29 |
| **RadarChart** | radar, polar | more profiles; waiting | md | K3.29 |
| **ScatterPlot** | points, bubbles | zones, a colour by value; waiting | md | K3.30 |
| **Heatmap** | grid | no value; waiting | md | K3.30 |
| **Field** | plain, horizontal | any control with label; required, hint, error | — | K3.9 |
| **Form**, **Toolbar** | — | rows that depend on another one | — | K3.9 |
| **AppearanceForm** | — | theme, palette, contrast, size of the text, animations, font: the same page of settings in every addon | md | K3.9 |
| **StatusBar** | health, resource, experience, shield, plain | takes values the game keeps secret; marks along the health | sm, md | K3.9, K3.14 |
| **IconSlot** | item, ability, buff, debuff | with a count | sm, md | K3.9 |
| **UnitFrame** | member, main, pet | three ways to colour the health; dead, far, its effects, one that lacks | — | K3.20, K3.22 |
| **CastBar** | — | cast and channel; whether it can be interrupted | — | K3.21 |

A component with — under *Variants* has one variant, called `plain` in the code.

**Keyboard** is behaviour of all of them, not a component: focus that is seen, Tab, Enter, Escape for one layer (K2.6).

*Checkbox*, *RadioGroup*, *Spinner*, *Accordion*, *StatusBar* and *IconSlot* are not in the common widgets of any copy. They are in the first version because an addon draws them by hand, or because the
others need them. *UnitFrame* and *CastBar* came later, asked by the owner on 2026-12-29; whether they are in the first tag is still to be said ([K3](roadmap/K3-widgets.md)).

## Later and future

They enter one at a time, each with a step of its own ([K5](roadmap/K5-more.md)), and without a change to what is there: the way is in
[ADR 0003](adr/0003-how-a-component-is-described.md).

Some of them exist in one addon today: the calendar and the search of everything in Accord, the timeline in Threatwarden, the first-run guide in Unspoken. That addon keeps its own,
built with the kit, until a second one needs it. Then it moves here.

**Six go forward**, asked by the owner on 2026-12-31: `BarChart`, `DonutChart`, `ProgressRing`, `Heatmap`, `RadarChart` and `ScatterPlot`, with more of `LineChart`, in [K3.24 to K3.30](roadmap/K3-widgets.md#the-charts-what-the-owner-approved). The tables above and
[the list](catalogue.csv) change in the step that builds each one: `BarChart` is built (K3.26), and the lines of `LineChart`, with its `spark` (the name *Sparkline*, K3.27) and its areas (*Area Chart*, K3.28), and `DonutChart`, `RadarChart` and `ProgressRing` (K3.29), and `ScatterPlot` and `Heatmap` (K3.30): all of them are.
