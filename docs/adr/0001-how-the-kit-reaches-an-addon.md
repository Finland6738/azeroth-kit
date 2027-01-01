# 0001. How the kit reaches an addon

- Status: Accepted (built by milestone K1; proved with the gallery and on an example addon)
- Amended by [ADR 0002](0002-one-look-for-the-whole-family.md): an addon no longer brings a theme or colours of its own
- Points 13 to 15 added on 2027-01-01, a decision of the owner: a release goes into the addons every time. Point 12 changed the same day: the first tag is `v1.0.0`
- Point 16 added on 2027-01-01, with K3.36: a family in a folder of its own. *Proposed*: the owner has not answered on it
- Date: 2026-12-27

## Context

The kit holds two kinds of files: some run in the game, inside an addon (theme, motion, widgets, media), and some run on the developer's
computer (mock client, checks, package, release). Six addons will use them. An addon must be able to stay on an older kit, to raise it when it
wants, and to look different where that is wanted, without a change to the files of the kit.

Today four of the addons list their libraries in `.pkgmeta`, each at a tag. `tools/fetch_libs.py` reads the list for the tests, the BigWigs packager
reads it for the release, and the fetched files are not committed. Unspoken has no libraries and a packager of its own.

## Decision

### A copy at a tag

1. The addon names the kit in the `externals` of its `.pkgmeta`, like its libraries, and **always at a tag**:

   ```yaml
   externals:
     <AddonFolder>/Libs/AzerothKit:
       url: https://github.com/Finland6738/azeroth-kit
       tag: v1.0.0
   ```

2. The copy is fetched, never committed and never edited. A correction is made in the kit. A release is always built from a clean fetch, so a
   change made by hand in the copy cannot reach the players.
3. The `.pkgmeta` of the kit keeps documents, tests, mock client, gallery and tools out of the addon's zip. Large files that only some addons
   need, such as the fonts of other alphabets, live in a folder that the addon names as one more external, with `path:`.

### In the game

4. The addon loads one file with its settings, then the kit, then its own interface:

   ```xml
   <Script file="KitSettings.lua"/>
   <Include file="Libs\AzerothKit\Kit.xml"/>
   ```

   After `Kit.xml` it names the list of each family of components it uses, and of those they need ([ADR 0003](0003-how-a-component-is-described.md), point 14). Each file of the kit is named once:
   the client shows the player an error for a list that is loaded twice.

5. The files of the kit receive the namespace of that addon and write only in `ns.Kit`: `ns.Kit.Theme`, `ns.Kit.Motion`, `ns.Kit.Widgets`. No LibStub
   and no global, so two addons with two versions of the kit do not meet. The few frames that need a global name begin with the addon's prefix.
6. **The kit never looks into the addon.** What differs is given in `ns.KitSettings`:

   | Given by the addon | Why |
   |---|---|
   | name and prefix | title of a window, names of the frames |
   | folder of the kit | path of fonts, icons and shapes |
   | how to read, write and follow a setting | theme, colour of what is on, colours for colour blindness, effects, animations, font, size, places of the windows |
   | other limits for the size of its windows, optional | its players keep the sizes they have today (added with K3.34) |
   | how to get a text | the kit has a list of keys with their English text; the addon translates them in its own language tables, and a missing one is shown in English |
   | ~~its own theme and colours~~ | replaced by ADR 0002: themes and colours are the same in every addon |
   | style | compact for a window over the game, full for the others |

   Something required and missing stops the loading with a clear message. The exact names are decided with the rules of the look (K2.1).

### On the computer

7. A file `kit.toml` at the root of the addon says what differs for the tools: name, folders, `.toc` files, languages, prefix, checks that do not
   apply and single exceptions of a check, each with its reason. It is read with the `tomllib` of Python, without a package to install. Personal paths stay in the git-ignored
   `tools/local.ini`.
8. The addon keeps **one** small file of the kit in its own repository, `tools/kit.py`, because something has to fetch the rest. It fetches the kit and
   the libraries at their tags and passes every other command to the tools of the fetched copy (`python tools/kit.py check`, `test`, `package`…). It is
   the same in every addon, and the check fails when it differs from the one of the kit.
9. The workflows of an addon call those of the kit at the same tag: `uses: Finland6738/azeroth-kit/.github/workflows/<file>.yml@<tag>`. No workflow runs
   the tests.

### Raising the tag

10. One pull request in the addon, for the tag only. `python tools/kit.py raise <tag>` writes the new tag in `.pkgmeta` and in the workflows, and
    replaces `tools/kit.py`. Then: the part *What an addon must do* of the kit's changelog, the addon's tests, its previews compared with those of
    before, the addon's changelog. The check fails when the places do not name the same tag.
11. To try a kit that is not released, `python tools/kit.py use <folder>` takes a local folder in place of the tag. The check fails while it is in use, so it
    cannot be shipped.

### Versions of the kit

12. A tag `vX.Y.Z` is published only with the owner's yes, and never moved. The first is `v1.0.0`, for the milestones K1 to K3 together. After it (*proposed*): a correction raises the last number and never asks
    anything of an addon; something new raises the middle one, and the names there are stay; a name that changes or goes away raises the first one, and the changelog says what the addon must do.

### After each release

13. **Every release of the kit goes into every addon that already uses it**, also one that only raises the last number. The release is finished when each of them names the new tag on its `main`. An addon that
    has not taken the kit yet is not touched: it enters in its turn ([K4](../roadmap/K4-addons.md)).
14. The question to the owner for the tag names the addons that will take it, so one yes is enough for both. For each of them: one session, one pull request as in point 10. When a version of that addon is published for the
    players is asked apart, as always.
15. An addon whose tests or previews do not pass with the new tag stays on the old one, and that is said to the owner. What is wrong is corrected in the kit, with a new tag, which goes into all of them again.

### A family in a folder loaded when it is needed

16. (*proposed*) An addon may keep the core of the kit in its main folder and name one or more families in **another folder of its own**, which the game loads only when it is asked (`## LoadOnDemand`), so that
    who never opens it does not pay their memory. [`Tests/example_two_folders/`](../../Tests/example_two_folders/) is such an addon, to copy, and `Tests/test_two_folders.py` fetches, checks, packs and runs it with the real files of the kit.

    **What each folder names.**

    | | The first folder | The second folder |
    |---|---|---|
    | `externals` of `.pkgmeta` | the whole kit, `<First>/Libs/AzerothKit` | one for each family it takes, `<Second>/Libs/AzerothKit<Family>`, with `path: UI/<Family>`, at the same tag |
    | `.toc` | `KitSettings.lua`, `Kit.xml`, the lists of its families | `## Dependencies: <First>`, `## LoadOnDemand: 1`, the file that joins them, then the lists of its families |
    | of the kit | core, media, settings | only those families: no `Kit.xml`, no settings, no media |

    `move-folders` of `.pkgmeta` has one line for each folder, because the game sees only the folders at the top of a package. The fonts, icons and shapes are read from the first folder: the families take them from the core.

    **How the second folder receives the kit.** It has a namespace of its own. Before its first list, a file of the addon puts in it the `Kit` of the core:

    ```lua
    local _, ns = ...
    ns.Kit = _G.ExampleAddonCore and _G.ExampleAddonCore.Kit   -- the addon's own global; the kit writes none
    ```

    How the first folder hands it over is the addon's choice.

    **Once.** A family is named in one folder only. What the second needs may be loaded by the first, and is then not named again. The two folders share one `ns.Kit`, so a list that both load, or two folders that depend on the
    same core and both take it, would run twice: `check-addon` refuses it, and in the game `Kit.Family` says it.

    **When it is wrong.** The first file of every list of the kit looks at `ns.Kit` before anything else. With none, or with a core of another version (`ns.Kit.version`, in [`UI/Version.lua`](../../UI/Version.lua)), each file of the
    folder stops with a sentence that says which version it wants, what it found and what to do. The number is the one of the last release: `release_notes.py --promote` writes it and `check_structure.py` keeps it true. So two copies that differ
    only by changes that are not released are not told apart; `check-package` refuses externals of the kit at two tags.

    **In a fight.** Whether the client lets an addon load a folder in a fight is not known. Nothing that the kit does while it is loaded there is protected, on the mock client.

## Alternatives considered

- **The copy committed in each addon.** The tests need no network and the pull request shows every changed line. But the same files, about ten
  megabytes with all the alphabets, would be in the history of six repositories at every version, and a copy that is committed gets edited: that is
  how the five copies of today were born.
- **Git submodule or subtree.** Exact, but each is one more thing to learn, forget or break in every clone and worktree, and the packager and the tools
  already know the `externals`.
- **A LibStub library, or a separate addon.** Ruled out by
  [ADR 0003 of azeroth-lib](https://github.com/Finland6738/azeroth-lib/blob/main/docs/adr/0003-one-library-for-everybody-one-kit-for-the-owners-addons.md):
  the release of one addon would change the look of the others.
- **The texts translated in the kit.** One translation for all. But the addons speak from two to more than twenty languages, with checks of their own on
  their tables, and the texts are few. It can be added later without breaking an addon.

## Consequences

- A correction reaches the players of an addon only when that addon raises its tag and is released. That is wanted: the tag is raised at every release of the kit (point 13), and the owner decides when the addon is released.
- A release costs one pull request for each addon that uses the kit. So small corrections wait for each other, unless one is urgent.
- With several addons on, the kit is loaded once for each. **Measured at K2.3**, with the data, the ground, the media and the theme engine: about **225 KB** for the first copy, of which 126 are the data of the look
  before the measuring rules are let go (about 23), and about **175 KB** for each copy after it, because all the addons live in one Lua and share its texts. The six addons together: about 1.1 MB. How: Lua 5.1, 64-bit, on the
  computer (`Tests/measure_theme.py`), after a full collection of the garbage, and not in the game. The components of K3 come on top.
- **Measured at K3.36** (`Tests/measure_families.py`, the mock client, Lua 5.1, 64-bit, on the computer, files loaded and nothing made): the core, `Kit.xml`, 1,279 KB. `LineChart.xml` alone 435 KB, all the charts
  (`LineChart.xml` and `Charts.xml`) 850 KB, `Data.xml` 115 KB. Each needs others under it: the charts Base and Progress, 140 KB; the tables Inputs, Actions, Base and the Range, 494 KB. The charts, the tables and Progress together are 983 KB: what an addon
  that keeps them in a second folder does not pay until it opens it.
- The first fetch needs the network; after that the tests work without it.
- Unspoken needs an `externals` list and a packager that reads it before it can take the kit.
- **Tried with the packager on 2026-12-27** (`release.sh` v2.7.0, the one the release workflows of the addons pin, with local copies in place of
  GitHub and no tag; `Tests/test_packager.py` repeats it):
  - The `ignore:` list of an external's own `.pkgmeta` works: the package holds only the game files and the licences of the kit. The list of the addon
    applies to the externals too.
  - `path:` gives only that folder, its files at the root of the external's folder. Of the external's `ignore:` list, only the entries under that path count.
  - An `ignore:` entry with a `/` at its end leaves nothing out. A comment at the end of a line is part of the value (but of `url:`): a `tag:` written
    so is not found and no package is made, an `ignore:` entry written so leaves nothing out. A comment has a line of its own, and `check-package`
    refuses the others.
  - The packager adds a `CHANGELOG.md` and writes the text files with Windows line endings.
