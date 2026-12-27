# Gallery

A small addon that loads the kit like an addon does. Today it asks the game the [checks of the mock client](../docs/client-facts.md#checks-for-the-game);
from [K2.7](../docs/roadmap/K2-look.md) it also shows the themes, and from K3 every widget in every state.

It is built and installed on the owner's computer only, **never published**. One client and one character are enough for all of it.

## An addon like the others

| File | What it is |
|---|---|
| `.pkgmeta`, `kit.toml`, `tools/kit.py` | what every addon has ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)). `tools/kit.py` is a copy of the one of the kit |
| `AzerothKitGallery/` | the addon: its `.toc`, the languages (enUS, itIT), `KitSettings.lua`, and the checks |
| `Tests/test_checks.lua` | its test, on the mock client of the kit it fetched |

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

Put the AddOns folder of the game in `tools/local.ini` of the kit ([example](../tools/local.example.ini)), then:

```powershell
python -X utf8 tools\gallery_addon.py <empty folder> --install
```

| Command (`/kitg` is `/kitgallery`) | What it does |
|---|---|
| `/kitg auto` | the lines that need no eye, mouse, key or fight, by themselves, about 30 seconds; then the report |
| `/kitg bars` | lines 45 to 52, for the bars of who is on the screen, one after the other, under 5 minutes, near a neutral animal |
| `/kitg eye` | every line that needs you, the bars first, the one that asks a `/reload` last |
| `/kitg line 29` | one line alone, again |
| `/kitg report` | the report, in a box: Ctrl+C copies it |
| `/kitg paste` | the lines to paste in the chat |
| `/kitg stop` | stops what is running |
| `/kitg help` | this list |

Each line shown says what to do and what to look at; you answer **yes**, **no** or **skip**. The answers stay until `/reload` or the end of the session:
copy the report before. It is also saved with the variables of the addon (`AzerothKitGalleryDB.report`), written by the game at `/reload`.

The report holds the client, what went wrong while loading, what the kit wrote in its own report, what the client answers when a font is set, and for
each line what was expected and what the game said. What a line prints later, from a timer or a script it left, stays with that line. The name of the
character, the realm, the guild and the account are taken out.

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
Line 48 takes no time on it, and it has none of the functions of lines 49 to 52: only the game says.
