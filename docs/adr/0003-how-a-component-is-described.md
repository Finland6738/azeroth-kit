# 0003. How a component is described

- Status: Accepted (the owner's decision, 2026-12-27; the list of the first version waits for the owner's yes)
- Date: 2026-12-27

## Context

The owner gave a catalogue of 955 names of components. Taken one by one, *Primary Button*, *Loading Button* and *Submit Button* would be three components, with three copies of the same code. The
five interfaces of today show where that leads: the same button has the option `style` in one and `kind` in another.

## Decision

1. Six things are kept apart, and each has one place:

   | | What it says | Example | In the code |
   |---|---|---|---|
   | **Component** | what it is | Button, TextBox, Select | one function, one file |
   | **Variant** | which kind, chosen by who writes the addon | primary, secondary, outline, text, danger | option `variant` |
   | **State** | how it is now | rest, pointer over, focus, pressed, chosen, disabled, loading, error | drawn by the kit; the addon sets only chosen, disabled, loading and error |
   | **Size** | how big | `sm` over the game, `md` in a window, `lg` for the main action | option `size` |
   | **Behaviour** | what it does | click, click twice to confirm, drag, expand, scroll | options with their own name |
   | **Composition** | components put together | Form, Toolbar, AppearanceForm | uses only public functions of the components |

2. A name of the catalogue is a component of its own only when none of the other five can say it. A button with a given word or icon (*Back*, *Retry*, *Copy*) is a **use**, and needs no code.
3. **Three sizes, not five.** The controls of the addons are mostly between 24 and 40 points high. An `xs` or an `xl` enters when a real use asks for it.
4. Every component is described by a table in the kit: its variants, states and sizes, with the tokens of each. The page the owner approves, the gallery and the tests read that table, so none
   of them can forget a case.
5. A state or a variant that a component does not have is not accepted, and the message names those it has.
6. [The catalogue](../catalogue.md) says for each of the 955 names what it became. A component enters the first version when at least two addons need it, or when the others cannot be built without
   it. *LineChart* is the exception: only Accord uses it, but it is written and tested already. The later ones enter one at a time, when an addon asks.

## Consequences

- The names `style`, `kind`, `dense` and `compact` of today become `variant` and `size`. K3.1 lists every old option with its new name.
- The number of cases is large: variants × states × sizes × themes × palettes. The tests go through all of them; the owner looks at a page.
