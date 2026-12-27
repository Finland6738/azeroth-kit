# The catalogue of components

The owner's catalogue has 955 names. Each one was placed once, with the six things of [ADR 0003](adr/0003-how-a-component-is-described.md): the whole list, with what each name became, is in
[catalogue.csv](catalogue.csv).

| Result | Names | What it means |
|---|---|---|
| First version | 339 | they become **46 components** with their variants, states, sizes and uses |
| Later | 155 | **26 more components**, and additions to the first ones, when an addon asks |
| In an addon | 57 | a view of one addon (talent tree, narrator, auction page…), built with the kit |
| The game has it | 46 | chat, action bars, maps, unit frames, colour picker… |
| No | 358 | not possible in an addon (files, web, video, cameras, sign-in) or of no use there |

The sorting was done by reading the names and the interfaces of today. The owner can move any of them.

## The first version

`sm` is for the compact windows, `md` for the others, `lg` for the main action; the exact measures are decided in K2.1. The states *rest, pointer over, focus, pressed, disabled* belong to everything that can be
clicked and are not repeated.

| Component | Variants | More states and behaviour | Sizes | Step |
|---|---|---|---|---|
| **Text** | title, heading, body, caption, label, number | cut with a tooltip | by role | K3.1 |
| **Icon** | outlined, filled | with a text beside it | sm, md | K3.1 |
| **Divider** | horizontal, vertical | — | — | K3.1 |
| **Layout** | row, column, flow, grid | goes to a new line when narrow | — | K3.1 |
| **Skeleton**, **Spinner** | line, block; ring | — | sm, md | K3.1 |
| **Button** | primary, secondary, outline, text, danger | loading, chosen; click twice to confirm; opens a menu | sm, md, lg | K3.2 |
| **IconButton** | plain, filled, close | chosen | sm, md | K3.2 |
| **Badge** | neutral, accent, ok, warn, err, number, dot | — | sm, md | K3.2 |
| **Chip** | filter, choice, label | chosen, removable | sm, md | K3.2 |
| **Card** | plain, outlined, with title, with a number | clickable | — | K3.2 |
| **Disclosure** | one, accordion | open, closed | — | K3.2 |
| **ProgressBar** | accent, ok, warn, err | value | sm, md | K3.2 |
| **Checkbox**, **RadioGroup** | with text, group | chosen, half chosen, error | sm, md | K3.3 |
| **Switch** | with words | on, off | sm, md | K3.3 |
| **SegmentedButtons** | text, icon | chosen; more rows | sm, md | K3.3 |
| **Slider** | free, with steps | value shown | sm, md | K3.3 |
| **Tabs** | text, icon, second level | chosen, new; a menu for those that do not fit | sm, md | K3.4 |
| **Menu** | from a button, from a right click, for sorting | chosen, disabled with its reason; scroll, keys | sm, md | K3.4 |
| **Select** | one, more than one, with search | open, error | sm, md | K3.4 |
| **TextBox** | text, number, search, with prefix or suffix | error, read only; counter, clear | sm, md | K3.5 |
| **TextArea** | text, read only | error; scroll | md | K3.5 |
| **ScrollArea** | with its bar | — | — | K3.5 |
| **List** | plain, with icons | chosen, disabled; thousands of rows | sm, md | K3.5 |
| **Tooltip** | text, title and lines | — | — | K3.6 |
| **Dialog** | message, confirmation, question with a text, without veil | — | sm, md | K3.6 |
| **SidePanel** | right, left | open, closed | — | K3.6 |
| **Message**, **Toast**, **Notice** | info, ok, warn, err | pause under the pointer, close | — | K3.6 |
| **EmptyState** | empty, error, offline, no permission | with an action | — | K3.6 |
| **TitleBar** | full, compact | — | sm, md | K3.7 |
| **Window** | full, compact | moved, resized, locked, scaled | sm, md | K3.7 |
| **Navigation** | side menu, icons only | chosen, new, groups | md | K3.7 |
| **Table** | plain, tree | sorted, filtered, chosen row; columns shown or hidden; header always visible | sm, md | K3.8 |
| **Sheet** | text, list, name and value | long lines go to a new line | md | K3.8 |
| **CopyBox** | one line, text | — | md | K3.8 |
| **LineChart** | one or more lines | tooltip on a point | md | K3.8 |
| **FormField** | any control with label, hint, error | required, error | — | K3.9 |
| **Form**, **Toolbar** | — | rows that depend on another one | — | K3.9 |
| **AppearanceForm** | — | theme, palette, contrast, size of the text, animations, font: the same page of settings in every addon | md | K3.9 |
| **StatusBar** | health, resource, experience, shield, plain | takes values the game keeps secret | sm, md | K3.9 |
| **IconSlot** | item, ability, buff, debuff | with a count | sm, md | K3.9 |

**Keyboard** is behaviour of all of them, not a component: focus that is seen, Tab, Enter, Escape for one layer (K2.6).

*Checkbox*, *RadioGroup*, *Spinner*, *Disclosure*, *StatusBar* and *IconSlot* are not in the common widgets of any copy. They are in the first version because an addon draws them by hand, or because the
others need them.

## Later

Avatar, BarChart, Breadcrumb, Calendar, CoachMark, CommandPalette, Cooldown, DatePicker, DonutChart, Guide, Heatmap, IconGrid, News, NumberStepper, Pagination, Popover, ProgressRing, RangeSlider, Rating,
SplitView, Stepper, TagInput, Timeline, TransferList, Tree, Wizard.

Some of them exist in one addon today: the calendar and the search of everything in Accord, the heatmap and the timeline in Threatwarden, the first-run guide in Unspoken. That addon keeps its own, built with
the kit, until a second one needs it. Then it moves here.
