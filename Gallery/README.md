# Gallery

A small addon that loads the kit like an addon does. It asks the game the [checks of the mock client](../docs/client-facts.md#checks-for-the-game),
and it shows [the look](#the-look) (K2.7); from K3 it shows every widget in every state.

It is built and installed on the owner's computer only, **never published**. One client and one character are enough for all of it.

## An addon like the others

| File | What it is |
|---|---|
| `.pkgmeta`, `kit.toml`, `tools/kit.py` | what every addon has ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)). `tools/kit.py` is a copy of the one of the kit |
| `AzerothKitGallery/` | the addon: its `.toc`, the languages (enUS, itIT), `KitSettings.lua`, the checks, and the pages of the look. `gallery_addon.py` writes in the `.toc` one line for each family of components |
| `Tests/test_checks.lua`, `Tests/test_look.lua` | its tests, on the mock client of the kit it fetched |

`.pkgmeta` takes the kit and, as a second library, the fonts of the other alphabets (`Media/Alphabets`): the gallery shows a line in each.

The tools want the root of a repository, and the gallery is a folder of the kit's. So the kit makes it a repository of its own, in an empty folder:
`tools/gallery_addon.py` copies it there with the licence, makes one commit and puts the local kit in place of the tag (`kit.py use`), because no tag
exists yet. Nothing is downloaded and nothing is published.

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
| `/kitg auto` | the lines that need no eye, mouse, key or fight, by themselves, about 30 seconds; then the report |
| `/kitg bars` | lines 45 to 53, for the bars of who is on the screen, one after the other, under 5 minutes, near a neutral animal (line 53 in a town) |
| `/kitg eye` | every line that needs you, the bars first, the one that asks a `/reload` last |
| `/kitg line 29` | one line alone, again |
| `/kitg report` | the report, in a box: Ctrl+C copies it |
| `/kitg paste` | the lines to paste in the chat |
| `/kitg look` | the window of [the look](#the-look) |
| `/kitg walk` | the walk through it, stop by stop; `/kitg walk 7` begins at the seventh |
| `/kitg plates` | the page of [the bars](#the-bars-over-the-real-units) |
| `/kitg plates on`, `on small`, `off` | the new bars over the real units, large or small; off at every start |
| `/kitg stop` | stops what is running |
| `/kitg help` | this list |

Each line shown says what to do and what to look at; you answer **yes**, **no** or **skip**. The answers stay until `/reload` or the end of the session:
copy the report before. It is also saved with the variables of the addon (`AzerothKitGalleryDB.report`), written by the game at `/reload`.

The report holds the client, what went wrong while loading, what the kit wrote in its own report, what the client answers when a font is set, the answers of
the walk, and for each line what was expected and what the game said. What a line prints later, from a timer or a script it left, stays with that line. The name of the
character, the realm, the guild and the account are taken out.

## The look

`/kitg look` opens one window with eight pages. From it the theme, the palette, high contrast, the size of the text and the animations change, and
everything is painted again at once.

| Page | What it shows |
|---|---|
| Colours | each token of each group, on the surfaces where it may lie, with its name; the pointer on a square says the pair |
| Texts | every style in the fonts of the kit, with the font of the game beside it, a title whose font lacks a letter, and a line in each other alphabet |
| Icons | every icon at its two sizes and in its forms, on `surface-1` |
| Shapes | radii with what has them, edges of one and two pixels, lines, the shadow, the glows, the gradients |
| Bars | the bars of who is on the screen, large and small, with every relation, sign and control, on a dark, a light and a snowy ground |
| Motion | fade, rise, slide, press, pulse, rotate, each with a button that starts it again |
| Components | every component of the kit in every variant, size and state, and with each option, taken from its description: a new one is there by itself |
| Keys | a window, a menu above it and a dialog with two edit boxes above that, for Escape, Tab and Enter |

The others are plain frames of the gallery painted with the theme, not components of the kit. The bars are drawn here from the data of the kit (sizes,
marks, signs): the component comes in K3. One thing is not as the page: the ring of a control is whole and does not empty.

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
What the game says without hiding it gives the colour, the square, the sign of who it is and the pill of the threat. Health and resource go to a
`StatusBar` as they are, and there is no strip of a resource under who has none. Under your bar and your target's there is a line of numbers, the
health now and in all and the resource now, which the game writes from what may be hidden.

**The greatest health of every other unit is hidden**, of players too, so the game places the marks ([Marks.lua](AzerothKitGallery/Marks.lua)),
short and long, picks the scale up to 100,000 of health (1,000,000 for an elite, a boss or a unit of unknown level) and writes under the square what
a mark is worth. Half a mark is cut at the end of the bar. Because the game picks, the marks of every scale are made ready on each nameplate, about
100 StatusBars and 150 for an elite, two nameplates at each frame. The page of the bars shows four with a health made and hidden there: what each
should show is written over them, and tells whether the cutting works.

**A control** shows the chain at the right end, with the icon of its spell in the disc and the chain small beside it (proposed, not approved) when the
client takes the icon ([Control.lua](AzerothKitGallery/Control.lua)).

**Missing over creatures**, and why:

- the signs of armour, resistance and protections: hidden, or waiting for line 51 of the checks;
- the kind and the time of a control: the kind is hidden, and the ring that empties comes with the component;
- the percentage, when the client does not hand it over (`UnitHealthPercent`);
- a raid icon or anything else the game draws inside its own bar is made transparent with it.

**The report says what the bars heard**, with no name of anybody ([Trace.lua](AzerothKitGallery/Trace.lua)): for each kind of unit whether the
greatest health could be read and the first value, how long a bar takes to draw and its marks to make, whether the numbers were taken, the levels of
its frames, and for the first controls what each of the two ways of asking answered and whether the icon was taken. So after some minutes with the new bars on, `/kitg report` is enough.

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
or a table, W10 which frame a name gives), where it raises an error on purpose. In line 12 it cannot raise when a secret is compared with a number.
Line 48 takes no time on it, and it has none of the functions of lines 49 to 53: only the game says.
