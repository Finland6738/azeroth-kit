# K3 — Widgets

**Goal:** the addons share the widgets, not only the colours.

**Exit criterion:** the gallery shows every widget in every theme, palette and state in the game, as in the approved page, and the owner approves it.

*State (2027-01-01): the owner approved the page of [K2.2](K2-look.md) on 2026-12-27. K3.1 to K3.33 are written (K3.15 is a page and the owner's choice). The owner walked through the components of K3.1 to K3.9 in the game on 2026-12-28 and 2026-12-29: what was not right is in [the corrections](#corrections-from-the-check-in-the-game), some still to be looked at again. K3.5 came before K3.4: a long menu scrolls, and a Select has a
field to search. The two boxes of K3.10, with [the list for the owner](../../Gallery/README.md#the-check-of-the-components-in-order), stay
open until that is done. K3.17 was seen in the game on 2026-12-29; K3.18 to K3.30 were not.*

The 55 components and their variants, states and sizes are in [the catalogue](../catalogue.md).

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
- Answered by the owner on 2026-12-28: [the words of a choice in a menu and its titles](../components.md#what-the-player-chooses-or-writes), and no `onOpen` for a Menu (K3.11).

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
- Approved by the owner, 2026-12-28: [what appears over the page](../components.md#not-there-yet).

### K3.7 — The window
- Depends on: K3.6
- Scope: TitleBar, Window, Navigation. Compact and full: fits the screen, is moved and resized, remembers its place, follows a change of scale or resolution.
- Proposed: Opus, high effort. Five different ways today, and much that only the game shows.
- Done when:
  - [x] A saved place from a larger screen brings the window back inside the screen. On the mock client; the place itself stays as it was.
  - [x] Tests cover scale, resolution, resizing to the limits, and a fight.
- Decided in [ADR 0008](../adr/0008-where-a-window-is.md). Approved by the owner, 2026-12-28: [the window](../components.md#not-there-yet).

### K3.8 — Data
- Depends on: K3.7
- Scope: Table, Sheet, CopyBox, LineChart.
- Proposed: Sonnet, high effort.
- Done when:
  - [x] A table of 1,000 rows makes only the rows it shows, and sorting it is measured. On the mock client, not in the game ([ADR 0006](../adr/0006-how-the-code-is-built.md), point 37).
- A Sheet is a text that is read, as the approved page shows it, not cells that are written in. Approved by the owner, 2026-12-28: [the data](../components.md#not-there-yet).

### K3.9 — Compositions and pieces of the game
- Depends on: K3.8, and [K2.8](K2-look.md) for the colours and the signs of a bar
- Scope: FormField, Form, Toolbar, and **AppearanceForm**, the page of settings of the look that is the same in every addon. StatusBar and IconSlot.
- Proposed: Sonnet, high effort.
- Done when:
  - [x] AppearanceForm changes theme, palette, contrast, size of the text, animations and font with the window open. On the mock client, not in the game.
  - [x] StatusBar shows a value the game keeps secret without reading it. On the mock client, which raises when a hidden value is read; not in the game.
  - [x] The relation of a bar (yourself, friend, neutral, enemy) can change while it is shown, and all its colours change together. In every theme and palette, on the mock client.
- New words and choices of this step, approved by the owner on 2026-12-28: [compositions and pieces of the game](../components.md#not-there-yet).

### K3.10 — The complete gallery
- Depends on: K3.2 to K3.9
- Scope: every component, variant, state, size, theme and palette, with a list of checks for the game. It takes the place of the adoption, which comes after the gate
  ([K4](K4-addons.md)).
- Proposed: Sonnet, high effort.
- Done when:
  - [ ] The owner ran the list in the game with one character, in parts of a few minutes, and the results are written with the date.
  - [ ] What was not checked is written.
- The owner's check of 2026-12-28, one character:
  - With `kit-e397e21`: part 2 (8 of 8), part 4, part 5 (4 of 4), part 6 (10 of 10) and the walk of the look (19 of 19). Not right: 4.2, 4.3 and 4.4, corrected apart. At 2.8 the disabled button was white until pointed at.
  - With `kit-6b7c0fb`: parts 1 and 3. 1.5 `gamescale` was not right, with the orange ground that is corrected now: to be looked at again.
  - No component raised an error, and no error of the gallery came.
  - The third check, on 2026-12-29, with `kit-7fc9a22`, part 4: 4.4 `wheel` is right, and the bars can be dragged. Not right:
    - 4.2 `area`: the wheel scrolls and words can be selected, but no longer once something was written.
    - 4.3 `copy`: the code pasted on the text of the window did not take its place. That box is a CopyBox, which keeps nothing by design: the step was wrong, not the component.
  - 5.2, the slot without a picture: on 2026-12-29 the owner chose version A of four, the signs as they are, and the `?` when the picture is missing. `IconSlot` shows the question mark of the game then, and an empty slot keeps its sign. Tested on the mock client, not seen in the game.

### K3.11 — The owner's answers
- Depends on: K3.2 to K3.9
- Scope: what the owner approved on 2026-12-28: titles in a menu and in a Navigation, `text` for a SidePanel, no `side` for it, no `onOpen` for Menu, Dialog, SidePanel and Window.
- Proposed: Sonnet, high effort. The names are approved.
- Done when:
  - [x] A title is never pressed, reached or chosen, and the tests of the kit pass with it. On the mock client, not in the game.
  - [x] The documents say what is approved.

### K3.12 — The names of Bootstrap
- Depends on: K3.11
- Scope: the owner approved the whole table on 2026-12-28. Before any addon uses the kit. No look and no behaviour changes. The rule: a name is Bootstrap's when Bootstrap has one for the same thing, else the one we propose.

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
| component | `Navigation` | `Nav` |
| outcome | `ok` | `success` |
| outcome | `warn` | `warning` |
| outcome | `err` | `danger` |
| option | `veil` | `backdrop` |
| option | `side` | `placement` |
| token | `on-error` | `on-danger` |
| variant of Dialog | `without-veil` | `without-backdrop` |

- Proposed: Sonnet, high effort. The table is approved: the work is mechanical and wide.
- Done when:
  - [x] No old name is left but in the history and in the table above.
  - [x] The tests pass with the same count or more. 1,740 passed before and after.

### K3.13 — A row of chips, and a field with its words at the left
- Depends on: K3.12
- Scope: the component `ChipGroup`, with `choices` and `multiple`, and the variant `horizontal` of a Field.
- Proposed: Sonnet, high effort. The names and the look of their parts are known.
- Done when:
  - [x] The common tests pass, and the gallery shows them. On the mock client, not seen in the game.

### K3.14 — The marks along the health in the status bar
- Depends on: K3.12
- Scope: the option `marks` of the StatusBar, from `Gallery/AzerothKitGallery/Marks.lua` and `Bar.lua`.
- Proposed: Opus, high effort. The client places marks on values nobody can read, and the cost for each bar counts.
- Done when:
  - [x] The common tests pass, and the gallery shows them.
  - [x] The cost of the marks of one bar is measured. On [the mock client](../adr/0006-how-the-code-is-built.md#what-k314-taught); the report of the gallery has a line for the one of the game.
- Nothing of it was seen in the game in a StatusBar. The owner saw these marks there on the bars of the gallery, which now use the same code.
- Approved by the owner, 2026-12-28: [the option `large`, where the worth is, and the two texts](../components.md#not-there-yet).

### K3.15 — More icons and fonts
- Depends on: K3.12
- Scope: a page with proposed icons and fonts, in the three themes and with their weight, for the owner to choose from. Sources: Google's Material Symbols first, Bootstrap Icons (MIT) for what Google lacks, Google Fonts; the licence of each file is checked. Nothing enters before the owner's yes.
- Proposed: Sonnet, high effort. Looking, measuring and checking licences; the choice is the owner's.
- Done when:
  - [x] The owner saw the page and chose.

**Chosen on 2026-12-28**, on [the page](../media-choices.html):

- the 42 recommended icons, in way A (the two sheets twice as high);
- F1 Atkinson Hyperlegible Next as the readable choice of the setting `font`;
- F6 Roboto Condensed for narrow tables;
- no Bootstrap icon and no fantasy font.

They enter in a step of its own, K3.16. Nothing was put in the kit here.

### K3.16 — The icons and fonts the owner chose
- Depends on: K3.12, K3.15
- Scope: the 42 recommended icons of K3.15, with their filled forms, in the two sheets, now twice as high; Atkinson Hyperlegible Next as a third value of the setting `font`; Roboto Condensed for tables in the size `sm`. No Bootstrap icon and no fantasy font.
- Proposed: Sonnet, high effort. The choice is made: the work is media, and a few rules for the texts.
- Done when:
  - [x] Each icon has its line in the rules of the look and its place inside both sheets.
  - [x] The choice of the font reaches every kind of text, also with a window open. On the mock client, not in the game.
- Nothing was seen in the game: [part 6 of the check of the components](../../Gallery/README.md#the-check-of-the-components-in-order) has a step for each new font.
- Approved by the owner, 2026-12-28: the value `readable` and its text `KIT_FONT_READABLE`, and [how the two fonts are used](../adr/0004-the-rules-of-the-look.md#the-fonts-that-take-the-place-of-others).

### K3.17 — The look on frames that are not of the kit
- Depends on: K3.9, K3.16. Not together with another step that writes the gallery
- Scope: the proof of [ADR 0002](../adr/0002-one-look-for-the-whole-family.md), point 11, in the gallery and before any addon. Three things, off at every start and opened by a command, as the bars over the real units are:
  1. **The frame of a unit** that can be clicked: a protected button the gallery makes for your own character, with colours, font, icons and shapes of the theme, and a `StatusBar` of the kit in it. Beside it, made-up members, not protected, to see a party and a raid
     with one character.
  2. **A bar** made with the client alone, without the component `StatusBar`: its fill, ground, edge and text take the theme.
  3. **A skin**: a frame of the game that one character alone can see takes ground, edge, font and colours of the theme, and is given back as the game wanted it. Which one is chosen in the step.
- What is known to be looked at, from the code read on 2026-12-29:
  - The fill of a `StatusBar` of the kit is flat, with square corners. Whether the client draws a fill with the round shapes of the kit, also when it is short, is not known.
  - The game may write its own picture or colour again on a frame of its own. `Theme.Tint` called again puts the colour back; `Theme.Fill` called again puts back the colour and not the white picture under it.
  - An edge or a glow makes a frame or a texture on the frame it is given. On a frame of the game this must block nothing in a fight.
  - The mock client has one protected button, `SecureActionButtonTemplate`. The one for units, `SecureUnitButtonTemplate`, is to be added with its facts.
- If something is missing in the engine, the smallest function enters `Theme` in this step, with its test. No code of another addon is taken.
- Not here: the component `UnitFrame` ([the catalogue](../catalogue.md), *future*), the groups that the game orders by itself, the colours of the classes on a bar. A friend has `health-ally`, as approved.
- Proposed: Opus, high effort. What the game protects and what it writes again are hard to judge, and a mistake shows only in a fight.
- Done when:
  - [x] Tests on the mock client: the three things follow a change of theme, palette, contrast and font while they are seen, nothing of the kit is written on a frame it did not make, and a fight that starts blocks nothing.
  - [x] [The page of the interface](../../UI/README.md#on-a-frame-that-is-not-of-the-kit) says how to put the look on a frame of the addon and on one of the game, and what the addon does by itself.
  - [x] The owner tried it in the game with one character, in a few minutes: a click on the frame chooses yourself, out of a fight and in it; the theme changed in a fight reaches all three; the frame of the game comes back as it was. It is `/kitg part 7`, 4 minutes.
  - [x] What was not seen in the game is written, a real party and a real raid first.
- **Seen in the game on 2026-12-29:** the five steps of part 7 are right, the click works in a fight and out of it, no error and nothing blocked.
- **Not seen in the game:** first a real party and a real raid, which one character cannot show. Then, not answered one by one: which of the three round or square fills the client draws well when it is short; whether the click works in a fight; whether the game blocks something
  or writes on the plate of the zone at other moments; whether that text, 12 points high, holds the larger sizes.
- Chosen in the step: the skin is the plate with the name of the zone over the minimap, for the reasons in [the page of the gallery](../../Gallery/README.md#frames-that-are-not-of-the-kit). Proposed, for the owner to confirm: the names `/kitg frames` and `Theme.Again`, and the look of the frame of a unit, which is only of the gallery.

### K3.18 — The violet bar of a boss, and the white of a shield
- Depends on: K3.9, K3.14, K3.17. Not together with another step that writes the gallery or the StatusBar
- Scope: asked by the owner on 2026-12-29, who chose the first tone of a drawing.
  1. **A boss that can be fought** has a violet of its own, on the StatusBar, in the gallery and on the page of the bars. The skull stays, and both come from the same answer.
  2. **The end of the health is white** for as much as a shield can still absorb, up to all of it, with nothing read. What protects from magic, blows or everything keeps its square, edge and sign.
- Not here: `UnitFrame`, which will take the function that says who is a boss, and any addon.
- Proposed: Opus, high effort. The game hides all three numbers, so the drawing has to be done by the client.
- Done when:
  - [x] The tokens `plate-boss`, `plate-boss-back` and `health-absorb` have their rules of contrast and distance, and no least distance is lower than before ([ADR 0004](../adr/0004-the-rules-of-the-look.md#a-boss-and-a-shield-that-absorbs)).
  - [x] Tests on the mock client: health, greatest health and shield hidden and nothing read; a shield of 0, `nil`, a part, as much as the health and larger; theme, palette and contrast; a boss hostile, neutral, friendly, taken by others, and with `UnitIsBossMob` absent, raising or hidden; a bar used
    again for another unit keeps neither.
  - [x] What the game has to say is asked by the gallery: lines 64 and 65, and the report ([facts](../client-facts.md), V14, V15, V16).
  - [ ] The owner saw both in the game: [where, and what it needs](../../Gallery/README.md#a-boss-and-a-shield), a few minutes.
- **Not seen in the game (2026-12-29), all of it.** First: whether the white ends where the health ends and is cut at the start of the bar on a real nameplate, whose layers the game merges; what the game answers with no shield; whether `UnitIsBossMob` is true for a boss of a dungeon. The report of the same day says only that the amount of a shield is always hidden, that no shield was heard of, and that no boss was met.
- Proposed, for the owner to confirm: the violet also for a neutral boss, blue for a friendly one, grey for one taken by others; the names `absorb`, `boss` and `health-absorb`.
- Decided by the owner, 2026-12-29: the white is solid, and not a veil; who is invulnerable, or protected from magic, keeps the colour of their health bar ([ADR 0004](../adr/0004-the-rules-of-the-look.md#a-boss-and-a-shield-that-absorbs), points 28 and 32).

### K3.19 — The colours of a level
- Depends on: K3.18. Not together with another step that writes the gallery or the page of the bars
- Scope: asked by the owner on 2026-12-29. The number of the level and the inside of its square say how many levels are between you and them, on the scale of six steps, and no more who it is. The limits are the owner's: -7 grey, -6 to 0 green, +1 and +2 yellow, +3 and +4 orange, +5 and +6 red, +7 violet. The limits changed on 2027-01-02, and a boss is violet: [K3.37](#k337--other-limits-of-a-level-and-a-boss-always-violet).
- Not here: `UnitFrame`, which will draw the square, and any addon. Threatwarden keeps its own limits until K4.
- Proposed: Opus. The rule is given; the care is in what must not change.
- Done when:
  - [x] The twelve tokens have their rules of contrast and distance, and no least is lower than before ([ADR 0004](../adr/0004-the-rules-of-the-look.md#the-level-beside-yours)).
  - [x] Tests: each limit on both sides, for every tone, shape and palette, by the token of the number and of the ground; a level unknown, hidden or that cannot be read; a level up that changes the bars; the health and the sign of who it is as before.
  - [x] The page of the bars and the gallery show the six steps with their limits.
  - [ ] The owner saw it in the game: [where, and what it needs](../../Gallery/README.md#the-level-beside-yours), a few minutes.
- **Not seen in the game (2026-12-29), all of it.** First: whether the number is read well on its ground in the small size, whether grey is told from the grey-blue of a level that cannot be read, and whether the bars change at a level up.
- Decided by the owner, 2026-12-29: your own number is always yellow, and no more green. Done with K3.20.
- Proposed, for the owner to confirm: the rule for everybody else; "??" violet; a neutral colour when a level cannot be read.

### The frames of the units: what the owner approved
Approved on 2026-12-29 on a drawing the coordinating session made, which stays out of the repository. It is for K3.20 to K3.23, in this order, one at a time: they write the same files.

- **The frame of a member**, from the top: a black strip with the harmful effects; the health with its marks along the top edge, and at its bottom the sign of the role and the name; the resource; a black strip with the beneficial effects from the left and the heals you cast from the right.
- **Harmful effects** are a sign on the colour of their kind: magic azure, curse violet, poison green, disease yellow.
- **A beneficial effect your class can cast and that is missing** is made evident, with its icon or with its icon and a gold edge.
- **Three ways to colour the health:** as the bars over the units; with the colour of the class; green that goes to yellow, orange and red as health is lost. The white of a shield stays in all three.
- **Dead** is in shades of grey and faded; **far** is faded.
- **Options:** the sign of the role, the name, the number of the health (none, what is missing, what there is), width, height, groups in rows or in columns. The pets are optional, in **a group of their own and never under the players**.
- **You, your target and your focus** have a larger frame with the numbers of health and resource. At its left a square as high as the whole frame: the filled icon of who it is, large and with nothing behind it, and under it the level, small. The ground of the square has the colour of the icon,
  darkened. Red is an enemy, violet a boss, blue a friend, yellow yourself. The number keeps the colours of K3.19, and **your own number is always yellow**, here and on every bar.
- **The bar of the cast** is under these three, as wide as square and frame together, with the four looks of the bars of Threatwarden: `plate-cast` with a hand, `plate-cast-cooling` with a stopwatch, `plate-cast-locked` with a lock, `plate-cast-unknown` with a question mark. It shows the icon and the name of the spell and the time left. Yours has no sign. It can be turned off.
- **Everything can be moved** on its own when unlocked, out of a fight, and its place is saved. Each frame can be turned on and off, and the one of the game is hidden while ours is on.
- **Not decided:** which addon will hold these frames. The kit has the components, and the gallery proves them.

### K3.20 — The frame of a unit
- Depends on: K3.19. Not together with another step that writes the gallery or the StatusBar
- Scope: the component `UnitFrame`, with the frame of a member, the larger one with its square, and the small one of a pet. The three ways to colour the health; the tokens for the classes, the four kinds of harmful effects and the green to red scale, with their rules of contrast and distance; dead, far, and
  the options that need no group. The two functions ADR 0004 promised with it, who a unit is and who is a boss. Your own level is yellow on every bar. The two strips for effects are there, empty. In the gallery with made-up people, and with the larger frame on your own character.
- Not here: the bar of the cast, the effects, the groups, moving, and any addon.
- Proposed: Opus, high effort. The values are hidden by the game, the button is protected, and the next three steps stand on it.
- Done when:
  - [x] The common tests pass, with every way to colour, palette, theme and contrast, hidden values, and a frame used again for another unit. On the mock client.
  - [x] The gallery shows it (`/kitg units`), and a short part of the walk asks what only the game can say (`/kitg part 8`, 3 steps).
  - [ ] The owner saw it in the game.
- **Not seen in the game (2026-12-29), all of it.** First: whether a hidden health takes the colour of a curve (V17, V18), whether what is missing is written (V20), whether the words are read over a light colour, and whether a click on your own frame works in a fight. With one character nobody can see a member who is far or dead, and what the game says of a distance (V19, V21).
- Decided by the owner, 2026-12-29: the sign of the role is white and filled, and only an outline for who is dead or farther than 100 yards.
- Proposed, for the owner to confirm:
  - the names `UnitFrame`, its variants `member`, `main`, `pet` and its options ([components](../components.md#unitframe)); it is the 48th component of the first version, and whether the release waits for it is still to be said;
  - the priest light grey; the stops of the green to red scale; an enemy keeps its own colour in all three ways;
  - the ground of the square at 16 % and not 22 %; `health-self-back` inside your own square on the bars; the sign of a pet on a dark disc;
  - the text `KIT_DEAD`; the measures; the command `/kitg units`.
- Landed on 2026-12-29 as `c25b735`; the whole suite: 2154 tests passed, 0 failed, 5 skipped.
- For K3.22: the four kinds of harmful effects have a colour and no sign; the icons of the kit have none for poison. Done there.
- Asked by the owner on 2026-12-29 and made in K3.22: the heals that are coming, on the health, in its colour at 50 %. The client has `UnitGetIncomingHeals` and `UNIT_HEAL_PREDICTION`; read, not tried.

### K3.21 — The bar of the cast
- Depends on: K3.20
- Scope: the component `CastBar` (*name proposed*), under a `UnitFrame` or alone. Cast and channel, the four looks, the time left; the client moves the bar.
- Proposed: Opus. Whether a cast can be interrupted, its name and its time may be hidden.
- Not here: the effects, the heals that are coming, groups, moving, hiding the bar of the game, and any addon.
- Done when:
  - [x] The common tests pass, with hidden values, a cast stopped, delayed and interrupted, and a unit that changes during a cast. On the mock client.
  - [x] The gallery shows it (`/kitg units`): made-up casts in every look, your own under your frame, and your target's; a fourth step of part 8 of the walk, and the report.
  - [x] The owner saw it in the game on their own character and on an enemy (2027-01-01), also the cast of an enemy whose name and time are hidden.
- **Not seen in the game (2026-12-31), all of it.** First: whether an addon may hand the object that counts the time to a bar (V22), and whether the client writes the time that is left when it is hidden (V23). Where it does not, the bar has the name and the sign, and no fill or no time. Then whether a creature's cast has the right sign, and the order of the events at an end (V24).
- Proposed, for the owner to confirm:
  - the name `CastBar`, its options and its method `Under` ([components](../components.md#castbar)); it is the 49th component of the first version, and whether the release waits for it is still to be said;
  - no sign for who cannot be attacked, not only for yourself; the bar goes away at once at the end, with no flash for "interrupted"; its place stays empty when nobody casts;
  - the time as "1.3", with a point in Italian too, and whole from 10 seconds on; the measures; the text at 12 points, 11 in the drawing.
- Landed on 2026-12-31 as `828ad4c`; the whole suite: 2196 tests passed, 0 failed, 5 skipped.
- For K3.23: `Casts.Follow(bar, "focus")` hears another focus, and `"target"` another target; for a member of a group who changes, call it again.

### K3.22 — The effects on a unit
- Depends on: K3.20
- Scope: the two strips of the `UnitFrame`: harmful effects by kind, beneficial ones, the heals you cast, and the one that is missing. In a fight the client draws them by itself, because an addon cannot read them. What is missing is shown only when it is sure: never a false alarm, nothing for who is dead, far or not connected.
- Proposed: Opus, high effort. The container the client offers is new to the kit, and what it does in a fight is not known.
- Done when:
  - [x] The common tests pass, and nothing is created or turned on in a fight. On the mock client, where either makes a test fail.
  - [x] The owner saw it in the game: one own effect put, expired and put again (2027-01-01, `kit-eb4b91d`: it lacked twice and came back once).
- Added to the scope, asked by the owner on 2026-12-29: the heals on their way, on the health, in its colour at 50 %. It is the option `incoming`, of a StatusBar too.
- In the gallery with `/kitg units`: made-up effects of every kind, and your own on your frame; a fifth step of part 8 of the walk, and the report.
- **Not seen in the game (2026-12-31), all of it.** First: whether an addon may make the rows of the client and hand its pictures to them (V25), and whether they go on in a fight (V26). Where they are refused the strips stay empty. Then what the game says of the heals on their way (V27), and whether the four signs are told apart at that size.
- Corrected on the way: both answers of `UnitInRange` are always hidden (V19), so `Units.InRange` asks it only of the others of your group. Before, yourself and a target out of the group could have been faded.
- Proposed, for the owner to confirm:
  - the names of the options `harmful`, `helpful`, `heals`, `lacking`, `lackingEdge`, `incoming`, and `ns.Kit.Effects` with what it is told ([components](../components.md#unitframe)); `frame:Strip` of K3.20 is taken away;
  - the four signs, three of which mean something else in a page; what harms and has no kind is not shown;
  - the gold is `guard-full`, with no glow; half a second before it is said that something lacks; nothing in a fight;
  - no tooltip on an effect, because the click belongs to the button under it, and no number of its times or seconds.
- Landed on 2026-12-31 as `e6160d5`; the whole suite: 2237 tests passed, 0 failed, 5 skipped.
- For K3.23: make the frames, and have them follow someone, before a fight: about 40 small frames of the client for each unit, so 1,600 for a raid of 40, whose cost in the game is not known. In a fight a frame that has them goes to another unit by `Effects.Follow`. For a group, give `lacking` only for who should have it.

### K3.23 — Groups, pets, and moving the frames
- Depends on: K3.21, K3.22
- Scope: the groups of a party and of a raid, the group of the pets, rows or columns, the sizes, turning each frame on and off, unlocking and moving with a saved place, and the frames of the game hidden while ours are on. In the gallery over the real units, off at every start.
- Proposed: Opus, high effort. The game orders protected frames by itself, and a mistake shows only in a fight.
- Done when:
  - [x] Tests on the mock client: members who enter and leave, also in a fight; nothing protected is touched in a fight; the frames of the game come back.
  - [x] The owner moved, locked and reloaded in the game (2027-01-01, `kit-eb4b91d`). **A real party and a real raid cannot be tried with one character**: they were not.
- In the gallery with `/kitg groups`, off at every start: the five over the real units, a made-up party and a made-up raid of forty with their pets, in rows and in columns; a sixth step of part 8 of the walk, and the report.
- **The cost of forty**, on the mock client: 493 ms and 33 MB in all, 5,225 frames of the client. One place for each frame of the game makes the longest 20 ms, so it is done so ([ADR 0006](../adr/0006-how-the-code-is-built.md), point 65). What it takes in the game is not known.
- **Not seen in the game (2026-12-31), all of it.** With one character: whether the client's header makes the buttons for who is alone, whether the frames of the game go and come back (K17, K18), moving, and the place after a `/reload`. **Not with one character:** a real party and a real raid, who enters or leaves in a fight, and the pets of others. A pet of your own shows in the group of the pets for a class that has one.
- Proposed, for the owner to confirm:
  - the names `ns.Kit.UnitSet`, `UnitGroup` and `Movable`, the options `on`, `casts`, `columns`, `solo` and those that say false, and the five texts `KIT_PLACE_…` ([components](../components.md#unitframe));
  - the usual places, taken as they are in the drawing; the sizes by how many they are; the line at 55 % where the drawing had dashes;
  - each group of a raid keeps its place, so an empty one leaves a hole;
  - a fight locks, and they stay locked after it; the right button opens the menu of the unit;
  - with your frame go that of your pet and the bars of your class of the game, with the target's its combo points: the kit has nothing in their place. The panel of the raid at the edge of the screen stays;
  - `lacking` is one list for the whole group.
- Landed on 2026-12-31 as `d15026a`; the whole suite: 2303 tests passed, 0 failed, 5 skipped.

### The charts: what the owner approved
Approved on 2026-12-31 on a drawing the coordinating session made, which stays out of the repository: every case of [the samples of Chart.js](https://www.chartjs.org/docs/latest/samples/information.html) in the look of the kit, and four of ours. Ideas only: no line of its code is taken. The steps are K3.24 to K3.30, after the frames of the
units, in this order and one at a time, because they write the same files. This is the exception to rule 9 of [the roadmap](../../ROADMAP.md#rules-for-every-step): the owner asked for them, and no addon has to.

**The 53 cases that are made**, each in one step:

| Step | Cases |
|---|---|
| K3.24, 9 | least and greatest that are only advised; step of the scale; scale of powers of ten; scale of words; scale of time; names of the axes; title; title with a second line; line of a goal, with its name and number |
| K3.25, 6 | legend under, over, at the left or at the right; a name of the legend hides its series, and under the pointer it leaves the others faint; legend with the values; tooltip of all the series or of one point; a line of the addon in the tooltip; waiting for the data |
| K3.26, 10 | columns; bars that lie, for rankings; stacked; stacked in groups; from a value to another; columns with a line; stacked with a line; columns with a line on the scale of time; colour by the value; one column after the other at the entry |
| K3.27, 12 | curved line; line in steps; dashed line; a hole joined with dots, and a part in another colour; a hole too long stays empty; points with shapes; the shapes in the legend; the shapes in the tooltip; colour of a point by the value; line that draws itself; the same that slows down; small line in a row, without axes |
| K3.28, 4 | area under a line, to zero, to the bottom or to the top; band between two lines; stacked areas; area that fades |
| K3.29, 7 | ring with a number in the middle; pie; more rings; half ring towards a goal; empty ring; polar area; radar |
| K3.30, 5 | points; bubbles; bubbles in a colour by the value; four zones with a name; heatmap |

**Rules of all of them**, seen in the drawing:

- **One scale for the values, never two.** Two measures that are not of the same kind are two charts, one under the other.
- One series is one colour, always the same, and hiding another does not change it. A colour never says alone who it is: there is a legend, a name or a shape. The words are in the colours of the texts.
- A line of 2, points of 8 or more, columns up to 24 wide with 2 of ground between two fills that touch, and round only at the end of the value. The area is always under the lines, the tooltip near the pointer, the title at the left.
- At most 6 parts in a ring and 3 profiles in a radar. A curve never goes over the true values.
- Every chart has the words for no data, and works with values the game hides as `LineChart` does: they are holes.
- Motion only at the entry, and none when the animations are off. Nothing beats without end.

**Not made**, as the owner chose: the 13 options (round corners chosen by the addon, names around a polar area, a radar with a missing value, area over the lines, axes in the middle, choice of the grid, title and side of the legend, place of the tooltip, one part in evidence in a pie, a polar area or a radar, entry from above, a line around the chart). Advised against: two scales in a chart of lines or
of points, a stacked radar, a point that beats without end, a round shade. For who writes an addon, and not asked for: a point lit from the code, new scales and new charts, which the structure allows anyway.

**Proposed, for the owner:** the names of the options, written in the steps; whether the first release waits for these steps.

**Not tried in the game, any of it.** The documentation of the client has lines, corners of a picture that can be moved (`SetVertexOffset`), and a picture filled like a slice (`SetRadialProgressBarPercent` with its two offsets). Each step that uses one of them for the first time asks the game in the gallery.

### K3.24 — The ground of a chart
- Depends on: K3.23
- Scope: what every chart with axes shares, taken out of `LineChart` into a part of its own in the family Charts: the room, the scale, the grid, the words of the axes. `LineChart.lua` is over the 500 lines already. Then the 9 cases of the table, first in `LineChart`: `atLeast`, `atMost`, `step`, `scale` (`log`, `names`, `time`), `xText`, `yText`, `text`, `note` (it was `detail` here), `lines`.
- First: **the colours of the series beside each other**. They were made for lines that are apart; now fills touch. Measure each pair for normal eyes and for each palette, in every theme. Violet and pink are the closest: 14.6 with the measure used for the drawing, which asks 15. A value that changes is shown to the owner before it is written.
- Not here: the legend, the tooltip and any new chart.
- Proposed: Opus, high effort. The next six steps stand on this part, and `LineChart` must not change for who uses it.
- Done when:
  - [x] `LineChart` looks and answers as before in all its tests, and the part has tests of its own, with hidden values and holes.
  - [x] The gallery shows the 9 cases in every theme: on the mock client, `/kitg components LineChart`.
  - [ ] The owner saw them in the game.
- **The colours of the series beside each other**, measured again with the measure of the kit: 16.9 at the least for normal eyes, where 10 is asked, and 7.3 for the eyes a palette is made for, where 7 is asked; violet and pink are 20.7 apart. No colour changes ([ADR 0004](../adr/0004-the-rules-of-the-look.md#the-least-distances)). Fills that touch will also have 2 points of ground between them.
- **The part** is `ChartData`, `ChartTime`, `ChartScale` and `ChartGround` in the family Charts ([why](../adr/0006-how-the-code-is-built.md#what-k324-taught), [how a chart stands on it](../../UI/README.md#a-chart-with-axes)). A small chart takes 0.94 ms where it took 0.91, a large one the same.
- **Landed on 2026-12-31** as `a4e54f9`, with 2339 tests passed, 0 failed, 5 skipped.
- **Not seen in the game (2026-12-31), all of it.** Only the game can say whether a text that goes upwards is sharp and in its place (X11) and whether the dashes are even: the step `chartnames` of part 4 of the walk. Whether `date` and `time` of the client answer there as in Lua for every zone was not tried either.
- Proposed, for the owner to confirm:
  - **`note` in place of `detail`** for the second line of the title, as in a Card and a Window. The other eight names are those above;
  - the three texts `KIT_TIME_HOUR`, `KIT_TIME_DAY` and `KIT_TIME_MONTH`, patterns of a date in the language of the player; without them the dates are as in ISO 8601;
  - zero or less on a scale of powers of ten is on the lower edge; `scale` says one thing, so powers of ten along a time are not there;
  - an advised end is rounded out to a step; a goal is in the second colour of the texts, with its number in the legend and not in the tooltip.
- For the steps after:
  - **K3.25**: the legend is still in `LineChart.lua`, and takes its room with `room.bottom`; the other three sides are added to `room`, in `ChartGround.Lay`. The tooltip is `point` there: `ground.geometry` says where, `Scale.Words` how a value is written, `ground.bottom.Say` which moment.
  - **K3.26**: columns are a scale of places of their own at the bottom; bars that lie are the same with the axes changed over, which the tests of the part try already. Stacked and from-to values widen the range with `Data.Widen`.
  - **K3.27, K3.28**: they change only how `LineChart` draws a run; it has about 170 lines to its limit, so what draws curves and areas goes in files of its own. `spark` does not call the ground.
  - **K3.29**: nothing of the ground but `Data.Series`; the shapes have no axes.
  - **K3.30**: `ScatterPlot` has `Scale.Values` on both axes; the options `min`, `step` and the others speak of one, so the names for the other are to be chosen there. `Heatmap` has places on both and no grid.

### K3.25 — The legend and the tooltip of a chart
- Depends on: K3.24
- Scope: the 6 cases of the table, for every chart: `legend` (`bottom`, `top`, `left`, `right`, `none`), `legendValues`, `toggle`, `tip` (`all`, `point`), `tipText`, `loading`. Waiting is made with `Progress` or `Placeholder`, which the kit has.
- Proposed: Sonnet, high effort. The pieces are there; the cases are many and clear.
- Done when:
  - [x] The common tests pass; a series that is hidden leaves the scale right and the other colours as they were; the keyboard reaches the names of the legend.
  - [ ] The owner saw them in the game.
- **The parts** are `ChartLegend`, `ChartTip` and `ChartWait` in the family Charts ([why](../adr/0006-how-the-code-is-built.md#what-k325-taught), [how a chart holds them](../../UI/README.md#the-legend-the-tooltip-and-the-wait)). The Progress has a list of its own now, `UI/Feedback/Progress.xml`, which an addon with a chart names before `Charts.xml`.
- The gallery shows the 6 cases in 9 charts, `/kitg components LineChart`. In part 4 of the walk the step `chartlarge` asks to press a name too.
- **Landed on 2026-12-31** as `9f78a7a`. The whole suite did not finish, because the owner asked to leave it out: 2069 tests had passed and none had failed, in the 42 files that had ended.
- **Not seen in the game (2026-12-31), all of it.**
- Proposed, for the owner to confirm:
  - the names of the options are those above, and with them **`off`** (the hidden series), **`onChange`**, **`form`**, **`progress`** and the **`id`** of a series;
  - **a goal of `lines` cannot be hidden**, and stays on the scale;
  - `legendValues` writes the last value of a line; when all are hidden the scale stays that of all;
  - a legend at a side is at most a third of the chart, and goes under it when its column is too high; over the chart it is under the title;
  - a point of `tip = "point"` is found within 12; the two texts `KIT_ALL_HIDDEN` and `KIT_LOADING`; the veils of 20 % and 55 %.
- For the steps after:
  - **K3.26**: `mark = "square"` in the items of the legend; whether a hidden column leaves its place to the others is for that step to choose; `ChartTip.Near` is for points, so a column says itself which one is under the pointer.
  - **K3.29**: the three parts need no ground; the legend takes its side with what `Measure` answers, and `ground:Titles` is not there, so the chart writes its own title.
  - **K3.30**: the scale of colour of the heatmap is not a legend of series: it is its own.

### K3.26 — Columns and bars
- Depends on: K3.25
- Scope: the component `BarChart`, with the variants `columns` and `bars`, the options `stacked`, `group`, `range` and `tokenOf`, a line over the columns, and the entry one after the other: the 10 cases of the table.
- Proposed: Sonnet, high effort. Rectangles on a ground that is there.
- Done when:
  - [x] The common tests pass, with values under zero, a column of zero, and more columns than the room. The tests of the component pass with all three; the common ones were stopped before the end then. Run on 2027-01-01, with the corrections of what the whole suite found, and passed.
  - [ ] The gallery shows the 10 cases in every theme, `/kitg components BarChart`. They are written; the tests of the gallery were stopped before the end when the step landed; they ran and passed on 2027-01-01.
  - [ ] The owner saw them in the game.
- **The component** is `BarChart`, the 50th, over the ground and the three parts, with six new parts ([how it is made](../../UI/README.md#columns-and-bars), [why](../adr/0006-how-the-code-is-built.md#what-k326-taught), [how it looks](../look.md#columns-and-bars)). `LineChart` answers as before in the tests of the charts; at a drawing with no name pointed at it no longer colours its lines twice. The tooltip writes a value from another as "18 – 22".
- **Landed on 2026-12-31** as `8b192a5`, without the whole suite.
- **Not seen in the game (2026-12-31), all of it.** Only the game can say whether the round ends are smooth and whether the entry is seen as one column after the other: the step `chartcolumns` of part 4 of the walk.
- The whole suite was not run: the owner asked to leave it out for the steps of K3. Then the owner asked to skip the tests still running: `test_components.lua` and the tests of the gallery were stopped with no result, so the cases of the gallery had never run, not on the mock client either. The common tests and those of the gallery ran and passed on 2027-01-01, with the corrections of what the whole suite found.
- Proposed, for the owner to confirm:
  - a line is a series with **`line = true`**, and **`group`** is a word of a series too, not an option of the chart;
  - **`values`**, an option that was not in the list: the drawing writes the numbers in the ranking and in the colour by the value;
  - **`tokenOf(value, id, x, to)`**; with `range` a point is `{ from, to }`, and `stacked` is not heard;
  - a hidden series leaves its place to the others; every BarChart enters once, and there is no option against it but the setting of the animations;
  - the text **`KIT_TOTAL`**: the total of a pile in the tooltip, only when all of it is known and there is one pile;
  - more x than room are drawn as one, by what goes furthest; the radius `column`, 4; the times of the entry.
- For the steps after:
  - **K3.27**: what a line and its marks are is in `ChartLines.lua`, and what a chart does with legend and pointer in `ChartParts.lua`: `LineChart.lua` is at about 250 lines. A shape or a dash goes in `ChartLines` if a line over columns has it too. `tokenOf` of a point takes the same words as that of a column. `Motion.Grow` is for what grows from a line; the entry from the left is another movement.
  - **K3.28**: an area needs nothing of the columns. The ground of a pile is in `ChartPiles.lua`, which works on the columns of `Data.Series`, the same a stacked area has.
  - **K3.29**: `ChartParts.Told` and `Faint` are what a chart does with the legend, with axes or not.
  - **K3.30**: `ChartParts.Hover` and `Pointer` take the pointer; `ChartPlaces.Even` is a scale of places for the `Heatmap`.

### K3.27 — More lines
- Depends on: K3.25. Not together with K3.26
- Landed on 2026-12-31 as `23a57a9`, without the whole suite.
- Scope: the 12 cases of the table in `LineChart`: `curve` (`straight`, `smooth`, `step`), `dash`, `gaps`, `point`, `tokenOf`, the variant `spark`, and the entry from the left. A curve is many short straight lines, as few as the eye needs.
- Proposed: Sonnet, high effort. The arithmetic is known, and the drawing says how each looks.
- Done when:
  - [x] The common tests pass. Not run when the step landed. Run on 2027-01-01, with the corrections of what the whole suite found, and passed.
  - [x] A curve never goes over the least and the greatest of its values: tested on flat, rising, falling, spiky and uneven ones.
  - [x] The cost of six curves with 400 points is measured (below).
  - [ ] The gallery shows the 12 cases, a small line in a row of a `Table` too, and the owner saw them in the game. They are written; the tests of the gallery were not run when the step landed; they ran and passed on 2027-01-01.
- **What is where** ([how it is made](../../UI/README.md#more-lines), [why](../adr/0006-how-the-code-is-built.md#what-k327-taught), [how it looks](../look.md#more-lines)): `ChartPaths`, `ChartPoints`, `ChartEntry` and `ChartSpark` in the family Charts, and `MotionWipe.lua` beside `Motion.lua`, which is at its limit. `LineChart` has the variant `spark`. Without the new options `LineChart` and `BarChart` look and answer as before: their tests are unchanged and pass.
- **The cost**, `python -X utf8 Tests/measure_lines.py`, on the mock client, the least of five runs: six series of 400 points in a chart 600 by 220 are 2,394 lines straight and curved alike (a piece of a curve for each two points of the width at most), about 90 ms made and 50 with new data straight, 100 and 60 curved. With 40 points the curve is 514 lines against 234: 9 ms made and 6 with new data straight, 18 and 11 curved. The time of the game is not measured.
- **Not seen in the game (2026-12-31), all of it.** Only the game can say whether what is beyond the sheet of the entry is cut away, whether the curve, the dashes and the shapes are clean, and whether a press on a small line reaches its row ([I24](../client-facts.md)): the step `chartlines` of part 4 of the walk.
- Proposed, for the owner to confirm:
  - the names **`curve`**, **`dash`**, **`gaps`**, **`point`**, **`tokenBetween`** and **`entry`** (`even`, `slowing`), and **`tip = "none"`**;
  - `gaps` is a distance in x, not a number of points that are missing;
  - **the step is at the next x**; the drawing also had a step in the middle, which is not made;
  - a part of another colour is dashed, so that the colour is never alone; with `tokenOf`, a series with no `point` has circles;
  - **a small line says its values under the pointer** and lets a press go to the row; it starts from zero unless `min` says otherwise;
  - the sizes of the shapes, the dashes (6 and 4, 2 and 5, 5 and 4, 3 and 6), 70 % for a joined hole, 0.7 s for the entry.
- For the steps after:
  - **K3.28**: `ChartPaths.Way` gives the way of a line, curved or in steps, as points with the piece each is of: an area follows the same. Under a hole, joined or not, there is no area. The entry draws the lines on a sheet (`ChartEntry`, with a `ChartLines` of its own): what fills under them is drawn on the same sheet, or it is there before its line.
  - **K3.29**: `Theme.Mark` draws a shape; `Motion.Wipe` is a step at each frame, for what the client has no animation for.
  - **K3.30**: the shapes and their ground are in `ChartPoints` (`Put`, `Fade`, `Spaced`), and a point under the pointer in `Points.Pointed`: points alone need no line.

### K3.28 — Areas
- Depends on: K3.27
- Landed on 2026-12-31 as `9037232`, without the whole suite.
- Scope: the 4 cases of the table in `LineChart`: `area` (`zero`, `bottom`, `top`), `band`, `stacked`, `fade`.
- First: a line of the check in the game, whether a picture with moved corners has no gap and no double edge beside the next one, also when it is half transparent. **Not asked yet**: the call is read in the documentation of the client ([G15](../client-facts.md)), the edges are G16, *guessed*, and the way of drawing is behind one file.
- Proposed: Opus, medium effort. A fill made of many pieces with moved corners is new to the kit, and where a line crosses zero it is two shapes.
- Done when:
  - [x] The common tests pass, with a line that crosses zero, a hole, and two lines of a band that cross. The three cases are tested in `Tests/test_areas.lua`; the common tests were not run when the step landed. Run on 2027-01-01, with the corrections of what the whole suite found, and passed.
  - [x] The cost of six areas of 400 points beside their lines is measured (below).
  - [ ] The gallery shows the 4 cases, and the owner saw them in the game. They are written, six charts with the three ends of an area; the tests of the gallery were not run when the step landed; they ran and passed on 2027-01-01.
- **What is where** ([how it is made](../../UI/README.md#areas), [why](../adr/0006-how-the-code-is-built.md#what-k328-taught), [how it looks](../look.md#areas)): `ChartAreas`, `ChartStack` and `ChartFill` in the family Charts, and the picture `Shapes/fade.tga`. `area`, `band` and `fade` are of a series, `stacked` of the chart, as in the drawing. Without them `LineChart` and `BarChart` look and answer as before: their tests are unchanged and pass.
- **The cost**, `python -X utf8 Tests/measure_areas.py`, on the mock client, the least of three runs, in a chart 600 by 220. An area has at most one piece for each point of its width.

  | Six series | Lines | Pieces | Made, ms | New data, ms |
  |---|---|---|---|---|
  | 400 points, lines alone | 2,394 | 0 | 94 | 59 |
  | with areas | 2,394 | 2,394 | 207 | 136 |
  | with areas that fade | 2,394 | 2,394 | 207 | 142 |
  | stacked | 2,394 | 2,394 | 252 | 156 |
  | 40 points, lines alone | 234 | 0 | 11 | 6 |
  | with areas | 234 | 234 | 20 | 13 |
  | with areas that fade | 234 | 234 | 24 | 15 |
  | stacked | 234 | 234 | 29 | 19 |

  So an area costs a little more than its line. The time of the game is not measured.
- **Not seen in the game (2026-12-31), all of it.** Only the game can say whether a hair or a double line is seen between two pieces, and whether the colour that fades has no steps: the step `chartareas` of part 4 of the walk.
- Proposed, for the owner to confirm:
  - the names **`area`** (`zero`, `bottom`, `top`), **`band`** and **`fade`** of a series, and **`stacked`** of the chart, as in a BarChart;
  - 16 % for an area, 45 % for a pile, from 75 % to 5 % for one that fades, and lines of 1 point at the sides of a band;
  - one that fades is weaker downwards also under zero, and is plain with the effects off;
  - between two parts of a pile there is the line of the lower one, not the 2 points of ground that columns have;
  - an area never changes the scale: with zero out of it, it goes to the nearest edge;
  - in a pile an x without a value is a hole for that series and the others stand on what is left, as in columns;
  - a line over the columns fills nothing; `spark` takes all of them.
- Known: in a **curved** pile, where a series goes from over zero to under it, it passes from one side of the pile to the other straight, and there it can cross another or leave a thin part empty. Straight lines and series that keep their side do not have it.
- For the steps after:
  - **K3.29**: `Mock.Look(texture).corners` holds what `SetVertexOffset` moved. If a slice has to be made of triangles, a picture with two corners in one place is one; `ChartFill.Put` has upright sides only, so a slice needs a file of its own. The answer to G16 holds for it too.
  - **K3.30**: a point is always over the areas, on the layer of `ChartPoints`. The cells of a heatmap have upright sides and need no moved corner.

### K3.29 — Round charts
- Depends on: K3.28
- Landed on 2026-12-31 as `b2e4f4a`, without the whole suite.
- Scope: the components `DonutChart` (`ring`, `pie`, `rings`), `RadarChart` (`radar`, `polar`), and `ProgressRing` in the family Feedback, for the half ring: the 7 cases of the table.
- First: a line of the check in the game, whether a picture filled like a slice has a clean edge and a hole in the middle, and what it costs. **Not asked**: the way chosen is another, a picture whose corners are moved, and it is behind one file ([why](../adr/0006-how-the-code-is-built.md#what-k329-taught)).
- Proposed: Opus, high effort. Two ways to draw that the kit never used, and the choice between them is a judgement.
- Done when:
  - [x] The common tests pass, with one part alone, a part of zero, no data, and the pointer on every slice. These cases are tested in `Tests/test_donut_chart.lua`, `Tests/test_radar_chart.lua` and `Tests/test_round_numbers.lua`; the common tests were not run when the step landed. Run on 2027-01-01, with the corrections of what the whole suite found, and passed.
  - [x] The cost of a ring, of three and of a radar is measured (below).
  - [ ] The gallery shows the 7 cases, and the owner saw them in the game. They are written; the tests of the gallery were not run when the step landed; they ran and passed on 2027-01-01.
- **What is where** ([how it is made](../../UI/README.md#round-charts), [how it looks](../look.md#round-charts)): `Slices.lua` and `RoundSheet.lua` beside `Popup.lua`, because a chart and a Progress both need them; `ChartHead`, `ChartRound`, `ChartAngles` and `ChartShares` in the family Charts; `ProgressValue` in Feedback; five pictures, `Shapes/slice_*.tga`. `ChartHead` was taken out of `ChartGround`, and `ProgressValue` out of `Progress`: the tests of the other charts and of Progress are unchanged and pass.
- **The cost**, `python -X utf8 Tests/measure_rounds.py`, on the mock client, the least of five runs, in a chart 360 by 220:

  | What | Made, ms | New data, ms | Pieces of a picture | Lines | All that is on the screen |
  |---|---|---|---|---|---|
  | a ring of 6 parts | 2.1 | 0.9 | 16 | 0 | 35 |
  | 3 rings of 6 parts | 2.7 | 1.6 | 46 | 0 | 64 |
  | a radar, 3 profiles of 8 values | 5.0 | 3.9 | 24 | 64 | 153 |
  | a polar area of 6 parts | 3.9 | 2.8 | 12 | 75 | 107 |
  | a BarChart, 3 series of 8 values | 8.4 | 2.9 | 0 | 0 | 120 |

  So a round chart costs less to make than columns; a radar costs a little more with new data. The time of the game is not measured.
- **Not seen in the game (2026-12-31), all of it.** Only the game can say whether the edges are smooth, the middle empty and the pieces without a line between them (G16, G17 of [the facts](../client-facts.md)): the step `chartround` of part 4 of the walk.
- Proposed, for the owner to confirm:
  - the names **`middle`** and **`middleText`** of a ring, **`text`** of a ProgressRing, and the text **`KIT_OTHERS`**;
  - of more than six parts the first five stay and the rest is the sixth; in a polar area, where parts cannot be added up, more than six is an error of the addon; at most three rings;
  - a part that is hidden, missing or under zero takes away the total and every share;
  - the holes: 65 % for one ring, 72 % for an empty one and for the half ring, 65 % for the half ring with high contrast; 88 % for a polar area; 0.5 s for the entry; a half ring 180 wide, 96 the small one;
  - a tiny part is 2 points wide at least, and is found from 8 points away;
  - the percent is whole, `<1%` under a half, 99 % for what is not the whole; that of a ProgressRing is rounded down, and goes over 100 when the goal is passed;
  - a ProgressRing with a value the game hides is empty, and writes only what `format` gives;
  - a radar with a value that is missing is open there and not filled (the case itself was left out of the drawing: this is only so that it raises nothing);
  - the numbers of a polar area are in the strongest colour of the texts, because they are read over the parts.
- For the steps after:
  - **K3.30**: a point is under the pointer by distance, as in `ChartPoints.Pointed`; `ChartAngles` is of no use there. A chart without axes, if the heatmap is one, holds `ChartHead` through `ChartRound` or adds it to a class of its own, as `ChartRound` does. A bubble is the picture `circle`, not a slice.
  - `Slices` takes any angle, so a gauge with a needle or a ring open at the bottom needs only a component.

### K3.30 — Points, bubbles and the heatmap
- Depends on: K3.25. Not together with another step of the charts
- Scope: the components `ScatterPlot` (`points`, `bubbles`), with `zones` and `tokenOf`, and `Heatmap`: the 5 cases of the table. The heatmap is one colour from faint to full, with its scale in the legend. The one of Threatwarden is read first ([comparison](../comparison.md)).
- Proposed: Sonnet, high effort. Two axes that are there, and a grid of squares.
- Done when:
  - [x] The common tests pass, with points one over the other, and a point that is found under the pointer from 12 away. These two cases are tested in `Tests/test_scatter_plot.lua`, with the rest in it and in `Tests/test_heatmap.lua`; the common tests were not run when the step landed. Run on 2027-01-01, with the corrections of what the whole suite found, and passed.
  - [x] The cost of 400 points, of 60 bubbles and of a heatmap of 24 by 7 is measured (below).
  - [ ] The gallery shows the 5 cases, and the owner saw them in the game. They are written; the tests of the gallery were not run when the step landed; they ran and passed on 2027-01-01.
- Landed on 2026-12-31 as `c5ce1c0`, without the whole suite.
- **What is where** ([how it is made](../../UI/README.md#points-bubbles-and-the-heatmap), [how it looks](../look.md#points-bubbles-and-the-heatmap)): `ChartScatter`, `ChartBubbles` and `ChartZones` under `ScatterPlot`; `ChartCells` and `ChartRamp` under `Heatmap`; both on the ground with axes. `Data.Series` takes a reader of points, and a value of the tooltip can come written. The charts that were there look and answer as before: their tests are unchanged and pass.
- **The cost**, `python -X utf8 Tests/measure_points.py`, on the mock client, the least of five runs, in a chart 360 by 220:

  | What | Made, ms | New data, ms | All that is on the screen |
  |---|---|---|---|
  | 400 points, 4 series | 31.8 | 23.5 | 822 |
  | 60 bubbles, 2 series | 8.8 | 7.1 | 194 |
  | a heatmap of 24 by 7 | 32.3 | 15.5 | 363 |
  | a BarChart, 3 series of 8 values | 9.3 | 3.3 | 120 |

  So 400 points or a week by hours cost three to four times what columns cost to make, and some times more with new data. They are not things to give new data at every second. The time of the game is not measured.
- **Not seen in the game (2026-12-31), all of it.** Only the game can say whether the ring around a bubble is smooth at every size, and whether the space between two cells stays the same when a cell is not a whole number of pixels: the step `chartpoints` of part 4 of the walk.
- Also here: the page of the looks draws `spark` and the areas of `LineChart`, which it lacked since K3.27 and its test said.
- Proposed, for the owner to confirm:
  - the names **`xMin`, `xMax`, `xAtLeast`, `xAtMost`, `xStep`, `xScale`, `xFormat`**, **`sizeText`**, **`sizeFormat`** and **`zones`** = `{ x, y, topLeft, topRight, bottomLeft, bottomRight }`; `tokenOf(y, id, x, size, point)`;
  - the goals of `lines` are of the left axis only;
  - a size of zero, under zero, hidden or missing is no bubble; the largest bubble is 18 from its centre (a tenth of a small chart), the least 4; more than 11 that lie on each other share the last depth;
  - series take circle, triangle, square, diamond and star in turn, and a bubble has the shape in its middle when there is more than one series;
  - the tooltip names ten points at one place, then `+3`; a ScatterPlot has no `legendValues` and no entry;
  - a heatmap starts from zero, or from the least value when it is under zero, with one colour only; a cell without a value has a short line; there are no numbers in the cells;
  - with less room than cells, those next to each other are one, with the value furthest from zero;
  - a Heatmap has no `toggle`, `off`, `lines` or `scale`: its rows are not series that are hidden.

### Corrections from the check in the game
Each in a step of its own, before the release.

- [ ] The cells of the heatmap were rectangles, as wide and as high as the room left them: the owner asked for squares (2027-01-01). Each cell is now a square, as large as the room takes, and the grid is in the middle of the room with its words beside it; cells drawn as one are a square too. The scale of the colour is as it was. Tested on the mock client. To be tried in the game: part 4, the step of the bubbles and the heatmap.
- [x] The client loaded the lists of the families more than once and showed an error (2026-12-28): each list is named once, by the addon ([ADR 0003](../adr/0003-how-a-component-is-described.md), point 14). Tested on the mock client.
- [x] The gallery starts in the game without `Duplicate File Load Detected`, and `FrameXML.log` has no such line of the kit: no error at the start and no new line in the file (2026-12-28).
- [x] Line 51 raised in a fight and the error window of the client appeared (2026-12-28): it asks for the auras with `pcall`, and the runner keeps the errors of what runs after a time. Its answer in the game is still to be read.
- [x] The box of `/kitg paste` held more than line 7, and pasted whole it was a syntax error (2026-12-28): it holds the command alone.
- [x] The game answered otherwise than the mock client on 2026-12-28: a field with a hidden value the client refuses shows nothing and raises nothing, and a file the client does not have is held by no texture; what `IconSlot` shows then was chosen on 2026-12-29 (K3.10) ([facts](../client-facts.md), I17, G11). Tested on the mock client.
- [x] The owner's first walk through the components (2026-12-28): the grounds of 19 components covered the whole screen, because of a written `nil` given to `SetAllPoints` ([facts](../client-facts.md), G12, seen in the game). The gallery has the theme's ground behind what it shows. Tested on the mock client; seen right in the game (2026-12-28), where the plain box and the pages of the look also scroll without the error of the game's template.
- [ ] The corners of the Switch and of the segments of a ButtonGroup looked square in the game (2026-12-28). Said right the same day (4.8, 5.3, 6.10), and wrong again in the third check, 2026-12-29: no round thing was round enough. The client draws a picture
  cut in nine smaller when its place is smaller than its file, corners and lines too: measured on the picture of a button 32 high, expected at the other heights ([facts](../client-facts.md), G13). Each height of a round thing has now its own drawing, and the segments of a
  ButtonGroup and their line the same shape. Tested on the mock client. To be tried in the game: part 5 `shapes`, a picture.
- [x] The scroll bars did not follow the mouse (2026-12-28). Corrected on a likely cause: they answered on 10 points and now on 16, drawn as before. Tried again: the owner looked for something to drag in the rows, so the bars may not have been tried. The step `wheel` now says which bars, and the report what reached them. Seen right in the game on 2026-12-29 (part 4 `wheel`): the bars can be dragged. At `copy` the thumb of the long text was taken once at its end and it stayed there, though the hand went 142 points: on the mock client a drag up from the end works, and that report did not say which way the hand went. It does now.
- [ ] Words could not be selected with the mouse in a TextArea (2026-12-28). Corrected on a likely cause: a press set the colours of the box again and could scroll it, and does neither now ([facts](../client-facts.md), I21). Tried again: still no selection, and the wheel did not scroll the box. The box now follows the cursor only when its place or the text changed (I22), and the report says what reached the box; the cause is not known. One more thing could keep the mouse from the text: a ScrollArea used again was cut at 96 points on the mock client, and is not now. On 2026-12-29 the wheel is right and words can be selected, until something is written in the box: then no more. Corrected on a likely cause: each `OnTextChanged` wrote the size of the box and the scroll of its pane again, also when they were so already. Now what is so already is not written, and nothing that follows the text or the cursor is written while the button is held. To be tried in the game: part 4 `area`, where a plain box of the game is beside that of the kit and the report counts what is written on both.
- [x] The step `copy` asked to paste in the note of the panel, and the owner pasted in the window, on the long CopyBox (2026-12-29). It now has a box to paste in, and the gallery looks there by itself. Tested on the mock client; the step is to be done again in the game.
- [ ] A disabled button was white until the pointer went over it (2026-12-28, part 2 `tips`). The cause is not known: the kit writes nothing on its ground after the colour. Put again at the next frame, it was still white in the third check, 2026-12-29: at that frame the window is still entering. Now the opacity goes with a call of its own, the way that works for the
  layer of the pointer, and the colours are put again when the entry has ended (G14, a guess). To be tried in the game: part 5 `shapes`, a picture and the report, then part 2 `tips`.
- [x] White boxes over the frames of every unit whose greatest health is hidden (2027-01-01): the StatusBars of the marks, which are not to be seen, were seen with the alpha of their frame alone. Why is not known. Their fill is transparent too now, by `Client.Colour` (G14), on a likely cause. Tested on the mock client; no white box was seen in the game with it, over the bars and the frames of the units (2027-01-01).
- [ ] The chart of columns of the step `chartcolumns` was empty, and almost every case of the ScatterPlot in the page of the components (2027-01-01): the gallery gave the first one series with no numbers, and the second points with no place across. Both are corrected. Tested on the mock client. The columns were seen in the game (2027-01-01); the ScatterPlot is still to be tried, `/kitg components ScatterPlot`.
- [ ] The frame of `/kitg units` closed in a fight stayed in sight and no longer followed the game: it does until it goes. Found in the code. The owner also saw it still in the walk with the window open (2027-01-01, step 8.3), and saw it move later: that is not explained, and the report now counts the changes it heard.
- [ ] Words could not be selected in a TextArea once something was written in it, still in `kit-eb4b91d` (2027-01-01, step `area`), while the plain box of the game could. The report says nothing was written on the box while the button was held. The cause is not known.

### K3.31 — Stacks on the effects, and the pictures of what harms
- Depends on: K3.22. Asked by the owner on 2027-01-01, after trying the gallery
- Scope: the number of times on the effects of a `UnitFrame`, and the choice of the player between the signs of what harms and the pictures of the spells.
- Proposed: Sonnet, high effort. The container of the effects is there; one method of the client and one choice more.
- Done when:
  - [x] Both work on the mock client, also in a fight, where the other look waits for the end.
  - [x] The gallery lets them be tried with `/kitg units`: made-up effects with numbers, and a button for the pictures.
  - [ ] The owner saw them in the game.
- **Not seen in the game (2027-01-01), all of it.** Whether the client takes the text and writes the number (the report of `/kitg units` says), whether the number and the corner sign can be read at that size, and whether a second row of effects can be made for each unit.
- Proposed, for the owner to confirm: the name `harmIcons`, its values and its four texts; the signs first; the small sign in the corner of the pictures; the number at 10 points, from 2.

### K3.32 — The fifth badge of a state
- Depends on: K2.3 and K2.4. Found for Threatwarden, the first addon that takes the kit (K4.3): it has five badges of a state and the kit had four
- Scope: `ward`, a tank holds the enemy: the token `state-ward` with `on-state` on it, in the three palettes, and its own icon `state_ward`, a magnet. Values and drawing are those of Threatwarden.
- Proposed: Sonnet, high effort. The values are decided; a token and an icon more, beside the other four.
- Done when:
  - [x] The fifth badge is drawn like the other four in every theme and palette on the mock client, with the same rules of contrast and of distance.
  - [x] The gallery shows it on the page of the bars.
  - [ ] The owner saw it in the game.
- **Not seen in the game (2027-01-01), all of it:** the colours, and whether the magnet can be read at the size of the pill.
- No text of the kit: the word is the addon's (`STATE_WARD`), as for the other four. In the gallery, **proposed**: `WARD` and `GUARDIA`, the words of Threatwarden.

### K3.33 — A text at a size of its own
- Depends on: K2.3 and K3.1. Asked by Unspoken (K4.4): its player chooses the size of the words of the narrator (12 to 28 points) and of the dialogues (12 to 24), and the kit had only the sizes of its kinds
- Scope: a number of points in place of `sm` or `md` in `Theme.Font`, and the option `fontSize` of Text, Button, Badge, Select, TextBox and TextArea, the control higher with it ([how it is asked](../look.md#a-size-of-its-own)).
- Proposed: Sonnet, high effort. The text engine has one font object for each kind; a size is one more, and each component gives it on.
- Done when:
  - [x] On the mock client, in every theme, a text of any kind takes a size of its own and follows a change of font, theme, size of the text and scale while it is shown, an edit box too; without one it is as before.
  - [x] The gallery shows it: a case `fontSize = 24` on the page of each of the six components.
  - [ ] The owner saw it in the game.
- **Not seen in the game (2027-01-01), all of it:** how the large words sit in the round controls and in the boxes, and whether the room around them is enough.
- **Proposed:** the name `fontSize`; from 12 to 34 points, held with no error; the size of the text the player chose counts on it; the icons and the menu of a Select keep their sizes.
- Not in this step, that Unspoken has: a button whose words go on more lines and that grows with them (its answers in the dialogues), and icon buttons that grow with the words.

### K3.34 — Wider windows, and the colour of what is on
- Depends on: K2.3. Asked by Threatwarden, by the owner's answers of 2027-01-01 (Q171 and Q172 there): its players keep what they have today
- Scope, two things:
  - **An addon may ask wider limits for the scale of the windows.** The kit has 80 to 150 % by 10, and that stays for who asks nothing. Threatwarden needs 50 to 200 % by 5. The form of the look and the windows follow the limits of
    the addon. What happens to the least size of a drawn text (10 points, [the fonts](../look.md#fonts)) under 80 % is decided here, looked at on real windows at 50 %: no text may come out of its place.
  - **The colour of what is on is a choice of the player**, in every addon: teal, as today and as the first value, or the colour of the theme. Every component follows it at once, and the page of the look has the row. Each colour of
    the theme that takes its place is measured with the same rules as the teal; a pair that cannot pass is an exception with its name, its number and its reason, as in ADR 0032 of Threatwarden.
- Proposed: Sonnet, high effort. Few lines in the engine, many pairs to measure.
- Done when:
  - [x] An addon that asks nothing is as before, value by value.
  - [x] On the mock client, windows, tables and forms at 50, 75 and 200 %, in compact and in full style, have no text out of its place.
  - [x] In three themes, three palettes and high contrast, both choices pass the checks, or the exception is named in [ADR 0004](../adr/0004-the-rules-of-the-look.md).
  - [x] The gallery shows both.
  - [ ] The owner saw it in the game.
- **Done (2027-01-01):** [the colour of what is on](../adr/0004-the-rules-of-the-look.md#the-colour-of-what-is-on) and [the scale](../adr/0004-the-rules-of-the-look.md#the-scale-of-the-windows), with one exception: Aurora, red-green, the theme's colour and `success`, 1.7.
- **Proposed:** the names `activeColour`, `theme` and `teal`, and `scale = { least, most, step }` in `ns.KitSettings`; `accent` as the theme's colour; limits within 50 and 200 %; under 80 % a text shrinks with its window; the words of the four new keys.
- **Not seen in the game (2027-01-01), all of it:** how a text reads at 50 %, how the windows are at 200 %, and the theme's colour on what is on.

### K3.35 — The font follows the letters of a name
- Depends on: K3.34, because it writes the same files. Asked by Threatwarden and Accord
- Scope: a player can have a name in any alphabet, whatever the language of the interface. A text that holds a name takes a font that draws it, at the kind and size it was made with, and goes back to its own font when the row is used again
  for a usual name. Today only `Media.SetAlphabetFont` does it, for who calls it. Start from `Core/TextScript.lua` and `Theme.SetNameText` of Threatwarden (its ADR 0035), with what Accord does better.
- A secret value is never read, and never changes the font. A plain text costs almost nothing. Without the alphabets of the kit in the package, the font of the game draws them, as now.
- Proposed: Opus, medium effort: three copies of the same rule to join, and the cost counts in a fight.
- Done when:
  - [x] Names in Latin with all its letters, Greek, Cyrillic, kana, Hangul and Han are drawn by a font that has those letters; a test reads the fonts and fails when the table says otherwise.
  - [x] Text, Table, List, the frames of the units and the tooltips use it where a name can be.
  - [x] It follows a change of font, theme, size and scale while it is shown.
  - [x] The cost of a thousand usual names is measured and written.
  - [ ] The gallery shows it, and the owner saw it in the game. It shows it: `/kitg look texts`, the names and the list under the alphabets.
- **Done (2027-01-01):** every text written with `Theme.SetText` looks at its letters, so every component does it and none has to say so ([the rules](../look.md#a-name-in-any-alphabet), [why](../adr/0004-the-rules-of-the-look.md#the-font-of-a-name), [the cost](../adr/0006-how-the-code-is-built.md#what-k335-taught)).
- **Proposed:** with the player's choice `game`, an alphabet that font is not made for is in the font of the kit.
- **Left out:** what the player is writing in a box (TextBox, TextArea, the search) keeps its font. Nobody saw what another font does to the cursor and to the keyboard of Korean and Chinese.
- **Not seen in the game (2027-01-01), all of it.** A hidden name in another alphabet is boxes: nobody can read it.

### K3.36 — A family in a folder loaded when it is needed
- Depends on: K3.33. Asked by Threatwarden, for the tables and the charts of its reports, and by Accord, for one chart
- Scope: how an addon keeps the core in its main folder and a family in another folder of its own, loaded when it is opened: what each folder names, how the second receives the kit, where the media are found, what the packager and `kit.py`
  need. Written in [ADR 0001](../adr/0001-how-the-kit-reaches-an-addon.md) and in `UI/README.md`, and proved, not only described. `LineChart` can be taken without the rest of the charts, as `Range`, `Chip` and `Progress` can.
- Proposed: Sonnet, high effort.
- Done when:
  - [x] A test builds an example addon of two folders with the real files of the kit: the second is loaded later, and a table and a chart in it follow the theme, the settings and Escape of the first.
  - [x] `kit.py fetch`, `check`, `check-addon` and `check-package` accept it, and refuse the wrong one.
  - [x] What `LineChart` alone weighs is measured and written.
  - [x] Not loaded in the game: said as such.
- **The cost**, `python -X utf8 Tests/measure_families.py`, on the mock client, files loaded and nothing made: `LineChart.xml` 435 KB, all the charts 850 KB, `Data.xml` 115 KB ([with what they need](../adr/0001-how-the-kit-reaches-an-addon.md#consequences)).
- **Not known:** whether the client lets an addon load a folder in a fight. Nothing of the step was tried in the game, nor with the packager.

### K3.37 — Other limits of a level, and a boss always violet
- Depends on: K3.36. Decided by the owner on 2027-01-02, in place of the limits of K3.19. Threatwarden takes it from its step M28.4
- Scope: the unit's level less yours: -7 and less grey, -6 to -3 green, -2 to +2 yellow, +3 and +4 orange, +5 and +6 red, +7 and more and "??" violet. A boss is violet whatever its level, also when a level cannot be read. Your own stays yellow. Tokens, tints and the health bar do not change.
- Not here: any addon, and the release.
- Proposed: Sonnet, medium effort. The rule is given; the care is in every place that draws a level.
- Done when:
  - [x] Tests: each limit on both sides; a boss below, equal to and above you, with a hidden and an unknown level, with yours hidden, and a hidden answer about the boss; the friendly, the taken and the dungeon boss on a real `UnitFrame` that follows them.
  - [x] The page of the bars and the gallery show both sides of each new limit and a boss under your level.
  - [ ] The owner saw it in the game: [where, and what it needs](../../Gallery/README.md#the-level-beside-yours).
- **Not seen in the game**, all of it.

### K3.R — Release
- Depends on: K1.10, K2.8, every step above
- Scope: `v1.0.0`, the first tag, for K1 to K3 together. The owner's decision, 2027-01-01, with everything that is written in it.
- The boxes above that ask for the game stay open and do not hold the release: the owner took them as good on 2027-01-01, to be corrected later. They are
  together in [what was not seen in the game](../not-seen-in-the-game.md).
- Done when:
  - [x] The owner said yes.
  - [x] The whole suite passes on the commit of the tag, as the owner chose: 2,769 passed, 0 failed, 5 skipped (2027-01-01).
  - [x] The gallery is fetched from GitHub, tested and packaged with the tag in place of the local folder: 162 tests, the first real download of the kit (2027-01-01).
- **After it, `v1.1.0`** (2027-01-02): K1.11 and K3.34 to K3.36, with the owner's yes, which names the five addons too. The whole suite passes on the commit of the tag; its numbers are in the pull request.
- **Then `v1.2.0`** (2027-01-02): K3.37, with the owner's yes, which names the five addons too. The whole suite was not run, as the owner chose: only the tests of what changed.
