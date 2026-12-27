# Facts about the client

What the mock client ([Mock/](../Mock/README.md)) answers, and why. A wrong fact here spoils the tests of every addon, so each one has a source, says how sure it
is, and has a test with its id in the name ([Tests/](../Tests/README.md)). How strict the mock client is, and how to ask it for something that may be missing, is in
[ADR 0005](adr/0005-how-strict-the-mock-client-is.md). Written for step K1.3 on 2026-12-27.

**How sure**, the first word of the last column:

- **seen**: somebody saw it in WoW Forever, on the date of the source.
- **read**: it is in a source below, and nobody of us tried it.
- **guessed**: no source says it. The guess is ours, and is written with its reason.
- **unknown**: we did not even guess. The mock client raises an error that says so.
- **chosen**: not a fact of the client, but a choice that makes a test give the same result on every computer.

What is guessed or unknown is in the [checks for the game](#checks-for-the-game), a few minutes in all.

## The copies

Each answer was measured by running the mock client of each repository, at `origin/main` of 2026-12-27.

| Letter | Repository | Commit |
|---|---|---|
| A | azeroth-accord | `fc18c658` |
| T | azeroth-threatwarden | `8ca9611` |
| U | azeroth-unspoken | `0165bc2` |
| P | azeroth-prestige | `c4abfe6` |
| F | finland-dragon-credit-points | `f0f5e93` |
| L | azeroth-lib | `e250a3f` |

A, T, P and F come from one ancestor, so four equal answers among them are one witness and not four.

## The sources

- **lib M1**, **lib M2**: the checks of azeroth-lib in the game, 2026-12-27, WoW Forever 1.60.1 build 71619, one client:
  [M1](https://github.com/Finland6738/azeroth-lib/blob/main/docs/checklists/M1.md), [M2](https://github.com/Finland6738/azeroth-lib/blob/main/docs/checklists/M2.md), and its ADRs
  [0006](https://github.com/Finland6738/azeroth-lib/blob/main/docs/adr/0006-safe-calls-with-a-state.md) (secrets) and 0008 (the text of an error).
- **the changelogs and the issues** of Accord and Prestige, where a player's report or a check in the game is written down.
- **list**: the functions and the `C_` tables an addon found in the running client, 1.60.1 build 70170, 2026-10-01. It holds no other table, so it says nothing on `os` or `debug`.
- **Blizzard code**: the interface of the game, 1.60.1 build 71619, in the public copy [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever), branch `forever`.
- **wiki**: [warcraft.wiki.gg](https://warcraft.wiki.gg/wiki/Lua_functions), which is mostly about retail: true there, likely here.

## The Lua of the client

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| E1 | `load`, `loadfile`, `dofile`, `module`, `io` and `os` are not there | A T P F have an `os` with `time`, `date`, `clock`; U L have all | absent | list for the first four; wiki for `io`, `os` | read |
| E2 | `tCount` is not there | A P F have it | absent | list | read |
| E3 | `math.randomseed` is not there | T U F L have it | absent | Accord v0.11.0 did not start because of it (its changelog) | seen |
| E4 | `xpcall` gives its other arguments to the function | U: no; the others: yes | yes | lib M1, 3 of 3 | seen |
| E5 | `%d` with a number over 32 bits raises | P raises; the others write `-2147483648` | raises | Prestige's changelog, 2026-11-29. That `%i` does the same is our guess | seen |
| E6 | the short names `sin`, `cos`, `atan2`… are in degrees; those of `math` in radians | no copy has them | degrees | Blizzard code, `Compat.lua`; wiki | read |
| E7 | `CopyTable` gives a table without the metatable; a second argument keeps the inner tables; a table that holds itself never ends | A T P F keep the metatable and follow cycles | as the fact | Blizzard code, `TableUtil.lua` | read |
| E8 | an error names the file from the folder of the game, `Interface/AddOns/Addon/File.lua:12:`, and a long name is cut at its beginning | each copy has a name of its own, without that folder | as the fact | lib ADR 0008; Accord's issues 552, 571 and 799 | seen |
| E9 | `string.gfind` and `table.setn` raise and call themselves obsolete | `gfind` works in all six | raise | wiki | read |
| E10 | `debug`, `package`, `string.dump` and `math.mod` are not there | U L have the first two; all six the others | absent | none: the wiki's list does not name them | guessed |
| E11 | `strsplit` divides at each byte of its first argument, with a limit; `strtrim` takes the bytes to remove | U L have none | as the fact | wiki, its examples | read |
| E12 | `strjoin` with `nil`, a boolean or a table | A T P F write it as a text | refused | none | unknown |
| B1 | `bit` is the old BitLib: `band bor bxor bnot lshift rshift arshift mod`, and no `ror`, `rol`, `tobit`, `tohex`, `bswap` | A has the eight; P seven, without `mod`; F has LuaBitOp; T U L none | the eight | Prestige's changelog and Accord's SPEC-07, 2026-11-29 and 30; `mod` from Accord and the wiki | seen |
| B2 | its results go from 0 to 2^32 - 1 | F: signed, -2 for `bnot(1)` | unsigned | Prestige, 2026-11-29: `bxor(4294967295, 1)` is 4294967294 | seen |
| B3 | a number out of 32 bits, a fraction, a shift over 31, `mod` with a negative number | they wrap or cut, each in its way | refused | none | unknown |

## Errors

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| R1 | an error in what the client calls goes to the error handler, and the rest of the frame goes on | U L raise it in the test | as the fact | Blizzard code: its handler is set with `seterrorhandler`. That the other timers of the frame go on is our guess | read |
| R2 | `securecall` and `securecallfunction` give the error to the handler, and nothing to who called | A T P F let the error through; L gives back the handler's answer; U has none | as the fact | wiki | read |
| R3 | a function with a hook still gives every result, also a last `nil` | all lose the last `nil` (1 result of 3) | all the results | none: a lost `nil` would break the game's own code | guessed |
| R4 | an error in a hook goes to the handler, and who called does not see it | all raise it in who called | to the handler | none: the same rule as R2 | guessed |
| R5 | a line of `debugstack` is `[Interface/AddOns/Addon/File.lua]:12: in function <…:10>` | A T P F give the plain text of Lua; U L none | as the fact | lib ADR 0008. An older form, from the folder of the addon, is in Accord's issues | seen |
| R6 | `CallErrorHandler` gives the handler every argument, and gives back its answer | A T P F give the first only | as the fact | Blizzard code, `ErrorUtil.lua` | read |

## Secret values

A secret is a value the client lets an addon keep and show, but not read. The four copies that have them disagree the most here.

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| S1 | `type` answers the type of what the secret hides | A F U: `"table"`; T P: as the fact; L none | the real type | lib M2; Accord's issue 799 | seen |
| S2 | it can be kept, given to `pcall` and `select`, and be the text of an error | the same | the same | lib M2 | seen |
| S3 | a secret number or text can be joined and formatted, and the result is secret; a boolean and a table raise | all raise for each | as the fact | lib M2 | seen |
| S4 | arithmetic, `#`, a field and a call raise | A F U answer 0 to `#`; A F `nil` to a field | raise | lib M2 | seen |
| S5 | `== nil` works. Compared with a text, a secret text raises and the other three answer false | all: false | **false: the mock cannot raise**. Two secrets do raise | lib M2. That two secrets raise is from the wiki | seen |
| S6 | a secret boolean in a condition raises; the other types count as true | all: true | **true: the mock cannot raise** | lib M2 | seen |
| S7 | a secret as the key of a table raises | all keep it | **kept: the mock cannot raise** | lib M2 | seen |
| S8 | `issecrettable` and `canaccesstable` speak of the table itself, not of the secrets it holds | P: `issecrettable({ secret })` is true; T U: false; A F none | of the table | Blizzard's documentation in its code; seen only for a secret table | read |
| S9 | `tonumber` and `rawequal` of a secret, `secretwrap` of `nil` or of a function | plain Lua answers, as if nothing were wrong | refused | none | unknown |
| S10 | `tostring` of a secret works, and its answer is secret too | T raises | as the fact | lib M2 for the first half; that the answer is secret is our guess | guessed |
| S11 | `hasanysecretvalues`, `canaccessallvalues`, `canaccesssecrets`, `scrubsecretvalues`, `scrub` and `secretwrap` are there | only P has most of them | there | list; Blizzard's documentation in its code. `secretwrap` was seen | read |

**S5, S6 and S7 are holes of the mock client**, not only differences: plain Lua asks nobody in these cases. The first was a defect in a released addon. The rule for the code is
one: `issecretvalue` comes before a comparison, a condition and a key.

## Clock and timers

| Id | Fact | What the copies say | Here | Source | How sure |
|---|---|---|---|---|---|
| C1 | `GetTime` does not change inside a frame | U moves it to the moment of each timer | as the fact | lib M1 | seen |
| C2 | `debugprofilestop` moves inside a frame, in milliseconds since `debugprofilestart` | A T P F: still; U: the real clock; L none | moves with `Mock.Work` | lib M1; "since the start" is from the wiki | seen |
| C3 | `GetTimePreciseSec` moves inside a frame | A T P F: like `GetTime`; U L none | moves | none: its name | guessed |
| C4 | `time`, `date` and `GetServerTime` | U: a fixed moment, in the zone of the computer | one clock, and dates in UTC | in the client they are the computer's clock and the realm's | chosen |
| T1 | the handle of a timer is a userdata | A U: a table | userdata | lib M1; Prestige's changelog, 2026-11-29 | seen |
| T2 | the callback of `NewTimer` and `NewTicker` receives a handle of the same timer, which is not the same value; the one of `After` receives nothing | A T: a table; P F: the same value; U L: nothing | as the fact | wiki | read |
| T3 | a handle has `Cancel`, `IsCancelled` and `Invoke` | U L: `Cancel` only; the others: the first two | `Invoke` says that it is missing | wiki; `Cancel` seen | read |
| T4 | a negative delay raises | only L raises | raises, in the client's words | lib M1, for `After` and `NewTimer`. That `NewTicker` does the same is our guess: the message of `NewTimer` names it | seen |
| T5 | a delay of 0 runs at the next frame, never inside the call; so does one asked by a callback | U runs them all in one step | as the fact | lib M1 | seen |
| T6 | a ticker that fell behind runs at most once in a frame, and the lost passes do not come back | A T P F: 5 times in one frame; U 4 | once | lib M1: after 500 ms, one pass in the first two frames. "Lost" is what its count of 5 says | seen |
| T7 | the third argument of `NewTicker` is the number of passes | U ignores it; L has no `NewTicker` | as the fact; 0, a negative and a fraction are refused | Blizzard's documentation in its code | read |
| T8 | the callback must be a function | U L take `nil` | raises | wiki; Blizzard's documentation in its code | read |
| T9 | in one frame the earliest runs first, and for the same moment the one made first | L: the last made first | as the fact | none: what the most copies do | guessed |
| T10 | a ticker whose callback raises goes on | U L: the error leaves the loop | goes on | none: as R1 | guessed |
| T11 | after its last pass a timer says that it is cancelled | A T P F: yes; U L have no `IsCancelled` | yes | none | guessed |
| T12 | a ticker keeps its beat: the next pass is counted from when this one was due, not from when it ran | the same in those that have it | as the fact | none | guessed |

## Checks for the game

What only the game can tell. **One client, WoW Forever, one character, out of combat, nobody else: about 5 minutes.** They wait for a session in which the game is open
anyway; nothing in K1 stops for them. Disable the other addons, type `/console scriptErrors 1`, then paste the lines one by one: each one prints what is
asked, with the id of the fact. A picture of the chat is enough, without the name of the character. At the end, `/console scriptErrors 0` and `/reload`: line 4 may leave a ticker
running.

The third column is what the mock client answers today. A different answer is not a fault: it corrects the table, the mock client and the test, together.

| No. | Line | Expected |
|---|---|---|
| 1 | `/run local s="";for i=1,3 do C_Timer.After(.5,function()s=s..i end)end;C_Timer.After(1,function()print("T9",s)end)` | `T9 123` |
| 2 | `/run local n=0;local t=C_Timer.NewTicker(.2,function()n=n+1;if n==1 then error("wanted")end end,3);C_Timer.After(2,function()print("T10",n,"T11",t:IsCancelled())end)` | one error, `wanted` (R1); then `T10 3 T11 true` |
| 3 | `/run local n=0;local t=C_Timer.NewTicker(.1,function()n=n+1 end);C_Timer.After(10,function()t:Cancel()print("T12",n)end)` | `T12`, and 99 or 100. About 85 at 60 frames a second would mean that the beat is lost |
| 4 | `/run local n=0;local function f()n=n+1 end;print("T4",pcall(C_Timer.NewTicker,-1,f,1));print("T7",pcall(C_Timer.NewTicker,.2,f,0));C_Timer.After(2,function()print("T7",n)end)` | `T4 false` and a message. T7 is unknown: raises, 0 passes, or many |
| 5 | `/run local t;t=C_Timer.NewTimer(0,function(h)h.x=1;print("T2",type(h),h==t,t.x,"T3",type(t.Invoke))end);C_Timer.After(0,function(...)print("T2",select("#",...))end);print("T8",pcall(C_Timer.After,0))` | `T8 false` and a message; `T2 userdata false 1 T3 function`; `T2 0` |
| 6 | `/run KitT=function()return 1,nil,nil end;hooksecurefunc("KitT",function()error("wanted")end);print("R3",select("#",KitT()));print("R4",pcall(KitT));print("R2",select("#",securecallfunction(error,"wanted")))` | errors `wanted`; `R3 3`; `R4 true 1 nil nil`; `R2 0` |
| 7 | `/run print("E1",type(os),type(io),"E10",type(debug),type(package),type(string.dump),type(math.mod),"secure",issecure())` | `nil` six times. `issecure` is for K1.4: every copy answers true, and an addon should get false |
| 8 | `/run print("E6",sin(90),"E7",getmetatable(CopyTable(setmetatable({},{}))),"E9",pcall(string.gfind,"a","a"));print("E12",pcall(strjoin,",",1,nil,true))` | `E6 1 E7 nil E9 false` and a message. E12 is unknown |
| 9 | `/run for _,c in ipairs{"band(2^32+5,255)","band(-1,255)","band(1.5,3)","lshift(1,32)","mod(-3,2)"}do print("B3",c,pcall(loadstring("return bit."..c)))end;print("E5",pcall(format,"%i",2^31))` | `band(-1,255)` is 255; the others are unknown. `E5 false` and a message |
| 10 | `/run debugprofilestart()local a,b=GetTime(),GetTimePreciseSec();for i=1,3e6 do end;print("C1",GetTime()-a,"C3",GetTimePreciseSec()-b,"C2",debugprofilestop())` | `C1 0`; C3 more than 0; C2 the same time in milliseconds |
| 11 | `/run local s=secretwrap(7);print("S10",issecretvalue(tostring(s)));print("S9",pcall(tonumber,s));print("S9",pcall(rawequal,s,s));print("S9",pcall(secretwrap,nil))` | `S10 true`. S9 is unknown |
| 12 | `/run local s,t=secretwrap(7),{secretwrap(1)};print("S5",pcall(function()return s==t[1]end),pcall(function()return s==7 end));print("S8",issecrettable(t),canaccesstable(t),"S11",hasanysecretvalues(1,s),canaccessallvalues(s),canaccesssecrets())` | `S5 false`, for two secrets; then what a secret number against a number does, which nobody saw: the mock client answers `true false`. `S8 false true S11 true false false` |
| 13 | `/run print("order",pcall(format,"%2$s %1$s","a","b"))` | not in the table: plain Lua raises. `b a` would let a translation change the order of its words |
| 14 | `/run local f,s=CreateFrame("Frame"),"";C_Timer.After(0,function()s=s.."T"end);f:SetScript("OnUpdate",function()s=s.."U";if #s>3 then f:Hide()print("frame",s)end end)` | for K1.4: the mock client runs the timers (T) before `OnUpdate` (U) |

## Seen already, for the next steps

Not in the core, and written here so that K1.4 and K1.9 do not look for them again. From lib M1, where nothing else is said.

- `InCombatLockdown` is a global and is not in `C_RestrictedActions`, where Prestige's mock client puts it. It is still false while `PLAYER_REGEN_DISABLED` is delivered,
  true at the next frame, and off during `PLAYER_REGEN_ENABLED`.
- `RegisterEvent` answers true, and raises for an event that does not exist.
- An addon message over 255 bytes of text is cut to 255 and answered 0, which means success. The prefix is not counted.
- A protected call refused in combat raises nothing. `ADDON_ACTION_BLOCKED` comes inside the call (ADR 0006 of azeroth-lib).
