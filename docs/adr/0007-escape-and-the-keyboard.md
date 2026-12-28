# 0007. Escape and the keyboard

- Status: Accepted. Written and tested on the mock client with K2.6; not seen in the game yet. What it does in a fight waits for the owner's eye
- Date: 2026-12-27

## Context

One press of Escape has to close one thing, the topmost, also in a fight and with several addons open, each with its own copy of the kit. A key the kit does not use has to reach the game. Today three addons of five close
the dialog and the window under it at once ([comparison](../comparison.md#defects-of-today), 5), and one calls a forbidden function when a fight starts with a menu open.

The client gives two ways, and neither is enough alone:

- **A frame that hears the keyboard** chooses key by key what goes on to the game, with `SetPropagateKeyboardInput`. In a fight that function is refused on every frame, so the choice cannot be made.
- **The list `UISpecialFrames`**: at Escape the game hides every shown frame named there. It works in a fight, but it hides them all at once, and the windows of the game with them.

What is protected. *Blizzard's documentation* is `Blizzard_APIDocumentationGenerated` in its code, 1.60.1 build 71619; the ids are those of [the facts](../client-facts.md), with their sources:

| Function used | In a fight | Source |
|---|---|---|
| `SetPropagateKeyboardInput` | refused on every frame. Never called then | K4: seen; `HasRestrictions` |
| `EnableKeyboard` | refused only on a protected frame; those of this service are plain | K7: seen; `IsProtectedFunction` |
| `Show`, `Hide`, `SetShown`, `SetAllPoints`, `SetFrameStrata`, `SetFrameLevel` | the same | K3, K5; `IsProtectedFunction` |
| `HookScript`, `SetScript`, `IsVisible`, `IsShown`, `IsEnabled`, `IsMultiLine`, `GetFrameStrata`, `GetFrameLevel`, `IsKeyboardEnabled` | free | Blizzard's documentation does not mark them |
| `SetFocus`, `ClearFocus`, `HasFocus` of an edit box | free: refused only on a box that forbids it | Blizzard's documentation, `ChecksForbiddenAspects` |
| `IsShiftKeyDown`, `IsControlKeyDown`, `IsAltKeyDown` | free | Blizzard's documentation does not mark them |
| `CreateFrame` of a plain frame, `InCombatLockdown`, `C_Timer.After`, `GetTime` | free | not in that documentation as protected; the addons use them in fights today |
| a name added to `UISpecialFrames` | free: the game reads the list with `securecall`, because it may hold what addons wrote | Blizzard code, `UIParentPanelManager.lua` |

## Decision

1. **Whoever opens something says so**, and gives the function that closes it: `Keys.Opened(frame, close)`. The last opened is the topmost, whatever its strata. What is hidden leaves the list by itself.
2. **Out of a fight one frame hears the keys** (*the ear*), only while something is open or a control has the focus. It keeps the keys the kit uses and passes every other one. The windows of the game stay open.
3. **In a fight a stand-in is in the list of the game.** It is one frame for each addon, it shows nothing, and no window of the kit is ever in that list. The game hides it, the kit closes its topmost thing, and at the next frame the
   stand-in is back if something is still open. The ear does not listen. The change is made in `PLAYER_REGEN_DISABLED`, when nothing is forbidden yet, and back in `PLAYER_REGEN_ENABLED`.
4. **The copies find each other in the list of the game**, by the end of the name of the stand-in: `<prefix>KitEscape`. On it each copy writes four numbers: `kitLast`, `kitTop`, `kitKeys`, `kitPressed`. What opens takes the
   highest `kitLast` and one more, so the order is one for all. Only the copy with the highest `kitTop` answers Escape. **The name and the numbers never change**: two addons may hold two versions of the kit. K3.7 added the set of the
   open windows, `kitWindows` ([ADR 0008](0008-where-a-window-is.md), point 10), and `false` in place of the function that closes, for what leaves Escape to what is under it (point 12): `kitTop` is the topmost that Escape closes.
5. **A field that is edited comes first**, because the client gives it the keys: Escape leaves it. A fight does not take the focus from it, as with the chat: the rest of a word would become spells.
6. **A control that is not a field has the focus only while the player uses the keyboard for the form.** A press of the mouse, a key that goes to the game or a fight takes it away: Tab chooses a target again and Space jumps.
7. **Nothing holds a frame**: the functions given receive the frame and must not be made around it.

### What is different in a fight

The least bad behaviour, for the owner to see:

- Escape closes **one thing of the kit, and with it the windows and the bags of the game** and those of other addons, because the game walks its whole list. Out of a fight only ours closes.
- While the player casts, **the first Escape stops the cast** and closes nothing. The game does that before it looks at the windows.
- When the game closes its windows by itself (the character is feared, a window that takes the centre of the screen is opened), **one thing of ours closes too**: a hidden stand-in does not say why it was hidden.
- **Tab goes only from field to field**, and Enter confirms only from a field. Buttons, boxes and menus need the mouse: their keys could not be kept from the game.

## Alternatives considered

- **Only the list, always.** One way in place of two, but out of a fight every Escape would also close the bags and the windows of the game, and Tab on a button needs the ear anyway.
- **Taking the other names out of the list while something is above** (Accord today). It works inside one addon. Between two copies each would have to change the names of the other, and an error in the middle would leave a window that Escape never closes.
- **Closing menus and dialogs when a fight starts** (Unspoken today). Nothing forbids it, but it loses what the player was doing. A component may still do it.
- **`RegisterGameMenuEscHandler`**, new in the client: a function that says "I closed something" and stops the rest, in a fight too. It would be the best way. But the functions of the game are in the same table, and what an addon writes
  there taints what is read after it: stopping a cast and clearing the target could be refused. This is our reading of the code, nobody tried it. To look at again if Blizzard opens it to addons.
- **`SetOverrideBinding`** on Escape: refused in a fight, and it hides the key from the game also when we have nothing to close.
- **One shared global** for the copies: against the rule of the repository, and the list of the game is already shared.

## Consequences

- A menu, a dialog and a window call `Keys.Opened` when they are shown. One that fades calls `Keys.Closed` when it begins to go away.
- No component and no addon that uses the kit puts a window in `UISpecialFrames`: it would close together with the topmost.
- Beside an addon that does not have the kit yet, in a fight one press still closes a window of each.
- Not seen in the game: the order in which two frames hear a key, a key held down, and the stand-in in a real fight. Lines 28, 39 and 40 of [the checks](../client-facts.md#checks-for-the-game) ask part of it, and the gallery (K2.7) shows the rest.
