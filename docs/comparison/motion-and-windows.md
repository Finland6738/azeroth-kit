# Motion, keyboard, windows, menus, lists: the five copies

> Evidence for the [comparison](../comparison.md), read on 2026-12-27 at the commits named there. `accord/`, `tw/`, `un/`, `pr/` and `fdcp/` stand for the
> repositories of Accord, Threatwarden, Unspoken, Prestige and FDCP. The code was read, not run in the game: what is marked as inferred is a likely
> effect, not something seen. The questions for the owner are gathered in the comparison.

Read-only, from the `origin/main` copies. No test was run, nothing was tried in game.

Short names:
A = `accord/AzerothAccord`, T = `tw/AzerothThreatwarden`, U = `un/AzerothUnspoken`,
P = `pr/AzerothPrestige`, F = `fdcp/FinlandDragonCreditPoints`.

Marks: **[R]** verified by reading the code. **[I]** inferred (usually the effect in game). **[NC]** not checked.

## 1. Summary table

| Piece | Start from | Bring in from others | Wanted differences |
|---|---|---|---|
| Motion | A | U: Rise without moving anchors, hidden-region and timer safety, PopIn, full Stop. T: Tween/Ease. P/A: Stop | where the "animations" setting comes from |
| Esc / keyboard | U (CatchKeys) + A (HoldEscape) | A: DefaultButton/FormKeys, dialog wheel block. T: ring focus (FeaturesPage) | which frames Esc never closes |
| Main window | U MainWindow | A: popped-in host, move listeners, page menu width, resize grip bounds | sizes, title buttons, rail or tabs |
| Small windows | U W.Window (but with the custom drag) | T: per-layout size, lock, auto height (compact only) | T compact |
| Menu | A (look) | U: scroll, keys, filter, flip, close with anchor. T: disabled + tip, secret-safe names | T row 22, A icons/script |
| Select | U (built on Menu) | A: ListPick, type-ahead, silent keeps menu open | hints |
| Tooltip | A | T: Note/State/Append helpers, tokens, maxLines. U: idempotent attach | default anchor |
| Scroll bar / area | U (ScrollBar, ScrollArea, TextArea) | A: thumb grab options | none found |
| Data table | A | U: keep scroll place, hidden/natural columns. A: cut the addon calls out | tableSort key, row height |
| Sheet / SortMenu | A | U: wrapping lines, buttons per line, kinds | line kinds |
| Side sheet | A | none | name, padding |
| Snackbar | U | none | none |
| Copy box | A CopyBox | T CopyArea: read-only text of another script. U: scrolling read-only TextArea | titles |
| Chips | A | U: check style (A has it), nothing else | role colours |
| Form / Grid | U (only copy) | none | numbers in W.GRID / W.FORM |
| LineChart | A (only copy) | none | none |

## 2. Pieces

### 2.1 Motion
Same base API in all five: `On, Fade(region,to,duration,done), FadeIn, FadeOut, Rise(frame,rise,duration), Rotate, Slide(region,dx,dy,duration,place), Press`; FAST .12, BASE .2, SLOW .32 [R].

| Extra | A | T | U | P | F |
|---|---|---|---|---|---|
| Stop | slide only (A/UI/Motion.lua:149) | no | all groups (U/UI/Motion.lua:166) | slide only (P/UI/Motion.lua:149) | no |
| Pulse | yes (:212) | no | yes (:249) | yes (:212) | yes (:205) |
| PopIn | no | no | yes (:138) | no | no |
| Tween/Ease | no | yes (T/UI/Motion.lua:213,225) | no | no | no |

- **Panel drifts when it rises twice.** A/UI/Motion.lua:91 reads `GetPoint(1)` before :94 stops the running rise and restores the anchor; :110 then stores the lowered point as home. Same code at T/UI/Motion.lua:92-95, P:91-94, F:90-93 [R]. A second `Rise` within 320 ms leaves the card 16 points lower for good, and it adds up [I]. The same happens if the frame hides mid-way (OnFinished may not run) [I].
  Callers: A/UI/Widgets/Core.lua:1314, T:478 (only with veil), P:934, F/UI/Widgets.lua:437. U/UI/Motion.lua:112-132 never moves anchors (two translations), so it is immune [R].
- **Hidden frames.** U does the final state first and skips animation on hidden or unsupported regions (U/UI/Motion.lua:27-45, :56) and has a timer fallback for Fade `done` (:78) [R]. A relies on OnFinished (A/UI/Motion.lua:52-60) [R]; a FadeOut under a hidden parent may never hide the frame [I].
- **Slide has two meanings.** A:154-177: draws from the old place and calls `place(dx,dy)` at the end. U:201-214: calls `place()` at once, then draws the way. The kit must pick one; callers differ (A/UI/Widgets/Core.lua:738, U/UI/Widgets/Controls.lua:445, :740) [R].
- **FadeOut** restores the old alpha in A (A/UI/Motion.lua:76-82), alpha 1 in U [R].
- **Tab indicator jumps** (fix cc68d5b7): present in A (A/UI/Widgets/Core.lua:734-741) and P (P/UI/Widgets/Core.lua:522-529). Missing in T: no layout or "already sliding" guard (T/UI/Widgets/Core.lua:215-219) [R]. F does not slide the indicator (F/UI/Widgets.lua:170), so not affected [R].

### 2.2 Escape and keyboard

| | A | T | U | P | F |
|---|---|---|---|---|---|
| Register Esc | Widgets.CloseOnEscape (A/UI/Widgets/Core.lua:29-36) | Compat.CloseOnEscape (T/Core/Compat.lua:1043) | W.CloseOnEscape (U/UI/Widgets.lua:779) | local closeOnEscape (P/UI/Widgets/Core.lua:24-30) | inline inserts (F/UI/Widgets.lua:430, :646; MainWindow.lua:177) |
| One Esc, one layer | HoldEscape (Core.lua:44-78) | no | only out of combat, per frame | no | no |
| Keys on a frame | Select popup, table paging | ReplayWindow, FeaturesPage | CatchKeys / EscapeKey (Widgets.lua:800-845) | celebration player only | none |
| Form keys | Tab, Shift+Tab, Enter default (Core.lua:1431-1444) | Enter in EditBox (Core.lua:518) | Tab only (Fields.lua:139) | NC | NC |

- **One Esc closes two things.** The client hides every listed frame at once. T, P, F register dialog, menu and window side by side with no hold (T/UI/Widgets/Core.lua:472, T/UI/Window.lua:805; P/UI/Widgets/Core.lua:909, P/UI/MainFrame.lua:333) [R]; effect [I]. A fixed it (c104671f, "review UI-01"). U keeps Esc for the top layer with CatchKeys (Controls.lua:1122, Fields.lua:554); in combat the client's Esc closes both [I].
- A/HoldEscape removes names from the global `UISpecialFrames` (Core.lua:60-78) and puts them back one frame later. It only knows frames of its own addon. Taint risk: NC.
- **Combat.** U (fix #379, be799db) never calls SetPropagateKeyboardInput in combat, restores propagation next frame, releases the keyboard on PLAYER_REGEN_DISABLED, closes menu/dialog (U/UI/Widgets.lua:800-835). Tests: U/../Tests/TestKeyboardCombat.lua (mock only; the protection itself is not confirmed in game).
- **A still has the hole.** Select popup: the OnKeyDown calls SetPropagateKeyboardInput with no combat check (A/UI/Widgets/Controls.lua:230-232); the keyboard is only refused when the menu *opens* in combat (:346-347) and no event handles a fight starting later [R]. A key press then is a blocked action, and before any key press propagation is still off, so keys are swallowed [I]. Also the filter box takes focus even in combat (:348) [R]; U does not (U/UI/Widgets/Fields.lua, end of Menu.Show).
- A table paging keys check combat correctly (A/UI/Widgets/DataTable.lua:272-283) [R].
- T releases keys safely (T/UI/ReplayWindow.lua:182-199, FeaturesPage.lua:221-231, :362) [R]; P player too (P/UI/Celebrations/Player.lua:93-127) [R].
- Dialog blocks the mouse wheel under it: A (Core.lua:1268-1269), U (Controls.lua:1014-1015). Missing in T, P, F [R].
- Enter guard 0.4 s on a new question: U only (Controls.lua:1125). A also has a 0.4 s guard on confirm buttons (c104671f); not found in the other copies.

### 2.3 Windows

| | A Window.lua | T Window/Settings/Mob/Replay | U MainWindow + W.Window | P MainFrame | F MainWindow |
|---|---|---|---|---|---|
| Saved | centre offsets, versioned (:44) | point, relPoint, x, y | centre (main); left/bottom (small) | centre x,y,w,h | point,x,y,w,h |
| Drag | follows cursor (:238-252) | StartMoving (Window.lua:657) | custom (main), StartMoving (Widgets.lua:943) | custom ticker (:91-123) | StartMoving (:89) |
| Resize | grip, bounded to screen (:300-335) | grip, per layout | own follow, 20 Hz (:186) | StartSizing (:241-245) | StartSizing (:171) |
| Scale | 80-130 (:38, :420) | char.ui.scale, offsets converted (Window.lua:1394-1399) | FitScale so the smallest fits (:53) | none | none |
| Screen change | events :378-379 | DISPLAY_CHANGED (Window.lua:1467) | events :383-384, also when hidden | events :330-332, if shown | none |
| Client layout save | off (:347-348) | off (:771) | main: off (:349); W.Window: left on | off (:299) | left on |
| Strata | HIGH | MEDIUM; Settings HIGH | HIGH, cascade (Windows.lua:100) | HIGH (:293) | HIGH (:63) |
| Min size | 720x460 | per layout | 760x520 (:28) | 720x480 | 900x560 (:17) |

- U/UI/MainWindow.lua started from A and fixes more: window too big for the screen is scaled down (#383); a too-large saved size is shown smaller but not rewritten; a click on the grip that moves nothing saves nothing; position applied again after a resolution change even while hidden [R]. It also holds addon-only code (narrator `Dock`, :269).
- A writes the shrunk size after a scale change (A/UI/Window.lua:420-433, `if fit(f) then ... saveSize`) [R]. P shrinks in memory (P/UI/MainFrame.lua:69-75) and the next drag saves it (:78) [R][I]. T and U do not rewrite it. A question for the owner.
- A window stuck to screen edges with StartMoving (fix adc3f979): fixed in A, U main, P. Still StartMoving in T, U small windows, F [R]; whether it sticks there [I].
- U W.Window extras worth keeping: hidden first (#192), title bar kept on screen with clamp insets (Widgets.lua:904), bad saved numbers rejected (:56), reset all positions (:861) [R].
- T compact-only logic (auto height, lock, shrink delay in combat, OnSizeChanged guard for 5082dfa/1e1745f) should stay an option, not the base [R].
- F: relPoint is dropped on save and `point` is used twice on load (F/UI/MainWindow.lua:50, :76); harmless only if the client returns equal points [I]. No screen-change handler [R].
- F also has `Widgets.LineWindow` (F/UI/Widgets.lua:566-651): a small DIALOG list window, position not saved. No other copy; it is a list view, not a window base [R].
- Shell (A/UI/Shell.lua, U/UI/Shell.lua): mostly addon code. Generic ideas: menu-over-page with catcher + HoldEscape (A/UI/Shell.lua:1030-1092), attach/detach of one content frame to two hosts (A/UI/Window.lua:370-375), pcall around view build (U). Side menu `Widgets.SideMenu` is only in A (Core.lua:2002) and is large (about 490 lines); `ModeMenu` in A (:1900) and P (:1219) [R].

### 2.4 Menu
| Copy | Signature | Items | Extras |
|---|---|---|---|
| A (Controls.lua:603) | `Show(anchor, items, width)` | text, checked, onClick, keepOpen, header, token, script, icon | one menu look, scale, HoldEscape; no scroll, no keys |
| P (:395) | same | no icon, script | no hold, no scale |
| T (:338) | `Show(anchor, items, x, y)` | header, disabled, tip | auto width, secret-safe names |
| U (Fields.lua:594) | `Show(anchor, items, {width, filter, onHide})` | text, onClick, checked, disabled, note | 5 rows + scroll, keys, filter, closes with anchor (:601-604) and in fight, flips up |
| F | none (only a Select) | | |

- A long A/P/T menu grows past the screen (no scroll) [R]. An A menu has no hook to close with its anchor [R]; it can stay open after the window is closed by a command [I].
- T measures the row width of a unit name (T/UI/Widgets/Controls.lua:338-360); behaviour with a secret value: NC. The only secret-text guard found in kit files is T/UI/Theme.lua:962-984.
- Select: A has filter, type-ahead, keys, ListPick and "a redraw does not close the open menu" (fix 3cadf5c9, #556). P closes on a silent select (P/UI/Widgets/Controls.lua:208-214) [R]; F too [R]. U `Select` is silent and `Choose` is the click (U/UI/Widgets/Fields.lua:656).

### 2.5 Tooltip
- A/UI/Widgets/Tooltip.lua: `Show(owner,content,anchor)` (:99), Attach (:177), Item (:212), Spell (:227), one form (#391, 50ab0f21), status icons, scale-aware anchor.
- T: same one form, plus Note/State/Append (:51-55), content tokens, maxLines, names in other scripts; no item tooltip.
- P/UI/Widgets/Tooltip.lua:77: old two forms (plain/rich, :95), anchor not converted for scale, SetHyperlink without pcall; no Spell. Lacks #391 [R].
- U: `W.ShowTip/HideTip/Tooltip`, follows the owner's scale; default anchor TOP (A: BOTTOM); no item tooltips.
- F: no own tooltip, uses GameTooltip for cut texts (F/UI/Widgets/Controls.lua, TruncatedTip).

### 2.6 Scroll bar, scroll area, text area
- A: `Widgets.ScrollBar(parent, range, set, {hit,page})` (A/UI/Widgets/Core.lua:1606-1682), range -> total, shown, offset; `bar:Paint(h)`.
- U: `W.ScrollBar(parent, range, set)` (Fields.lua:168), `W.ScrollArea` (:250: SetOffset, SetContentHeight, Reveal), `W.TextArea` (:296: readOnly, Resize, SelectAll). Only U has a reusable area and multi-line box [R]; A has `TextArea` (Core.lua:1564) with less.
- P, T, F: no scroll bar widget (fix 5984400c #460 is A only) [R].

### 2.7 Data table
- `DataTable(parent, columns, opts)` in A (:195), P (:126), U (:85), F (:31); none in T.
- A is the most complete: fill source for thousands of rows, drag bar, page keys, empty icon/button, cut headers, collation. P is an older A. F is the oldest (no scroll indicator).
- **Opposite defaults:** A `SetData(list, keepOffset)` (A:695) starts at the top; U `SetData(list, fromTop)` (U:310) keeps the place (#371) [R].
- Sort safety: A guards nan/inf text and NaN values (A:66-71, :95). U guards NaN (:43). P turns any numeric text into a number, also "nan"/"inf" (P:52). F same (F:26), and resets the place on new data [R].
- Fix 89762303 (more columns) is in A (guard on `t.pos[ci]`, `self.pos = nil` in SetColumns) and **missing in P** (P/UI/Widgets/DataTable.lua:314, :408) [R]; the Lua error in game [I].
- A table calls addon code: MemberCard (:545-558), Sync (:191), Config `char.ui.tableSort` (:115), Normalize, Locales. These must become options or hooks.

### 2.8 Sheet, SortMenu, side sheet
- A and P Sheet.lua are the same, except A passes `member`/`menu` to its tables (A:138-139) [R]. Lines of one height, tables inside; `Sheet(parent,{rowHeight,tableRow,tables,paint,indent})`, `SetLines(list)`, `Scroll`.
- U Sheet.lua is a different thing: wrapping lines, kinds, buttons per line, scrolls by points; `SetLines(list, fromTop)` (:25). No tables.
- SortMenu: same calls (A:17, U:127); U remembers without `Paint()` method, A re-reads memory on every Get.
- SideSheet: A (Core.lua:1330; name, pad, SetPad, SetTitleEnd), U (Controls.lua:1142; no name), P (Core.lua:950). Width at most 400 in all [R].

### 2.9 Snackbar, toast, copy box, chips
- Snackbar `Say`: A (Controls.lua:440, C_Timer.After), P (:256, ns.Scheduler), F (:213, ns.Timers): 4 s, no pause, no close. U (Controls.lua:934): 4 or 6 s by length, pause on hover (#507), close button, grows, `Say(text, seconds)` — **no tone argument** [R].
- Toast stack: only A/UI/Toast.lua; tied to ns.Notify and saved anchor. Not a kit piece today.
- Copy box: A/UI/CopyBox.lua `Open(text,title,hint)`, `Area`, `Link` — the only reusable one. T/UI/Widgets/Core.lua:551 `CopyArea` (read-only, other scripts, Clear). U export dialog inside Shell (U/UI/Shell.lua:420-450). A/UI/CopyWindow.lua is not a copy box.
- Chips: A Chip (Core.lua:1034; check, chip, round, role hue) and ChipRow (:2495) with "More" overflow (15d9534e, #801). P Chip (:762) filter style only, ChipRow (:1259) **no overflow**. U Chip/ChipRow (Controls.lua:152, :246) **no overflow**. F Chip (Widgets.lua:315), no row. T none [R].

### 2.10 Form/Grid (U only) and LineChart (A only)
- U/UI/Widgets/Form.lua: `Columns(width,most)` :21, `Grid(host,cards,width,most)` :34, `TextHeight` :66, `Form(card)` :86, `Options(parent,items,onSelect,opts)` :187, `Foot(host,text,buttons,width)` :252. Needs W.Segmented, W.Select, W.Flow, cards with `Fit`.
- A/UI/Widgets/LineChart.lua: `LineChart(parent,{yText,tooltip})`, `SetData`; pure `Scale` :27 and `Places` :41. Needs Theme tokens graph-bg/graph-line/graph-text, Assets circle, Widgets.Tooltip. No addon calls.

## 3. What the addon must supply

| Need | A | T | U | P | F |
|---|---|---|---|---|---|
| Namespace | ns.Widgets/Theme/Motion | same | NS.Widgets (W) | like A | like A |
| Animations setting | Theme.AnimationsOn | same | ui.animations | like A | like A |
| Window keys | char.ui.windowPos, windowSize | char.ui.pos, size.<layout>, scale, locked, shown, autoHeight | NS.cdb.windows, NS.db.ui.windowScale | char.settings.window, lastView | char window table |
| Locale keys | WINDOW_TITLE/CLOSE/RESIZE, POP_IN(_TIP), TABS_MORE, ADDON_ONLY_COUNTED, COPY_HINT/CLOSE | WINDOW_TITLE(_COMPACT), WINDOW_CLOSE | win_close_tip, win_resize_tip, paused_badge | UI_CLOSE, UI_RESIZE, UI_* | NC |
| Services | Config, Bus, Shell, Feedback, GlobalSearchView, Compat.ShiftDown | Compat, Config, Bus (DISPLAY_CHANGED, combat) | NS.Compat (After, RegisterEvent, SafeCall) | Scheduler, Config, Features | Config, Timers |
| Global names | AzerothAccordWindow, ...KitMenu, ...Tooltip, ...CopyBox, ...PageMenu | AzerothThreatwardenWindow/Settings/Mobs/Replay/Menu/Tooltip | AzerothUnspokenWindow/Menu/Export | AzerothPrestigeFrame/KitMenu/Tooltip | FDCPMainFrame and others |

For the kit: one prefix for all global names, words passed in as options (no ns.L inside widgets), a small settings adapter (read/write position, scale, table sort, animations), and a small compat adapter (InCombatLockdown, After, RegisterEvent, shift key).

Timer handles that are userdata on this client: handled by each addon's Compat (A/Core/Compat.lua:2946 comment; P/Core/Compat.lua:1131-1135; T wraps in a table, T/Core/Compat.lua:689-701; U returns the object). It is not UI kit code, but the adapter must not test `type(handle) == "table"`.

## 4. Known defects still present today

- **A:** Rise drift; Select popup keys and filter focus in combat; no scroll in Menu; FadeOut may not finish under a hidden parent [I].
- **T:** Rise drift (modal dialog); tab indicator guard missing; one Esc closes dialog/menu and window; no wheel block in dialogs; menus have no scroll.
- **U:** one Esc can close two layers in combat [I]; small windows use StartMoving; no chip overflow; snackbar has no tone (by design or not: ask).
- **P:** Rise drift; one Esc two layers; DataTable SetColumns guard missing; "nan"/"inf" names sort as numbers; silent Select closes the open menu; old tooltip; no chip overflow; no wheel block; no window scale; shrunk size can be saved.
- **F:** Rise drift; one Esc two layers; same "nan" sort; new data jumps to the top; no wheel block; silent Select closes; no screen or resolution handling; relPoint not saved; minimum 900 wide.
