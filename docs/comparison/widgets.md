# Widgets: the five copies

> Evidence for the [comparison](../comparison.md), read on 2026-12-27 at the commits named there. `accord/`, `tw/`, `un/`, `pr/` and `fdcp/` stand for the
> repositories of Accord, Threatwarden, Unspoken, Prestige and FDCP. The code was read, not run in the game: what is marked as inferred is a likely
> effect, not something seen. The questions for the owner are gathered in the comparison.

Read-only study of the `origin/main` copies. No test was run. Nothing was tried in the game.

Paths :
- `A` = accord/AzerothAccord/UI, `T` = tw/AzerothThreatwarden/UI, `U` = un/AzerothUnspoken/UI
- `P` = pr/AzerothPrestige/UI, `F` = fdcp/FinlandDragonCreditPoints/UI

Marks: **[R]** verified by reading the code, **[I]** inferred (client behaviour), **[NC]** not checked.

## 1. Summary

| Widget | Start from | Bring in from others | Wanted differences |
|---|---|---|---|
| Badge | accord | un: base under every tone, colour-vision cue, `count` tone; pr: `void` tone | tw/fdcp size 24, un 20, accord/pr 16 |
| Button, icon button, confirm | accord | un: `danger`/`quiet`/`romance` kinds, keyboard focus ring, state reset on hide | tw compact 32 high, radius 8; fdcp readable disabled |
| Gloss button | accord | un: fixed width grows with the text | none found |
| Card | accord | un: title, icon, `:Fit`, `flat` | tw/fdcp radius 18, ring-only hover |
| Choice list | accord | tw: `disabled`, `note`, per-row font; un: `disabled`, `note`; fdcp: cut-text tip on every list | tw/fdcp rows 24 |
| Dialog | accord | un: `:Ask`, keyboard, combat, 0.4 s guard, delay; tw: no veil + movable | tw no-veil window |
| Text box | accord (EditBox) | TextArea: from un (scroll, read-only) | tw 28 high |
| Segmented | accord | un: `:SetItemEnabled`; tw: wrap on more rows | tw teal-or-theme colour |
| Select | accord (field) | un: combat-safe keys, one shared menu, disabled choices; pr/accord: size to choices | tw/fdcp 28 high |
| Slider | un (behaviour) with accord option table | accord/tw: fill colour tokens | un thick fill (contrast rule) |
| Switch | accord | un: state words, `ask` | tw small 34x18 / 28x16 |
| Tabs | accord | pr: `secondary`; un: `:AddTab`; tw: compact 24 | tw compact |
| Thin bar | pr | un: `token`, `:SetToken`, NaN guard | tw/fdcp gradient fill |
| Title bar | accord | un: title width, no wrap, status badge; tw: compact 28 | tw compact |
| State layer | accord | un: reset on hide, skip same opacity | tw/fdcp: white overlay, not tokens |
| Text / Say / TipWhenCut | accord | un: `IsCut` | none |
| Divider / Skeleton / ClassMark | accord | un: Divider colour token | Skeleton radius 4 (un) vs 8 |

Accord is the newest and most fixed kit. pr is an older copy of accord and lacks its later fixes. tw and fdcp are the older FDCP-style kit. un was ported from accord and then improved in keyboard and combat handling.

### Traps when merging (same name, different meaning)

1. `Motion.Slide`: accord/tw/pr/fdcp run `place(dx,dy)` when the animation **ends** (A/Motion.lua:154); un runs `place()` **at once** and animates back (U/Motion.lua:199-215). Switch and Tabs depend on it. [R]
2. `Select:Select(id, silent)`: in accord/tw/pr/fdcp it fires `onSelect` unless silent (A/Widgets/Controls.lua:167+). un `:Select(id)` is always silent and `:Choose(id)` fires (U/Widgets/Fields.lua:702-716). [R]
3. Slider `onChange(v, x)`: x means "by the player" in four kits (A/Widgets/Controls.lua:98+), "drag finished" in un (U/Widgets/Controls.lua:833-837). [R]
4. `Divider(parent, layer)` (A/Widgets/Core.lua:416, P/Widgets/Core.lua:271) vs `Divider(parent, token, layer)` (U/Widgets.lua:153). [R]
5. `TrackState(frame, tex, opts)` (A/Widgets/Core.lua:166) vs `TrackState(frame, paint)` (U/Widgets.lua:225). [R]
6. `Badge(parent, text)` without tone: red count badge in accord/pr, neutral pill in tw/un/fdcp. [R]
7. `compact`: Button row padding in accord (A/Widgets/Core.lua:245+), small window size in tw (T/Widgets/Core.lua:378+), 12 padding in un. [R]

## 2. Widgets

### 2.1 Badge
A/Widgets/Core.lua:435, T/Widgets/Core.lua:136, U/Widgets/Controls.lua:47, P/Widgets/Core.lua:290, F/Widgets.lua:148.

| | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Signature | (parent,text,tone) | same | same | same | same |
| Method | SetBadge | SetBadge | SetBadge, GetText, SetRing, SetTextSize | SetBadge | SetBadge |
| Tones | err(default),accent,ok,warn,neutral | accent,ok,warn,err,neutral(default) | + count | err(default),...,void | as tw |
| Height | 16, dot 6 | 24 | 20, count 16 | 16, dot 6 | 24 |

- Opaque base for contrast: accord only for ok/warn (A/Widgets/Core.lua:463, fix e391fcc0); tw always (T/Widgets/Core.lua:139); un always (U/Widgets/Controls.lua:47+). pr and fdcp have none (P/Widgets/Core.lua:290+, F/Widgets.lua:151). [R]
- fdcp forgets the last tone: `newTone or tone` where `tone` is the constructor value (F/Widgets.lua:156). The other four keep it. [R]
- Colour-vision icon before ok/warn/err words: un only (U/Widgets/Controls.lua:26-45). [R]
- Count badge clamps to 34 wide, so long text overflows (accord, pr). [R] Callers cap at "99+" in Tabs. [R]

### 2.2 Button, icon button, confirm, gloss
Button: A/Widgets/Core.lua:245, T/Widgets/Core.lua:50, U/Widgets.lua:308, P/Widgets/Core.lua:150, F/Widgets.lua:40.

| | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Kind option | style | style | kind | style | style |
| Kinds | filled,tonal,outlined,text,notice,noticeText | primary,secondary,ghost,neon | filled,tonal,outlined,text,danger,quiet,romance | as accord | as tw |
| Other options | text,icon,width,height,dense,compact,confirm,onClick | text,width,height,onClick | text,icon,width,height,compact,pad,tip,onClick | text,icon,width,height,dense,onClick | as tw |
| Label methods | SetLabel/GetLabel | SetLabel/GetLabel | SetText/GetText | SetLabel/GetLabel | SetLabel |
| Height | 40 / 36 dense | 32 | 36 (40 dialog) | 40 / 36 | 32 |
| Padding per side | 24 (16 with icon, 12 text, 8 compact) | 16 | 24 (12 compact) | 24 (16, 12) | 14 |
| Min width | 64 | 64 (fit only) | 64 (32 compact) | 64 (fit only) | 120 unless width given |
| Disabled | content 38 %, fill 12 % | whole frame alpha 0.45 | content 55 %, fill 12 % | content 38 % | flat surface or alpha 0.6 |
| Focus drawn | no | no | yes, ring (U/Widgets.lua:389) | no | no |

- Long text with a fixed `width`: accord grows (A/Widgets/Core.lua:284, fix c104671f), un grows (U/Widgets.lua:332+), fdcp grows (F/Widgets.lua:81-84). tw and pr do **not** grow (T/Widgets/Core.lua:81-84, P/Widgets/Core.lua:182-186). [R]
- Hover: accord/pr/un use a state layer in the label colour; tw/fdcp use a white layer (T/Widgets/Core.lua:73-79), likely invisible on light theme. [I]
- Double-click guard: accord has `confirm` + `CONFIRM_GUARD` 0.4 s (A/Widgets/Core.lua:289, 339, 348) and `Widgets.Confirmed(owner,key)` / `IsArmed` (A/Widgets/Core.lua:353-363). tw, un, pr, fdcp kits have no equivalent. [R]
- tw views arm with the first click and act on the second, with a timeout but no minimum time (T/Settings.lua:607-617, T/Reports.lua:629-636). un does the same (U/SettingsFrame.lua:624, 642). A double click therefore confirms. [R code, I double click]

Icon button: only accord (A/Widgets/Core.lua:369), pr (P/Widgets/Core.lua:224), un (U/Widgets.lua:474). Options: icon, size, ink, onClick; `dense` + `tooltip` (accord/pr), `tip`, `filled`, `iconSize` (un). Size 40/32 dense (accord, pr), 32 (un). tw and fdcp draw their close button inline. [R]

Gloss: A/Widgets/Gloss.lua:77, U/Widgets/Gloss.lua:39. accord: icon, `SetKind`, tooltip, `SetLabel`. un: `SetText`, no icon, and unused by views (its own header). Sizes 30/36/44 in both. Fixed width: accord never grows (A/Widgets/Gloss.lua `fit`), un grows. [R]

### 2.3 Card
A/Widgets/Core.lua:399, T/Widgets/Core.lua:115, U/Widgets.lua:559, P/Widgets/Core.lua:254, F/Widgets.lua:129.

| Option | accord/pr | tw/fdcp | un |
|---|---|---|---|
| width,height,fill,shadow | yes | yes | width,height only |
| outlined | yes | no | yes |
| hover | state layer, hooked | ring colour, `SetScript` | no (use ChoiceCard) |
| title,icon,flat, :SetTitle, :Fit | no | no | yes |
| Radius / padding | 12 / 16 | 18 / none | 12 / 16 |

`W.ChoiceCard` (U/Widgets.lua:596) is un only and calls `NS.Consent`; keep it out of the shared card. [R]

### 2.4 Choice list
A/Widgets/Core.lua:1683, T/Widgets/Core.lua:619, U/Widgets/Fields.lua:454, P/Widgets/Core.lua:1087, F/Widgets.lua:479.

| | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Options | rows,rowHeight,width,onSelect,menu,scrollbar | rows,rowHeight,width,onSelect | rows,width,onSelect | rows,rowHeight,width,onSelect,menu | rows,rowHeight,width,onSelect |
| Choice fields | id,text,token,classFile,icon,script | id,text,token,font,disabled,note | id,text,note,disabled | id,text,token | id,text,token |
| Rows / row height | 6 / 32 | 6 / 24 | 6 / 32 | 6 / 32 | 6 / 24 |
| Extra methods | Scroll,Reveal,MoveCursor,CursorChoice | Scroll,ScrollTo | (Count) | Scroll | Scroll |
| Scroll bar | optional, draggable | none | always when needed | none | none |

- Cut text: accord only for `menu=true` (A/Widgets/Core.lua:1720), un all rows (U/Widgets/Fields.lua `Rows`), fdcp all rows (F/Widgets.lua:507). accord plain lists, tw and pr never turn word wrap off, so a long choice wraps out of its row (A/Widgets/Core.lua:1719, T/Widgets/Core.lua:648-649, P/Widgets/Core.lua:1115-1116). [R code, I look]
- `SetChoices` resets the scroll: tw:681, pr:1143, fdcp:530. accord keeps it with a scroll bar (A/Widgets/Core.lua:1761); un keeps and clamps. [R]
- Rows are pooled and reused in all five. [R]

### 2.5 Dialog
A/Widgets/Core.lua:1261, T/Widgets/Core.lua:442, U/Widgets/Controls.lua:1005, P/Widgets/Core.lua:893, F/Widgets.lua:414.

| | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Options | width,height | width,height,veil | width,area,free | width,height | width,height |
| Methods | Open,Close,SetTitle,SetActions | Open,Close | Open,Close,Ask,Answer | Open,Close,SetTitle,SetActions | Open,Close |
| Size / pad / radius | 420x220, min 280 / 24 / 28 | 420x220 / - / 12 | 420 x computed / 24 / 28 | 420x220, min 280 / 24 / 28 | 420x220 / - / 18 |

| Fix or feature | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Wheel does not scroll the list under it | Core:1268 | no | Controls:1014 | no | no |
| Esc closes only the dialog | Core:1284-1286 | no | keys (Controls:1122) | no | no |
| Raised over an older dialog | Core:1311 | SetToplevel (Core:450) | yes | no | no |
| Scales to fit the screen | Core:1280 | no | only with its parent [I] | no | no |
| Enter / Tab inside | FormKeys (Core:1444) | no | yes, 0.4 s guard | no | no |
| Combat cancels | no | no | yes (fix be799db) | no | no |

All [R]. Effect of the missing items (wheel passes through, Esc also closes the window) is [I].

### 2.6 Text box (EditBox, TextArea)
EditBox: A/Widgets/Core.lua:1464, T/Widgets/Core.lua:493, U/Widgets/Fields.lua:65, P/Widgets/Core.lua:988, F/Widgets.lua:447.

| | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Returns | Frame with `.edit` | Frame with `.edit` | the EditBox itself | Frame with `.edit` | Frame with `.edit` |
| Limit | maxLetters, maxBytes | maxLetters | letters | maxLetters | maxLetters |
| Empty text | placeholder, SetPlaceholder | same | hint, SetHint | placeholder | none |
| Callbacks | onChange(text,user), onEnter | same | + onEscape,onFocus,onBlur,tip | same as accord | onChange |
| Search icon + clear | search, clearLabel | no | search, clearTip | no | no |
| Height | 40 / 36 dense | 28 | 32 | 40 / 36 | 28 |
| Hover / focus | ring text-2 / 2 px control-active | none / ring `active` | as accord | border-strong / 2 px accent | none / accent |
| Disabled drawn | yes | no | **no** | yes | no |
| Error state | none | none | none | none | none |

- un has no `SetEnabled` override, so a disabled field is not repainted (U/Widgets/Fields.lua:65-135). [R]
- Byte limit for non-Latin text (fix UI-05): accord only (A/Widgets/Core.lua:1483). Whether other addons check byte lengths: [NC].
- Selection highlight colour `Theme.Highlight`: accord (Core:1485) and un only. [R]
- Tab / Shift+Tab: accord `FormKeys(fields, default)` + `DefaultButton`; un `FormKeys(fields)` without default button. [R]

TextArea: accord (Core:1564) and pr (Core:1060) are only the skin, `TextArea(parent)` + `:Track(edit)`. un (Fields.lua:296) is the whole control: `(parent,{width,height,readOnly,letters,onEscape})`, scroll bar, `SetText`, `SelectAll`, `Resize`. tw `CopyArea` (Core:551) is a read-only copy box with wheel only. fdcp has none. [R]

### 2.7 Segmented buttons
A/Widgets/Core.lua:855, T/Widgets/Core.lua:284, U/Widgets/Controls.lua:545, P/Widgets/Core.lua:627, F/Widgets.lua:255.

| | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Options | dense | wrap (Reflow) | none | dense | none |
| Methods | Select,Active,Clear,SetEnabled,SetItemText | same | + SetItemEnabled | as accord | no SetItemText |
| Height | 32 (40) | 32, segments 24 | 32 | 32 (40) | 32, segments 24 |
| Check mark | 18, gap 8 | no (thumb) | 16, gap 6 | 18, gap 8 | no |
| Hover / press | yes | **no** | yes | yes | **no** |

- Pill shape (fix 05c7ce8b): accord and un build the ring from half circles (A/Widgets/Core.lua:878). pr still uses a 9-slice ring and layer (P/Widgets/Core.lua:638, 721). tw/fdcp use `rr_fill_12` slices (T/Widgets/Core.lua:287-291, F/Widgets.lua:258-262). [R code, I look]
- tw `SetItemText` puts all segments back on one row and ignores `wrap` (T/Widgets/Core.lua:351-364). [R]

### 2.8 Select (field only; the menu is covered elsewhere)
A/Widgets/Controls.lua:167, T/Widgets/Controls.lua:183, U/Widgets/Fields.lua:656, P/Widgets/Controls.lua:141, F/Widgets/Controls.lua:121.

| | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Options | width,height,choices,value,onSelect,placeholder,filter,filterHint | width,rows,choices,value,onSelect,placeholder | width,choices,value,onSelect,hint,filter(function),tip,fit | width,height,rows,... | width,rows,... |
| Methods | SetChoices,Select,Selected,Open,Close,IsOpen,SetEnabled,Filter | no SetEnabled | + Choose,GetText,SetHint,SetTextSize | + SetEnabled | no SetEnabled |
| Height | 32 | 28 | 32 | 32 | 28 |
| Visible rows | 5 fixed | 6 | 5 | 6 | 6 |
| Keyboard in menu | Up,Down,Enter,Esc | none | Up,Down,Enter,Esc | none | none |

- **accord bug: the cut-text tooltip of the field never shows.** `Tooltip.Attach` uses `HookScript` (A/Widgets/Controls.lua:379), then `SetScript("OnHide"/"OnEnter"/"OnLeave")` replaces the hooks (385-387). The test mock keeps hooks apart from scripts (accord/Tests/mock/20_frames.lua:138-148), so a test would not see it. [R code, I client rule]
- Redraw closes the open menu: tw (T/Widgets/Controls.lua:241), pr (214), fdcp (182) call `Close()` on every `Select`. accord fixed it (#556, commit 3cadf5c9). [R]
- Popup parent: accord `UIParent`, top strata, scaled and clamped; tw/pr/fdcp a child of the field on `DIALOG` (T:206-207, P:165-166, F:144), the same strata as dialogs. tw and fdcp do not clamp to screen. [R]
- tw/fdcp popup is always `rows*24+8` high, even with two choices (T:218, F:157). [R]
- Cut label: accord tooltip (broken, above), un tooltip works (hooks only), fdcp `TruncatedTip`, pr cut without tooltip (P:157), tw wraps (T:192-196). [R]
- Disabled look: accord, un, pr yes; tw, fdcp no. [R]
- **accord combat gap:** `SetPropagateKeyboardInput` is called in `OnKeyDown` with no combat test (A/Widgets/Controls.lua:230-232); combat is tested only at open (346-347). A fight that starts with the menu open may hit a protected call. un fixed this class of bug (`W.CatchKeys`, be799db). [R code, I effect]

### 2.9 Slider
A/Widgets/Controls.lua:98, T/Widgets/Controls.lua:126, U/Widgets/Controls.lua:784, P/Widgets/Controls.lua:88, F/Widgets/Controls.lua:64.

| | accord/pr/tw/fdcp | un |
|---|---|---|
| Signature | (parent,{min,max,step,value,width,onChange}) | (parent,width,least,most,onChange,{step,buttons}) |
| Methods | Set, GetValue | Set(v,final), SetQuiet, SetUnset, Resize, Step |
| Frame | native Slider | custom frame |
| Size / track / thumb | 200x20 / 4 / 16 | given x 32 / 2 + fill 6 / 16 |
| Wheel, -/+ | no | yes |
| Hover, press layer | no | yes |

- **`Set` is documented "silent" but is not**: `SetValue` fires `OnValueChanged`, so `onChange(v,false)` runs, also while the widget is built (A/Widgets/Controls.lua:98+, T:163-166, F:101-104). tw's mock says the client does this (tw/Tests/mock/25_ui.lua:135-141). tw and pr callers test `user`. [R]
- No kit draws a disabled slider. tw calls the native `SetEnabled` (T/Settings.lua:1252) and dims the whole row. un's slider is a plain Frame with no `SetEnabled`. [R]
- un rounds every value to an integer (U/Widgets/Controls.lua:835), so decimals are impossible. [R]
- un saves once at release and ends a drag when hidden (Controls.lua:888+). [R]

### 2.10 Switch
A/Widgets/Controls.lua:20, T/Widgets/Controls.lua:64, U/Widgets/Controls.lua:692, P/Widgets/Controls.lua:18, F/Widgets/Controls.lua:13.

| | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Options | on,onChange(on) | + small | + words,ask,tip | on,onChange(on) | onChange(on,true) |
| Methods | IsOn,SetOn(v,silent),SetEnabled | same | + Say | same | same |
| Track / click area | 40x20 / 40x32 | 34x18 / 44x26 (28x16 / 32x18) | 40x20 / 40x32 | 52x32 | 44x26 |
| Thumb off/on | 12/14 | 14 (12) | 12/14 | 16/24 | 18 |
| Shape | `pill` texture | caps + strip | `pill` texture | 9-slice | 9-slice |

- Round pill: tw fixed 9-slice corners (58cc1ad, T/Widgets/Controls.lua:43+). pr (P:22-25) and fdcp (F:17-19) still use 9-slices. [R code, I look]
- Disabled: accord/un/pr tint parts; tw/fdcp fade the frame. [R]

### 2.11 Tabs
A/Widgets/Core.lua:501, T/Widgets/Core.lua:164, U/Widgets/Controls.lua:297, P/Widgets/Core.lua:344, F/Widgets.lua:170.

| | accord | tw | un | pr | fdcp |
|---|---|---|---|---|---|
| Options | iconOnly,moreText,newText | compact | more | secondary,moreText | none |
| Methods | Select,Active,SetTabShown,SetBadge(id,text),SetNew,SetTabText,SetReserve,Layout | no badge | SetBadge(id,count),AddTab,SetMoreText,Width | as accord, no SetNew | Select,Active,SetTabShown,Layout |
| Height / indicator | 48 / 3 | 36 (24) / 2 | 48 / 3 | 48 (36) / 3 (2) | 44 / 2 |
| Overflow menu | yes | **no** | yes | yes | **no** |

- Indicator jump (cc68d5b7): fixed in accord and pr (A/Widgets/Core.lua:734-741, P/Widgets/Core.lua:522-523). un is safe because of its own `Slide`. tw has no layout check, but its positions rarely move. [R; tw risk I]
- un `SetBadge` turns non-numbers into no badge (U/Widgets/Controls.lua:505+). [R]
- fdcp sets each width once at creation, so late fonts or new text never resize it (F/Widgets.lua:241). [R]

### 2.12 Thin bar
A/Widgets/ThinBar.lua:9, T:14, U:8, P:10, F:14. Signature `(parent,{height,width})`, `SetFraction`, `GetFraction`; 4 high.

- un adds `token` and `SetToken` and guards NaN (U/Widgets/ThinBar.lua:32). The other four pass NaN on to `SetWidth`. [R, effect I]
- pr grows to 6 in high contrast (P/Widgets/ThinBar.lua `Theme.HighContrast`). [R]
- fdcp ignores `opts.width` for the frame and does not paint at creation (F/Widgets/ThinBar.lua:14-45). [R]
- tw/fdcp gradient, others flat. [R]

### 2.13 Title bar
A/Widgets/Core.lua:1213, T/Widgets/Core.lua:378, U/Widgets/Controls.lua:89, P/Widgets/Core.lua:847, F/Widgets.lua:359.

| | accord/pr | tw | un | fdcp |
|---|---|---|---|---|
| Options | title,subtitle,closeLabel,onClose | + compact | title,subtitle,onClose | closeLabel accepted, not used |
| Extra | - | - | SetStatus(text,tone), capitals | - |
| Height / logo | 52 / 32 | 52 / 24, 28 / 18 | 52 / 32 | 52 / 32 |
| Close | IconButton 32 | 28 or 18 | IconButton 32 | 28 |

- Long title: only un stops the wrap and limits the width (U/Widgets/Controls.lua:89+, U/Widgets.lua `W.Window`). The kits of accord, pr, tw, fdcp set no limit. Whether their window code does: [NC].
- fdcp close button has no tooltip (F/Widgets.lua:358-408). [R]

### 2.14 Shared state layer, RowHover, Selection
- `StateLayer`, `SetState`, `SetStateColor`, `StateOf`: accord (Core:117-164), un (Widgets.lua:175-221), pr (Core:67-112). tw and fdcp have none. [R]
- Opacities equal (hover .08, focus/pressed .10); disabled content .38 (accord, pr) vs .55 (un). [R]
- Reset when a frame is hidden under the mouse: un only (U/Widgets.lua:230). accord/pr layers may stay lit. [R code, I client]
- un `SetState` skips a repeat of the same opacity (U/Widgets.lua:197); accord allows per-layer `_stateAlpha`. [R]
- `focus` state: set only by un `Button:SetFocused`. [R]
- `RowHover`: accord/pr/un state layer; tw a flat surface-2 fill (T/Widgets/Core.lua:726); fdcp none. [R]
- `Selection`: identical in accord, pr, un (secondary-container, radius 4). [R]

### 2.15 Text, Say, TipWhenCut, Divider, Skeleton, ClassMark
- `Text(parent,font,token,justify,layer)`: accord, tw, pr same; un has no `layer` and justifies LEFT by default (U/Widgets.lua:101). fdcp none. [R]
- `Say(fs,text,token)`: accord and un. They call `Assets.IconText` with different argument order (A/Assets.lua:396 `name,size,filled,r,g,b`; U/Assets.lua:148 `name,size,r,g,b,filled`). [R]
- Cut text: accord `TipWhenCut(row,textOf)` (Core:204), un `IsCut(fs)` + tooltip, fdcp `TruncatedTip(owner,fs)` with `GameTooltip` (F/Widgets/Controls.lua:289). [R]
- `Skeleton(parent,w,h)`: accord, pr, un, fdcp; same pulse. The pulse starts in `OnShow`, so a skeleton created on an already visible parent may not pulse. [I]
- `ClassMark`: accord darkens light class colours on the light theme and repaints on theme change (A/Widgets/Controls.lua:491+). pr does not (P:321). fdcp also has no `ClearClassMark`, and shows a white square before painting (F/Widgets/Controls.lua:269-286). [R]

### 2.16 Checks across all widgets
- Change of theme: all kits colour parts through `Theme` helpers that are meant to repaint; `Theme` itself was not read [NC]. Known gap: pr/fdcp `ClassMark`.
- Disabled but clickable: no case found. Custom `Open`/`OnClick` paths test `IsEnabled` in accord and un (A/Widgets/Controls.lua:86, 335; U/Widgets/Controls.lua:753). Other kits: [NC] in full.
- Frames never reused: list rows are pooled in all kits. Other frames: [NC].

## 3. Proposed common names

| Subject | Proposed | Changes for |
|---|---|---|
| Button look | `style` = filled, tonal, outlined, text, danger, quiet | un (`kind`), tw/fdcp (primary→filled, secondary→tonal or outlined, ghost→text, neon→addon extra) |
| Button text | `text`, `:SetLabel`, `:GetLabel` | un (`SetText`) |
| Tooltip | `tooltip` | un (`tip`) |
| Sizes | `dense` (36), `inRow` (row button); addon-wide `compact` in the theme | accord `compact`, tw `compact` |
| Field text | `placeholder`, `:SetPlaceholder`, `maxLetters`, `maxBytes`, `onChange(text, byUser)` | un (`hint`, `letters`) |
| Choosing | `:Select(id, silent)` fires `onSelect` unless silent; `:Choose(id)` = as a click | un |
| Slider | `(parent,{min,max,step,value,width,buttons,onChange(v,byUser),onCommit(v)})`, silent `:Set` | all |
| Switch | `on`, `onChange(on)`, `words`, `ask`, `small` | fdcp second argument |
| Tabs | `moreText`, `newText`, `iconOnly`, `secondary`, `:SetBadge(id, text)` | un (`more`, count) |
| Badge | tone always given; default `neutral`; `count` for the number badge | accord, pr |
| Dialog | `(parent,name,{width,height,veil,area})`, `:SetTitle`, `:SetActions`, `:Ask{...}` | un (`free` = `veil=false`) |
| Divider | `(parent, layer, token)` | un |
| Menu/state | `TrackState(frame, tex or paint)`: choose one, `paint` is more general | accord or un |
| Disabled | every control has `:SetEnabled(on)` with its own look | slider all; Select tw, fdcp; EditBox tw, un, fdcp |

## 4. What the addon must supply to the kit

- **Namespace:** `ns` / `NS` and `ns.Widgets`. Old kits also set `ns.addon.Widgets` for tests.
- **Theme:** tokens (bg, surface-1..3, raised, border-subtle, border, border-strong, outline, control-active, text-1..3, accent, on-accent, secondary-container, ok, warn, err, scrim, inverse-*), `STATE`, `CONTROL_ROW_ALPHA`; functions `Color, Tint, Fill, Ink, Text, NewText, Slice, Panel, Flat, Outline, Glow, GlowShow, TextGlow, Call, Px, Crisp, ShapeSlice, fontObjects`. accord/un also need `Highlight, ScalePopup, ClassText, Readable, SetScriptFont, RefreshLines, WithCue`; pr `HighContrast`; tw `ACTIVE_COLOURS, OnSelection, SetNameText, TextFont`.
- **Font ids:** Body, Button, Tab, Th, Display, DisplaySmall, MonoSmall, BodyMedium, label-large/small, title-large (sets differ between kits).
- **Motion:** `Fade, FadeIn, FadeOut, Rise, Rotate, Slide, Press, Pulse, Stop`, constants `FAST, BASE, SLOW`. One `Slide` contract only.
- **Assets:** icon atlas with `SetIcon` / `IconCoords` / `IconText`; textures circle, pill, circle_ring_32/40, rr_fill_/rr_ring_/rr_ring2_ 4..20; gloss pill_fill/gloss/rim; logo (`Assets.logos.logo_64` in accord/tw/pr, `Assets.textures.logo_64` in un/fdcp).
- **Icon names:** `close`/`cross` and `chevron_right`/`chevron` differ (accord and pr have aliases; un none; tw/fdcp own atlas).
- **Compat:** accord `Compat.ShiftDown, Normalize.Cut/Upper`; tw `Compat.CreateColor, UIParent, CloseOnEscape, SliceModeStretched`; un `Compat.After, SafeCall, IsMouseOver, RegisterEvent, Lower, Upper`; pr `Scheduler.After`; fdcp `Timers:After`.
- **Locale:** the caller passes all words. Exceptions: un `win_close_tip` (Window and Snackbar), accord `TABS_MORE` (ChipRow fallback).
- **Saved data / config (un only):** `NS.db.ui.windowScale`, text size, `NS.cdb.windows`, `NS.Config:OnChange`. accord's `ScalePopup` reads the interface size in Theme (key [NC]).
- **Addon hooks to make optional:** un `NS.Consent:AskedFrom` (Switch `ask`, ChoiceCard), `NS.Windows`, `NS.DialogueFrame`, `NS.Diagnostics`; `Widgets.Tooltip` and `Widgets.Menu`.
- **Global names:** a prefix for frames (menu and dialog names are per addon).
- **Globals used:** `CreateFrame, UIParent, UISpecialFrames, GetTime, GetCursorPosition, InCombatLockdown, RAID_CLASS_COLORS, C_Timer, CreateColor, GameTooltip, ChatFontNormal`.
- **Secret values:** no kit widget tests for them. A caller must not pass secret text or numbers. [R]

## 5. Known defects still in each addon

**accord**
1. Select field tooltip for cut text is overwritten (2.8). 2. Select menu keys not guarded in combat (2.8).
3. `Slider:Set` not silent; no disabled slider. 4. Plain ChoiceList rows wrap long text.
5. Gloss with fixed width does not grow. 6. Title bar kit sets no title limit [NC window].
7. Hover may stay lit after hide [I]. 8. Skeleton pulse [I]. 9. ThinBar NaN [I].

**tw**
1. Double click passes two-click confirms. 2. Fixed-width buttons do not grow.
3. Select: redraw closes menu, no disabled look, text wraps, fixed popup height, no clamp.
4. Dialog: wheel passes, Esc closes the window too, no screen scaling.
5. Tabs: no overflow. 6. Segmented: no hover; `SetItemText` breaks wrap.
7. ChoiceList: scroll reset, no scroll mark, wrap. 8. EditBox: no disabled, byte limit, highlight.
9. White hover on light theme [I].

**un**
1. Double click passes the key-binding confirm. 2. Disabled EditBox is not drawn.
3. Slider: no disabled state, integers only. 4. No EditBox byte limit [NC whether needed].
5. Tabs `SetBadge` drops text badges (may be intended).

**pr**
1. Segmented and switch still 9-slice (#440 and tw 58cc1ad not ported). 2. Badge has no opaque base (#495).
3. Fixed-width buttons do not grow. 4. Dialog: no wheel block, Esc layers, raise, scaling.
5. Select: redraw closes menu, same strata as dialogs, no tooltip, no keys or scroll bar.
6. ChoiceList: scroll reset, wrap. 7. EditBox: no byte limit or highlight. 8. `Slider:Set` not silent. 9. No double-click guard (no two-click buttons found).

**fdcp**
1. Badge loses its tone and has no base. 2. ThinBar ignores width.
3. Tabs: no overflow, no resize. 4. Switch/segmented 9-slice; no segment hover.
5. Dialog: wheel, Esc. 6. Select: closes on redraw, no disabled look, not sized or clamped.
7. ChoiceList scroll reset. 8. `Slider:Set` not silent. 9. No disabled or placeholder EditBox.
10. ClassMark white before paint, not light-theme safe. 11. Buttons without width are at least 120 wide. 12. Close label unused.

## Method and limits
Read: all widget files of my area in the five copies, the named fix diffs, commit lists for the widget paths, and test names only. Not read in full: test bodies, Theme, Motion, Assets, Tooltip, DataTable, Menu internals (beyond what Select needs), window code. Line numbers without a file name in tables refer to the file listed at the head of that section.
