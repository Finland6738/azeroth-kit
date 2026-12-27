# Tools

| File | What it does |
|---|---|
| `check_docs.py` | links, indexes, privacy, line endings, identity of the commits: `python -I -X utf8 tools/check_docs.py` |
| `kit.py` | the entry point an addon keeps: fetches the kit and the libraries, raises the tag, checks, passes the other commands: [below](#kitpy-the-entry-point-of-an-addon) |
| `local.example.ini` | copy it to `local.ini` (never committed) for the folder of the game and the names to look for |

Every other tool comes with milestone K1. A tool has a test of its own and no name of an addon in its code: what differs is read from the `kit.toml` of
the addon ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).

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
