# Tools

| File | What it does |
|---|---|
| `check_docs.py` | links, indexes, privacy, line endings, identity of the commits: `python -I -X utf8 tools/check_docs.py` |
| `ship_step.py` | ships a step: the pull request, then `main` moved to the reviewed commit: [below](#ship_steppy-shipping-a-step) |
| `check_pr_docs.py` | the rule on documents for a pull request of an addon: [below](#check_pr_docspy-the-rule-on-documents) |
| `release_notes.py` | the notes of a release, from the changelog: [below](#release_notespy-the-notes-of-a-release) |
| `sync_wiki.py` | publishes `docs/wiki` to the wiki of the repository: [below](#sync_wikipy-the-wiki) |
| `install_addon.py` | installs the addon in the folder of the game: [below](#install_addonpy-in-the-folder-of-the-game) |
| `release_plan.py` | what a run of the release does: the tag, whether it publishes, CurseForge: [below](#the-workflows) |
| `trial_addon.py` | makes an addon of an example folder, with local copies in place of GitHub, to try the workflows: [below](#the-trial) |
| `repo.py` | what the tools share: the repository, git and `local.ini`. Not a command |
| `build_package.py` | the zip of an addon, without the packager: [below](#build_packagepy-a-package-without-the-packager) |
| `gallery_addon.py` | makes the gallery of the kit an addon of its own, and installs it in the game: [Gallery/](../Gallery/README.md) |
| `check_addon.py` | the check of an addon: files, globals, colours, texts, languages, links: [below](#check_addonpy-the-check-of-an-addon) |
| `check_package.py` | the check of a package: the game files and the licences, nothing else: [below](#check_packagepy-the-check-of-a-package) |
| `check_structure.py` | the check of the structure of the code of the kit: [below](#check_structurepy-the-structure-of-the-kit) |
| `components_page.py` | writes the list of the components in [docs/components.md](../docs/components.md) from what they say of themselves, and refuses an option whose name is not in its tables; `--check` writes nothing |
| `lua_source.py` | what the checks share to read Lua, `.toc` and XML. Not a command |
| `kit.py` | the entry point an addon keeps: fetches the kit and the libraries, raises the tag, checks, passes the other commands: [below](#kitpy-the-entry-point-of-an-addon) |
| `run_tests.py` | runs the tests of the kit or of an addon, divided among the cores: [below](#run_testspy-the-tests) |
| `look_page.py` | the page on which the owner approves the look, made from `UI/ThemeData.lua`: [below](#look_pagepy-the-page-of-the-look) |
| `bars_page.py` | the page on which the owner approves the bars of who is on the screen: [below](#bars_pagepy-the-page-of-the-bars) |
| `media_choice_page.py` | the page from which the owner chose more icons and fonts, [docs/media-choices.html](../docs/media-choices.html) (K3.15), from the pinned sources of `media_choice_data.py`: `python -X utf8 tools/media_choice_page.py`; needs `lupa` and fontTools |
| `make_fonts.py`, `make_icons.py`, `make_shapes.py`, `make_letters.py` | make the files of `Media/`, and the table of the letters of the fonts: [below](#the-makers-of-the-media) |
| `media_sources.py`, `own_glyphs.py` | used by the makers: the pinned sources with their SHA-256, and the owner's drawings |
| `local.example.ini` | copy it to `local.ini` (never committed) for the folder of the game, the names to look for, and where the fonts of the page are |

The other tools come with milestone K1. A tool has a test of its own and no name of an addon in its code: what differs is read from the `kit.toml` of
the addon ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)).

In an addon a tool is a command of `kit.py`, with `-` in place of `_`: `python tools/kit.py ship-step …`. It works on the addon (`KIT_ADDON_ROOT`, else the
repository of the current folder). Each works from a second working copy (`git worktree`): one without a `tools/local.ini` reads the one of the main copy.

## ship_step.py, shipping a step

Two calls, with the review between them. `gh pr merge` and the merge buttons are never used: GitHub would write the commit with the personal address
of the account.

| Call | What it does |
|---|---|
| `ship-step --title "…" --body-file pr.md [--commit "…"]` | refuses `main`, and a commit of the branch whose author or committer is not the noreply identity; merges `origin/main` when it moved; runs `check_docs`, the whole suite of the tests **if the user chose so** and, in an addon, the rule on documents; makes one commit on `origin/main`; pushes; opens the pull request; waits for its checks. `main` does not move |
| `ship-step --merge <sha>` | only the head of an open pull request, one commit on `origin/main`, of the identity, with green checks: `git push origin <sha>:refs/heads/main` |

**The whole suite is a choice of the user.** `--suite` runs it, `--no-suite` leaves it out. With neither, `ship-step` asks in a terminal, where Enter is no; where nobody can
answer, as in a session of Claude, it ships without the suite, and its last line says so and to ask the user. A repository with no tests is not asked.

`--co-author "Name <email>"` adds the trailer when no commit has one (none is invented). `--no-docs-needed` skips the rule on documents, `--no-checks`
is for a repository without checks on GitHub, `--dry-run` changes nothing. In the kit: `python -X utf8 tools/ship_step.py …`.

## check_pr_docs.py, the rule on documents

A change in a shipped folder (`folders` of `kit.toml`) needs `CHANGELOG.md` and a document: `docs/`, `README.md`, `README.<language>.md`, `ROADMAP.md`, or
a Markdown file of a shipped folder (which alone asks nothing). `check-pr-docs [--base <ref>]` looks at what differs from the ref (`origin/main`);
`--files` and `--labels` take lists, one per line. The label `no-docs-needed` skips it.

## release_notes.py, the notes of a release

`release-notes v1.0.0 [--out notes.md]` takes the section of the version (a pre-release also that of its base, else `Unreleased`), with every link into the
repository made absolute at the tag, and cut at the 125000 characters GitHub accepts, with a link to the whole list. `release-notes --promote 1.0.0` renames
`Unreleased` in `CHANGELOG.md`, and writes the version in `UI/Version.lua` and at the top of the first file of each list. The repository is the one of `origin`, or `GITHUB_REPOSITORY`.

## sync_wiki.py, the wiki

`sync-wiki [--dry-run] [--no-push] [--wiki-dir <clone>]` copies `docs/wiki/*.md` and the images they show to the wiki, removes what is gone and pushes, with
the noreply identity (`github-actions[bot]` in a workflow). A link to another file of the repository becomes a full address. GitHub makes the wiki only
after its first page is saved in the browser: until then the exit code is 2, or 0 with `--warn-if-missing`. The token of a workflow (`GITHUB_TOKEN`,
`WIKI_TOKEN`) goes in a header and is never printed.

## install_addon.py, in the folder of the game

`install-addon [--addons <folder>]` copies each shipped folder to the AddOns folder (`addons` of `[paths]` in `local.ini`), with what was fetched in it, as
the package would hold it: without files that begin with a dot, Markdown files, and what the `ignore:` lists of `.pkgmeta` name (of the addon and of each
external; as in the packager, an entry with a `/` at its end leaves nothing out). `@project-version@` becomes the last tag and `+dev`. The folders are replaced once every new one is whole, all or none: when one cannot be replaced the old ones are put back, and if that fails too
they are kept and named. A link is not touched.

## check_addon.py, the check of an addon

`python tools/kit.py check-addon`. It is not `check`, which is about the versions of the kit. It reads what the shipped folders hold, but what is fetched by `.pkgmeta`
and what its `ignore:` list keeps out. Every problem is printed with its file and line; it ends with 1 when there is one.

| Check | What is refused |
|---|---|
| `files` | a file the `.toc` or an XML loads that is not there, or is written with other capital letters; a `.lua`, `.xml` or `.toc` nothing loads (but `Bindings.xml`); a file loaded twice by one `.toc`, which the client shows to the player as an error |
| `families` | a family of the kit in the `.toc` without one it needs, or before it, or before `Kit.xml`. Each missing line is printed, in the order to write them ([the families](../UI/README.md#the-families-in-an-addon)). In [a folder of its own](../UI/README.md#a-family-in-a-folder-of-its-own), one with no `Kit.xml` whose `## Dependencies` leads to one that has it: a need may be met by the core's folder, and a family named by both is refused. A folder that takes families and no core, and does not depend on one, is refused |
| `globals` | a global written, also through `_G`, but a name that begins with the prefix and the saved variables of the `.toc`; a file that does not compile with Lua 5.1 |
| `colours` | a colour written as a value: a hex text, `\|c`, numbers given to the game, a table `{ r =, g =, b = }`. White and what cannot be seen are not colours |
| `texts` | a text the player reads, written outside the language files. The name of the addon is not a text |
| `languages` | a language of `kit.toml` without its file, with keys that English has not or without keys it has; a language file not in `kit.toml`; a key twice; a text whose placeholders (`%s`, `%d`…) are not those of English, in the same order (numbered ones, `%1$s`, may change place) |
| `links` | a link that is not the one of Ko-fi, in a text of the code, an XML or a `.toc` |

Texts and colours are found by what the code looks like (what is given to `SetText`, to `print`, a sentence…): a text built in another way is not seen.
It needs the package `lupa`, which reads the globals from the compiled file.

## check_package.py, the check of a package

| Call | What it looks at |
|---|---|
| `check-package` | what the packager would put in the package, worked out from `.pkgmeta`, the files git tracks and what was fetched (`fetch` first) |
| `check-package --package <zip or .release>` | a package the packager made, also compared with what was worked out: run it on the same commit |
| `--list` | also prints the files |

The package holds only the shipped folders: all their game files, those of the libraries and of the kit, what the `.toc` loads, the licences (of the addon,
of the libraries, of the kit, and `<Family>-OFL.txt` beside each font), and nothing of the tests, tools and documents. A comment at the end of a line of
`.pkgmeta` is refused: the packager reads it as part of the value. A library ships as its authors made it.

Two more for an addon of [two folders](../UI/README.md#a-family-in-a-folder-of-its-own): the externals of the kit name one tag, and every `.toc` that ships ends at the top of the package, `<Folder>/<Folder>.toc`, which `move-folders` gives.

The same rules were tried with the packager itself ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)). `Tests/test_packager.py` repeats the trial when
`KIT_PACKAGER` names a `release.sh`, else it is skipped.

## build_package.py, a package without the packager

`build-package [--out <zip>]` writes `build/<package-as>.zip` from what `check-package` works out: the shipped folders of `.pkgmeta`, with what was
fetched in them and the licences. `@project-version@` in a `.toc` becomes the last tag and `+dev`, or `dev` without a tag. The check of the package
runs on the zip, and a package with a problem is not left. It is for a proof on the computer: a release is built by the packager.

## check_structure.py, the structure of the kit

`python -X utf8 tools/check_structure.py`, on the kit itself ([ADR 0006](../docs/adr/0006-how-the-code-is-built.md), point 11): every file of `UI/` is named once in all, in `Kit.xml`
under the comment of its layer, or in the list of its family, `UI/<Family>/<Family>.xml`, or of a part of it, which `Kit.xml` does not load; no list loads another; a component is in the folder of its family, and uses only those of
its list and of the lists it says it needs, in its line `needs:`; what a list needs is there, is used and makes no circle; a file uses `Kit.Name` only of its layer or one under it; only the ground calls the client (but making a frame, a font,
a colour, the time and `UIParent`); no global; no colour outside the data; no link but Ko-fi; a file over 500 lines says why in its first 30 lines, with
`Over 500 lines: …`.

And **the version**: `UI/Version.lua` says the newest version of `CHANGELOG.md`, and the first Lua file of every list of a family begins with the lines that look for that version in the core, under the name of the list
([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md), point 16). The problem it prints gives the lines to put there.

## look_page.py, the page of the look

`python -X utf8 tools/look_page.py` writes `build/look.html`, one file that opens without a network. It takes about a second and needs the package
`lupa`, and `fontTools` for the icons.

- **Everything drawn comes from the data file.** Colours, sizes, radii, states and texts become CSS variables; `look/*.css` only says which piece uses
  which one. After a change in `UI/ThemeData.lua`, run it again.
- **The pieces** are in `look/draw.py`, one function for each component with its cases: variant, state, long text. A component that enters the first
  version of the [catalogue](../docs/catalogue.md) is added there, and the test says when one is missing.
- **What is only compared** is not in the data file: `docs/look.md` gives the values Comet starts from and those Aurora had before its corrections,
  ADR 0004 the values the addons have today.
- **Fonts and icons** are not in the kit before K2.4. They are read, never written, from a git repository that has them: `--media <folder>`, or `media`
  in `local.ini`. Without them the page works and says what is missing.
- **The font of the game** is Blizzard's: it is not in the page, and it is seen in the gallery (K2.7).

## bars_page.py, the page of the bars

`python -X utf8 tools/bars_page.py` writes `build/bars.html` in the same way: the [bars of who is on the screen](../docs/look.md#the-bars-of-who-is-on-the-screen) in every case, large, small, at the real size and on three grounds. It needs `lupa` and
Pillow. The signs are the cells of the sheets in `Media/Icons`, the ones the game loads; when the page makes a small one larger, it takes the cell of the large sheet. `look/bars.py` draws one bar, `look/bars.css` puts its parts in place, and the
switches are those of the page of the look.

## The makers of the media

```
python -X utf8 tools/make_fonts.py
python -X utf8 tools/make_icons.py
python -X utf8 tools/make_shapes.py
```

They write [Media/](../Media/README.md), and `make_icons.py` also `UI/IconData.lua`. They need Pillow and fontTools; without `-I`, which hides
packages installed for the user. What they download is kept in `tools/.cache/`, which git ignores, and checked against the SHA-256 in
`media_sources.py`: with `--offline` nothing is downloaded. `--cache <folder>` reads another cache, `--out <folder>` writes elsewhere.

- **A new icon:** its line in [docs/look.md](../docs/look.md), its name at the end of the last batch of `BATCHES` in `make_icons.py`, so that no
  icon changes its place (and in the filled names of that batch when its filled form is used), a drawing in `own_glyphs.py` if Material Symbols has none, then run the tool and write the new SHA-256 in `Media/README.md`.
  `Tests/test_media.py` says what was forgotten.
- **A new radius or shape:** `make_shapes.py` and `UI/MediaData.lua`.
- **A new font, or one with other letters:** then `python -X utf8 tools/make_letters.py`, which reads the fonts of `Media/` and writes `UI/LetterData.lua`: which letters each one draws. It needs fontTools and no network.

## The workflows

Three reusable workflows of the kit, called by an addon **at the tag of its `.pkgmeta`** ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md),
points 9 and 10; `kit.py raise` writes the new tag in them, `kit.py check` refuses two that differ). Each one fetches the kit with `tools/kit.py fetch` and
runs its tools. **None runs the tests.**

| Workflow | What it does | The caller grants |
|---|---|---|
| `docs.yml` | `check-docs`; on a pull request also the rule on documents (`check-pr-docs`). It publishes nothing | `contents: read`, `pull-requests: read` |
| `wiki.yml` | publishes `docs/wiki`, only from the default branch | `contents: write` |
| `release.yml` | builds with the packager, checks the zip, creates the GitHub Release and uploads to CurseForge | `contents: write` |

| Input | Of | Meaning |
|---|---|---|
| `check-docs` | `docs.yml` | `false` leaves only the rule for pull requests |
| `trial` | `wiki.yml`, `release.yml` | does everything but publish |
| `draft-tag` | `release.yml` | makes a **draft** release of that name; the tag is not pushed |
| `main-branch` | `release.yml` | the branch a released commit must be on (`main`) |
| `example` | all | only for the [trial in the kit](#the-trial) |

- **Secret:** only `CF_API_KEY`, for CurseForge, passed by name to `release.yml`; only the job that publishes reads it. Without it, or without
  `## X-Curse-Project-ID: <number>` in a `.toc`, the upload is skipped. A release candidate (`-rc`) is never uploaded. Everything else uses the token of the run.
- **Permissions:** GitHub refuses the whole run when the caller grants less than a job of the called workflow asks, also a job that is skipped. So
  the caller of `wiki.yml` and `release.yml` grants `contents: write` also for a trial; only the jobs that publish take it.
- **A release** is refused when the tag is not a version (`vX.Y.Z`, `-alpha`, `-beta`, `-rc`) or its commit is not on the main branch. A draft too.
- The names of the checks of a pull request become `<job of the caller> / <job of the kit>` (`docs / Docs rule`): a required status check of the
  repository has to be renamed when an addon adopts them.

The three callers of an addon (they are also in [the example addon](../Tests/example_addon/.github/workflows/release.yml)):

```yaml
# .github/workflows/docs-check.yml
name: Docs check
on:
  pull_request:
    types: [opened, synchronize, reopened, labeled, unlabeled]
permissions: {}
jobs:
  docs:
    permissions:
      contents: read
      pull-requests: read
    uses: Finland6738/azeroth-kit/.github/workflows/docs.yml@v1.2.0
```

```yaml
# .github/workflows/wiki.yml
name: Wiki
on:
  push:
    branches: [main]
    paths: ["docs/wiki/**", ".github/workflows/wiki.yml"]   # and the folders of the images its pages show
  workflow_dispatch:
permissions: {}
jobs:
  wiki:
    permissions:
      contents: write
    uses: Finland6738/azeroth-kit/.github/workflows/wiki.yml@v1.2.0
```

```yaml
# .github/workflows/release.yml
name: Release
on:
  push:
    tags: ["v*"]
  workflow_dispatch:
    inputs:
      draft_tag:
        description: "Make a draft release with this tag name; nothing is pushed"
        type: string
        default: ""
permissions: {}
jobs:
  release:
    permissions:
      contents: write
    uses: Finland6738/azeroth-kit/.github/workflows/release.yml@v1.2.0
    with:
      draft-tag: ${{ inputs.draft_tag }}
    secrets:
      CF_API_KEY: ${{ secrets.CF_API_KEY }}
```

### The trial

`.github/workflows/trial.yml` of the kit runs the three on a pull request that touches the workflows, the tools or the example addon. `trial_addon.py`
makes an addon of `Tests/example_addon`, with a copy of the kit as it is in place of the tag, a stand-in for each library and an old wiki: no
tag, release or wiki page is made, and no secret is needed. `Tests/test_trial_addon.py` runs the same commands on the computer, but the packager.

## kit.py, the entry point of an addon

An addon keeps a copy of `kit.py` as `tools/kit.py` and never edits it ([ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md)). It needs
Python 3.11 or later and no package. It works in the folder above its own, whatever folder it is started from.

| Command (`python -I -X utf8 tools/kit.py …`) | What it does |
|---|---|
| `fetch` | the kit and the libraries of `.pkgmeta` at their tags, `path:` included; what is already at its tag stays |
| `fetch --force` | everything again, and a copy changed by hand is put back |
| `raise v1.0.1` | the new tag of the kit in `.pkgmeta` and in the workflows, the new copy, the new `tools/kit.py` |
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

At the root of the addon, what differs from one addon to another. Every entry is required, except `locales`, `[allow]` and `[skip]`. An entry that is unknown, missing
or wrong is named in the message.

```toml
name = "Example Addon"                       # as the player reads it
prefix = "ExampleAddon"                      # begins the names of frames: letters, digits and _
folders = ["ExampleAddon"]                   # the folders that are shipped, relative, with /
toc = ["ExampleAddon/ExampleAddon.toc"]      # inside those folders
languages = ["enUS", "itIT"]
# locales = ["ExampleAddon/Locales"]         # where the language files are, when not in a folder Locales or Locale

[allow.globals]                              # what a check must let through, each with its reason
SLASH_EXAMPLEADDON1 = "the slash command"

[skip]
# check = "why it does not apply to this addon"
```

`[skip]` leaves out a whole check of `check-addon`: `files`, `families`, `globals`, `colours`, `texts`, `languages`, `links`; the check says it was left out. `[allow.<check>]`
holds single exceptions:

| Table | A key is |
|---|---|
| `allow.files`, `allow.colours`, `allow.texts` | a file, or a folder ending in `/` |
| `allow.globals` | the name of a global, or a file or folder |
| `allow.languages` | a language that may lack keys |
| `allow.links` | a link, or a file or folder |
| `allow.package` | a path in the package, or a folder ending in `/` |

A whole example is in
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
- **A skipped test is not a passed one:** in Python and in Lua it is counted apart, and listed at the end with its reason. In Lua it is `skip("reason")`, in a test or in `before_boot`: the reason is required, and an
  error that already reached the game is still a failure. A run where nothing passed ends with 1.
- It ends with 0 when everything passed, 1 when something failed, 2 when it was called in a wrong way.
- **A long file in Python is divided by class:** 20 tests or more, and each class has a process of its own. The classes are those `unittest` finds, and one that runs fewer tests than it has is
  a failure. The file stays whole with `--jobs 1`, with a filter that is not the name of the file, when it has `setUpModule` or `load_tests`, and when a comment in it says `run_tests: whole`: write that
  when two classes use the same file or folder.
- **A slow file in Lua is divided when it says so:** a line `-- run_tests: parts 4` in it, and it runs in 4 processes. Its groups (the `describe` that are in no other) go to the parts in turn, so each
  is in exactly one and a new one needs no list; a test in no group runs with the first. The parts must have together as many tests as the file, or the run fails. A part keeps nothing of another: a test
  must not need what an earlier group left.

How a test in Lua is written is in [Mock/README.md](../Mock/README.md).
