# Project decisions (ADRs)

The decisions that shape the kit, one per file: **context**, **decision**, **consequences**. A decision that changes is not rewritten: a new one
replaces it, and the old one says so.

| No. | Decision | Status |
|---|---|---|
| [0001](0001-how-the-kit-reaches-an-addon.md) | How the kit reaches an addon | accepted (point 6 amended by 0002); `Kit.xml` is there since K2.3; the five addons have the kit since 2027-01-01 and do not load it yet; point 16 (a family in a folder of its own) added with K3.36, *proposed* |
| [0002](0002-one-look-for-the-whole-family.md) | One look for the whole family | accepted; point 11 (the look on any frame) added on 2026-12-29, proved in the game the same day with one character (K3.17) |
| [0003](0003-how-a-component-is-described.md) | How a component is described | accepted; point 11 (the names) approved on 2026-12-28, points 12 to 15 decided with the code of K3.1, point 16 (the names of Bootstrap) approved on 2026-12-28 |
| [0004](0004-the-rules-of-the-look.md) | The rules of the look | accepted; the page of K2.2 is approved |
| [0005](0005-how-strict-the-mock-client-is.md) | How strict the mock client is | accepted |
| [0006](0006-how-the-code-is-built.md) | How the code is built: layers, classes, patterns | accepted; used by K2.3, K3.1, K3.3 and K3.5 and those after, with what each taught |
| [0007](0007-escape-and-the-keyboard.md) | Escape and the keyboard | accepted; not seen in the game yet |
| [0008](0008-where-a-window-is.md) | Where a window is, what is over what, and a fight | accepted; not seen in the game yet |

Why the kit exists, apart from the library: [ADR 0003 of azeroth-lib](https://github.com/Finland6738/azeroth-lib/blob/main/docs/adr/0003-one-library-for-everybody-one-kit-for-the-owners-addons.md).
