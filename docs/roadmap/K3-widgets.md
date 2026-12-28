# K3 — Widgets

**Goal:** the addons share the widgets, not only the colours.

**Exit criterion:** the gallery shows every widget in every theme, palette and state in the game, as in the approved page, and the owner approves it.

*State (2026-12-28): the owner approved the page of [K2.2](K2-look.md) on 2026-12-27. K3.1 to K3.9 are written, not seen in the game; the others are proposed. K3.5 came before K3.4: a long menu scrolls, and a Select has a
field to search. K3.10 is written too: the gallery and [the list for the owner](../../Gallery/README.md#the-check-of-the-components-in-order). Its two
boxes stay open until the owner ran the list in the game: nothing of it was seen there.*

The 46 components and their variants, states and sizes are in [the catalogue](../catalogue.md).

**Every component, in every step below, has tests for:** the mouse, the keyboard where it applies, the disabled state (nothing happens on a click), a long text, a
change of theme while it is visible, a secret value where a text can come from the client, use again in a list, and no error when a fight starts.

### K3.1 — The common ground
- Depends on: K2.2 to K2.6, all done. It was K2.R: the kit needs no tag to be built, and what K2.7 still asks the game is the walk through the look. A correction from that walk enters with a step of its own, never while this one writes
  the same files.
- Scope: the families and how a component registers itself ([ADR 0003](../adr/0003-how-a-component-is-described.md), points 7 to 10); the table that describes a component ([ADR 0003](../adr/0003-how-a-component-is-described.md)) and what draws its states from it; classes, behaviours and pools
  ([ADR 0006](../adr/0006-how-the-code-is-built.md)); one name for each option, from the tables of the
  [comparison](../comparison.md). Then Text, Icon, Divider, Layout, Skeleton, Spinner.
- Proposed: Opus, high effort. The names stay for years.
- Done when:
  - [x] A component made up for the test, in a family made up for the test, enters with new files only: page, gallery and tests find it.
  - [x] Every registered component passes the same tests: made, set, disabled, hidden, released and used again. The cost of making 1,000 objects is measured.
  - [x] An addon that loads one family does not load the others, except those the family says it needs.
  - [x] A page lists every component with its options, and says how each option of today is called.
  - [x] An unknown variant, state or size is an error in the tests and nothing in the game.
  - [x] Tests and gallery take their cases from the table: a variant added there appears in both.

### K3.2 — Buttons, badges, cards
- Depends on: K3.1
- Scope: Button, IconButton, Badge, Chip, Card, Disclosure, ProgressBar. What waits for a later step (the tooltip, the menu, the choices of a Chip) is in
  [the page of the components](../components.md#not-there-yet).
- Proposed: Sonnet, high effort. The look is approved and the names are fixed.
- Done when:
  - [x] The common tests pass, and the gallery shows them.
  - [x] A double click does not pass a confirmation that asks for two clicks.

### K3.3 — Choices
- Depends on: K3.1, K2.6
- Scope: Checkbox, RadioGroup, Switch, SegmentedButtons, Slider. The choices of a Chip were left out: they would make it a group of chips ([why](../components.md#not-there-yet)).
- Proposed: Sonnet, high effort.
- Done when:
  - [x] The common tests pass, and the gallery shows them.
  - [x] A value set by the addon does not come back as a choice of the player.

### K3.4 — Menus
- Depends on: K3.1, K2.6, K3.5 (done before it: a long menu scrolls, and a Select has a field to search)
- Scope: Tabs, Menu, Select.
- Proposed: Opus, high effort. Mouse, keyboard, screen edges and combat meet here, and today no copy has all of it right.
- Done when:
  - [x] The common tests pass, and the gallery shows them.
  - [x] A menu stays inside the screen, scrolls when it is long, and closes alone when its window closes or a fight starts. On the mock client, at three scales of the interface and of the window.
- For the owner's answer: [the words of a choice in a menu](../components.md#what-the-player-chooses-or-writes), the `onOpen` of a Menu and [the headers of a menu](../components.md#not-there-yet).

### K3.5 — Texts and lists
- Depends on: K3.1, K2.6
- Scope: TextBox, TextArea, ScrollArea, List. It comes before K3.4, which needs its scrolling and its field.
- Proposed: Sonnet, high effort.
- Done when:
  - [x] The common tests pass, and the gallery shows them.
  - [x] A list stays still under a dialog. There is no Dialog yet: it was proved with a frame opened over the list, which takes the mouse, the wheel and the keys. K3.6 keeps it true with the Dialog.

### K3.6 — What appears over the page
- Depends on: K3.2 to K3.5
- Scope: Tooltip, Dialog, SidePanel, Message, Toast, Notice, EmptyState.
- Proposed: Sonnet, high effort.
- Done when:
  - [x] The common tests pass, and the gallery shows them.
  - [x] What is under a dialog does not answer to the mouse or the keyboard. On the mock client: the veil takes the mouse and the wheel, Tab stays inside. In a fight the kit takes no key, so only the mouse is stopped then.
- For the owner's answer: [what appears over the page](../components.md#not-there-yet).

### K3.7 — The window
- Depends on: K3.6
- Scope: TitleBar, Window, Navigation. Compact and full: fits the screen, is moved and resized, remembers its place, follows a change of scale or resolution.
- Proposed: Opus, high effort. Five different ways today, and much that only the game shows.
- Done when:
  - [x] A saved place from a larger screen brings the window back inside the screen. On the mock client; the place itself stays as it was.
  - [x] Tests cover scale, resolution, resizing to the limits, and a fight.
- Decided in [ADR 0008](../adr/0008-where-a-window-is.md). For the owner's answer: [the window](../components.md#not-there-yet).

### K3.8 — Data
- Depends on: K3.7
- Scope: Table, Sheet, CopyBox, LineChart.
- Proposed: Sonnet, high effort.
- Done when:
  - [x] A table of 1,000 rows makes only the rows it shows, and sorting it is measured. On the mock client, not in the game ([ADR 0006](../adr/0006-how-the-code-is-built.md), point 37).
- A Sheet is a text that is read, as the approved page shows it, not cells that are written in. For the owner's answer: [the data](../components.md#not-there-yet).

### K3.9 — Compositions and pieces of the game
- Depends on: K3.8, and [K2.8](K2-look.md) for the colours and the signs of a bar
- Scope: FormField, Form, Toolbar, and **AppearanceForm**, the page of settings of the look that is the same in every addon. StatusBar and IconSlot.
- Proposed: Sonnet, high effort.
- Done when:
  - [x] AppearanceForm changes theme, palette, contrast, size of the text, animations and font with the window open. On the mock client, not in the game.
  - [x] StatusBar shows a value the game keeps secret without reading it. On the mock client, which raises when a hidden value is read; not in the game.
  - [x] The relation of a bar (yourself, friend, neutral, enemy) can change while it is shown, and all its colours change together. In every theme and palette, on the mock client.
- New words and choices of this step, for the owner's answer: [compositions and pieces of the game](../components.md#not-there-yet).

### K3.10 — The complete gallery
- Depends on: K3.2 to K3.9
- Scope: every component, variant, state, size, theme and palette, with a list of checks for the game. It takes the place of the adoption, which comes after the gate
  ([K4](K4-addons.md)).
- Proposed: Sonnet, high effort.
- Done when:
  - [ ] The owner ran the list in the game with one character, in parts of a few minutes, and the results are written with the date.
  - [ ] What was not checked is written.

### K3.R — Release
- Depends on: K3.10
- Scope: `v0.3.0`, after the owner's yes.
- Done when:
  - [ ] The owner said yes, and the gallery works with the tag.
