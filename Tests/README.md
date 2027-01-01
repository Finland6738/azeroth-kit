# Tests

The tests of the kit itself. They run on the owner's computer, never on GitHub.

All of them: `python -X utf8 tools/run_tests.py` ([what it does](../tools/README.md#run_testspy-the-tests)). It takes every `Tests/test_*.lua` and `Tests/test_*.py`, so a new file needs no list. The tests in
Lua need Python with `lupa` (`python -m pip install lupa`), which holds a Lua 5.1.

| File | What it tests | Command |
|---|---|---|
| `test_check_docs.py` | the documentation check, also on a repository that is not the kit | `python -X utf8 Tests/test_check_docs.py` |
| `test_ship_step.py`, `test_check_pr_docs.py`, `test_release_notes.py`, `test_sync_wiki.py`, `test_install_addon.py` | one for each tool, on repositories made in temporary folders (`repos.py`): a bare repository in place of GitHub and of the wiki, a function in place of `gh`, a folder in place of the game | `python -X utf8 tools/run_tests.py test_ship_step` |
| `test_tools_in_addon.py` | the tools run by `tools/kit.py` of an addon, from the fetched copy | `python -X utf8 Tests/test_tools_in_addon.py` |
| `test_build_package.py` | `build_package.py`: the zip holds what the check of a package accepts, with the version, and no broken package is left | `python -X utf8 Tests/test_build_package.py` |
| `test_gallery.py` | [the gallery](../Gallery/README.md): its checks say what `docs/client-facts.md` says, word for word; from an empty folder, three commands fetch the kit, run its test and build the package | `python -X utf8 Tests/test_gallery.py` |
| `test_workflows.py` | the rules of the workflows: pinned actions, permissions, no tests run, no expression in a script, secrets, and the callers of the example addon | `python -X utf8 Tests/test_workflows.py` |
| `test_release_plan.py`, `test_trial_addon.py` | what a release publishes and refuses; the trial of the workflows, its commands run on the computer | `python -X utf8 Tests/test_release_plan.py` |
| `test_catalogue.py` | each of the 955 names of the catalogue has one place in one family, and the page says the same | `python -X utf8 Tests/test_catalogue.py` |
| `test_mock_*.lua` | the mock client: one test for each fact of [docs/client-facts.md](../docs/client-facts.md), each method of the widgets and of the domains, and what the tests use to move it | `python -X utf8 tools/run_tests.py mock_` |
| `test_client_facts.py` | each fact has a source, a test and a word on how sure it is; the lines for the game fit in the chat | `python -X utf8 Tests/test_client_facts.py` |
| `test_run_tests.py` | the runner, with tests that fail on purpose, break, end in silence or never end | `python -X utf8 Tests/test_run_tests.py` |
| `test_kit.py` | the entry point, on a copy of the addon in `example_addon/`, with archives made by the test, without the network | `python -X utf8 Tests/test_kit.py` |
| `test_look.py` | the data of the look: every token in every theme and palette, contrast, colours for colour blindness, sizes, and that `docs/look.md` and ADR 0004 say the same. It needs the package `lupa` | `python -X utf8 Tests/test_look.py` |
| `test_ground.lua` | classes, signals, the access to the client, the settings | `python -X utf8 tools/run_tests.py test_ground` |
| `test_theme.lua` | the theme engine: nothing keeps an old look after a change, a new theme is only a table, titles, glow, lines of one real pixel, what is let go | `python -X utf8 tools/run_tests.py test_theme.lua` |
| `test_components.lua` | what every component does, from its description: made in every case, each option set and taken away, wrong names, hidden, released and used again, long and hidden texts, a fight, the mouse and the keyboard; and each list of a family loaded with only what it says it needs. A new component is in it by itself. It is slow, so it runs [in four parts](../tools/README.md#run_testspy-the-tests) | `python -X utf8 tools/run_tests.py test_components.lua` |
| `test_components.py` | [the page of the components](../docs/components.md) agrees with them and with the catalogue; a component made up in a family made up enters a copy of the kit with new files only | `python -X utf8 Tests/test_components.py` |
| `test_base.lua`, `test_family_base.lua` | the base of the components, with some made up there; what each of the six of the family Base does by itself | `python -X utf8 tools/run_tests.py base.lua` |
| `test_chart_ground.lua` | what the charts with axes stand on, without any chart: holes and hidden values, the scales with one value, equal, negative, huge and tiny ones, powers of ten, names, time over a change to summer time, the axes changed over, words with no room | `python -X utf8 tools/run_tests.py test_chart_ground` |
| `test_areas.lua` | what a chart of lines fills: to zero, to an edge, between two lines, one on the other, fading; where they cross, holes, hidden values, curves and steps, how many pieces, the entry and the small line | `python -X utf8 tools/run_tests.py test_areas` |
| `test_round_numbers.lua` | the round charts without a chart: angles, which part is under a point, the shares, and the pieces of a slice, that their picture is never bent and that they share their corners | `python -X utf8 tools/run_tests.py test_round_numbers` |
| `test_donut_chart.lua` | the ring, the pie and the rings: one part, zero, nothing, hidden and negative values, more than six, the pointer on each edge, the legend, the middle, the entry, new data, a chart used again | `python -X utf8 tools/run_tests.py test_donut_chart` |
| `test_radar_chart.lua` | the radar and the polar area: 3 to 12 names, long ones, a missing value, equal ones, one far larger, the pointer, the legend, the entry | `python -X utf8 tools/run_tests.py test_radar_chart` |
| `test_scatter_plot.lua` | points and bubbles: where they are put, their sizes and which lie under which, the pointer at 12 and at 13, many at one place, the zones, hidden and missing values, a chart used again | `python -X utf8 tools/run_tests.py test_scatter_plot` |
| `test_heatmap.lua` | the grid: its ends and strengths, cells without a value, more cells than room, long names, the pointer, the scale of its colour, a chart used again | `python -X utf8 tools/run_tests.py test_heatmap` |
| `test_scale.lua` | the limits of the scale an addon asks: what is refused, what follows them, the least size of a text, and windows, tables and forms at 50, 75 and 200 % with no text out of its place | `python -X utf8 tools/run_tests.py test_scale.lua` |
| `test_active_colour.lua` | the colour of what is on, teal or the theme's: every component follows it at once | `python -X utf8 tools/run_tests.py test_active_colour` |
| `test_text_size.lua` | a text at a size of its own: `Theme.Font` with a number of points, and the option `fontSize` of the components, their heights, a change of font while shown, a box while the player writes | `python -X utf8 tools/run_tests.py test_text_size` |
| `test_marks.lua` | the marks along a health: their scale, those of a StatusBar whose greatest health can be read or not, and the queue that makes them | `python -X utf8 tools/run_tests.py test_marks` |
| `test_level_scale.lua` | the colours of a level beside the player's own: each limit on both sides, a level unknown, hidden or that is none | `python -X utf8 tools/run_tests.py test_level_scale` |
| `test_unit_frame.lua` | the frame of a unit: its three variants, the ways to colour the health, hidden values, dead, far, the words, the strips, a frame used again | `python -X utf8 tools/run_tests.py test_unit_frame` |
| `test_unit_set.lua` | the frames on the screen: who comes, leaves and changes place, in a fight too, with nothing protected touched; pets, target and focus; places moved, kept and reset; the frames of the game hidden and back | `python -X utf8 tools/run_tests.py test_unit_set` |
| `test_mock_secure.lua` | what the client moves by itself in a fight, on the mock client | `python -X utf8 tools/run_tests.py test_mock_secure` |
| `test_units.lua` | what the kit asks the game of a unit: who it is, a boss, class, role, level, distance, and what it gives to a frame when the game hides or refuses it | `python -X utf8 tools/run_tests.py test_units` |
| `test_cast_bar.lua` | the bar of a cast: its four looks, also when only the client can choose, the time, and what it follows: a cast stopped, interrupted, delayed, another spell that fails, another target, a bar used again | `python -X utf8 tools/run_tests.py test_cast_bar` |
| `test_two_folders.py` | an addon of two folders, [`example_two_folders/`](example_two_folders/), made from the real files of the kit: `kit.py fetch`, `check`, `check-addon`, `check-package` and `build-package` accept it and refuse the wrong ones, and its own tests load the second folder later: look, windows, Escape, what is released. It needs `lupa`; about a minute | `python -X utf8 Tests/test_two_folders.py` |
| `test_ui_files.py` | `Kit.xml` and the lists of the families name every file of `UI/`, and loading them makes nothing in the game and writes only in `ns.Kit`. It needs `lupa` | `python -X utf8 Tests/test_ui_files.py` |
| `test_letters.lua` | the font that follows the letters of a name: each alphabet, mixed and broken texts, the choices of the player while it is shown, a secret, the alphabets left out, and the components that hold a name | `python -X utf8 tools/run_tests.py test_letters` |
| `test_media.lua` | `UI/Media.lua`: the paths, and the font of the game in place of one that does not load, with stand-ins for the frames | `python -X utf8 tools/run_tests.py test_media.lua` |
| `test_media.py` | the files of `Media/`: names, places of the atlas, shapes, fonts, licences, the hashes of `Media/README.md`, that `UI/Letters.lua` says of every letter which fonts have it, and the tools making the same bytes. It needs `lupa`; the rebuild needs Pillow, fontTools and `tools/.cache/`, and is skipped without them, and the runner says why | `python -X utf8 Tests/test_media.py` |
| `test_media_alphabets.py` | the fonts of the other alphabets are made again with the same bytes; some minutes | `python -X utf8 Tests/test_media_alphabets.py` |
| `test_look_page.py` | the page of the look: the 55 components with the variants, states and sizes of the catalogue, every value from the data file, nothing loaded from outside. It needs the package `lupa` | `python -X utf8 Tests/test_look_page.py` |
| `test_media_choice_page.py` | [the page of the choices](../docs/media-choices.html): the list the owner answered on, nothing loaded from outside, and the tool making the same file. It needs `lupa`; the rebuild needs fontTools and the sources in `tools/.cache/` (or in the folder of `KIT_CHOICE_CACHE`), and is skipped without them | `python -X utf8 Tests/test_media_choice_page.py` |

`measure_theme.py` is not a test: run by hand, it says the memory of one copy of the kit and the time to paint 2,000 objects again, on this computer (`python -X utf8 Tests/measure_theme.py`, some seconds). Its last
answers are in [ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md#consequences) and in [K2.3](../docs/roadmap/K2-look.md).

`measure_families.py` says what the lists of the charts and of the tables weigh, loaded, for an addon that keeps them in a second folder (`python -X utf8 Tests/measure_families.py`, some seconds). Its answers are in [ADR 0001](../docs/adr/0001-how-the-kit-reaches-an-addon.md#consequences).

`measure_letters.py` says what a thousand names in each alphabet cost (`python -X utf8 Tests/measure_letters.py`, some seconds). Its answers are in [ADR 0006](../docs/adr/0006-how-the-code-is-built.md#what-k335-taught).

`measure_components.py` is not a test either: what 1,000 of each component cost, new and used again, on the mock client (`python -X utf8 Tests/measure_components.py`, some minutes; with `marks:` after it, only the marks along a health, half a minute, with `absorb:` only the white of a shield, and with `group:` a party and a raid on the screen, some seconds). Its answers are in
[ADR 0006](../docs/adr/0006-how-the-code-is-built.md#what-k31-taught).

`measure_lines.py` and `measure_areas.py` say what six series of a chart cost, as lines and as areas, `measure_rounds.py` what a ring, three rings, a radar and a polar area cost, and `measure_points.py` what 400 points, 60 bubbles and a heatmap cost (some seconds each). Their answers are in [K3.27](../docs/roadmap/K3-widgets.md#k327--more-lines), [K3.28](../docs/roadmap/K3-widgets.md#k328--areas) [K3.29](../docs/roadmap/K3-widgets.md#k329--round-charts) and [K3.30](../docs/roadmap/K3-widgets.md#k330--points-bubbles-and-the-heatmap).
