# 0003. How a component is described

- Status: Accepted (the owner's decision, 2026-12-27; points 7 to 10 added the same day). [What K3.1 fixed](#what-k31-fixed): the owner approved point 11 on 2026-12-28; points 12 to 15 were decided with its code. Point 14 was written again the same day, after the first start in the game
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
6. [The catalogue](../catalogue.md) says for each of the 955 names what it became, also for those of the future. A component enters the first version when at least two addons need it, or when the others cannot be built without
   it. *LineChart* is the exception: only Accord uses it, but it is written and tested already. The later ones enter one at a time, when an addon asks.

### Room for all of them

The owner wants the project made for the whole catalogue, because many of those names may be used one day.

7. **Families.** Each component belongs to one of 15 families, and a family is a folder: `UI/<Family>/<Component>.lua`, with one list of files, `UI/<Family>/<Family>.xml`. An addon loads the families it
   uses, so a kit that grows does not weigh on an addon that does not need it. A family says which others it needs (point 14).
8. **A new component is only new files**: its code, its description, its tests, and one line in the list of its family. The description registers itself, and page, gallery and tests find it there. No list of components is written by
   hand in the engine, and no file of another component changes.
9. **Tokens are named by role, never by component.** A new family that needs colours adds a group of colours, with a value in every theme and palette, like the groups of today. States and sizes are
   lists that can grow: a component names the ones it has.
10. **Names are kept.** The names of the 138 components and of their families are fixed now. What is not built yet is not in the code, not even as an empty function: asking for it is an error that says so.

### What K3.1 fixed

*The owner approved the names, point 11, on 2026-12-28. Points 12 to 15 were decided with the code of K3.1; the owner was not asked about them.*

11. **One name for each thing**, in [the page of the components](../components.md), for all the 55 components: a component takes a name from there, or adds it there first. A test compares the two.
12. **Every option goes through `Set`**, in every component, and `Set` tells nobody: only what the player does is told. There is no `SetText` or `SetEnabled` of a component. In the comparison one `Select` told and another did not.
13. **What is wrong is an error in the tests and nothing in the game** (point 5): there the option stays as it was, and one line enters the report of the kit, once.
14. **What a family needs is written in one place, and the addon loads it.** Its list has one line, `<!-- needs: Inputs, Feedback/Chip, Choices/Range -->`, and includes no other list; `Kit.xml` loads no family. The `.toc` of the addon names
    after `Kit.xml` every family it uses and those they need, each once and after what it needs.
    - *Why.* It was an `<Include>`, and two families could include the same one. The client loads that list again and shows the player an error, `Duplicate File Load Detected`
      ([E15](../client-facts.md#the-lua-of-the-client)). No order of the includes avoids it, since an addon may take any of the families.
    - **Every file is named by one list only.** What another family needs without the rest is a **part**, with a list of its own in the folder of its family: `Choices/Range` for Inputs, `Feedback/Chip` for Choices and Navigation, `Charts/LineChart` for an addon that wants that chart only (K3.36). The
      list of the family does not name those files again: it needs its parts, as the addon that takes it does.
    - **A tool keeps it.** `check-structure` refuses a need that is missing, that is not used or that goes in a circle, and a file named twice; `check-addon` tells an addon which lists are missing and which are in the wrong order. In the
      tests a list or a file loaded twice by one addon is an error.
    - *Not chosen:* one list with everything (an addon would carry what it does not use), and a guard in each Lua file (the client would still show the error).
    - A component that registers twice is still not an error, the second time does nothing: a second guard.
15. **The states a component has** are those of its behaviours and those it names. `disabled`, `loading`, `error`, `readonly` and `indeterminate` bring an option of their own name; `chosen` is the option of what the addon chooses.
    What a state draws is in the data of the look, and a variant or a component may say otherwise in its description.

### The names of Bootstrap

*The owner's rule and table, approved on 2026-12-28 (K3.12).*

16. **A name is Bootstrap's when [Bootstrap](https://getbootstrap.com/docs/6.0/) has one for the same thing, else the one we propose**, and it enters with the owner's yes. Names only: structure and
    behaviour are ours. The names that changed for it are in [the page of the components](../components.md). This changes some names of point 11 and of point 10.

## Consequences

- The names `style`, `kind`, `dense` and `compact` of today become `variant` and `size`. K3.1 lists every old option with its new name.
- The number of cases is large: variants × states × sizes × themes × palettes. The tests go through all of them; the owner looks at a page.
