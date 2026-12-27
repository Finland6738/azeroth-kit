# Mock

The mock client the tests run on, outside the game: Lua 5.1 as WoW Forever has it, with a clock that only the test moves. It is never shipped.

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
| `tests.lua` | not the client: `describe`, `it` and the assertions |

There are no frames yet: they are step K1.4 and enter in the list of `client.lua`; their `OnUpdate` runs from `Mock.OnFrame`.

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
| load a file of the repository | `Mock.Load(path, ...)` |
| let time pass | `Mock.Advance(seconds)`, `Mock.NextFrame()`, `Mock.Work(ms)` for work inside a frame, `Mock.SetServerTime(epoch)` |
| make and read a secret | `Mock.Secret(value)`, `Mock.Reveal(secret)` |
| look at what happened | `Mock.errors` and `Mock.ClearErrors()`, `Mock.output` (the lines of `print`), `Mock.PendingTimers()` |
| allow a name to be missing, or take one away | `Mock.MayAsk("Name")`, `Mock.Remove("C_Timer.NewTicker")` |

The assertions are listed at the top of `tests.lua`, and each part says at its top what it gives to the tests.

**An error with its place.** Lua forgets the line of `return f(x)`, because it leaves the function before the call. In a test that wants the line of an error, write `local _ = f(x)`.
