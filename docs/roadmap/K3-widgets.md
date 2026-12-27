# K3 — Widgets

**Goal:** the addons share the widgets, not only the colours.

**Exit criterion:** the gallery shows every widget in every theme, palette and state in the game, as in the approved page, and the owner approves it.

*State (2026-12-27): proposed. Nothing starts before the owner approved the page of [K2.2](K2-look.md).*

**Every widget, in every step below, has tests for:** the mouse, the keyboard where it applies, the disabled state (nothing happens on a click), a long text, a
change of theme while it is visible, a secret value where a text can come from the client, use again in a list, and no error when a fight starts.

### K3.1 — The common ground
- Depends on: K2.R
- Scope: one name for each option in all the widgets, from the tables of the [comparison](../comparison.md); the layer that draws the states; text, a text that
  was cut and its tooltip, divider, row under the pointer, chosen row.
- Proposed: Opus, high effort. The names stay for years.
- Done when:
  - [ ] A page lists every widget with its options, and says how each option of today is called.
  - [ ] An unknown option is an error in the tests and nothing in the game.

### K3.2 — Buttons, badges, cards
- Depends on: K3.1
- Scope: button, button with an icon, button to press twice, badge, card, thin bar.
- Proposed: Sonnet, high effort. The look is approved and the names are fixed.
- Done when:
  - [ ] The common tests pass, and the gallery shows them.

### K3.3 — Choices
- Depends on: K3.1, K2.6
- Scope: switch, slider, segmented buttons, tabs, menu, select.
- Proposed: Sonnet, high effort.
- Done when:
  - [ ] The common tests pass, and the gallery shows them.
  - [ ] A menu stays inside the screen, scrolls when it is long, and closes alone when its window closes.

### K3.4 — Texts and lists
- Depends on: K3.1, K2.6
- Scope: text box, text area, scroll bar, choice list.
- Proposed: Sonnet, high effort.
- Done when:
  - [ ] The common tests pass, and the gallery shows them.
  - [ ] A list stays still under a dialog.

### K3.5 — Dialog, title bar, tooltip
- Depends on: K3.2 to K3.4
- Scope: dialog, title bar, tooltip.
- Proposed: Sonnet, high effort.
- Done when:
  - [ ] The common tests pass, and the gallery shows them.
  - [ ] What is under a dialog does not answer to the mouse or the keyboard.

### K3.6 — The window
- Depends on: K3.5
- Scope: compact and full. Fits the screen, is moved and resized, remembers its place, follows a change of scale or resolution.
- Proposed: Opus, high effort. Five different ways today, and much that only the game shows.
- Done when:
  - [ ] A saved place from a larger screen brings the window back inside the screen.
  - [ ] Tests cover scale, resolution, resizing to the limits, and a fight.

### K3.7 — Tables and the rest
- Depends on: K3.6
- Scope: data table, sheet, chips, short message at the bottom, box to copy from.
- Proposed: Sonnet, high effort.
- Done when:
  - [ ] A table of 1,000 rows makes only the rows it shows, and sorting it is measured.

### K3.8 — The complete gallery
- Depends on: K3.2 to K3.7
- Scope: every widget, theme, palette and state, with a list of checks for the game. It takes the place of the adoption, which comes after the gate
  ([K4](K4-addons.md)).
- Proposed: Sonnet, high effort.
- Done when:
  - [ ] The owner ran the list in the game with one character, in parts of a few minutes, and the results are written with the date.
  - [ ] What was not checked is written.

### K3.R — Release
- Depends on: K3.8
- Scope: `v0.3.0`, after the owner's yes.
- Done when:
  - [ ] The owner said yes, and the gallery works with the tag.
