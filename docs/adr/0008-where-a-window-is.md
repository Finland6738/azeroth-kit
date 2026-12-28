# 0008. Where a window is, what is over what, and a fight

- Status: Accepted. Written and tested on the mock client with K3.7; not seen in the game yet
- Date: 2026-12-28

*Names since K3.12 ([the table](../components.md)): `Disclosure` is `Accordion`. The text below keeps the names of its day.*

## Context

The five addons keep the place of a window in five ways ([comparison](../comparison/motion-and-windows.md)): from a corner, from the middle, with the anchor the client left, in the units of the window or of the screen. A window
kept on a large screen may open outside a small one, a change of scale moves it, and a small screen seen once can spoil the place for good. Two windows of two addons lie one through the other, and what the client forbids in a
fight was found one error at a time.

## Decision

### Place, size and scale

1. **What the player chose and what is shown are two things.** `window.<id>` holds the first and changes only when the player ends a move or a pull. The second is worked out from it each time: a screen where the window does not
   fit changes only what is shown, and a larger screen gives everything back.
2. **The place is the middle of the window from the middle of the screen, in the units of `UIParent`; the size is in the units of the window.** So a window in the middle stays there on every screen and at every scale. The
   anchor of the client is never read: what point it has after a move is the client's choice, and only partly known (fact G8).
3. **It is never out of the screen**, not even in part: while it is moved, pulled, opened, and after a change of scale, of resolution or of its limits.
4. **When its smallest size does not fit, its scale goes down**, only as far as needed, from the one the player chose. A window that cannot be used is worse than one that is small.
5. **Only what the player changed is written**, each measure by itself: a window moved sideways on a small screen keeps the height, and the size, it had on the large one. A size the player never pulled is not written, so a new
   version of the addon can change it.
6. **Nothing is written during a move.** One that is broken off (the window is hidden, released or locked, the screen changes, a fight with something protected in it) puts the window back and writes nothing.
7. **The kit moves the window itself**, with the pointer, and does not use `StartMoving` and `StartSizing`: the limits, the scale and the end of the move are then in one place.

### What is over what

8. **Every open window has 400 levels of its own in one strata, `HIGH`**: 100 for what is in it, the rest for the dialogs, the panels and the messages on it. A window that is brought over another covers its dialogs too. The first
   begins at 500: under it are the ordinary frames of that strata, with what is in them.
9. **A press on a window, or on what is open on it, brings it over the others.** The press is heard (`GLOBAL_MOUSE_DOWN`), never taken. Escape follows the same order: `Keys.Front`.
10. **The windows of all the addons are one pile.** Each copy of the kit keeps the set of its open windows, `kitWindows`, on the stand-in of [ADR 0007](0007-escape-and-the-keyboard.md). As the numbers there, the name never
    changes; a copy without it is one without windows.
11. **A dialog, a side panel and a message are given the window, not its content.** The content is cut at the edge of the window; what lies on the window is its child and covers the title bar too. For what lies on the page for a
    while there is `Above()`, over the content.
12. **Without a veil, what cannot be closed leaves Escape to what is under it.** `Keys.Opened(frame, false)` says that something is open and Escape is not for it.

### A fight

13. **An ordinary window does everything in a fight.** The client forbids to move, size, show, hide and change the level only of a frame that is protected, that holds one, or that one is anchored to (facts K3, K8).
14. **For a protected one the kit asks first and waits**: `Client.Locked(frame)` says that the client would refuse, `Client.AfterFight(owner, fn)` does it once when the fight ends. So Open, Close, the cross, Escape, a release, a
    new size and a change of screen are done then, each once, as they stand at that moment. Its words change at once.
15. **A move is broken off at `PLAYER_REGEN_DISABLED`**, the last moment at which the window can be put back.
16. **`Show` and `Hide` of the client stay as they are.** The kit does not replace methods of a frame ([ADR 0006](0006-how-the-code-is-built.md)), so a window has `Open`, `Close` and `IsOpen`.

## Alternatives considered

- **`SetClampedToScreen`.** It keeps the frame inside, but what is shown and what is kept become one, and a small screen spoils the place.
- **`Raise` and `SetToplevel`.** They change the levels as the client likes; the levels of a dialog on a window under another could not be known.
- **A place as a part of the screen (30 % from the left).** It moves a window on every change of resolution, also when it would fit where it is.
- **To close a window with something protected before a fight.** Nobody asked for it, and it is what the player may need in it.

## Consequences

- An addon gives an `id` and the two functions of the settings, and writes no code for the place.
- The addons that keep a place today have another form of it: the step that moves each one decides whether to translate it or begin again from the middle.
- `Layout`, `ScrollArea` and `Window` wait when they hold something protected. The other components that place what is in them (Card, Disclosure, the dialogs) do not yet: nobody puts a secure button there today.
- Not seen in the game: which of the two events of the screen comes first. That the levels of the children follow (W20), and what `IsProtected` says of what holds a secure button (K8), was seen on 2026-12-28.
