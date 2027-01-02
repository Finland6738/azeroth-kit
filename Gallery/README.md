# Gallery

A small addon that loads the kit like an addon does. It asks the game the [checks of the mock client](../docs/client-facts.md#checks-for-the-game),
it shows [the look](#the-look) (K2.7), and [every component of the kit](#the-components) in a window of the kit itself, with a walk through them
for the check in the game (K3.10).

It is built and installed on the owner's computer only, **never published**. One client and one character are enough for all of it.

## An addon like the others

| File | What it is |
|---|---|
| `.pkgmeta`, `kit.toml`, `tools/kit.py` | what every addon has ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)). `tools/kit.py` is a copy of the one of the kit |
| `AzerothKitGallery/` | the addon: its `.toc`, the languages (enUS, itIT), `KitSettings.lua`, the checks, the pages of the look, the window of the components and the walk through them. `gallery_addon.py` writes in the `.toc` one line for each family of components |
| `Tests/test_*.lua` | its tests, on the mock client of the kit it fetched: the checks, the look, the walk through the components, the frames that are not of the kit, the measures. The two that make every component, `test_look_components.lua` and `test_components_window.lua`, are files of their own, so that they run beside the others; the first also [runs in parts](../tools/README.md#run_testspy-the-tests) |

`.pkgmeta` takes the kit and, as a second library, the fonts of the other alphabets (`Media/Alphabets`): the gallery shows a line in each.

The tools want the root of a repository, and the gallery is a folder of the kit's. So the kit makes it a repository of its own, in an empty folder:
`tools/gallery_addon.py` copies it there with the licence, makes one commit and puts the local kit in place of the tag (`kit.py use`), so that it shows
the kit as it is now. Nothing is downloaded and nothing is published.

## From an empty folder, three commands

In the empty folder, with `<kit>` for the folder of the kit:

```powershell
python -I -X utf8 <kit>\tools\gallery_addon.py .
```

```powershell
python -X utf8 tools\kit.py test
```

```powershell
python -I -X utf8 tools\kit.py build-package
```

The package is `build/AzerothKitGallery.zip`. `tools\kit.py check-addon` and `tools\kit.py check-package --package build\AzerothKitGallery.zip` pass on it.
`tools\kit.py check` does not, while the local kit is in use: that is its job. Once a tag exists, the first command becomes `tools\kit.py fetch`, run on
a copy of this folder.

`test` is run without `-I`, which would hide `lupa` when it is installed for one user only.

## The check of the components, in order

The owner has walked through the components in the game, on 2026-12-28 and 2026-12-29: what was not right is in
[the corrections](../docs/roadmap/K3-widgets.md#corrections-from-the-check-in-the-game), some still to be looked at again. This is the whole list, in the order to do it in: about 70 minutes, with one character, in
pieces on as many days as wanted. The report keeps what was answered, also after a `/reload` and on another day, as long as the gallery is not
installed again from another commit (the answers of the walk through the components stay even then).

| | Command | What it is | About |
|---|---|---|---|
| 1 | `/kitg auto` | the lines that need nobody, with lines 54 to 63 and 66 to 68, then the measures. Do not touch anything meanwhile | 1 minute |
| 2 | `/kitg part 1` | windows: drag, pull, 80, 100 and 150 %, the place after `/reload`, the scale of the game, two windows, then 50 and 200 % (8 steps) | 7 minutes |
| 3 | `/kitg part 2` | over the page: menus, lists, dialogs, veil, side panel, toasts, tooltips, Escape, Enter, Tab (8 steps) | 6 minutes |
| 4 | `/kitg part 3` | a fight with a weak creature: a window, a menu, a dialog, a form with a protected button (2 steps) | 4 minutes |
| 5 | `/kitg part 4` | writing and data: the keyboard, Ctrl+C, the wheel, a table of 1,000 rows, the lines of a chart and the names of its axes, the entry of the lines, the colour under them, a ring and a pie, bubbles and a heatmap, sliders and choices (14 steps) | 7 minutes |
| 6 | `/kitg part 5` | bars with your health, icons and one the game does not have, the page of the look, a form, and what is on in teal and in the colour of the theme (7 steps); the first, `shapes`, wants a picture | 6 minutes |
| 7 | `/kitg part 6` | a dense page in each theme and palette, high contrast, the game's font, the readable and the narrow one, and a look through every page (10 steps) | 7 minutes |
| 8 | `/kitg part 7` | [frames that are not of the kit](#frames-that-are-not-of-the-kit): your own frame, plain bars, the zone name over the minimap, all three in a fight with a weak creature, and [the violet of a boss and the white of a shield](#a-boss-and-a-shield) (5 steps); the third, `bars`, wants a picture | 5 minutes |
| 9 | `/kitg part 8` | [the frames of units](#the-frames-of-units): made-up ones in every state, your own that you click, the colour of your health as you lose it, in a fight with a weak creature, the bar of a cast, an effect of yours put, ended and put again, and [the frames on the screen](#the-frames-on-the-screen) moved, locked and there again after a `/reload` (6 steps) | 8 minutes |
| 10 | `/kitg walk` | the walk through [the look](#the-look), K2.7, still open | 10 minutes |
| 11 | `/kitg line 64` and `65`, and `52` if a spell stops creatures | the lines still to ask that need a target, a shield or a fight | 2 minutes |
| 12 | `/kitg paste` | the box holds line 7 alone, from `/run` to its end: copy all of it, then paste it in the chat and press Enter. Take a picture of what the game prints | 1 minute |
| 12 | `/kitg report` | the report: **Copy all** ("Copia tutto"), Ctrl+C, and hand it back with the picture of line 7 | 1 minute |

The parts can be done in any order; this one puts first what the rest stands on. `/kitg part` alone lists them, with what is done. A part
started again goes on at its first step with no answer. **Stop** puts everything back; so does the end of a part, and a `/reload` in the middle:
theme, palette, contrast, text, font, animations, glows, scale and the colour of what is on return to what they were.

Each step opens by itself what is to be looked at, at the right theme and scale, says what to do and what should be seen, and takes **as it should
be**, **not as it should be** or **skip**, with a note. `/kitg walk components` is the same as `/kitg part`.

At the steps of part 4 on writing, copying and scrolling the gallery also writes in the report what the mouse and the wheel did in each box, list and
bar ([Pointer.lua](AzerothKitGallery/Pointer.lua)): counts and places, never what is written there. At the step `area` there are two boxes with the same text, that
of the kit and a plain one of the game: do the same in both. The report has, for each, what happened before the first letter written and after it, and what was
written on the box while the button was held. What fails in both is of the client.

The first step of part 5, `shapes`, asks two things of the client ([facts](../docs/client-facts.md), G13 and G14; [Tries.lua](AzerothKitGallery/Tries.lua)). Round ends made in three ways, at five heights,
and disabled grounds made in five, each with a letter. **One picture of the whole window, with the pointer away from D to H, then the pointer over each of those five.** The picture says how round the ends are;
the report has what the client says of the five grounds when made, a frame later, when the entry has ended and at the first pointer.

If the window of the report does not open or does not copy, `/kitg report plain` shows it in a plain box of the gallery.

## In the game

Put the AddOns folder of the game in `tools/local.ini` of the kit ([example](../tools/local.example.ini)). Then **close the game**, install, and start it
again:

```powershell
python -X utf8 tools\gallery_addon.py <empty folder> --install
```

**Close the game and start it again** after an install: it is the safe way for files the client has not seen, and a `/reload` may not be enough.
The fonts of the kit did not show in the first runs in the game because the kit asked a font string and took its `false` for a refusal
([facts](../docs/client-facts.md), X2). Now they show. Whether the moment of the first ask matters too is in the report ([FontTries.lua](AzerothKitGallery/FontTries.lua)): in the game, with a font object asked first, it did not.
`gallery_addon.py` puts six copies of one font at the root of the gallery, each asked first at another moment and again 1, 3 and 10 seconds later. For some seconds after a login their sample lines are at the bottom left of the screen. Take the report before any `/reload`.

| Command (`/kitg` is `/kitgallery`) | What it does |
|---|---|
| `/kitg auto` | the lines that need no eye, mouse, key or fight, by themselves, then [the measures](#the-measures), about 40 seconds; then the report |
| `/kitg bars` | lines 45 to 53, 64 and 65, for the bars of who is on the screen, one after the other, under 6 minutes, near a neutral animal (line 53 in a town) |
| `/kitg eye` | every line that needs you, the bars first, the one that asks a `/reload` last |
| `/kitg line 29` | one line alone, again |
| `/kitg report`, `report plain` | the report, in a window of the kit with a box to copy; `plain`: in a plain box of the gallery |
| `/kitg paste` | the line to paste in the chat, alone |
| `/kitg look` | the window of [the look](#the-look) |
| `/kitg components`, `components button` | the window of [the components](#the-components), at one of them |
| `/kitg part`, `part 2` | the list of the parts of the walk through the components; begins or goes on with one |
| `/kitg measure` | [the measures](#the-measures) alone, again |
| `/kitg walk` | the walk through it, stop by stop; `/kitg walk 7` begins at the seventh |
| `/kitg plates` | the page of [the bars](#the-bars-over-the-real-units) |
| `/kitg plates on`, `on small`, `off` | the new bars over the real units, large or small; off at every start |
| `/kitg frames`, `frames off` | [frames that are not of the kit](#frames-that-are-not-of-the-kit); off at every start |
| `/kitg units`, `units off` | [the frames of units](#the-frames-of-units); off at every start |
| `/kitg groups`, `groups off` | [the frames on the screen](#the-frames-on-the-screen), in place of those of the game; off at every start |
| `/kitg stop` | stops what is running |
| `/kitg help` | this list |

Each line shown says what to do and what to look at; you answer **yes**, **no** or **skip**. What was answered is kept in the variables of the addon,
also after a `/reload`, for the version of the gallery that is installed; the report is saved there too (`AzerothKitGalleryDB.report`).

The report holds the version, the client, what went wrong while loading, the components that raised an error, the answers and notes of the two
walks, [the measures](#the-measures), what the kit wrote in its own report, what the client answers when a font is set, and for each line what was
expected and what the game said. What a line prints later, from a timer or a script it left, stays with that line. The name of the character, the
realm, the guild and the account are taken out. Over 30,000 characters it leaves out what says least (the font probes and the lines that answered as
expected) and says so.

## The components

`/kitg components` opens a window made with the kit (`Window`, `List`, `ScrollArea`): the components at the left, and at the right the page of the
one chosen, with every variant, size and state, each option, taken from its description, and examples with data for some. It follows the scale.
**Appearance** opens a second window with the `AppearanceForm`, where theme, the colour of what is on, palette, contrast, text, font, animations and scale (from 50 to 200 %, the limits the gallery asks) are changed while the
page is seen. A large page is made a few cells at a frame. A component that raises an error is shown with its name, the others still work, and the
report has the error. A menu or a list that opens over the page has a button for it.

The page **Components** of `/kitg look` shows the same in a plain frame of the gallery, and stays for when this window fails in the game.

## The measures

Taken by the game itself, with no question, after the lines of `/kitg auto` or with `/kitg measure`. They are numbers of one computer: nothing
judges them. How long the page of the component with the most cases takes to make, over how many frames and the longest of them, and how many
frames, textures and texts it has; a change of theme with that page open; a table of 1,000 rows made, sorted by a number and by words; the memory of
the gallery before, and after every page was opened and closed once and twice, in KB.

## The look

`/kitg look` opens one window with eight pages. From it the theme, the palette, high contrast, the size of the text and the animations change, and
everything is painted again at once.

| Page | What it shows |
|---|---|
| Colours | each token of each group, on the surfaces where it may lie, with its name; the pointer on a square says the pair |
| Texts | every style in the fonts of the kit, with the font of the game beside it, a title whose font lacks a letter, a line in each other alphabet, names of players in every alphabet with a list of them to scroll, and the readable and the narrow fonts beside the usual ones |
| Icons | every icon at its two sizes and in its forms, on `surface-1` |
| Shapes | radii with what has them, edges of one and two pixels, lines, the shadow, the glows, the gradients |
| Bars | the bars of who is on the screen, large and small, with every relation, sign and control, on a dark, a light and a snowy ground |
| Motion | fade, rise, slide, press, pulse, rotate, each with a button that starts it again |
| Components | every component of the kit in every variant, size and state, and with each option, taken from its description: a new one is there by itself. [The window of the components](#the-components) shows the same with the kit |
| Keys | a window, a menu above it and a dialog with two edit boxes above that, for Escape, Tab and Enter |

The others are plain frames of the gallery painted with the theme, not components of the kit. The bars are drawn here from the data of the kit (sizes,
signs), with the marks of the kit: the component comes in K3. One thing is not as the page: the ring of a control is whole and does not empty.

`/kitg walk` is the check of K2.7, under ten minutes with one character. A panel at the right goes through 19 stops: every theme with every palette,
high contrast and large text, a change of the scale of the interface, Escape and Tab and Enter, and a fight with a window open. Each stop says what to
look at, and takes "as on the page", "not as on the page" or "skip", with a note. The answers go in the report, which opens at the end; the look set
before the walk comes back.

Compare with the two approved pages, made in the folder of the kit: `python -X utf8 tools/look_page.py` (`build/look.html`) and
`python -X utf8 tools/bars_page.py` (`build/bars.html`).

## The bars over the real units

`/kitg plates on` hangs a bar of the gallery on each nameplate of the game and makes the game's own bar there transparent: only its alpha is written,
and two hooks keep it so, as the nameplate addons do on this client. `/kitg plates off` (and `/kitg stop`) gives it back as the game wanted it. If the
game blocks something, its bars stay in sight and the gallery says it. Turn off other nameplate addons first, or two bars lie on each other.

The page of the bars has, on top, the same bar for yourself and for your target, for who has no enemy near.

Over the bar is the name, with the surname for a player; the report says what each of the three calls of a name gives for another, never the
names. The name is centred on the health bar; the page of the bars also shows, as examples, the advice and the call an addon would put over it.
What the game says without hiding it gives the colour, the square, the sign of who it is and the pill of the threat. The number and the
inside of the square have the colour of [the level beside yours](#the-level-beside-yours). Health and resource go to a
`StatusBar` as they are, and there is no strip of a resource under who has none. Under your bar and your target's there is a line of numbers, the
health now and in all and the resource now, which the game writes from what may be hidden.

**The greatest health of every other unit is hidden**, of players too, so the game places the marks (with [Marks.lua](../UI/Game/Marks.lua) of the kit),
short and long, picks the scale up to 100,000 of health (1,000,000 for an elite, a boss or a unit of unknown level) and writes under the square what
a mark is worth. Half a mark is cut at the end of the bar. Because the game picks, the marks of every scale are made ready on each nameplate, about
100 StatusBars and 150 for an elite, one nameplate after another for about 2 ms of a frame. The page of the bars shows four with a health made and hidden there: what each
should show is written over them, and tells whether the cutting works.

**A control** shows the chain at the right end, with the icon of its spell in the disc and the chain small beside it (proposed, not approved) when the
client takes the icon ([Control.lua](AzerothKitGallery/Control.lua)).

**Missing over creatures**, and why:

- the signs of armour, resistance and protections: hidden, or waiting for line 51 of the checks;
- the kind and the time of a control: the kind is hidden, and the ring that empties comes with the component;
- the percentage, when the client does not hand it over (`UnitHealthPercent`);
- a raid icon or anything else the game draws inside its own bar is made transparent with it.

**The report says what the bars heard**, with no name of anybody ([Trace.lua](AzerothKitGallery/Trace.lua)): for each kind of unit whether the
greatest health could be read and the first value, how long a bar takes to draw and its marks to make, to place and to fill again, whether the numbers were taken, the levels of
its frames, and for the first controls what each of the two ways of asking answered and whether the icon was taken. So after some minutes with the new bars on, `/kitg report` is enough.

## A boss and a shield

A boss that can be fought is violet, and the end of a health is white for as much as a shield still absorbs ([why](../docs/adr/0004-the-rules-of-the-look.md#a-boss-and-a-shield-that-absorbs)). To see both in a few minutes, with one character:

| Where | What is seen | It needs |
|---|---|---|
| `/kitg part 7`, step `unit` (or `/kitg frames`) | made-up members of the party and of the raid with a shield, one of each larger than its health; your own frame with your real shield | nothing |
| the same part, step `boss` | a violet boss and two bars with a shield, one hidden and larger than the health | nothing |
| `/kitg plates` | every case with invented numbers, and a row of four shields hidden as the game hides them: a part, larger than the health, as much as the bar, none | nothing |
| `/kitg plates on` | the real units: each health with its real shield, and a boss in violet | a shield on somebody, a boss in front of you |
| `/kitg line 64`, `/kitg line 65` | what the game says of a boss and of a shield | a target; a shield of your own if you can have one |

**A character with no shield of its own sees the white in the first three.** The report says, for each kind of unit, what `UnitIsBossMob` and `UnitGetTotalAbsorbs` answered (hidden, a number, 0 or `nil`) and how many times the game told that a shield changed: after some minutes with the new bars on, `/kitg report` is enough.

## The level beside yours

The number of the level and the inside of its square say how many levels are between you and them, and no more who it is ([the rule](../docs/look.md#the-bars-of-who-is-on-the-screen)). To see it, with one character:

| Where | What is seen | It needs |
|---|---|---|
| `/kitg plates` | the same enemy at -7, -6, -3, -2, 0, +2 to +7, then "??", a level that cannot be read and a boss under your level, violet. On top yourself, always yellow, and your target | nothing |
| `/kitg plates on` | the real units: grey, green or yellow beside creatures of your zone, a boss violet whatever its number, and your own number yellow | creatures of more than one level; a boss for the violet |
| the same, at a level up | every number changes at once | a level gained with the new bars on |

## Frames that are not of the kit

`/kitg frames` puts the look of the theme on three things that are not components of the kit, to prove that it works on any frame ([ADR 0002](../docs/adr/0002-one-look-for-the-whole-family.md), point 11). `/kitg frames off`, `/kitg stop` and the
cross of its window take them away. The code is [Frames.lua](AzerothKitGallery/Frames.lua).

| What | Where |
|---|---|
| **The frame of a unit**: a protected button for your own character, with two `StatusBar` of the kit. A click makes you the target, in a fight too, and its edge lights up. Under it a made-up party of 4 and a raid of 10, plain frames with invented names, which cannot be clicked | at the left of the screen |
| **Bars made with the client alone**, full, half, at 8% and at 2%: A square, B with the round fill of the kit, C a square fill cut by a round mask. Which the client draws well when it is short is not known | in the window |
| **A skin**: the plate with the name of the zone. A button of the window gives it back and dresses it again | over the minimap |

The plate of the zone was chosen because one character always sees it, also in a fight; it is not protected and holds nothing hidden; and the game writes on it all the time: its picture when the pointer comes and goes, its colour when the
zone changes. So the two hard cases are tried in seconds.

Four buttons in the window change theme, colours, contrast and font, also in a fight. What is protected is made, shown and hidden only out of one: opened in a fight your own frame comes when it ends, and closed in a fight it goes when it ends.

The report says whether your frame is protected, how many clicks chose you in and out of a fight, how many times the look changed and which of the three had not the colours of the theme after it, how often the game painted the plate again, whether it was given
back whole, and the actions the game blocked.

**What it does not say:** how a real party and a real raid are. The groups the game orders by itself, the menu of the right click and the colours of the classes are not there either.

## The frames of units

`/kitg units` shows [the frame of a unit](../docs/look.md#the-frame-of-a-unit), the component `UnitFrame`. `/kitg units off`, `/kitg stop` and the cross of its window take it away. The code is [UnitFrames.lua](AzerothKitGallery/UnitFrames.lua).

| What | Where |
|---|---|
| **Your own frame**, the larger one, on a protected button: your real health, shield, resource, level and flag. A click makes you the target, in a fight too, and its line lights up | at the left of the screen |
| **The bar of the cast**, [CastBar](../docs/look.md#the-bar-of-the-cast): what you cast, under your own frame and without a sign, and under it, alone, what your target casts. The code is [CastBars.lua](AzerothKitGallery/CastBars.lua) | at the left of the screen |
| **The effects on you**, drawn by the game in the two strips of your own frame, and the heals on their way after your health. The first effect you put on yourself while the frame is there is the one the gallery watches: when it is gone, a second later, its icon pulses in gold. One of a minute or less is also a heal, at the right. The code is [OwnEffects.lua](AzerothKitGallery/OwnEffects.lua) | at the left of the screen |
| **Made-up units** with invented names: members in every state, the three ways to colour the health, hidden values, the nine classes, the larger frame for you, a friend, enemies and a boss, and pets | in the window |
| **Made-up casts**: every sign, your own, a channel, hidden answers, two that the game moves for a minute, one under a frame | after them |
| **Made-up effects**: every kind of what harms, what helps, heals with their time, effects that are there more than once with their number, what lacks with its icon and with a line around the frame, heals on their way with a shield, also hidden | at the end of the window |

The buttons of the window change how your health is coloured, the number on it, whether the bars of casts are there, whether what lacks has a line around the frame, whether what harms shows its sign or the picture of the spell, the theme, the palette and the contrast, also in a fight. The button is made, shown and hidden only out of one.

The report says how many clicks chose you in and out of a fight, what the game answered for the colour of a hidden health, the health that is missing and the distance, and the actions the game blocked. Of a cast it says what the game hides, whether its bar takes the object that counts the time, whether the time was written, and the last events, each with + when something was still being cast. Of the effects it says whether the rows of the game were made and with how many buttons, whether effects are hidden, whether the game takes the text of the number of times, whether a button answers the addon in a fight and out of one, how many times the watched effect lacked and came back, and what was answered of the heals on their way.

**What it does not say:** how a member who is far, dead or out of sight is in a real group, because one character has none, and what the game says of a distance between two players. Whether the sign of a creature is right is seen only near one that casts; a focus of your own is not in the gallery. No harmful effect is put on you: a creature that poisons shows one. An effect that lacks on somebody else is not seen.

## The frames on the screen

`/kitg groups` puts [the frames of the units](../docs/look.md#the-frames-on-the-screen), `ns.Kit.UnitSet`, in place of those of the game: your own, your target's, your focus's, the group's, where you see yourself when you are alone, and the pets'. `/kitg groups off`, `/kitg stop` and closing the window give back those of the game. The code is [Groups.lua](AzerothKitGallery/Groups.lua).

The buttons of its window turn each of the five on and off, put the group in rows or in columns, show or hide the role and the name, choose the number and the colour of the health, **unlock** and **lock**, and put all **back to the usual places**. The last one shows **a made-up party or a made-up raid of forty**, with their pets, as large and as far from each other as real ones would be. The places are kept, also after a `/reload`; what the buttons chose is not, and the frames are off again. Only the step of the walk comes back by itself after a `/reload`.

The report says for each whether it is protected, seen and moved, how many lines and places were made and what still waits, which frames of the game were seen before, are seen now, and were seen after ours were off, and the actions the game blocked.

**What it does not say:** what a real party or a real raid does, who enters and leaves in a fight, and the pets of others: one character has none of them. The made-up people are plain frames in the window, not in the client's own order.

## The checks

They are data in [Checks.lua](AzerothKitGallery/Checks.lua), one entry for each line of the document, with its ids.
[test_gallery.py](../Tests/test_gallery.py) holds the two in agreement: a line changes in both.

**Line 7 stays a line to paste** (`E1`, `E10`): it asks about the code that runs it, with `issecure()` and what that code can reach.

The other lines run as the code of the addon, not as `/run`. Both are code the game does not trust, so secret values and blocked actions answer the
same; lines 30 and 40, on fights and blocked actions, are the very case of the kit, whose own code does these things. What differs:

- an error names a file of the gallery, not the chat;
- a global a line writes stays in the environment of the line, and line 6 hooks a field of it, not a global;
- the lines run from a timer, but line 14, which asks the order inside a frame and runs from the command;
- what a line makes is hidden and stopped when it is over, but lines 41 and 46, which the next line goes on with.

A call the game blocks while a line runs is written in that line, and the game may offer to disable the gallery.

**What the mock client cannot answer:** line 10 (no time passes inside one frame), and in lines 8 and 17 what was not asked to the game (E12 with `nil`
or a table, W10 which frame a name gives, and in line 68 Z18), where it raises an error on purpose. In line 12 it cannot raise when a secret is compared with a number.
Line 48 takes no time on it, and it has none of the functions of lines 49 to 53, 64 and 65: only the game says.
