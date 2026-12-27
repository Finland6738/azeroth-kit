# 0006. How the code is built: layers, classes, patterns

- Status: Accepted. Decided on paper and from the code of today; used first by K2.3, with [what it taught](#what-k23-taught). K3.1 is the next, and corrects it here if something proves wrong
- Date: 2026-12-27

## Context

The owner asked that the project follows design patterns and handles its classes well. Part of it is already decided (settings given by the addon, themes as data, components that register themselves), but
nothing says how an object is made in the kit, and 136 components will be written by many sessions.

The code of today shows what happens without a rule. In Accord a button makes its own copy of each of its functions, one file has more than ten components in 1,200 lines, a button replaces the client's own
`SetEnabled`, and the code of hover and press is written again in several components. Two defects of the [comparison](../comparison.md#defects-of-today) come from there: a script set over another one (7), and a panel that
remembers a wrong place (3).

Lua 5.1 has no classes, and what is on the screen is a frame made by the client: its methods come from the client, it cannot be destroyed, and some of its functions are forbidden in a fight.

## Decision

### Layers

1. **A layer uses only those under it**, never one above or beside it by a back door:

   | | Layer | What it holds |
   |---|---|---|
   | 6 | The addon | its windows and its data |
   | 5 | Compositions | Form, Toolbar, AppearanceForm: only public functions of components |
   | 4 | Components | one file each, in families |
   | 3 | Base of the components | registry, states, behaviours, pools |
   | 2 | Services | theme, media, motion, keyboard and Escape |
   | 1 | Ground | access to the client, settings, signals, classes |
   | 0 | Data | themes, icons, descriptions: no function in them |

2. **The client is called in one place**, the ground, for everything that differs between versions, is protected in a fight or may answer a secret value. Making a frame and setting its text are free.

### Classes

3. **One class for each component**: one table with its methods, in its own file. Making an object copies the methods onto the frame, so all buttons share the same functions. No method is made inside the function
   that makes the object.
4. **Things that are not on the screen** (the rows of a table, the choices of a list, the history of Escape) are plain classes with a metatable, without a frame. They are tested without the mock client.
5. **Composition, not inheritance.** No component inherits from another. What they share is a **behaviour**, a small table of methods added to a class: pressable, focusable, selectable, confirmed by two clicks, draggable,
   scrollable. An IconButton is not a kind of Button: both are pressable.
6. **An object keeps its private values in one table**, `frame.kit`, and nobody outside reads it. A class never replaces a method of the client and never sets a script over another one: scripts of the kit are
   added in one place, the base. To know that a button was disabled there is the script `OnDisable` of the client.
7. **An object has a life**: made, set, shown, released. A frame is never thrown away, so what comes and goes (rows, menus, short messages) is taken from a pool and cleaned when it goes back.

### Patterns, and where each is used

| Pattern | Where | What it avoids |
|---|---|---|
| **Factory and registry** | `ns.Kit.Widgets.Button(parent, options)` is made by the registry from the description and the class | each component checking its options in its own way |
| **Data in place of conditions** | a variant is a row of the description, not an `if` | a new variant that is forgotten in one of ten places |
| **State machine** | the states are flags, and one function chooses what is drawn, in the order of `stateOrder` | a button that stays "pressed" after it is hidden |
| **Observer** | one small signal for theme, settings, size and fight; who listens is let go with its frame | an open window with the old colours |
| **Dependencies given from outside** | `ns.KitSettings`: how to read, write, follow a setting and get a text | a kit that knows the addons |
| **Adapter** | the access to the client, one for the game and the mock one for the tests | tests that pass and a game that does not |
| **Object pool** | rows of lists and tables, menus, messages | 1,000 rows for a table that shows 20 |
| **Model and view apart** | Table, List, Tree, Calendar, charts | sorting that can be tested only with a window |
| **Composite** | Layout, Form, Toolbar | places computed by hand in each window |
| **Flyweight** (from K2.3) | `UI/Painter.lua`: all the objects painted in the same way share one small table with the colour already worked out, instead of a function or a table each | two thousand closures, one for each object, that also keep it alive |

8. **No pattern without a need.** A function is enough when there is one case, and three similar lines are better than a layer nobody uses twice. A new pattern is added here first, with its reason.

### Files and names

9. One component, one file; a file over 500 lines is divided or says at its top why not. A public name begins with a capital letter, a private one is `local`. Every option has the name fixed in K3.1, the same in all components.
10. The tools in Python are plain functions with small records, as in `tools/kit.py`; no classes made only to group functions.

### How it is kept

11. The check of K1.6 refuses what a machine can see: a layer that names a higher one, a client function outside the ground, a colour outside the data, a global, a file too long. K3.1 adds common tests that go through
    every registered component: made, set, disabled, hidden, released and used again.

### What K2.3 taught

12. **What is remembered of an object never holds it.** Lua 5.1 lets go an object in a weak table only if nothing in its value leads back to it. So who listens gives a function that **receives** the object
    (`signal:Listen(frame, Class.OnTheme)`) and never one made around it, and what the painter remembers is shared and speaks of no object.
13. **A check that must stop the loading is a file of its own** (`UI/ThemeCheck.lua`), beside the data, the one exception to "no function" there: it runs once and leaves nothing in memory.
14. **The settings are asked at the first use, not when the files load**: many addons have their saved values only later. At `PLAYER_LOGIN` they are read again.
15. A copied method that has the name of one of the client is refused by `Class.Put` at the first object of its kind, not by a tool: only the client knows its own methods.
16. Not a correction, but a limit: the engine is three files (`Theme`, `ThemeShape`, `ThemeText`) that share one private table, `Theme.inside`. Nobody else reads it.

### What the game taught (K2.7)

17. **A text gets its font through a font object, always.** On this client `SetFont` of a font string answered `false` for files of an addon that a font object then drew, and a file that is not there raises on both
    ([facts](../client-facts.md), X1, X2, X10). So only an error refuses a file, and it is the ground that catches it (`Client.SetFont`). `Media` does the rest, so nobody can forget it: a font object takes the file itself, and a
    text given to `Media` wears a font object of the kit, one for each file, size and flags. There is no trial of a file beforehand. A file that is there and does not draw raises nothing: the report of the gallery says the width. Seen in the game the same day: all six fonts of the kit drawn.

## Alternatives considered

- **A tree of classes** (a base widget, a button, an icon button…). Familiar, but in five addons the differences are across the tree: a tab is pressable and selectable, a row too. A change at the root would touch everything.
- **An object that holds a frame** instead of being one. Cleaner, but every place, size and script would need a method that passes the call on, and the addons pass frames to the client all the time.
- **The functions made inside the constructor**, as today. Short to write and private by nature, but each object pays for its own copy: measured with Lua 5.1 on the computer, with ten small functions, about 1.5 KB for each
  object against 0.8.
- **The XML templates and mixins of the client.** Fast and well known, but global names are needed, and the mock client would have to read XML.
- **A library of classes from others.** One more thing to load in each addon, for about thirty lines.

## Consequences

- K3.1 writes the base and proves it with six small components before the others start.
- The components are written again around the look and the corrections of today, not copied line by line. The tests of the addons come with them.
- `frame.kit` is a field on a frame of the kit only. On a frame of the client nothing is written, or a protected action could be blocked in a fight.
- Not tried in the game: the cost of copying the methods for thousands of objects is measured in K3.1.
