# azeroth-kit

![Licence: GPL-3.0](https://img.shields.io/badge/licence-GPL--3.0-blue)
![Lua 5.1](https://img.shields.io/badge/Lua-5.1-000080)
![State: in preparation](https://img.shields.io/badge/state-in%20preparation-orange)

**The common base of the interface and of the development tools of one author's World of Warcraft addons:** Azeroth Accord,
Azeroth Threatwarden, Azeroth Unspoken, Azeroth Prestige, Finland Dragon Credit Points and Azeroth Chronicle, on the client WoW
Forever.

> [!IMPORTANT]
> **Nothing can be used yet.** The repository holds its rules, its decisions, the [roadmap](ROADMAP.md), the
> [comparison](docs/comparison.md) of the copies the addons have today, and the documentation check. There is no release, and no
> addon uses the kit.

## What it will hold

| Part | Content |
|---|---|
| **Look** | theme engine, the three themes of the whole family (Nebula, Aurora, Comet), colours for colour blindness, shapes, fonts, icons, motion, the Escape key and the keyboard |
| **Widgets** | 53 components in the first version, from the button to the window and the table, and a place for 85 more ([catalogue](docs/catalogue.md)) |
| **Tools** | mock client for the tests, checks, package, release, reusable workflows |

## What it is not

It is not a library for other developers: those are in [azeroth-lib](https://github.com/Finland6738/azeroth-lib) (MIT), small generic
modules shared through LibStub. The kit is not shared in the game. Each addon carries **its own copy, taken at a tag, in its own
namespace**, so that an update of one addon never changes the look of another
([ADR 0001](docs/adr/0001-how-the-kit-reaches-an-addon.md)). Players install nothing more.

The addons are one ecosystem: the same themes, palettes, fonts, icons and components in all of them
([ADR 0002](docs/adr/0002-one-look-for-the-whole-family.md)).

## Folders

| Folder | Content | In the package of an addon |
|---|---|---|
| [`UI/`](UI/README.md) | theme, motion, keyboard and widgets, in Lua | yes |
| [`Media/`](Media/README.md) | fonts, icons and shapes, with their licences | yes |
| [`Gallery/`](Gallery/README.md) | a small addon that loads the kit: the checks in the game today, every widget in every theme and state later | no |
| [`Mock/`](Mock/README.md) | the mock client the tests run on | no |
| [`tools/`](tools/README.md) | checks, package, release | no |
| [`Tests/`](Tests/README.md) | the tests of the kit itself | no |
| [`docs/`](docs/adr/README.md) | decisions and documents | no |

## Work on it

The rules are in [CLAUDE.md](CLAUDE.md), the plan in the [roadmap](ROADMAP.md), what changed is in the [changelog](CHANGELOG.md). Before a pull request:

```
python -I -X utf8 tools/check_docs.py
python -X utf8 Tests/test_check_docs.py
python -X utf8 Tests/test_catalogue.py
```

## Licence

[GPL-3.0](LICENSE). Fonts and icons keep the licence of their authors, next to their files.
