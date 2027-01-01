# 0006. How the code is built: layers, classes, patterns

- Status: Accepted. Decided on paper and from the code of today; used first by K2.3, with [what it taught](#what-k23-taught), then by the base of the components, with [what that taught](#what-k31-taught)
- Date: 2026-12-27

*Names since K3.12 ([the table](../components.md)): `Slider` is `Range` and `Skeleton` is `Placeholder`. The text below keeps the names of its day.*

## Context

The owner asked that the project follows design patterns and handles its classes well. Part of it is already decided (settings given by the addon, themes as data, components that register themselves), but
nothing says how an object is made in the kit, and 138 components will be written by many sessions.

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

### What K3.1 taught

18. **The scripts of a component are put together once for each component, not for each object**, from its behaviours and its own. They are set when the object is made, before anybody can hook one. So point 6 holds without
    a wrapper on `SetScript`.
19. **Every component is taken from a pool**, not only rows and menus (point 7): the life is the same for all, `Release` is in all, and the common tests make each case out of each other one. A script the **addon** hooked on an object
    stays on it: who hooks one does not release it.
20. **A table cannot carry a `nil`.** `label:Set({ width = options.width })` leaves the old width when the option is taken away. The common tests found it in the made-up component; `Registry.Pass` gives the options of the same name, `nil` too.
21. **Who places others is told, and does not ask at each frame**: `Registry.Hold` and `Registry.Resize`. It works between components of the kit. For a frame of the addon the addon calls `Arrange`.
22. **The cost**, 1,000 of each, on the mock client and on the owner's computer with other programs running (`Tests/measure_components.py`, the least of three runs). The milliseconds are of the mock with the kit, so they compare one component with
    another and **are not those of the game**:

    | Component | Made new, ms | KB | Used again, ms | Another theme, ms |
    |---|---|---|---|---|
    | Text | 176 to 348 | 4,659 | 145 to 236 | 108 |
    | Icon | 102 to 121 | 4,361 | 81 to 103 | 2 |
    | Divider | 109 to 145 | 4,790 | 61 to 92 | 3 |
    | Skeleton | 142 to 155 | 7,874 | 79 to 84 | 4 |
    | Spinner | 175 to 275 | 7,436 | 72 to 91 | 3 |
    | Layout, with five texts in it | 1,657 to 2,707 | 31,208 | 1,658 to 2,561 | 433 |

    The two numbers are two measures, one busier than the other. **Copying the methods costs about 2 ms and 336 KB for 1,000 objects**, with the table of the private values: the way of point 3 is not what weighs. A list of a thousand rows still
    makes only those it shows.
    **In the game**, 2026-12-28: the largest page of the gallery (1,020 objects) was made in 120 ms over 10 frames, the longest 15 ms, and a change of theme with it open took 9 ms ([client facts](../client-facts.md#the-measures-of-2026-12-28)).

23. **A size may be hidden too** ([facts](../client-facts.md), V13): the width of what hangs on a hidden value is secret, and an addon that puts a name over a nameplate meets it. So the base asks sizes in two places only, `Registry.Room` (a hidden room is no
    room) and `Registry.Size` (the size the component took by its content, else a fixed one). A Layout there takes what it holds off its anchors, asks its size, and puts it back.

### What K3.3 taught

24. **A group is one component with parts, not a set of components.** A radio group or segmented buttons have one value, one `onChange` and one stop of Tab. Their choices are buttons drawn by the same
    states (`Behaviours.Part`), made as they are needed and put away when there are fewer. They have no options and are in no list: nobody outside sees them.
25. **What is disabled as a whole is still a `Button` of the client**, so that `Keys.Form` can ask it `IsEnabled` (behaviour `disableable`).
26. **A component is marked released before it is hidden**: a script of hiding may end something (a drag of a slider) and would tell the addon of what it has just released.
27. The drag stays in the slider. It becomes the behaviour `draggable` of point 5 when a second thing drags (point 8). It did with K3.5: point 28.

### What K3.5 taught

28. **The second thing that drags is the thumb of what scrolls**, so `draggable` is `UI/Drag.lua`: start, stop, and a step at each frame while the button is held. The slider and the scroll pane use it.
29. **What scrolls is a part a component holds, not a behaviour copied on it** (`scrollable` of point 5): `Kit.Scroll.New(owner)` gives a pane, a plain class (point 4), so a component can have one beside other things, and two
    if it needs them. It is in the base, not a component: a list, a text area, a scroll area and later a table, a menu and a window put it inside themselves. `Kit.Rows` is the object pool of rows on a pane, and `Kit.Field`
    what a field does around its edit box: both for more than one component.
30. **A list of 10,000 rows costs what 11 rows cost, and the copy of its data.** On the mock client, on the owner's computer (not the times of the game): made in 10 to 35 ms, given again in 10 to 35 ms (`rows` are copied
    by their reference, `choices` one table each), a notch of the wheel 0.4 to 0.5 ms, a jump from one end to the other about 1.5 ms. 11 row frames are made for 10 rows in sight.

### What K3.4 taught

31. **What a Menu and a Select share is in the base, in three files**: where it goes (`Kit.Place`, which a tooltip will use too), what is in it (`Kit.MenuPanel`), and how it opens and closes (`Kit.Popup`). So the option `menu` of a button is a
    behaviour, `opensMenu`, and the family Actions does not need Navigation, which needs it through Inputs: a circle otherwise. The base names no component: who wants a search gives `Widgets.TextBox` as a value.
32. **One panel for the addon, a child of `UIParent`.** Only one menu is open at a time, so there is one panel, filled again at each opening. It has the scale of what it hangs on and is **placed by numbers, never anchored to it**: the
    thing may be of a kind the game protects, or in a place the game hides. At each frame while it is open it looks where the thing is.
33. **A press outside is heard, never taken.** `GLOBAL_MOUSE_DOWN` closes the menu and the click does its work where it falls: there is no invisible frame over the screen. A press on the button of the menu is left to its click, which closes it.
34. **A menu closes when a fight starts**, as in Unspoken today, and gives every key back. What opened it is one click away, so little is lost ([ADR 0007](0007-escape-and-the-keyboard.md) left it to the component). One opened during a fight
    works with the mouse; Escape closes it together with what the game closes.
35. **The life of an object is its table of options** (`kit.options`, new at each use). Who calls the addon and then goes on compares it first: a component let go inside `onChange` may already be another one's.

### What K3.8 taught

36. **A sort makes the value of each row once, and compares those**, never the data: what the game hides, a number that is not one and a missing value are a key of their own that goes last both ways, and equal values keep the order
    the addon gave. Texts are compared by `Client.Compare`, the game's `strcmputf8i` where there is one.
37. **A table of 1,000 rows costs what its rows in sight cost, and the sort.** On the mock client, on the owner's computer with other programs running (not the times of the game), 5 runs: made in 4.5 to 4.8 ms with 10 row frames
    (11 once scrolled), rows given again in 3.4 to 3.6 ms, sorted by a text in 26 ms (most of it the mock's `strcmputf8i`, which the game has in its own code), by a number in 12 ms, given again while sorted in 12 ms, one jump of the
    scroll in 0.8 ms.
    **In the game**, 2026-12-28: a table of 1,000 rows was made in 11 ms, sorted by a number in 13 ms and by words in 18 ms.
38. **The order the player chose in a table is a setting of its own** (`table.<id>`), as the place of a window is (`window.<id>`): the two can have the same `id`.
39. **Lines are pooled like rows.** A chart with more points than its width has room for draws the least and the greatest of each two points of it, so a peak is never lost and the lines are never more than the width.

### What K3.9 taught

40. **A component of another family can be needed alone.** Choices needs Inputs, so Inputs cannot need Choices for the Range of AppearanceForm: it needs `Choices/Range`, a part of that family with a list of its own.
    Only that list names the file ([ADR 0003](0003-how-a-component-is-described.md), point 14).
41. **A value has no signal, so who depends on it asks.** A `Set` tells nobody, by design, and a Form must follow a value that the addon changes too: it asks at each frame, only while it is seen and only when a
    row needs one. Point 21 still holds for sizes.
42. **What a component changes on another one (the form of the keyboard, `error`, `disabled`, a width) it remembers with the table of options of that life** (point 35), and takes back only from the same life,
    and only what is still as it left it. What holds others gives the form through them with `Registry.GiveForm` and `Registry.TakeForm`.

### What K3.13 taught

43. **A component can be made of others that are seen.** A ChipGroup holds a Chip for each choice, so there is one drawing of a chip. They are in no form and take no key: the group is the one stop of
    Tab and puts the ring on a chip itself. A family that needs one component of another needs a part of it (point 40): `Feedback/Chip`. It costs by its parts: with 20 choices about 15 ms to
    make and 7 ms used again on the mock client (`Tests/measure_components.py`, one run, other programs running; not the times of the game).
44. **A width for a part is said, not anchored.** A frame anchored by two points to one that has no place yet answers the size it was given, so nothing in it can be cut at once. `Chip:Arrange(width)`
    says it.
45. **A holder may read more than the size.** A Form gives one column to the labels of its `horizontal` fields: a Field says what its label needs (`LabelWidth`), takes the column (`AlignLabel`) and, when
    what it needs changes and its size does not, has its holder lay it again (`Registry.Retell`).
46. **A part that is a component goes back with its owner.** A chip that kept its badge when released made the pool depend on the order: the same page made new frames at a third visit. The test of
    the gallery found it.

### What K3.14 taught

47. **What the kit cannot compare, it makes in every form, and the game picks.** Nobody can say which scale a hidden health needs, so the marks of all of them are made ready and frames that cut show one. The cost comes from
    how many forms are possible, not from what is seen. So the marks are off by default, and those over 100,000 of health are asked for apart (`large`).
48. **A hidden value given again counts as another one.** The kit cannot see that it is the same, so a hidden `max` given with each `value` has all its marks filled again each time. Who uses a component gives what changed.
49. **The cost of the marks of one StatusBar**, 200 points long in `md`, on the mock client and on the owner's computer with other programs running (`Tests/measure_components.py marks:`, the least of three runs). The milliseconds are of
    the mock with the kit and **are not those of the game**:

    | The greatest health | StatusBars | Textures of marks and worth | Made and placed, ms | KB | A bar used again, ms | Another greatest health, ms |
    |---|---|---|---|---|---|---|
    | can be read | 0 | 47 | 1.9 | 116 | 0.5 | 0.4 |
    | is hidden | 103 | 108 | 9.7 | 705 | 4.8 | 3.0 |
    | is hidden, with `large` | 149 | 159 | 19.0 | 1,029 | 7.3 | 4.3 |

    Another `value` alone costs what it costs without marks. In the game the same marks on the bars of the gallery, before they were moved here, took at most 2 ms for one bar to make and 0.5 to fill
    ([client facts](../client-facts.md)); the report of the gallery now says the mean for one bar.
    **In the game**, 2026-12-28, on 6 bars: for one bar as a mean 134 StatusBars, 1.8 ms to make them, 1.1 to place and 0.16 to fill again ([client facts](../client-facts.md#the-measures-of-2026-12-28)).

### What K3.18 taught

50. **A sum the kit cannot do is a place where one thing hangs on another.** "The health less the shield" cannot be computed when both are hidden, so a second bar hangs on the end of the first and is filled backwards, and a frame cuts the rest. The same three bricks as the marks, and no value is read.
51. **The cost of the white of a shield**, on 40 StatusBars together with everything hidden, on the mock client and on the owner's computer (`Tests/measure_components.py absorb:`, the least of three runs, not the times of the game): 6.0 ms and 470 KB to make it on all 40, once;
    3.1 ms for another shield on all 40; another health 3.3 ms, where it is 2.8 without a shield. It is two StatusBars and a frame for each bar, made only when a bar has a shield for the first time. The game hides the shield always, so a bar that is told of it always has them.

### What K3.19 taught

52. **A rule about the game that every addon must answer in the same way is a file of plain functions beside its family**, with its numbers in the data: `UI/Game/LevelScale.lua`, as `MarkScale.lua` before it. It is given what the game said and never asks, so it is tested without a frame, and who draws
    decides when to ask again.

### What K3.21 taught

53. **A thing that has its own life is a component beside another, not a part in it.** `CastBar` could have been a part that a `UnitFrame` holds, as its two bars are. It is not, for four reasons: it is used alone, also on a frame that is not of the kit; its four looks are not those of the frame; it changes at other events; and the size of a `UnitFrame` is that of the protected button
    under it, which nobody can change in a fight, so a part that comes and goes would leave a hole in what is clicked. The addon makes both and says `bar:Under(frame)`, one call, so that the place is the same everywhere. Turning it off is hiding it, or not making it: it is not protected, also where its parent is.
54. **An event says that something may be new, never what.** `ns.Kit.Casts` hears ten events of a cast and reads none of them: at each one it asks the game again. A spell that fails while another is cast tells `FAILED` for the same unit; "interrupted" and "stopped" come in an order nobody promised; what the event carries may be hidden. Asking makes all of them right without a rule for each.
    It asks also at the next frame, and each half a second while a bar shows a cast, because a unit that goes out of sight may tell nothing.
55. **What follows something is bound to one use of the object, not to the object.** A bar that was released is another one's soon. Who follows remembers the options it was given for (`kit.options`, another table at each use), and leaves by itself when they are not those any more.
56. **An object of the client is a value nobody compares.** The same duration object may count another time after a delay, so `Set` with it always counts as new, as a list does. Its kind of option is `duration`.
57. **What is not known of the client is kept apart, not guessed away.** What a StatusBar moved by the client does with a value given later is not known, so a bar has two fills, one for each way, and only one is shown.

### What K3.22 taught

58. **What the client draws by itself is held by a thin part of the ground**, `UI/ClientAuras.lua`, and the family says only which rows it wants and how one icon looks. It is a file beside `Client.lua`, over which it writes, because that one is long already. Made-up effects and those of the game have one look from one function, but a button of the client is painted once and is not remembered by the theme:
    a change of theme in a fight would touch it, and that raises an error. It can be so because its colours are the same in every theme and palette; a token that changes with the theme cannot be used there.
59. **What can be done only out of a fight is a state to reach, not a call to make.** `EffectStrips` keeps what it should be, and `Settle` goes from what is there to that, as far as it is allowed. It is called at each change and at each moment that may allow more: the end of a fight, the end of a restriction. So no list of things to do later grows, and what was asked twice is done once. What is not right yet is not shown.
60. **What cannot be counted is laid over.** Nobody knows how many effects the client has drawn, so the heals from the right cannot ask those from the left to end before them: they lie over them, each on a dark ground as long as the half icon it would leave.
61. **What is made in a fight is too late.** A frame that must show the effects of somebody has to be made, and to follow someone, before the fight: about 40 small frames of the client for each unit, once, used again by every later life of the frame.

### What K3.23 taught

62. **In a fight the client orders the group, not the kit.** An addon may not give a protected button another unit there, so the kit writes no order of its own: `UI/ClientSecure.lua` has the client's group header and its watch of a unit do it, and `UnitGroup` only hears who sits where and has the frame on that button follow them. Nothing protected is touched in what it hears: a script of ours is ours also inside what the client does.
63. **A place is made before somebody sits in it.** Each line has its five buttons at once, and the frame and the rows of effects of each are made for nobody, because one made in a fight stays empty (point 61). There are lines for the groups with somebody, and one more. Who enters a further group in a fight is seen at its end.
64. **A group of a raid keeps its place**, also when the one before it is empty. Lines that close up would put another member under the pointer of who heals.
65. **The cost of a group on the screen**, on the mock client and on the owner's computer (`Tests/measure_components.py group:`, the least of three runs, not the times of the game):

    | People | Frames of the client | Made in all | One place for each frame of the game, the longest | Memory | Somebody came or left | The health of one | Another target |
    |---|---|---|---|---|---|---|---|
    | 5 | 847 | 61 ms | 20 ms | 5.7 MB | 4.6 ms | 0.3 ms | 0.1 ms |
    | 40 | 5,225 | 493 ms | 20 ms | 33 MB | 44 ms | 0.4 ms | 2.0 ms |

    Made all at once, forty would stop the game for about half a second there. One place for each frame costs the same in all and no more than 20 ms at a time, so **that is what is done**: a raid is whole in forty frames of the game, under a second. Two places at a time would only make the longest twice as long. The memory is mostly what the mock client remembers of each region. What it takes in the game is not known.
66. **A frame of the game is hidden by where it is, not by `Hide`.** The game shows its own frames by itself, in a fight too. In a hidden parent they are not seen whoever shows them, nothing of them is replaced or hooked, and giving back the parent gives back all of it.
67. **What is unlocked is a thing over the frames, not the frames.** The line and the name of `Movable` are not protected, so the mouse, the keys and the lock at the first moment of a fight touch nothing the client forbids. Only the end of a move, out of a fight, moves what is protected.

### What K3.24 taught

68. **What the charts share is a part, not a component above them.** `ChartGround` is held by a chart, as `Scroll` is by a list: it owns the room, the grid, the words and the goals, and gives back how a value becomes a point. It draws no data, and knows no kind of chart. Four files, each on the one before: `ChartData` (what is read, and what is a hole), `ChartTime` (round moments), `ChartScale` (the scales, plain numbers), `ChartGround` (the screen). The first three make nothing on the screen, so nearly all is tested without a frame.
69. **A scale does not know its side.** It is `{ low, high, ticks, Over(length) }`, and the ground puts any at the left or at the bottom. So the bars that lie are the columns with the two axes changed over, and a new kind of scale (the places of columns, the rows of a heatmap) is one more table, with no change to the ground.
70. **What the game hides is left out once, where the data come in.** After `ChartData` no value is hidden, so no drawing has to ask. A hidden word is kept to the end, and has a width chosen for it.
71. **What was hard to choose in the scales.** *Zero on powers of ten*: on the lower edge, with its true number under the pointer; a hole would say that nothing was measured, and an error would take the chart away for one bad day. *A step with too many lines*: longer by 2, 5, 10… times, so that a line is still where the addon meant one. *Words with no room*: a number is never cut, because half a number is another number; under the chart they are left out from the last back.
    *Summer time*: the points stay on their seconds and only the words go by the calendar, so a line is never drawn at an hour that was not there, and no day is counted as 86,400 seconds. A midnight that does not exist is the first hour of that day. *Nothing round between two held ends*: the ends themselves are written.
72. **It costs nearly what it did.** `LineChart` before and after, on the mock client and on the owner's computer, the least of twenty runs for the first and of eight for the second:

    | Chart | Made | Memory | New data |
    |---|---|---|---|
    | two lines of three points | 0.91 ms, now 0.94 | 62.2 KB, now 64.9 | 0.68 ms, now 0.70 |
    | one line of 5,000 points | 34.3 ms, now 34.5 | 3,245 KB, now 3,247 | 32.0 ms, now 32.1 |

    A small chart is 3 % slower, 0.03 ms, and has 2.7 KB more: the lists of what a chart may now have, looked at each time. The theme is asked less than before, because the height of the letters is kept for one drawing. That it draws as before was tried with 120 charts made at random, the old one beside the new one: every region in the same place, with the same look and words, also after a change of theme, of size and of data, and in the tooltip.

### What K3.25 taught

73. **The legend, the tooltip and the wait are parts a chart holds**, as the ground is, and none of them knows a kind of chart: a chart gives each what it needs (a list of items, what is under the pointer, a place). So a round chart, which has no axes, takes the same three.
74. **Hiding a series takes it out of what is drawn, not out of the list.** The colours go by the place in the whole list and so do the rooms of the names at the end, only the scale is that of what is drawn. What is hidden is a list of keys (`id`, else name, else place) and not of places, so that new data keep the player's choice.
75. **A legend is one stop of Tab, not one for each name**: the arrows move inside, as in a ButtonGroup. A chart with ten series would otherwise stand between two controls.

### What K3.26 taught

76. **What two charts do the same is a part before the second chart is written**: `ChartLines` and `ChartParts` came out of `LineChart`, which looks and answers as before in its tests. A chart is then short enough to read, and a correction reaches both.
77. **A round end is built from rectangles and two quarters of a disc**, not from a picture cut in nine: the client draws that one smaller when it is larger than its place ([G13](../client-facts.md)), and a column can be 1 point wide. Nothing lies on anything, so a faint column is faint evenly. The radius is that of a `column` of the theme.
78. **What grows is at its end already** (`Motion.Grow`): the animation only draws the way there, so a chart released, hidden or with the animations off needs nothing more. A chart does it once, at its first drawing that is seen.
79. **More x than room are drawn as one**, by what goes furthest and not by a mean: a chart of damage must not hide the one peak or the one loss. No column is thinner than a point, and the pointer still says one x.

### What K3.27 taught

80. **A movement the client has no animation for is a step at each frame**, in a file of its own (`MotionWipe.lua`) with the switch of Motion: `Motion.lua` is at its limit and holds what the client moves. One frame drives them all, and it is hidden when nothing moves.
81. **The entry of a line is drawn apart**, by a second `ChartLines` on a frame that cuts what is beyond it, and at its end the chart draws as it always does. So new data, a release or another theme in the middle need no case of their own, and nothing of the entry is left on the lines of the chart. Whether the game cuts lines so is not seen.
82. **A variant that has no axes does not call the ground** (`spark`): the ground is a part a chart holds, not a base it is made on.
83. **The shape of a curve is numbers only** (`ChartPaths`): it never leaves the two values it joins because of its slopes, not because it is cut at the edge, and it is tested without a client.

### What K3.28 taught

84. **What the client may do badly is behind one file** (`ChartFill`). The numbers of an area know nothing of how it is painted, so if the game shows a line between two pieces, only that file changes.
85. **Pieces that touch share an edge by construction**: both hang on the same corner of the plot and take the same numbers. Nothing is rounded, and nothing lies on the next one to hide a gap: half transparent, it would be seen as a darker line.
86. **A border of a pile is a curve through its own sums**, not the sum of curves: it never leaves its values, and where it would go under the border before it, it follows that one. The line and what the next series stands on are one list of points.
87. **A pile of lines asks `ChartPiles`, as columns do**: one answer for the scale, the sides of zero and the total. What a line needs beside it is in `ChartStack`.

### What K3.29 taught

88. **A slice is a picture with its corners moved** (`Slices.lua`, and nothing else knows it). The picture is a quarter of a ring, drawn once for each hole. A slice is two halves, one the mirror of the other, that meet on its middle line; each has the soft side of the picture on its own edge and goes on in pieces of at most an eighth of a turn. So all the edges that are seen are those of a picture, smooth at 80 % and at 150 %, and nothing is painted over the hole or the gap.
89. **The place in the picture follows the place on the screen by one rule in all four corners** of a piece: moved, turned, made larger, and no more. Then the picture is not bent, whichever way the client cuts the piece in two triangles, and two pieces show the same at the edge they share. It is a rule of numbers, tested without a client.
90. **A round chart holds the head, not the ground.** What a chart has without axes (title, legend, words in place of the data, pools of texts) was taken out of `ChartGround` into `ChartHead`, a table of methods that `ChartGround` and `ChartRound` both add to themselves. It is not a base to inherit from (point 5).
91. **Where the pointer is, on a round chart, is an angle and a distance** (`ChartAngles`), numbers only. A small part is found by how far the pointer is from it in points, not in degrees, so it is as easy to find in a large ring as in a small one.
92. **What makes a whole is known or is not.** With one part that is hidden, missing or under zero there is no total and no share, in the middle, in the tooltip or in the legend: `ChartShares` says so once, for all of them.
93. **What a Progress and its ring share is in `ProgressValue`**: the limits, the words and the part of the goal. The ring is a component of its own, because a variant would give the bar options and measures that mean nothing to it.

### What K3.30 taught

94. **What lies over what, among many pictures, is a sublevel and not a frame** (`ChartBubbles`): a bubble and its ring take two sublevels of their own, the larger ones the lower. There are 16 of each of two layers, so bubbles lie at 11 depths at most, and only those that touch need a depth of their own.
95. **What is drawn of a grid is what is said of it** (`ChartCells`). Where there is less room than cells, a drawn cell takes the value furthest from zero of those it holds, and the pointer on it says that one, with its row and its column.
96. **A chart whose points are not at the x of a column reads its own** (`Data.Series` with `read`): the names, colours and keys of the series stay the same in every chart, and only the points differ.

How else a slice could be drawn, and why not:

| Way | For it | Against it |
|---|---|---|
| **a picture swept by a Cooldown** | the client has it; round edges of a picture | one frame for each part, with an order among them; a clock that must be stopped; its calls refuse a hidden number from an addon; other addons change every Cooldown they see (numbers, colours); the straight edges are its own |
| **a picture filled in a circle** (`SetRadialProgressBarPercent` and its offsets) | one texture for each part; it takes a hidden value | it cuts from the centre, so the ground between two parts is a wedge and not 2 points everywhere; how its cut edge looks, and from where it counts, is only known from what other addons say of it. **It is the first to try if the game shows the pieces badly**: it goes behind the same calls |
| **triangles without a picture** | no picture | the rim is made of straight pieces, and none of its edges is soft |
| **a ring under a mask** | soft edges | a mask for each side of each part, and the client allows few on one texture |
| **short lines along the arc** | known to work | hundreds of them, with steps on the rim, and double where they lie on each other |
| **a line in the colour of the ground over the joints** | simple | it paints over what is behind the chart, which is not always the ground |

What is lost if the guess is wrong (G16, G17 of [the facts](../client-facts.md)): a thin line where two pieces meet, once in each part and at each eighth of a turn. The chart can still be read, and only `Slices.lua` changes.

### What K3.35 taught

97. **What a file of the media holds is a table made by a tool, and the test asks the code, not the table.** `tools/make_letters.py` reads the fonts and writes `LetterData.lua`; `Letters.lua` answers which fonts draw a text. The test reads the fonts again and asks `Letters.lua` of every letter of each, and of every letter that none has: a wrong table
    and a wrong reader both fail. The two lists written by hand, `letters` and `lacks` of `MediaData.lua`, are gone.
98. **What was found while a text is read is one of a few shared tables** (the Flyweight of the table above): the fonts that draw all of it so far and the alphabet that wins. A letter leads from one to the next, and the way is kept. So no text is remembered, and no cache has to be emptied: a reading makes nothing once its kinds of letters were met.
99. **The cost of the font of a name**, 1,000 names of 6 to 9 letters in 20 texts, in ms, on the owner's computer with other programs running (`Tests/measure_letters.py`, the least of many turns, Lua alone: a text of the client costs nothing here, so **they are not the times of the game**):

    | Names | First time | Again | Of it, the reading |
    |---|---|---|---|
    | usual, plain | 0.9 | 0.9 | 0.5 |
    | usual, accents | 5.8 | 4.3 | 3.6 |
    | Cyrillic | 5.3 | 3.9 | 2.8 |
    | Korean | 3.4 | 2.0 | 0.9 |
    | Japanese, kana | 5.8 | 4.2 | 3.1 |
    | Chinese | 7.6 | 5.6 | 4.6 |

    `SetText` alone is 0.06. A table that shows 20 names writes them in about 0.1 ms in Cyrillic. The first text that is not plain makes the lists of the letters, about 40 KB and 2 ms, once. The table and its reader are 38 KB of Lua.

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
- The cost of copying the methods is measured on the computer (point 22), not in the game.
