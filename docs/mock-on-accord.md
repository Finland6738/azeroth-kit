# Accord on the mock client of the kit

For [K4.2](roadmap/K4-addons.md), the adoption in Accord: what happens when Accord's tests run on the kit's mock client, and what the kit's
[domains](client-facts.md#the-domains) leave out. Measured on 2026-12-28, Accord at `ac158189`, on a copy outside the repositories. Accord was not changed.

## How it was run

- Accord's own harness, changed to build the kit's client, with every domain, in place of Accord's general mock (its core, clock, frames,
  timers and encoding). The rest of its `Tests/mock` stays, loaded after.
- A bridge written for this run, kept outside the kit: a name the kit has is answered by the kit, with the data of Accord's tests.
- The bridge is **kinder than the kit** in two places: a missing name answers nil, and a missing method of a widget does nothing. Without
  that, the first of them stops a test ([ADR 0005](adr/0005-how-strict-the-mock-client-is.md)).

## Results

61 of Accord's 275 test files: those of the domains, the general ones and some more.

| | Tests |
|---|---|
| run | 1,551 |
| pass | 1,339 |
| fail | 212, of which 141 in `test_locales.lua`, stopped before its end |
| left out as too slow | 3: two budgets of 50 simulated clients, one `Mock.Advance` of 31 days |

The other 214 files were not run: a file takes from seconds to ten minutes, and the computer was shared. **So the box of the roadmap stays
open.**

The 22 files with a failure pass on Accord's own mock (833 tests, the same three left out): every failure below comes with the move.

## The failures, by cause

| Cause | Tests | For K4.2 |
|---|---|---|
| `test_locales.lua`: most read inside Accord's mock of the widgets (`Mock.frames`); some load fonts another way | 141 | rewrite on `Mock.Look`; see the fonts again |
| the test reads inside Accord's mock of the widgets (`_texCoord`, `_moving`, `animGroups`, `ShowItemTooltip`), or `GetThickness`, which the kit does not have | 27 | rewrite on `Mock.Look`, or add the getter to the kit |
| layout: the kit places a frame from its anchors, as the client does; the test gives a size to an anchored frame, or expects the numbers of Accord's mock | 10 | anchor in the test as the client would |
| a control the kit does not have: a clock that moves without timers, a `/reload` that keeps the clock, a signed `bit` library. Judged from message and test, not each proved | 15 | change the test, or add the control to the kit |
| **Accord's mock answers otherwise, and the fact of the kit holds**: `OnHide` under a hidden parent (W4), a message over 255 bytes (H1), a damaged Base64 that raises (Y2) | 4 | see under the table |
| tests of Accord's mock on what one addon or none uses: channels, `EncodeHex`, the words of an error | 4 | stay with Accord's mock |
| nobody knows: `GetGuildInfo` without a guild gives nothing or one nil (M2) | 1 | one check in the game, if it matters |
| the test counts on what the client does not have: a realm name (V12), `math.randomseed` | 3 | change the test |
| the bridge did not pass a control on (`inGuild`, `secretGUIDs`) | 2 | none |
| **cause not found**: 2 of the guild notes between simulated clients, 2 of group listings between them, 1 budget of memory | 5 | look again after the adoption |

`Compat.Base64.Decode` of Accord gives its caller what the client gives. Accord's mock raises for a damaged text; the client gives a short
or empty one (Y2). No test of Accord sees what its callers then do with it.

## What the run corrected in the kit

- A chain of frames anchored by two points took twice as long for each frame: a window of Accord did not come to an end.
- An empty surname made names with a space at the end.
- `time()` and `date()` stopped when a test took `GetServerTime` away.
- Missing: a highlight texture of a button and `SetToFinalAlpha` (LibDBIcon, in four of the addons), a tooltip of one's own.

## What K4.2 must know

- A test takes its domains with `Mock.Use`.
- Accord's code and tests ask for names that may be missing (`bit.ror`, `C_BattleNet`): under the kit they ask with `rawget`, or Accord's
  mock gives them.
- What goes to the chat frame is not in `Mock.output`: `Mock.Look(DEFAULT_CHAT_FRAME).messages` has it.
- `GetGuildInfo` of a unit of another guild is asked by Accord only: its mock keeps that answer.
- A long `Mock.Advance` with windows open is slow: each step of 0.1 seconds places and updates the frames.

## What only one addon uses

The count of 2026-12-28: each name in the code (not the tests, not the libraries) of the six addons at `origin/main`. A name that two or more use is
in a domain. These are used by one only, so they stay in that addon's own mock. A Accord, T Threatwarden, U Unspoken, F FDCP, P Prestige, C one that is not public.

| Domain | Whose, and what |
|---|---|
| units | A: `Ambiguate`, `GetPlayerInfoByGUID`, `UnitInVehicle`, `UnitXPMax`. T: most of the functions of what may be hidden (`C_Secrets.ShouldUnit*`, aura slots, `UnitCastingDuration`, more on threat). U: `UnitSex`, `UnitCreatureFamily`, `UnitIsFeignDeath`, `UnitIsQuestBoss` |
| group | A: `C_PartyInfo` (invite, convert, subgroups), `RequestRaidInfo`. F: loot method, raid difficulty. P: `UnitInParty`. T: `GetRaidTargetIndex` |
| chat | A: chat filters, channels, `ERR_CHAT_*`, Battle.net, `IsAddonMessagePrefixRegistered`, `SendAddonMessageLogged`. C: `LoggingChat`. U: `PerformEmote` |
| guild | A: the bank of the guild, the message of the day, invite, promote and the like, about 36 names; `GetGuildInfo` of a unit of another guild. F: `GetGuildRankOrder`, `InGuildParty` |
| items | A: auction house, bags, names of item classes, bank, `GetItemNameByID`, `GetItemIconByID`. C: merchant, the text of items; `LOOT_ITEM_CREATED_SELF`. F: statistics of items, loot master. T: `IsItemInRange` |
| spells | T: spell book, cooldowns, ranges. A: `GetSpellLink`, `RequestLoadSpellData`, `GetSpellCooldown`, `SPELL_DATA_LOAD_RESULT` |
| tooltip | only A sets a spell or reads a unit or an item from a tooltip |
| encoding | `EncodeHex`, the JSON functions and `Enum.Base64Variant`: used by none |

**Added later** by [K1.10](roadmap/K1-tools.md#k110--the-names-the-first-addons-need), counted again on 2027-01-01 on Threatwarden `23db01c`,
Accord `e98bef09` and Unspoken `b4aeb4c`: the names that two or three of them use are in the domains `client`, `addons`, `screens`, `player`,
`progress` and `restrictions`. Of what was listed here, these are used by one of the three only and stay in its mock: `GetMoney`, `C_Calendar`,
`C_TradeSkillUI`, `C_InstanceEncounter` (Accord), every function of `C_DateAndTime` (Accord and Unspoken use different ones), the place of a unit on
the map, the names of a sub-zone and the event `ZONE_CHANGED` (Unspoken). `LibStub` is a library, not part of the client.
