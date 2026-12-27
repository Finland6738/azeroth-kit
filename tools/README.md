# Tools

| File | What it does |
|---|---|
| `check_docs.py` | links, indexes, privacy, line endings, identity of the commits: `python -I -X utf8 tools/check_docs.py` |
| `kit.py` | the entry point an addon keeps: fetches the kit and the libraries, raises the tag, checks, passes the other commands: [below](#kitpy-the-entry-point-of-an-addon) |
| `run_tests.py` | runs the tests of the kit or of an addon, divided among the cores: [below](#run_testspy-the-tests) |
| `look_page.py` | the page on which the owner approves the look, made from `UI/ThemeData.lua`: [below](#look_pagepy-the-page-of-the-look) |
| `make_fonts.py`, `make_icons.py`, `make_shapes.py` | make the files of `Media/`: [below](#the-makers-of-the-media) |
| `media_sources.py`, `own_glyphs.py` | used by the makers: the pinned sources with their SHA-256, and the owner's drawings |
| `local.example.ini` | copy it to `local.ini` (never committed) for the folder of the game, the names to look for, and where the fonts of the page are |

Every other tool comes with milestone K1. A tool has a test of its own and no name of an addon in its code: what differs is read from the `kit.toml` of
the addon ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).

## look_page.py, the page of the look

`python -X utf8 tools/look_page.py` writes `build/look.html`, one file that opens without a network. It takes about a second and needs the package
`lupa`, and `fontTools` for the icons.

- **Everything drawn comes from the data file.** Colours, sizes, radii, states and texts become CSS variables; `look/*.css` only says which piece uses
  which one. After a change in `UI/ThemeData.lua`, run it again.
- **The pieces** are in `look/draw.py`, one function for each component with its cases: variant, state, long text. A component that enters the first
  version of the [catalogue](../docs/catalogue.md) is added there, and the test says when one is missing.
- **What is only proposed** is not in the data file: its values are read from ADR 0004, and the page draws them as if they were, so the owner can choose before
  anything is accepted.
- **Fonts and icons** are not in the kit before K2.4. They are read, never written, from a git repository that has them: `--media <folder>`, or `media`
  in `local.ini`. Without them the page works and says what is missing.
- **The font of the game** is Blizzard's: it is not in the page, and it is seen in the gallery (K2.7).

## The makers of the media

```
python -X utf8 tools/make_fonts.py
python -X utf8 tools/make_icons.py
python -X utf8 tools/make_shapes.py
```

They write [Media/](../Media/README.md), and `make_icons.py` also `UI/IconData.lua`. They need Pillow and fontTools; without `-I`, which hides
packages installed for the user. What they download is kept in `tools/.cache/`, which git ignores, and checked against the SHA-256 in
`media_sources.py`: with `--offline` nothing is downloaded. `--cache <folder>` reads another cache, `--out <folder>` writes elsewhere.

- **A new icon:** its line in [docs/look.md](../docs/look.md), its name in `NAMES` of `make_icons.py` (and in `FILLED` when its filled form
  is used), a drawing in `own_glyphs.py` if Material Symbols has none, then run the tool and write the new SHA-256 in `Media/README.md`.
  `Tests/test_media.py` says what was forgotten.
- **A new radius or shape:** `make_shapes.py` and `UI/MediaData.lua`.

## kit.py, the entry point of an addon

An addon keeps a copy of `kit.py` as `tools/kit.py` and never edits it ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)). It needs
Python 3.11 or later and no package. It works in the folder above its own, whatever folder it is started from.

| Command (`python -I -X utf8 tools/kit.py …`) | What it does |
|---|---|
| `fetch` | the kit and the libraries of `.pkgmeta` at their tags, `path:` included; what is already at its tag stays |
| `fetch --force` | everything again, and a copy changed by hand is put back |
| `raise v0.2.0` | the new tag of the kit in `.pkgmeta` and in the workflows, the new copy, the new `tools/kit.py` |
| `use <folder>` | a local folder of the kit in place of the tag; `fetch` and every passed command copy it again |
| `use --off` | back to the tag |
| `check` | every place names the same tag, the copy is untouched, `tools/kit.py` is the one of the kit, `kit.toml` is good, `use` is off |
| `test`, any other | `tools/run_tests.py`, `tools/<command>.py` of the fetched copy (`-` becomes `_`), with the same arguments |

- **All or nothing.** Everything is downloaded and unpacked in `tools/.cache/` first. When something fails, or the command is stopped, the old
  copies stay as they were.
- **Only its own folders.** It replaces a folder only when it holds its mark, `.fetched`, or the one of the old `fetch_libs.py`. A link, or a
  folder somebody else made, is refused. A copy changed by hand is reported, and replaced only with `--force`.
- **Archives are not trusted:** a name that would leave its folder stops the fetch before anything is written; links are left out; nothing is run.
- **A tool of the kit** runs in the root of the addon, and finds it in `KIT_ADDON_ROOT`, the fetched copy in `KIT_DIR`. It reads `kit.toml`
  with `kit.read_settings(root)`. It writes nothing inside the copy.
- **Without GitHub**, `KIT_ARCHIVES=<folder>` takes the archives from `<folder>/<owner>/<repository>/<tag>.zip`. The tests use it.

The `.gitignore` of the addon must list the folders of the externals, `tools/.cache/` and `tools/local.ini`: `use` writes a path of the
computer in the last one.

### kit.toml

At the root of the addon, what differs from one addon to another. Every entry is required, except `[skip]`. An entry that is unknown, missing
or wrong is named in the message.

```toml
name = "Example Addon"                       # as the player reads it
prefix = "ExampleAddon"                      # begins the names of frames: letters, digits and _
folders = ["ExampleAddon"]                   # the folders that are shipped, relative, with /
toc = ["ExampleAddon/ExampleAddon.toc"]      # inside those folders
languages = ["enUS", "itIT"]

[skip]
# check = "why it does not apply to this addon"
fonts = "the addon ships no font of its own"
```

The names of the checks that can be skipped come with the checks (K1.6). A whole example is in
[Tests/example_addon](../Tests/example_addon/kit.toml).

## run_tests.py, the tests

`python -X utf8 tools/run_tests.py` in the kit, `python tools/kit.py test` in an addon. **Not with `-I`**: it would hide `lupa` when that is installed for one user only.

| Option | What it does |
|---|---|
| a word | only the tests whose file or name holds it, in any case |
| `--jobs 2` | how many processes run together: 4 without it |
| `-v` | also the name of each test that passed |
| `--stall 60` | stops a file that says nothing for so many seconds: 600 without it |
| `--root <folder>` | the repository to test: without it `KIT_ADDON_ROOT`, or the folder it is started from |

- **One process for each file**, `Tests/test_*.lua` and `Tests/test_*.py`. A file that fails, does not load, crashes or never ends stops none of the others.
- **Each failure is at the end, with its file and line**, as `Tests/test_x.lua:12: name of the test`. When the error is in a file of the addon, that place comes first and the line of the test after it.
- **Silence is not a pass:** a file without tests, or that ends without a result, is a failure.
- It ends with 0 when everything passed, 1 when something failed, 2 when it was called in a wrong way.
- **A long file in Python is divided by class:** 20 tests or more, and each class has a process of its own. The classes are those `unittest` finds, and one that runs fewer tests than it has is
  a failure. The file stays whole with `--jobs 1`, with a filter that is not the name of the file, when it has `setUpModule` or `load_tests`, and when a comment in it says `run_tests: whole`: write that
  when two classes use the same file or folder. A slow file in Lua is divided by hand.

How a test in Lua is written is in [Mock/README.md](../Mock/README.md).
