# 0005. How strict the mock client is

- Status: Accepted
- Date: 2026-12-27

## Context

The addons test their code outside the game, each on its own imitation of the client. These imitations disagree on most of the 48 facts measured ([the table](../client-facts.md)), and many of the
wrong answers are kind ones: a missing function answers `nil`, or works although the client does not have it. The tests pass and the addon breaks in the game. It happened: a released version of Accord
did not start because the client has no `math.randomseed`, and Prestige met a timer's handle that is not a table.

An imitation is also silent about what it does not know. A guess, once written in it, looks like a fact to whoever reads the tests.

## Decision

1. **A name that is not there is an error**, with the file and the line that read it, and not `nil`. It holds for a global and for a member of a table of the client (`string`, `math`, `bit`, `C_Timer`). The
   message says which of three cases it is: the client does not have it; the client has it and the mock client does not yet; or nobody set it, so it is a wrong name.
2. **Code that asks first is not punished.** `_G.Name` and `rawget(table, "name")` answer `nil`, as in the game. That is how an addon asks for something that may be missing. For other files
   (a library, a saved variable at the first start) the test says it: `Mock.MayAsk("Name")`. `Mock.Remove("C_Timer.NewTicker")` makes a client without something it has.
3. **What nobody knows is refused, not invented.** Where we know that the client can do something but not what it answers, the mock client raises and names the fact. Where a refusal would stop useful tests, it
   guesses, and the table says that it is a guess.
4. **Each fact has an id, a source, a word on how sure it is and a test** with the id in its name. The words are *seen*, *read*, *guessed*, *unknown* and *chosen*. A test keeps page and tests together, and
   wants a short check for the game for whatever is guessed or unknown.
5. **What the mock client cannot do is written in capitals in the name of its test.** Plain Lua asks nobody when a secret is compared with a text, tested as a condition or used as a key.
6. **An error the client would show is a failure of the test**, even when the test did not look for it. A test that wants one reads `Mock.errors` and calls `Mock.ClearErrors()`.
7. **A new client for each test, a new process for each file**, and for each class of a long one in Python. Nothing a test leaves behind can help or break another one.
8. **A domain is there only for who takes it** (added with K1.9, 2026-12-28): `Mock.Use("guild")` at the top of a test file, or of a `describe`, gives it to every new client of
   those tests. Without it, reading one of its names says which domain to take. A file then loads only what its code needs, and each domain works without the others.

## Alternatives considered

- **Every domain in every client**, as the copies do. Simpler for a test, but the cost is paid by every test, and a test of a button can lean on a guild that nobody set up.
- **The domains named in the `[tests]` part of `kit.toml`.** One list for a whole addon; a file that needs nothing still gets them all. It can be added later, on top of `Mock.Use`.

- **To answer `nil` for a missing name, as the game does.** It is closer to the client. But `Mispelled.Field` and a function the client does not have are what these tests are for, and `nil` shows them later, in another
  place, or never. In the game a wrong name is a defect too.
- **To accept every name with a function that does nothing.** The tests of a whole addon start at once, and prove little.
- **A list of all the globals of the game**, from the running client. It would tell a wrong name from a missing one for every name. It is large, it changes with each build, and it belongs to the check of
  the addon's globals (K1.6).

## Consequences

- An addon that moves to this mock client will see tests fail where nothing was wrong before. Each one is a wrong fact here or a defect there (K1.9).
- Optional things have to be asked for with `_G.Name`. The code of the kit does so from the start.
- The frames (K1.4) and the domains (K1.9, point 8) follow the same rules: an unknown method is an error, and their facts enter the same table.
- A fact changes in three places at once: the table, the mock client and its test.
- The holes of point 5 stay. A check of the source that finds a comparison without `issecretvalue` before it would need to know which values may be secret; nobody has tried.
