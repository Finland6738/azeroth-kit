# K1 — Tools and mock client

**Goal:** the development tools and the mock client the addons copy from each other come from one place, at a tag.

**Exit criterion:** the gallery addon is tested, checked and packaged with the tools of the kit taken at a tag, exactly as an addon would do it.
No addon is touched.

*State (2026-12-27): K1.1 to K1.7 done (nothing of K1.3 and K1.4 was tried in the game; the tools of K1.5 were tried only on temporary folders; the package of K1.6 was made with local copies in place of GitHub and not loaded in the game; the workflows of K1.7 published nothing). K1.8 is
built and was run once in the game: most answers are in, three lines are still to ask (52, 64 and 65). The fonts of the kit did not load in that run, and were seen later the same day (K2.7). K1.9 is written. K1.10 is written (2027-01-01); its four lines for the game, 66 to 69, were not asked. K1.11 is written (2027-01-01): nothing of it was seen in the game. K1.12 to K1.16 are open since 2027-01-02 (the owner's choice): what Threatwarden and Accord found missing in the tools, one step at a time. K1.12 is written (2027-01-02): nothing of it was seen in the game.*

### K1.1 — Foundations
- Scope: licence, README, rules, folders, documentation check, how the kit reaches an addon.
- Done when:
  - [x] [ADR 0001](../adr/0001-how-the-kit-reaches-an-addon.md) says how the files reach an addon at a tag, how the addon gives its differences and how
    the tag is raised.
  - [x] The documentation check passes on the computer and on GitHub.

### K1.2 — The entry point
- Depends on: K1.1
- Scope: `tools/kit.py` (`fetch`, `raise`, `use`, `check` and the passing of the other commands) and the reading of `kit.toml`. Starts from
  `fetch_libs.py`; adds `path:`, and fetches again when the tag in `.pkgmeta` changed.
- Proposed: Sonnet, high effort. Clear work, but every addon will depend on it.
- Done when:
  - [x] An example addon in the tests takes the kit from a local archive, raises its tag and is refused when two places name different tags.
  - [x] A wrong or missing entry of `kit.toml` gives a message that names the entry. The network is never needed by the tests.

### K1.3 — The mock client: the core
- Depends on: K1.1
- Scope: the environment of Lua 5.1 as the client has it, clock, timers, secret values, errors, and the runner that divides the tests among the cores. The
  copies disagree on facts: a timer's handle that is not a table, functions of Lua the client does not have, what `type` answers for a secret value.
- Proposed: Opus, high effort. To decide which copy is right about the real client is a hard judgement, and a wrong fact spoils every test.
- Done when:
  - [x] Every fact on which the copies disagree is in a table with its source, and has a test. What only the game can tell is in a list of short checks.
  - [x] A test that fails is shown with its file and line, and the runner stops nothing else.

### K1.4 — The mock client: frames
- Depends on: K1.3
- Scope: frames, textures, texts and their measure, animations, keyboard, the special frames Escape closes, protected calls in combat. One strict core:
  a method the client does not have is an error.
- Proposed: Sonnet, high effort. Four related copies to put together, on the base of K1.3.
- Done when:
  - [x] The methods used by the five interfaces exist, each with a test; a method that no copy needs is not there. The data of items, spells and units in the tooltip is in K1.9.
  - [x] A protected call in combat fails here as in the game.
  - [x] The two answers that hid defects are corrected: setting the file of a font object answers nothing, and `SetScript` removes the hooks set before it
    ([comparison](../comparison.md#defects-of-today), 1 and 7).

### K1.5 — The simple tools
- Depends on: K1.2
- Scope: wiki publication, release notes, shipping a step, the rule on documents, installing in the game folder. Notes cut at the length GitHub
  accepts, links that work outside the repository, work from a second working copy, settings files with a BOM or a `%`. Two corrections: the runner counts a
  skipped test as passed, and `check_docs.py` run from an addon checks the folder of the kit.
- Proposed: Sonnet, medium effort. Small files, each with several copies to compare.
- Done when:
  - [x] Each tool has a test of its own and no name of an addon in its code.
  - [x] Shipping a step stops on a commit that is not made with the noreply identity.

### K1.6 — The larger checks
- Depends on: K1.2
- Scope: the check of the addon (files of the `.toc`, globals, colours and texts outside their place, languages, links: only Ko-fi) and of the package, with what
  differs read from `kit.toml`; the structure of the code ([ADR 0006](../adr/0006-how-the-code-is-built.md), point 11). The first real package with the packager: the ignore list of an external and `path:`.
- Proposed: Sonnet, high effort. Much code, clear rules.
- Done when:
  - [x] For each rule, an example that breaks it is refused.
  - [x] A package built from the example addon holds the game files and the licences of the kit, and nothing else of it. With `release.sh` v2.7.0 and
    local copies in place of GitHub; not loaded in the game.

### K1.7 — The workflows
- Depends on: K1.5, K1.6
- Scope: reusable workflows for documents, wiki and release. **None runs the tests.**
- Small corrections found by K1.6, in the same step: `tools/install_addon.py` reads an `ignore:` entry with a `/` at its end as the packager does (it leaves nothing out); `tools/kit.py` refuses a comment after a `tag:`,
  because the packager makes no package from it; `check-addon` compares the placeholders (`%s`, `%d`) of a text between the languages, as the addons do today.
- Proposed: Sonnet, medium effort.
- Done when:
  - [x] The three run from this repository on a trial that publishes nothing. On a pull request; `workflow_dispatch` works once it is on `main`.
  - [x] No secret and no permission more than the job needs. The caller of the wiki and of the release grants `contents: write`, which only the jobs that publish take.
  - [x] Each of the three corrections has a test that fails without it.

### K1.8 — The proof
- Depends on: K1.4 to K1.7
- Scope: the gallery addon, still empty, uses the kit like an addon: `.pkgmeta`, `kit.toml`, `tools/kit.py`. It takes the place of the adoption in an
  addon, which comes after the gate ([K4](K4-addons.md)).
  - Part 2: the gallery runs by itself the [checks for the game](../client-facts.md#checks-for-the-game) that need nobody, guides the owner through
    the others, and writes one report with no name in it. Its answers go in that document.
- Proposed: Sonnet, high effort: the rules are clear, but the checks for the game need care.
- Done when:
  - [x] From an empty folder, three commands fetch the kit, run the tests and build the package. With the local kit, because no tag exists
    ([how](../../Gallery/README.md#from-an-empty-folder-three-commands)); `tools/build_package.py` makes the package, not the packager.
    `Tests/test_gallery.py`.
  - [x] The package loads in the game without an error. The gallery, installed with `--install`, 2026-12-27: no error while loading. The fonts of the
    kit answered that they do not load: the cause is not known yet.
  - [ ] The answers of the game are in [client-facts.md](../client-facts.md), and what differs from the mock client is corrected or listed. Most are;
    lines 52, 64 and 65 are still to ask.

### K1.9 — The mock client: the domains
- Depends on: K1.3. Not needed by K2 and K3; it is finished before the gate.
- Scope: files an addon takes only if it needs them: guild, group, chat, encoding, units, items. What only one addon uses stays in that addon. Unspoken
  has a mock client of its own, and takes its facts.
- Proposed: Sonnet, high effort.
- Done when:
  - [x] Each file works without the others (`Tests/test_mock_take.lua`). Of the data in the tooltip only the name of an item is there: the rest is
    used by [one addon only](../mock-on-accord.md#what-only-one-addon-uses).
  - [ ] On a copy outside the repositories, the tests of Accord run on this mock client. Each one that fails shows a wrong fact here or a defect there,
    and is written down.

### K1.10 — The names the first addons need
- Depends on: K1.9. Finished before K4.3.
- Scope: the names that two or more of Threatwarden, Accord and Unspoken use in their code and the mock client did not have: the client and its build,
  the addons, the window of options and the sounds, the zone and the player, quests and reputations, the restrictions. What only one uses stays in
  that addon.
- Proposed: Sonnet, high effort. Much of it is a list to follow; what is not known has to be said as such.
- Done when:
  - [x] Each file works without the others (`Tests/test_mock_take.lua`), and each name has its facts (Z1 to Z23) and tests. What nobody knows is
    refused: the numbers of `SOUNDKIT` (Z13), the sign between a name and its surname in a link (Z18).
  - [x] On a copy outside the repositories, a sample of Threatwarden's tests runs on this mock client, and what fails is
    [written down](../mock-on-threatwarden.md).
  - [ ] The game answered lines 66 to 69 of [the checks](../client-facts.md#checks-for-the-game), and what differs is corrected.

### K1.11 — The controls Threatwarden's tests ask
- Depends on: K1.10. Needed by step M28.3 of Threatwarden ([K4](K4-addons.md#what-the-addons-ask-of-the-kit)); [Accord](../mock-on-accord.md) asks a part of it too.
- Scope: in the mock client, a clock that moves without running the timers (`Mock.StepClock`), the list of who listens to an event (`Mock.Listeners`), the end of the animations at once
  (`Mock.FinishAnimations`), and a way for the tests of an addon to add a method to every widget of a kind. The getters `IsClampedToScreen`, `NumLines`, `IsMouseEnabled`, `GetMinMaxValues` and
  `GetTextureSliceMargins`, each with its fact: what is not known of the game is said as such.
- Not in it: a `/reload` that keeps the saved variables and several clients in one test. Finland Dragon Credit Points asks them, later.
- Proposed: Sonnet, high effort. The names and their use are known; the care is in not making the mock client kinder than the game.
- Done when:
  - [x] Each of them has tests, and one that shows the mistake it must still refuse.
  - [x] On a copy outside the repositories, the same 24 test files of Threatwarden run again, and [the page](../mock-on-threatwarden.md) says what changed, number by number.

### K1.12 — The pointer, and the names that are missing
- Depends on: K1.11. Asked by [Accord](https://github.com/Finland6738/azeroth-accord/blob/main/docs/roadmap/M43-the-kit.md) and [Threatwarden](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/roadmap/M28-the-kit.md) while their tests moved to this mock client (2027-01-02).
- Scope: **the defect first**: at a scale that is not 1, `IsMouseOver` after `Mock.MoveMouse`, and `Mock.Hover`, look at another point (`Mock/input.lua`). `ui.rect` is in points of the
  screen already. Then the names the two addons had to write for themselves: a signed `bit`, `GetResizeBounds`, `CanWordWrap`, `GetThickness` and the other getters of a line, `GetPushedTexture`,
  `OnKeyUp`, `GetTexCoord`, `GetDrawLayer`, `GetHitRectInsets`, `IsMouseWheelEnabled`, `IsSnappingToPixelGrid`, the template of a frame and the clicks it registered, `GetBuildInfo` with
  6 values, a size given as a text, the lines of a tooltip and the calls of `TooltipDataProcessor`, the level of a frame whose holder moves to another parent.
- Each name with its fact: what is not known of the game is said as such, or refused.
- Proposed: Sonnet, high effort. The list is known; the care is in not making the mock client kinder than the game.
- Done when:
  - [x] A test at a scale that is not 1 fails without the correction, for `IsMouseOver` and for `Mock.Hover`.
  - [x] Each name has its fact and a test, or a line that says why it is not there ([Mock/README.md](../../Mock/README.md)).

### K1.13 — The mock client, as the tests of an addon need it
- Depends on: K1.12 (the same files).
- Scope: settings a test asks for, each off as long as nobody asks: secret values that raise on every use, `OnSizeChanged` while a size is read, animations that wait, a screen of another size,
  a `/reload` that keeps the clock, a `debugprofilestop` that moves at each call; the widths of the fonts of an addon, a client without an alphabet or without families of fonts, a file one client
  has and another has not, a letter a font has not. Always: a timer that is over keeps nothing of what it held, the mock client keeps its own reference to the functions a test may take away, and the calls
  made most often leave no table behind.
- Not in it: several clients in one test, and a `/reload` that keeps the saved variables (Finland Dragon Credit Points asks them, later).
- Proposed: Opus, high effort. The line between a setting and a second client that says other things is a judgement, and a wrong one spoils the tests of every addon.
- Done when:
  - [ ] With no setting asked, the tests of the kit give the same answers as before.
  - [ ] Each setting has a test, and [the page of the mock client](../../Mock/README.md) says what it changes and when it is wrong to use it.

### K1.14 — The rules of an addon in the checks
- Depends on: K1.6. After K1.13, because both write the changelog.
- Scope: one place where an addon puts its own rules, which `check-docs`, `check-addon` and `check-package` run after those of the kit: today Threatwarden and Accord each load the tools of the kit from files of
  theirs, in two ways. With it, in `kit.toml` or in that place: the links and the words an addon is allowed; an exemption for one line of colour; a language that may be partial; texts that are diagnostics; an old
  commit and a licence text outside `Media/` that the privacy check lets through; a link from a page of the wiki to another; an external that is fetched and **held back**, in the
  package and in `install-addon`; in `build-package`, the `--@debug@` blocks closed as the packager closes them.
- Proposed: Opus, high effort. It is a design that five addons will lean on, and an exemption made too wide hides a defect.
- Done when:
  - [ ] An ADR, or a point of [ADR 0001](../adr/0001-how-the-kit-reaches-an-addon.md), says where the rules of an addon are and what they receive.
  - [ ] For each exemption, a test shows what it lets through and one what it still refuses.
  - [ ] On copies outside the repositories, the rules Threatwarden and Accord have today run from that place, with the same verdict.

### K1.15 — The rules of an addon in shipping and in the release
- Depends on: K1.14.
- Scope: `ship-step`: a place for the local checks of the addon, «no checks on GitHub» and the command it prints as settings, the title on a step of one commit, `main` moved in the same call where the addon
  asks for it (off as long as it does not; the kit itself keeps the two calls). `release-notes`: a check of the addon before `--promote`. The release workflow: the checks of the addon before it publishes.
- Proposed: Sonnet, high effort. K1.14 decides the shape; here it is used.
- Done when:
  - [ ] A check of the addon that fails stops the step, the promotion and the release, each with a test.
  - [ ] The identity of the commit and its parent are checked in both ways of moving `main`.

### K1.16 — The runner of an addon with a harness of its own
- Depends on: K1.13, K1.14.
- Scope: `run-tests` takes the harness and the mock files an addon names in `kit.toml`, loads the addon as its `.toc` does, and knows the tests that are long and run only when asked. What it does for the kit does not change.
- Proposed: Sonnet, high effort. Two runners, of Threatwarden and of Accord, say what is needed.
- Done when:
  - [ ] On copies outside the repositories, a sample of the tests of Threatwarden and of Accord runs with it, and gives what their own runners give.
  - [ ] What neither needs is not added; what it cannot do is written in [the tools](../../tools/README.md).

### K1.R — First release of the kit
- Depends on: K1.8
- Not a release of its own: the owner chose one for K1 to K3, `v1.0.0` (2027-01-01). Its conditions are in [K3.R](K3-widgets.md#k3r--release).
- Done when:
  - [x] The owner chose the release it goes out with.
