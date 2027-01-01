# Instructions for development sessions

The kit is the common base of the interface and of the development tools of the owner's addons: Accord, Threatwarden, Unspoken,
Finland Dragon Credit Points (FDCP) and Prestige. Client: WoW Forever, Lua 5.1. What it holds is in [README.md](README.md), how
it reaches an addon in [ADR 0001](docs/adr/0001-how-the-kit-reaches-an-addon.md), the plan in [ROADMAP.md](ROADMAP.md), and where each piece starts from in
[docs/comparison.md](docs/comparison.md).

**Languages.** Code, commits, pull requests, ADRs and documents are in simple English. The owner speaks Italian: talk to them in Italian,
short and plain.

## Rules

1. **The kit first, then the addons.** The kit is finished with `v1.0.0`; the owner left out the last checks in the game on 2027-01-01, and what was not
   seen there is in [a page of its own](docs/not-seen-in-the-game.md). Then the addons, in this order: Threatwarden, Accord and Unspoken, which are released
   and in use, FDCP and Prestige. The kit is in each of them since 2027-01-01, not loaded yet; what to make again with it is planned in each one and the owner opens it ([K4](docs/roadmap/K4-addons.md)).
2. **One new session for each step**, and never two that write the same files. The coordinating session reads the diff and the results of
   the tests, not only the report, keeps the roadmap up to date, and does not write the code of the modules.
3. **Model and effort are chosen for each step**, for the best balance of quality, time and cost, with one line of reason. Sonnet for clear
   or mechanical work; Opus with high effort only for real design or hard judgements.
4. **No test runs on GitHub.** Tests in Python and Lua run only on the owner's computer (4 cores), split into parts that run together when
   they are slow. On GitHub only the documentation check, the wiki and the release.
   **The whole suite runs only when the owner chooses it.** A step runs the tests of what it touched. When it is ready, ask the owner if they want
   the whole suite too, unless they have already answered for this work: then their answer holds. No answer is a no. Not run, it is said in the
   pull request.
5. **Checks in the game:** one client, WoW Forever, and never two characters online together. Every check must work with one client and one
   character, and be short. What was not checked in the game is said, in the pull request and in the changelog.
6. **Ask the owner first**, every time, before: publishing a version or a tag; changing an addon; changing the settings or the protections of
   a repository.
7. **Git:** see below.
8. **Licence:** GPL-3.0. Before a file is moved here, check its history for other authors, and the licence of every font, icon and image.
   Write the source and the licence next to the file.
9. **No personal data** in the repository: no name of an account, a character or a guild, no personal path, no email address other than the
   noreply one. `tools/check_docs.py` looks for them; names to look for go in the git-ignored `tools/local.ini`.
10. **Inside the addons the only link is Ko-fi.** No widget, text or default of the kit shows another address.
11. `azeroth-lib` is another project with its own coordinating session: read it, never change it from here. The addons too are read only, with
    `git show origin/main:<file>` after a fetch: other sessions work in those folders, so never change their branch or their files.

12. **One look for the whole family** ([ADR 0002](docs/adr/0002-one-look-for-the-whole-family.md)): the same themes (Nebula, Aurora, Comet), palettes, fonts, icons and components in every addon. A new theme is
    data in the kit, never code in an addon.
13. **A component is described by six things kept apart** ([ADR 0003](docs/adr/0003-how-a-component-is-described.md)): component, variant, state, size, behaviour, composition. What enters is in
    [the catalogue](docs/catalogue.md). The structure has room for all its 955 names: a new component is only new files.
14. **The code follows one structure** ([ADR 0006](docs/adr/0006-how-the-code-is-built.md)): layers that use only those under them, one class for each component with shared methods, behaviours added and never
    inherited, and the patterns of its table. A new pattern is added there first, with its reason.
15. **A release of the kit goes into the addons, every time** ([ADR 0001](docs/adr/0001-how-the-kit-reaches-an-addon.md), points 13 to 15): each addon that already uses the kit takes the new tag, with
    a pull request of its own. The release is finished only then. The owner is asked once, together with the release, and the answer holds for the addons named in the question.

## Git

- One branch and one pull request for each step: `step/k<N>-<k>-<name>`, or `fix/…`, `docs/…`.
- Author and committer of every commit and tag: `Finland6738 <200480737+Finland6738@users.noreply.github.com>`. A new clone does not have it.
  Set it before the first commit and check it after each one:

  ```
  git config --local user.name Finland6738
  git config --local user.email 200480737+Finland6738@users.noreply.github.com
  git log -1 --format='%an %ae %cn %ce'
  ```

- One commit for a step, on top of `origin/main`. Its last line is the `Co-Authored-By` of the model that wrote it.
- Never `gh pr merge`, and never the merge button of the site: GitHub would write the commit with the owner's personal address. When the pull
  request is reviewed and its check is green, `main` is moved forward to that same commit: `git push origin <sha>:refs/heads/main`. GitHub then
  marks the pull request as merged.
- Never rewrite `main`, never move a tag.

## A step

1. Read the step in the roadmap and the documents it names. Take the code from the copy the comparison names, with the fixes of the others.
2. Write the tests with the code. Run what you touched, and `python -I -X utf8 tools/check_docs.py`. Not the whole suite: rule 4.
3. In the same branch: `CHANGELOG.md`, the ADR when a decision was taken (and its index), the boxes of the step that are really done.
4. In the pull request: what and why, how it was tested, if the whole suite was run, **what was not checked in the game**.
5. Stop and ask when a choice belongs to the owner: names, look, scope, licence, anything of rule 6.

## Lua in this repository

- Lua 5.1 as the client has it. No global is written, except the names of frames the client needs, which begin with the addon's prefix.
- A file receives the addon's namespace (`local addonName, ns = ...`) and writes only in `ns.Kit`.
- No file of the kit names an addon. What differs from one addon to another arrives as a setting (ADR 0001).
- No text the player reads is written in a widget, and no colour outside the themes.
