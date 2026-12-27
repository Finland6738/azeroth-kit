# Theme, fonts, icons and media: the five copies

> Evidence for the [comparison](../comparison.md), read on 2026-12-27 at the commits named there. `accord/`, `tw/`, `un/`, `pr/` and `fdcp/` stand for the
> repositories of Accord, Threatwarden, Unspoken, Prestige and FDCP. The code was read, not run in the game: what is marked as inferred is a likely
> effect, not something seen. The questions for the owner are gathered in the comparison.

Source: `origin/main` copies. No test suite was run and nothing was tried in the game.
Marks: **[R]** verified by reading the files; **[S]** verified by running a small script on them; **[I]** inferred; **[N]** not checked.

Short paths :

| Short | Full path | Short | Full path |
|---|---|---|---|
| AT | `accord/AzerothAccord/UI/Theme.lua` | AA | `accord/AzerothAccord/UI/Assets.lua` |
| TT | `tw/AzerothThreatwarden/UI/Theme.lua` | TA | `tw/AzerothThreatwarden/UI/Assets.lua` |
| UT | `un/AzerothUnspoken/UI/Theme.lua` | UA | `un/AzerothUnspoken/UI/Assets.lua` |
| PT | `pr/AzerothPrestige/UI/Theme.lua` | PA | `pr/AzerothPrestige/UI/Assets.lua` |
| FT | `fdcp/FinlandDragonCreditPoints/UI/Theme.lua` | FA | `fdcp/FinlandDragonCreditPoints/UI/Assets.lua` |

Lineage (from file headers): FDCP -> Accord -> Threatwarden, Unspoken, Prestige.

## 0. Two bugs that matter before anything else

**A. Addon fonts are probably never used in the game by Accord, Prestige and FDCP.**
- In the WoW Forever client `SetFont` of a font *object* (made with `CreateFont`) returns nothing. Threatwarden saw this in game (its commit 56288af; `tw/CHANGELOG.md:374`) [R].
- These copies do `ok = obj:SetFont(...) and true or false`, so `ok` is always false and every object falls back to the game font: AT:715 (also `accord/AzerothAccord/Core/Locales.lua:267,272`), PT:408, FT:291 [R]. That this happens in those three addons is [I]: it was not looked for in the game there.
- Threatwarden is fixed: it probes a FontString first (TT:761-788, `loads` and `setFont`). Unspoken is also fine: `nil` counts as success (UT:558-561) and it probes a FontString (`un/AzerothUnspoken/Core/Compat.lua:402-419`) [R].
- The test mocks hide the bug: `accord/Tests/mock/20_frames.lua:388` returns `true`; `tw/Tests/mock/20_frames.lua:472` answers nothing for font objects [R]. FDCP's spec also says `SetFont` returns a result (`fdcp/docs/specs/ui-style.md:149`).
- For the kit: take the probe from TT, and the mock from tw.

**B. The blue-yellow (tritan) simulation is wrong in Accord and Unspoken.**
- Third matrix row: `accord/tools/check_colour_vision.py:28` and `un/tools/check_colour_vision.py:32` use `(0.004733, -0.691367, 1.687316)`; `tw/tools/check_colour_vision.py:30` uses `(0.004733, 0.691367, 0.303900)` and says Accord's is wrong (`:16`) [R]. Tw's is the published Machado 2009 matrix: checked against the table of the `colour-science` package on 2026-12-27.
- Re-run with tw's row [S]; minimum distances are 10 for states and graph, 7 for quest and profession:

| Accord palette `by` | states | quest | prof | graph |
|---|---|---|---|---|
| nebula | 26.8 ok | **4.1 fail** | 20.7 ok | **7.5 fail** |
| aurora | 15.0 ok | 15.0 ok | 15.0 ok | **4.0 fail** |
| accord | **7.1 fail** | **2.7 fail** | 17.1 ok | **7.5 fail** |

- Unspoken's accord theme has the same failing states value, 7.1. With the wrong matrix every value is above its minimum, so the check passes today.
- The specs quote the wrong results (for example "10.9-36.6" in `accord/docs/specs/ui-style.md` §10.2).

## 1. Summary table

| Piece | Copy to start from | Fixes / features to bring in | Wanted differences |
|---|---|---|---|
| Engine: registry, Apply, repaint | Accord | tw: repaint cache, entry reuse, `Paint`; un: protected registration; pr: lazy start | kinds `white` (tw), high contrast (pr) |
| Nebula and Aurora tokens | Accord | Aurora ok/warn/err into pr, FDCP | `control-active` value (owner) |
| Own themes | each addon | none | accord, warden, prestige, drago |
| Colour vision | Accord (structure) | tw matrix; redo `by` colours | tw extra palettes; FDCP none |
| State colours | Accord (ok/warn/err) | rename the `Theme.STATE` clash | tw threat states |
| Contrast handling | Accord `Readable` | un public helpers | tw returns a token from `OnSelection` |
| Fonts | Accord families + tw load probe | tw probe; un text size; pr/fdcp guard | script handling (Accord vs tw) |
| Font tools | tw `make_fonts.py` (pinned, hashed) | add a pinned Latin recipe | subset of Japanese font |
| Pixel, lines, shapes | un (`Line`) + Accord (`Outline`, `ShapeSlice`) | merge the two | flat vs rounded controls (owner) |
| UI scale | Accord | un text size | range 80-130 or 80-150 |
| Effects, animations, glow | Accord | none found | setting names (un `neon`) |
| Icons | Accord Material atlas tool | 20 glyphs from un, 2 from pr | each addon's icon list; tw own-drawn set |
| Shape textures | Accord | none (identical) | tw `dash`; un wedges, discs |

## 2. Piece by piece

### 2.1 Themes and token names

| Addon | Themes (order) | Default | Tokens per theme [S] |
|---|---|---|---|
| Accord (AT:191) | nebula, aurora, accord | nebula | 61 |
| Threatwarden (TT:116) | nebula, aurora, warden | nebula | 38, plus palettes outside themes |
| Unspoken (UT:140) | nebula, aurora, accord | nebula | 40 |
| Prestige (PT:122-123) | prestige, nebula, aurora | prestige | 64 (36 + 28 common) |
| FDCP (FT:71) | nebula, aurora, drago | nebula | 27 |

Token names [S]:
- **Base, all five (27):** `bg surface-1 surface-2 surface-3 raised border-subtle border border-strong text-1 text-2 text-3 on-accent accent accent-hover accent-text accent-2 neon neon-core ok warn err highlight scrim grad-1 grad-2 grad-3 grad-4`
- **Accord, tw, un:** `outline control-active`
- **Accord, tw, un, pr:** `secondary-container on-secondary-container on-error`
- **Accord, un, pr:** `inverse-surface inverse-on-surface` (tw removed them)
- **Accord, pr:** `toast-surface toast-text toast-accent toast-on-accent`
- **Accord only:** `quest-gray/green/yellow/orange/red`, `prof-gray/green/yellow/orange`, `graph-bg/line/text/text-hi/accent`, `graph-1..9`
- **tw only:** `series-1..6`. **un only:** `voice-narrator/inner/character/npc/bard/romance`. **pr only:** `family-*` (6), `cel-*` (22).

**Nebula, shared tokens: one difference** [S]: `control-active` `#2EC4A6` (AT:68, UT:53) vs `#36B7AE` (TT:73). Tw's reason: Accord's teal is only 6.3 from `ok` (`tw/docs/specs/ui-style.md` §4.5).

**Aurora: three differences** [S]:

| Token | Accord, tw, un (AT:89, TT:84, UT:79) | Prestige, FDCP (PT:103, FT:49) |
|---|---|---|
| `ok` | `#176A46` | `#1B7A50` |
| `warn` | `#835300` | `#8F5B00` |
| `err` | `#B02329` | `#C0262D` |

The darker values are a contrast fix (Accord commits 64323913, e391fcc0; tw a5b7de8) that pr and FDCP do not have. `control-active` in Aurora is `#00695F` in all three that have it. The accord theme is identical in Accord and Unspoken.

### The third theme: Accord against Warden

The third theme of the family is **Comet**, which starts from *Warden* ([ADR 0002](../adr/0002-one-look-for-the-whole-family.md)). Measured on 2026-12-27 on Accord `fc18c658` and Threatwarden `8ca9611` **[S]**. *Accord* does not follow *Warden*: it was written first (2026-11-23 and 2026-11-25), and each comes from the
logo of its addon. The same `ok`, `warn` and `on-error` are in both; every other common token differs.

| | Accord | Warden | At least |
|---|---|---|---|
| `text-3`, worst surface (`raised`) | 4.47 | 4.65 | 4.5 |
| `err`, worst surface | 4.52 | 4.70 | 4.5 |
| `outline`, worst surface | **2.65** | 3.04 | 3 |
| `control-active`, worst surface | 5.94 | 4.92 | 4.5 |
| `on-accent` on `accent` | 8.55 | 6.99 | 4.5 |
| `accent` from `warn`: normal, protan, deutan, tritan | 7.0, **2.5**, **3.3**, 4.8 | 10.5, 10.6, 10.5, 7.7 | 10 |
| `ok` from `control-active`: the same four | 10.0, 10.3, 13.5, **4.8** | 14.3, 15.9, 20.2, **4.3** | 10 |
| `ok` from `err`: the same four | 60.8, 11.0, 6.3, 62.7 | 61.5, 13.0, 8.6, 64.5 | 10 |
| red-green states, closest two: protan, deutan | 22.4, 18.2 | 27.3, 22.8 | 10 |
| blue-yellow states, closest two: tritan | **7.1** | 21.7 | 10 |
| one surface from the next (contrast) | 1.12 to 1.18 | 1.08 to 1.15 | — |

The first five rows and the last are WCAG contrast, the others CIEDE2000 distances with the published Machado matrices. *Warden* is better on almost everything. To correct in K2.1: `accent` from `warn` and
`ok` from `control-active` in the blue-yellow palette, and its surfaces, which are a little closer to each other.

### 2.2 Registry, repaint and cost

- All five keep a weak-keyed registry (AT:278, TT:418, UT:205, PT:174, FT:92) and repaint all of it on a theme change, with `pcall` around each entry [R].
- Entry kinds: `vertex color text rgb class fn`; `ink` in Accord, un, pr (AT:343, UT:292, PT:230); `white` only in tw (TT:504).
- Only tw cuts the cost: a per-repaint colour cache (TT:451), reused entry tables (no allocation) and `Theme.Paint` for pooled rows (TT:514). Its comment counts about 10,000 colour lookups per repaint. In the others a region painted once as texture and once as fill keeps both entries, so a stale colour is possible [I].
- Un protects the first paint too (`applySafely`, UT:268) and reports errors to its diagnostics; Accord and pr count failures, FDCP logs them.
- Never released [I]: the game cannot destroy regions, so weak keys free little. Lua 5.1 has no ephemeron tables, so a `fn` entry whose function captures its own region pins it (warning in the un header, UT:8-9). Accord also keeps one font family object per size key forever.
- Change notice: `THEME_CHANGED` on the addon's bus (AT:441, TT:598 with a dot call, PT:309, FT:214); un has its own append-only list `Theme.OnChange` (UT:403).
- pr only: no events, frames or font objects until a feature is on (`Theme.Start`, PT:576).

### 2.3 Colour vision

| Addon | Modes / setting | Tokens replaced | Second mark |
|---|---|---|---|
| Accord | `normal rg by`, `account.settings.vision` (AT:155-192) | ok/warn/err, quest, prof, graph | `Cue`/`WithCue` icons and pips (AT:470-508) |
| Unspoken | same names, `ui.vision` (UT:120-138) | ok/warn/err (UT:120) | icons (UT:450-458) |
| Threatwarden | `standard redgreen blueyellow`, `account.settings.palette` (TT:124-260), behind a feature switch | ok/warn/err plus state, plate, call, near palettes | marks `both/text/icons` (TT:361-386) |
| Prestige | none; high contrast only (PT:132) | 3 token swaps | [N] |
| FDCP | none | | |

Nebula and Aurora ok/warn/err palettes are identical in Accord, tw and un [S]. Warden has its own (TT:124-145). See bug B.

### 2.4 State colours

- `ok warn err` belong to the theme everywhere.
- Threatwarden also has `state-safe/warning/danger/unknown/on-state`, **the same in every theme** (TT:159-174). Addon-specific.
- **Name clash** [R]: `Theme.STATE` is the Material 3 opacity table in Accord (AT:220), un (UT:171) and pr (PT:151), but the threat colour table in tw (TT:174). The kit should keep the opacity meaning.
- Disabled content: 0.38 (AT:220, PT:151) vs 0.55 (UT:171). Un's reason: 0.38 gives 2.2:1 in Aurora.

### 2.5 Contrast handling

- `Theme.Readable` darkens a game colour on a light theme: Accord (AT:260, also turns near-white into `text-1`, AT:263-266) and tw (TT:404, no near-white rule).
- Accord and tw apply it to `rgb` text (AT:301-303, TT:431-432). Un, pr, FDCP paint the raw colour (UT:246, PT:190, FT:105), so item-quality colours can be unreadable on Aurora. Accord's fix (commits ccdfbf8e, f210cf8c) is missing there.
- Un has public `Luminance/Over/Contrast` (UT:181-200) and takes a class *file* in `ClassText` (UT:302) while the others take r,g,b (AT:352). The kit must choose one signature.
- `OnSelection` (state colours on a selected row, Accord #495): Accord swaps `ok warn err text-3` over a frame (AT:355); un also swaps `text-1 text-2 accent-text` (UT:305); tw returns a token and costs nothing (TT:387-393); pr and FDCP have none.
- sRGB threshold: 0.03928 (AT:246, UT:176) vs 0.04045 (TT:393); no visible effect.

What tests check (read, not run):

| Test | Scope |
|---|---|
| `accord/Tests/test_theme.lua` | widest: badges, selected rows, quest, scroll bar, outline 3:1, graph; `text-3` >= 3:1 (`:161-165`) |
| `tw/Tests/test_theme.lua` | contrast and CIEDE2000 distances; `text-3` >= 4.5 (`:122`) |
| `un/Tests/TestTheme.lua`, `TestLayout.lua` | 3 themes x 3 modes, registry, font probe; `text-3` 4.5 (3 on `raised`) |
| `pr/Tests/test_theme.lua` | rules table; ok/warn/err 4.5 only on `surface-1` (`:95`) |
| `fdcp/Tests/test_theme.lua` | basic rules; `text-3` 3:1 (`:72-78`) |

### 2.6 Effects, animations, glow

- Settings: `account.settings.effects/animations` (Accord, tw, pr: AT:390-391, TT:546-547, PT:258-259); FDCP `effects/animations` per profile (FT:166-167); un `ui.neon` (`NeonOn`, UT:336) and `ui.animations` (UT:340).
- `Glow/GlowShow/TextGlow` have the same logic in all five (AT:396, TT:552, UT:352, PT:264, FT:172) [R]. Un also has `Theme.Gradient` (UT:391).
- `Motion.lua` itself is outside this comparison [N].

### 2.7 Fonts

- Latin set: Outfit Regular/Medium/SemiBold, JetBrains Mono Regular/Medium, Orbitron Bold. **Byte-identical in all five** [S].
- Font object ids differ: Accord and pr add `TitleLarge`, `BodyLarge`, `MonoSmall` 10; pr adds Display 18/28; un sets a 12-point floor; tw adds compact, plate, pool and outline roles with `MonoSmall` 11; FDCP has no `TitleLarge`. `TYPE_ROLES` exists in AT:563, UT:536, PT:373 only.
- Text size: only un (`TEXT_SIZES` 100/115/130 %, main window only, UT:555-640).
- Guard if fonts are not set up yet: Accord and pr build on first use (AT:737-742, PT:422-427), tw in `Theme.Font` (TT:994), un falls back in `NewText` (UT:643), FDCP has none (FT:303).
- Font object names are the addon name + `Font` + id (AT:743, TT:991, UT:640, PT:428, FT:304): must be injected.
- Scripts:
  - Accord: one `CreateFontFamily` per alphabet, following the language (ADR 0050; AT:654-700, `Core/Locales.lua` `ApplyScriptFont`), with Noto Sans, KR, SC, TC, JP (AA:182). Not verified in game.
  - Tw: the font of a *name* follows the text itself (ADR 0035; TT:720-990, `Core/TextScript.lua`), checked by `tw/tools/check_fonts.py` (only tw).
  - Un, pr, FDCP: Latin only.
- Noto files differ [S]: `NotoSans-Regular` (118,088 bytes Accord, 167,440 tw); JP Regular (2.28 MB full Accord, 220 KB subset tw); KR and SC identical; TC only Accord; Medium/SemiBold and JP SemiBold only tw.
- `SetNonSpaceWrap` for Chinese: only Accord (AT:753).
- Loading failures: see bug A.

Font tools:
- Only `fdcp/tools/make_fonts.py` and `un/tools/make_fonts.py` cut the Latin fonts, downloading from the **unpinned** `main` branch of google/fonts with no hash (`:22`, `:24`) [R].
- Accord and pr copy from a sibling repository (`accord/tools/make_fonts.py:23`, `pr/tools/make_fonts.py:23`).
- Noto is pinned with SHA-256: `accord/tools/make_script_fonts.py`, `tw/tools/make_fonts.py:67-176`.
- The kit needs one pinned, hashed script; the sibling copy paths must go.

### 2.8 Pixel snapping, lines, outlines, shapes

- `PixelSize/Px/Crisp`: same formula everywhere, `(768 / physical height) / effective scale` (AT:528, TT:623, UT:478, PT:336, FT:239).
- Flat fill and four-side outline: only Accord (`Flat` AT:794, `LineWidth` AT:803, `Outline` AT:861, `RefreshOutlines` AT:881) and un (`Flat` UT:682, `LineWidth` UT:504, `Outline` UT:736). Tw, pr, FDCP have none.
- Un only: `Theme.Line` + `RefreshLines` (UT:496-515), 1-pixel lines re-measured on scale change (its #470), a sublayer argument and `GetVertexColor`. Accord's outline object has `SetAlpha/GetAlpha/GetPoint/GetWidth`; un's does not. Merge both.
- Scale or resolution change is watched by Accord (AT:958-959) and un (UT:829-830) only; the others measure `Px(1)` once.
- `Slice` and `Panel`: same in all (AT:967/1002, TT:1011/1029, UT:657/782, PT:444/479, FT:319/337). Stretched slice mode via `Compat` in tw (TT:1017).
- Radii: FDCP 8/12/18; tw 4/8/12/18; Accord, un, pr 4/8/12/16/18/20/28 with `SHAPES` and `ShapeSlice` (AT:986-992, UT:767-772, PT:463-469).
- `Theme.Highlight` (selection in an edit box): Accord (AT:777), un (UT:755).

### 2.9 UI scale

- Accord: `UIScale`, `FontSize` (nothing drawn under 9 points), `FitScale`, `ScalePopup`, `Rescale`, `WhenScaled` (AT:890-950); key `account.settings.windowScale` 80-130 (`accord/AzerothAccord/Core/Config.lua:200`).
- Un: `ui.windowScale` 0.8-1.5 (`un/AzerothUnspoken/Core/Config.lua:368`) plus `ui.textSize`; scaling code lives in its widgets.
- Tw: `SetScale` per window (`tw/AzerothThreatwarden/UI/Window.lua:1003`, `ReplayWindow.lua:150`, `SettingsWindow.lua:92`, `MobWindow.lua:276`); no central function.
- Pr, FDCP: no `SetScale` in their UI folders apart from animations (by search).

### 2.10 Icons

| Addon | Atlas | Content | Source |
|---|---|---|---|
| Accord | `symbols.tga` 1024x1024, 48 px cells | 157 outlined + 92 filled, own `dragon` glyph | Material Symbols Rounded + own |
| Unspoken | `symbols.tga` 512x512 | 72 + 28 | Material |
| Prestige | `symbols.tga` 512x512 | 31 + 11 | Material |
| Threatwarden | `icons.tga` 256x256, 16 px cells, `call_icons.tga`, `direction.tga` | 79 names | own-drawn (`tools/make_media.py`) |
| FDCP | `icons.tga` | 40 names = first 40 of tw's list | own-drawn |

- Same Material commit `10ecc14...` in the three `make_icons.py` (un `:34`) [R]; supersampling differs (Accord 4, un 8, pr 4).
- Not in Accord's atlas [S]: 20 glyphs of un (`history_edu handshake psychology auto_stories queue_music record_voice_over mood privacy_tip restart_alt keyboard ink_pen pause play_arrow visibility_off music_note waving_hand train speed badge library_books`), 2 of pr (`leaderboard event`). 38 of tw's names have no Accord equivalent (threat states, roles, trends, schools, playback).
- Names: Accord and pr map short aliases to glyphs (AA:135, PA:60); un uses Material names and falls back to `info`.
- `IconText` signatures differ: tw `(name,size)` with **no tint** (TA:117), so icons are white on Aurora (used at `tw/AzerothThreatwarden/UI/Settings.lua:550`); Accord/pr `(name,size,filled,r,g,b)` (AA:396, PA:132); un `(name,size,r,g,b,filled)` (UA:148); FDCP none.
- Addon-specific inside `Assets`: Accord `ACTIONS` keyed by locale keys (AA:296), role icons, emblems, banners; un voice icons.

## 3. Media and licences

| Item | Identical? | Licence / maker | Into the kit? |
|---|---|---|---|
| `rr_fill_*`, `rr_ring_*`, `rr_ring2_*`, `shadow`, `glow_s/l`, `pill`, `circle`, `circle_ring_32`, `blob_radial` | byte-identical where shared [S] | drawn by each `make_media.py`; GPL-3.0 (pr and un say "or later") | yes |
| `pill_fill/gloss/rim` | Accord = un | made by the tool of the same owner's earlier guild-finder addon, GPL-3.0 (`accord/docs/third-party.md:102`, `un/docs/third-party.md:49`); **no tool in these repos draws them** (`un/tools/make_media.py:40`) | yes, but port the drawing code |
| Outfit, JetBrains Mono | identical | SIL OFL 1.1, no reserved name | yes, with OFL files |
| Orbitron | identical | OFL 1.1, reserved name "Orbitron"; do not rename or re-cut without renaming | yes, unchanged |
| Noto Sans; Noto Sans JP/KR/SC/TC | see 2.7 | OFL 1.1; CJK ones reserve the name "Source" | optional pack |
| Material Symbols atlas and licence file | licence identical in Accord, un, pr | Apache 2.0 | yes, with licence |
| tw and FDCP `icons.tga` | | own-drawn, GPL-3.0 | tw/FDCP choice |
| Addon logos `logo_*` | differ | each project's own; Accord says not covered by GPL (`accord/docs/third-party.md:20`); Prestige all rights reserved, made with an image generator | **no** |
| Logos of a community | Accord = tw; un and FDCP differ | used with permission, not GPL | **no** (addon supplies) |
| Accord `emblem_*`, `banner_*`, `guild_finder_*` | | same owner | no (addon-specific) |
| Pr `Badges/`, `Emblem/`, `Effects/` | | all rights reserved (`Media/NOTICE.md`) | **no** |

- Prestige has a mixed licence (code GPL-3.0-or-later, art and sound all rights reserved); Unspoken too (phrases and data all rights reserved). Kit code must be GPL-3.0; decide "only" or "or later".
- Origin not documented: none found for the files proposed for the kit. The original artwork of the logos ("supplied by the owner") is not traced further.
- [N]: a file-by-file check that every media file is in every `third-party.md`; git authorship of each file to be ported.
- The Orbitron licence file contains its author's contact line; it is part of the licence and ships as is.

## 4. What the addon must supply (to be injected)

| Need | Today |
|---|---|
| Addon name and namespace | `local ADDON_NAME, ns = ...`; un uses `NS` and `RegisterModule`, pr `ns.modules`, FDCP `ns.addon` |
| Media folder | literal paths in Accord, tw, pr (their `check_addon.py` reads them); built from `ADDON_NAME` in un (UA:11) and FDCP (FA:11) |
| Font object prefix | see 2.7 |
| Settings read | theme, effects, animations, font (all); vision (Accord, un); palette, marks, activeColour (tw); highContrast (pr); windowScale, textSize |
| Setting keys | `account.settings.*` (AT:448-450, TT:604, PT:314-317), `ui.*` (un), bare `theme`, `fontSource` (FT:220, FT:281) |
| Change events | bus `:Emit` (dot call in tw); `CONFIG_CHANGED`, also profile and ready events; un listeners |
| Own themes, extra tokens per theme, extra vision tokens, default theme, order | hard-coded today |
| Theme display names | locale key in pr (PT:128), literal `name` elsewhere |
| Other modules | tw: `Compat`, `TextScript`, `Locale`, `Features`, debug sections; Accord: `Locales`, `Diagnostics`, `Bus`; un: `Compat`, `Diagnostics`, `Config`; pr: locale, `Features`; FDCP: log |
| Slash command for font debug | differs per addon |
| Small API differences | `Theme.Set` returns `"BAD_VALUE"` (FDCP), `"bad value"` (Accord, tw, pr) or a boolean (un) |
| Icon list, logos, credits art | per addon |

Suggested rule: the kit takes one `settings` adapter (`get(name)`, `onChange(fn)`, `emit(event, ...)`), a `mediaRoot`, a `fontPrefix`, and `themes`/`tokens` tables to merge in. The kit reads no saved variable itself.

**Proposed common core:** engine, Nebula and Aurora (base 27 plus `outline`, container, inverse, toast, `control-active` tokens), ok/warn/err vision palettes and cues, contrast helpers, Latin fonts with the load probe, pixel/line/outline/slice/shape functions, glow, motion switches, UI scale, shape textures, the Material icon tool.

**Proposed addon-specific:** themes accord, warden, prestige, drago; quest, prof, graph, series, voice, family, cel tokens; threat, plate, call, near palettes; logos, emblems, banners, badges; icon name lists. Optional kit module: other alphabets.

## 5. Contradictions between the five specs (owner to settle)

Note: tw and pr say "where we say nothing, Accord applies", so only their stated differences count.

| Topic | Says one thing | Says another |
|---|---|---|
| Muted text contrast | 3:1: Accord §4.2, pr §3.2, FDCP | 4.5:1: tw §4.3, un §5.2. Nebula and Aurora already reach 4.97 or more on every surface, in all five copies |
| State colours on `surface-3`/`raised` | 4.5:1: Accord, tw, un | 3:1: pr §3.2 |
| Smallest text | 10 (role), 9 drawn: Accord §9.4, §9.15; 9 in a tw badge | 12: un §6.4 (ADR 0058) |
| Disabled content | 38 %: Accord §9.2 | 55 %: un §6.2 (tw switch: whole frame 45 %) |
| Pressed layer | 10 %: Accord §9.2, un | 12 %: FDCP |
| Form control shape | flat, radius 0: Accord §9.3 (#436), un (since UI-AC2; its table still shows radius 4 and 8) | rounded: tw §4.5 ("not taken"), FDCP |
| What "on" looks like | teal `control-active`: Accord, un | theme accent, teal optional: tw §4.6 (ADR 0032); accent: pr §3.1, FDCP |
| `control-active` against `ok` | Accord's value `#2EC4A6` | tw rejects it as too close and uses `#36B7AE`; accepts a named exception in Aurora |
| Third theme and default | nebula default: Accord, tw, un, FDCP | own theme default: pr §3 (marked as an open question there) |
| Accessibility options | colour vision `normal/rg/by`: Accord §10, un §8 | `standard/redgreen/blueyellow`: tw §4.4; high contrast and reduce effects: pr §8; none: FDCP |
| Where look settings live | per account: Accord §2, tw, un, pr | per character/profile: FDCP (as Accord §2 reports it) |
| Scale | 80-130 %: Accord §9.15 | 80-150 %: un §7.1; per-window: tw |
| Icons | Material Symbols: Accord §9.10, un §6.8, pr | own-drawn sheet: tw, FDCP |
| Click target | 32 points: Accord §9.5, un §6.5 | 24 was un's older rule (ADR 0058, still in un §2.7) |

Stale text to fix, not real conflicts: un §2.4 "No third theme" and §2.1 separate windows are marked superseded by its ADR 0064; FDCP's "SetFont returns a result" is wrong (bug A).
