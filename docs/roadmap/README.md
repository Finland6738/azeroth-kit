# Development roadmap

One file for each milestone. A step is one session, one branch and one pull request. The rules of every step are in [ROADMAP.md](../../ROADMAP.md).

| Milestone | File | Goal | Steps | State |
|---|---|---|---|---|
| **K1** | [K1-tools.md](K1-tools.md) | tools and mock client | 16 + R | released in `v1.0.0`, K1.11 in `v1.1.0`, K1.12 to K1.16 open; some answers of the game are missing |
| **K2** | [K2-look.md](K2-look.md) | rules of the look, page to approve, themes, media, motion, keys, bars | 8 + R | released in `v1.0.0` |
| **K3** | [K3-widgets.md](K3-widgets.md) | the 55 components of the first version | 37 + R | released in `v1.0.0`, K3.34 to K3.36 in `v1.1.0`, K3.37 in `v1.2.0`; [not all seen in the game](../not-seen-in-the-game.md) |
| **K4** | [K4-addons.md](K4-addons.md) | the gate, then the addons | 6 + R | the next |
| **K5** | [K5-more.md](K5-more.md) | three extra themes and the next components | 3 + R | for the future |

```mermaid
flowchart LR
  K11[K1.1 Foundations] --> K12[K1.2 Entry point] --> K15[K1.5–K1.8 Checks, package, workflows]
  K11 --> K13[K1.3–K1.4 Mock client] --> K23[K2.3–K2.7 Theme, media, motion, keys]
  K11 --> K21[K2.1 Rules of the look] --> K22{{K2.2 Page: the owner approves}} --> K23
  K23 --> K3[K3 Widgets] --> G{{K4.1 Gate: the owner approves}}
  K15 --> G --> A[K4 The addons] --> M[K5 More themes and components]
```

## Where the numbers come from

These milestones were first written in `azeroth-lib`. Here the steps are smaller, and the adoption in the addons, which was a step of each
milestone, comes after all of them.

| In `azeroth-lib` | Here |
|---|---|
| K1.1 The repository | K1.1 |
| K1.2 The simple tools | K1.2 and K1.5 |
| K1.3 The workflows | K1.7 |
| K1.4 The mock client | K1.3 and K1.4; the files of a domain (guild, group, chat) in K1.9 |
| K1.5 The larger checks | K1.6 |
| K1.6 Adoption | the proof is K1.8, the addons are K4 |
| K2.1 Specification | K2.1 and K2.2 |
| K2.2 Theme, media and motion | K2.3, K2.4 and K2.5 |
| K2.3 Escape and the keyboard | K2.6 |
| K2.4 The pilot: Prestige | the proof is K2.7, the addons are K4 |
| K3.1 The common widgets | K3.1 to K3.6 |
| K3.2 The window | K3.7 |
| K3.3 Tables and the rest | K3.8 and K3.9 |
| K3.4 Adoption | the proof is K3.10, the addons are K4 |
