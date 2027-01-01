# Mock

The mock client the tests run on, outside the game: Lua 5.1 and the widgets as WoW Forever has them, with a clock, a mouse and a keyboard that only the test
moves. It is never shipped.

A fact about the client enters with its source (a check in the game with its date, or the documentation) and a test: they are in [docs/client-facts.md](../docs/client-facts.md). The mock client is strict: what
the real client does not have is an error here too, and what nobody knows is refused ([ADR 0005](../docs/adr/0005-how-strict-the-mock-client-is.md)).

| File | What it imitates |
|---|---|
| `client.lua` | builds a client out of the parts below, in their order |
| `environment.lua` | the Lua of the client: what it lacks, what it adds; the error for a missing name; how a file is loaded |
| `bit.lua` | the `bit` library |
| `errors.lua` | the error handler, `securecall`, `hooksecurefunc`, `debugstack` |
| `secrets.lua` | secret values |
| `clock.lua` | time, dates and the loop of the frames |
| `timers.lua` | `C_Timer` |
| `client_methods.lua` | the names of the methods the client's widgets have, so that a missing one is an error and not `nil` |
| `objects.lua` | what every widget is made of: its type, its methods, its scripts and hooks |
| `layout.lua` | points, sizes, `OnSizeChanged`, the screen |
| `frames.lua` | `CreateFrame`, showing and hiding, strata and levels, events, `OnUpdate`, moving a window; `UIParent` and `Minimap` |
| `textures.lua` | textures, lines, masks, colours |
| `fonts.lua` | font objects, font strings, the measure of a text |
| `controls.lua` | button, check button, edit box, slider, status bar, scroll frame |
| `special.lua` | `SimpleHTML`, message frame, cooldown, `GameTooltip`, and a tooltip of your own |
| `animations.lua` | animations, moved by the clock |
| `input.lua` | the mouse and the keyboard of the test, `UISpecialFrames` |
| `combat.lua` | combat, secure buttons, the button of a unit, protected calls, and what the client itself may do in a fight |
| `units.lua` | the names of the units, with the surname of a player: `Mock.Name` |
| `domains.lua` | which names each [domain](#domains) gives, and the events it makes known |
| `tests.lua` | not the client: `describe`, `it` and the assertions |

**The widgets have what the five interfaces use, and no more.** A method that the client has and the mock client does not is an error that names it: add it here, with its source
and a test. A field the client does not have answers `nil`, as in the game. A test of an addon that needs one sooner adds it with `Mock.AddMethod` ([below](#a-test)): it answers
for itself, and the mock client stays strict for every other name.

Five getters are there for tests to ask: `IsClampedToScreen`, `NumLines`, `IsMouseEnabled`, `GetMinMaxValues` and `GetTextureSliceMargins`. Where nobody knows what the client
answers, as on a widget that was never told, they refuse ([W21, W22, G18, I25, I26](../docs/client-facts.md)).

The functions of the game that are neither widgets nor in a domain are not here yet. The template `CommunitiesFrameTabTemplate` of the
game is not here: Accord makes a plain button when it is missing.

## Domains

A part that a test takes only when its code needs it, at the top of the file (or inside a `describe`, for that group):

```lua
Mock.Use("units", "guild")
```

| Domain | What it gives | Controls of the test |
|---|---|---|
| `units` | `UnitGUID`, `UnitClass`, `UnitHealth`, `UnitGetTotalAbsorbs`, `UnitIsBossMob`, `UnitGetIncomingHeals`, `UnitInRange`, `UnitDistanceSquared`, `UnitIsConnected`, `UnitCanAssist`, colour curves, threat and reaction, class colours | `Mock.Unit(token, fields)`, `Mock.ClassColor` |
| `group` | party and raid, roster, instance | `Mock.Group(members)`, `Mock.Instance(fields)` |
| `chat` | addon messages with their limits, chat lines, slash commands, the chat frame | `Mock.sent`, `Mock.said`, `Mock.ChatLockdown`, `Mock.Slash`, `Mock.links` |
| `guild` | `GetGuildInfo`, the roster, ranks, the guild's club | `Mock.Guild(fields)` |
| `items` | `C_Item`, loot, trade, merchant, the line of an item in the tooltip | `Mock.Item`, `Mock.Equip`, `Mock.Loot`, `Mock.Trade`, `Mock.merchant` |
| `spells` | `C_Spell`, auras and the container that draws them, casts and channels, the objects that count a time and what writes it on a text | `Mock.Spell`, `Mock.Auras`, `Mock.AurasSecret`, `Mock.AuraRows`, `Mock.AuraButtons`, `Mock.Cast`, `Mock.OnDuration` |
| `secure` | the client's two headers of a group and of its pets, `RegisterUnitWatch`, the frames of the units of the game | `Mock.GameFrames()`, `Mock.HeaderChanges()` |
| `encoding` | `C_EncodingUtil`: CBOR, compression, Base64 | none |
| `client` | `GetLocale`, `GetBuildInfo`, `GetFramerate`, which project the client is, a `/reload` | `Mock.Client(fields)`, `Mock.reloads` |
| `addons` | `C_AddOns`: which are there and loaded, their metadata, loading one on demand; the memory of an addon | `Mock.AddOn(name, fields)` |
| `screens` | the window of options (`Settings`, `SettingsPanel`), the box of the chat with a text, a film that runs, sounds | `Mock.categories`, `Mock.openedCategory`, `Mock.typed`, `Mock.sounds`, `Mock.SoundKit`, `Mock.Cinematic` |
| `player` | the zone and its map, rest, stealth, who is near, the queue of a battlefield, a name for a link | `Mock.Player(fields)`, `Mock.Map(id, fields)` |
| `progress` | the log of quests and the list of reputations | `Mock.QuestLog(rows)`, `Mock.Factions(rows)` |
| `restrictions` | what the client keeps from addons for a time: `C_RestrictedActions`, the combat log | `Mock.Restriction(name, on)`, `Mock.CombatLogRestricted` |

Each domain works without the others. What another one would say is read only if it was taken: without `guild` you are in no guild. Without its domain, a name raises and says
which to take. What the test did not give is an error, never a value made up. Each file says at its top what it gives, and the facts are in
[docs/client-facts.md](../docs/client-facts.md#the-domains). A domain holds what two addons or more use
([the count](../docs/mock-on-accord.md#what-only-one-addon-uses)).

## A test

A file `Tests/test_<name>.lua`, run by [`tools/run_tests.py`](../tools/README.md#run_testspy-the-tests). Each `it` gets a new client.

```lua
describe("the clock of the addon", function()
	it("calls back after two seconds", function()
		local ns = {}
		Mock.Load("ExampleAddon/Clock.lua", "ExampleAddon", ns)   -- the file as the client runs it
		local called = false
		ns.Later(2, function() called = true end)
		Mock.Advance(1.9)
		falsy(called)
		Mock.Advance(0.1)
		truthy(called)
	end)
end)
```

| To | Use |
|---|---|
| load a file of the repository, or read it | `Mock.Load(path, ...)`, `Mock.Read(path)` |
| load what a `.toc` or an XML names, in its order, with what it includes | `Mock.LoadList(path, ...)`; `Mock.List(folder)` gives the files under a folder |
| load a family of the kit after those it needs, but for what is loaded already | `Mock.LoadFamily(path, name, ns)` |
| do as in the game with a wrong use of the kit | `_G.KIT_TESTS = nil`: the mock client sets it, and with it the kit raises an error instead of writing one line in its report |
| let time pass | `Mock.Advance(seconds)`, `Mock.NextFrame()`, `Mock.Work(ms)` for work inside a frame, `Mock.SetServerTime(epoch)` |
| move the clock and run no timer | `Mock.StepClock(seconds)`: no frame goes by, so no `OnUpdate` and no animation either; what is due runs at the next frame |
| end the animations that play | `Mock.FinishAnimations()`: their `OnFinished`, the earliest first, then that of the group; one that is paused or repeats for ever is left, and what a script starts goes on |
| see who listens to an event | `Mock.Listeners(event)`: how many frames registered it, and then the frames; an event the mock client does not know is an error |
| add a method the mock client does not have | `Mock.AddMethod("Texture", "SetSVG", fn)`: every widget of the type and of those made of it, for the client of that test. A name the client does not have on that type, or one that is there already, is refused |
| make and read a secret | `Mock.Secret(value)`, `Mock.Reveal(secret)` |
| look at what happened | `Mock.errors` and `Mock.ClearErrors()`, `Mock.output` (the lines of `print`), `Mock.PendingTimers()` |
| allow a name to be missing, or take one away | `Mock.MayAsk("Name")`, `Mock.Remove("C_Timer.NewTicker")` |
| send a game event | `Mock.Fire(event, ...)`; `Mock.KnowEvent(name)` for one the mock client does not know |
| see what only the eye sees | `Mock.Look(widget)`: colours, textures, settings, the lines of a tooltip or of a message frame |
| use the mouse | `Mock.Click(widget, button)`, `Mock.Hover`, `Mock.Unhover`, `Mock.MouseDown`, `Mock.MouseUp`, `Mock.Drag(widget, dx, dy)`, `Mock.MoveMouse(x, y)`, `Mock.PressAt(x, y)` (who is there takes it), `Mock.Select(editBox, from, to)`, `Mock.CursorAgain(true)` (a scroll, and a size given to an edit box, are answered with its scripts), `Mock.Wheel(widget, delta)`, `Mock.Slide(slider, value)`, `Mock.Link(widget, link)` |
| use the keyboard | `Mock.Key("ESCAPE")`, `Mock.Type(text)`, `Mock.Modifiers({ shift = true })` |
| fight | `Mock.EnterCombat()`, `Mock.LeaveCombat()`; `Mock.AllowBlocked()` and `Mock.blocked` for a test that wants a protected call to be refused; `Mock.secured`: what the clicks on the button of a unit asked the client |
| change the screen or lose a file | `Mock.SetScreen(width, height, uiScale)`, `Mock.MissingFile(path)` |
| ask how large the corners of a texture cut in nine are drawn (G13) | `Mock.FileSize(path, width, height)` says how large the file is, then `Mock.Slice(texture)`: the width and the height of a corner, and the scale |

The assertions are listed at the top of `tests.lua`, and each part says at its top what it gives to the tests.

**An error with its place.** Lua forgets the line of `return f(x)`, because it leaves the function before the call. In a test that wants the line of an error, write `local _ = f(x)`.
