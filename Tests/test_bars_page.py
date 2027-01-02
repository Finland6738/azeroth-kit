"""Tests of the page on which the owner approves the bars (K2.8): tools/bars_page.py and tools/look/bars.py.

  python -X utf8 Tests/test_bars_page.py

They ask that every bar, sign and state of UI/ThemeData.lua is drawn, that everything drawn comes from there, and that the page opens without a
network. They need the packages lupa and Pillow; without Pillow they are skipped, and say so. How the page looks is checked with the eyes.
"""
import importlib.util
import math
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(ROOT, "tools"), os.path.join(ROOT, "Tests")]

import test_look as data   # noqa: E402

import bars_page   # noqa: E402
from look import bars   # noqa: E402

PILLOW = importlib.util.find_spec("PIL") is not None
PAGE = bars_page.build(data.SOURCE) if PILLOW else ""
LOOK, SIGNS = data.LOOK, data.LOOK["healthSigns"]
FILES = ("tools/bars_page.py", "tools/look/bars.py", "tools/look/bars.css")


def section(ident):
    return PAGE.split(f'id="{ident}"')[1].split("</section>")[0]


@unittest.skipUnless(PILLOW, "no Pillow: the page is not made")
class Drawn(unittest.TestCase):
    def test_every_relation(self):
        self.assertEqual({t for t, _ in bars.TONES.values()} | {b for _, b in bars.TONES.values()},
                         {t for t in data.TOKENS if re.match(r"health-(self|ally)|plate-(hostile|boss|neutral|tapped|unknown|other)", t)})
        self.assertEqual(set(re.findall(r'data-tone="(\w+)"', section("chi"))), set(bars.TONES))

    def test_every_sign(self):
        used = set(re.findall(r'class="sign s-([a-z_]+)(?:-\w+)?"', PAGE))
        drawn = [s for part in ("above", "shape", "loss") for s in SIGNS[part].values()] + [s for k in SIGNS["mark"].values() for s in k.values()]
        self.assertEqual({name for name, _ in drawn + [SIGNS["worth"]]} | set(SIGNS["who"].values()), used - {"state_safe", "state_warning", "state_danger", "crown", "dragon", "arrows_up", "coach", "block", "medical_services"})
        self.assertEqual(set(re.findall(r'data-loss="(\w+)"', section("controlli"))), set(SIGNS["loss"]))
        self.assertEqual(set(bars_page.LOSS_WORDS), set(SIGNS["loss"]))

    def test_every_sign_has_its_picture(self):
        for name in set(re.findall(r'class="sign s-([a-z_-]+)"', PAGE)):
            self.assertIn(f".s-{name}{{--m:url(data:image/png;base64,", PAGE)

    def test_the_real_size_is_large_and_small_on_three_grounds(self):
        real = section("vera")
        for ground in ("on-dark", "on-light", "on-snow"):
            part = real.split(ground)[1].split("scene real")[0]
            self.assertEqual({part.count('class="hb z-md"'), part.count('class="hb z-sm"')}, {18}, ground)

    def test_every_theme_and_palette(self):
        found = set(re.findall(r'data-theme="(\w+)" data-palette="([\w-]+)"', section("temi")))
        self.assertEqual(found, {(t["id"], p) for t in LOOK["themes"] for p in LOOK["palettes"]})

    def test_eleven_choices_with_the_first_as_the_answer(self):
        all_ = [str(n) for n in range(1, 12)]
        self.assertEqual(re.findall(r'data-decision="(\d+)"', PAGE), all_)
        self.assertEqual([v[0] for _, v in re.findall(r'class="seg lay live is-on"[^>]*data-answer="(\d+)" data-value="([^"]+)"', PAGE)], ["A"] * 11)

    def test_a_boss_has_its_colour_only_when_it_can_be_fought(self):
        """The skull is on all of them; a friend and one taken by others keep the colour of what they are to you."""
        with_skull = [bar for _, bar, _ in bars_page.who_there_is() if bar.who == "boss"]
        self.assertEqual([bar.tone for bar in with_skull], ["boss", "ally", "tapped"])

    def test_a_protection_leaves_the_health_in_the_colour_of_who_it_is(self):
        """The owner, 2026-12-29: who is invulnerable does not change the colour of the health bar."""
        artist = bars.Artist(LOOK)
        for shape, (_, edge) in SIGNS["shape"].items():
            for tone, (fill, _) in bars.TONES.items():
                plain, guarded = (re.findall(r'<rect [^>]*fill:var\(--c-([\w-]+)\)', artist.bar(bars.Bar(tone, shape=s, absorb=.2))) for s in ("", shape))
                self.assertEqual(guarded[:4], [edge, "vital-back", fill, "vital-back"], (shape, tone))
                self.assertEqual(guarded[1:], [t for t in plain[1:] if t not in ("health-edge", "health-self-back" if tone == "self" else "plate-level-6-back" if tone == "boss" else "plate-level-3-back")], (shape, tone))
                self.assertIn("health-absorb", guarded, "an amount is still said")
        shown = {bar.tone for _, bar, _ in bars_page.specials() if bar.shape == "full"}
        self.assertEqual(shown, {"self", "ally", "hostile"}, "on your yellow bar alone it would look made by the protection")

    # (the number of the level, the least and the greatest difference drawn with it): the owner, 2027-01-02
    STEPS = (("plate-level-1", -59, -7), ("plate-level-2", -6, -3), ("plate-level-3", -2, 2), ("plate-level-4", 3, 4), ("plate-level-5", 5, 6), ("plate-level-6", 7, 40))

    def drawn_level(self, bar):
        """(number, ground of the square, health, sign under the square, its disc) as tokens."""
        drawn = bars.Artist(LOOK).bar(bar)
        number, = re.findall(r'class="level"[^>]*color:var\(--c-([\w-]+)\)', drawn)
        rects = re.findall(r'<rect [^>]*fill:var\(--c-([\w-]+)\)', drawn)
        ground = re.findall(r'class="sign s-guard_\w+-filled"[^>]*background:var\(--c-([\w-]+)\)', drawn)[0] if bar.shape else rects[-1]
        disc, who = re.search(r'class="patch"[^>]*background:var\(--c-([\w-]+)\)"></i><i class="sign s-star-filled"[^>]*background:var\(--c-([\w-]+)\)', drawn).groups()
        return number, ground, rects[2], who, disc

    def test_the_square_says_the_level_and_the_rest_who_it_is(self):
        for tone, (fill, disc) in bars.TONES.items():
            for shape in ("", *SIGNS["shape"]):
                bar = bars.Bar(tone, who="elite", shape=shape)
                steps = (("plate-level-6", -59, 40),) if tone == "boss" else self.STEPS   # a boss is violet whatever its level
                for token, least, most in (("health-self", -59, 40),) if tone == "self" else steps:
                    for over in (least, most):
                        self.assertEqual(self.drawn_level(bars.replace(bar, level=str(bars.OWN + over))), (token, token + "-back", fill, fill, disc), (tone, shape, over))
                if tone == "self":   # always yellow, the owner, 2026-12-29
                    continue
                self.assertEqual(self.drawn_level(bars.replace(bar, level="??"))[:2], ("plate-level-6", "plate-level-6-back"), (tone, shape))
                hidden = ("plate-level-6", "plate-level-6-back") if tone == "boss" else ("plate-unknown", "plate-other-back")
                self.assertEqual(self.drawn_level(bars.replace(bar, level="??", known=False)), (*hidden, fill, fill, disc), (tone, shape))

    def test_both_sides_of_each_limit_are_shown(self):
        part = section("livelli")
        self.assertEqual([bars.difference(bar) for _, bar, _ in bars_page.levels()][:14], [-7, -6, -3, -2, 0, 2, 3, 4, 5, 6, 7, math.inf, None, -7])
        for token in [t for t, _, _ in self.STEPS] + ["plate-unknown"]:
            self.assertRegex(part, rf'class="level"[^>]*--c-{token}\)', token)
        self.assertEqual({t for t in re.findall(r'data-tone="(\w+)"', part)}, {"hostile", "ally", "neutral", "self", "boss"})

    def test_a_boss_is_violet_whatever_its_level(self):
        """The owner, 2027-01-02: the friendly one and the one taken by others too, told by the skull; the player's own stays yellow."""
        violet = ("plate-level-6", "plate-level-6-back")
        for tone in ("boss", "ally", "tapped", "hostile"):
            bar = bars.Bar(tone, who="boss")
            for changes in ({"level": str(bars.OWN - 20)}, {"level": str(bars.OWN)}, {"level": str(bars.OWN + 20)}, {"level": "??"}, {"level": "??", "known": False}):
                number = re.findall(r'class="level"[^>]*color:var\(--c-([\w-]+)\)', bars.Artist(LOOK).bar(bars.replace(bar, **changes)))
                self.assertEqual(number, [violet[0]], (tone, changes))
        self.assertEqual(bars.level_tokens(LOOK["levelScale"], None, boss=True), violet)
        self.assertEqual(bars.level_tokens(LOOK["levelScale"], 0, player=True, boss=True), tuple(LOOK["levelScale"]["own"]))

    def absorbed(self, health, absorb):
        """(where the white starts, how long it is, where the line starts) in parts of the bar."""
        length = LOOK["sizes"]["healthBar"]["md"]["width"] - 2
        drawn = bars.Artist(LOOK).shield(bars.Bar("ally", health=health, absorb=absorb), 0, 0, length, 10)
        found = {token: (float(x), float(w)) for x, w, token in re.findall(r'<rect x="([-\d.]+)" y="0" width="([\d.]+)" height="10" style="fill:var\(--c-([\w-]+)\)"/>', drawn)}
        white, line = found.get("health-absorb"), found.get("vital-back")
        return white and (round(white[0] / length, 2), round(white[1] / length, 2)), line and round(white[0] - line[0], 2)

    def test_what_a_shield_covers(self):
        self.assertEqual(self.absorbed(.6, .2), ((.4, .2), 1), "the end of the health, after a line of one point")
        self.assertEqual(self.absorbed(.35, .6), ((0, .35), None), "all of the health and no more, with no line")
        self.assertEqual(self.absorbed(.5, .5), ((0, .5), None))
        self.assertEqual(self.absorbed(.5, 0), (None, None))
        self.assertEqual({t for t in re.findall(r'data-tone="(\w+)"', section("scudi"))}, {"self", "ally", "hostile", "neutral", "boss"})
        self.assertEqual(section("scudi").count("--c-health-absorb"), len(bars_page.shields()))
        self.assertNotIn("--c-health-absorb", section("chi"))

    def test_the_marks_are_over_the_white(self):
        drawn = bars.Artist(LOOK).bar(bars.Bar("ally", health=1, absorb=.5))
        self.assertLess(drawn.index("--c-health-absorb"), drawn.index("--c-" + LOOK["healthMarks"]["colour"] + ")", drawn.index("--c-health-absorb")))

    def test_the_line_of_numbers(self):
        artist = bars.Artist(LOOK)
        mine = bars.Bar("self", greatest=9096, resource=("vital-mana", .5), numbers=("5.9K / 9.1K", "2.8K"))
        drawn = artist.bar(mine)
        for part in ('class="numbers"', "5.9K / 9.1K", "2.8K", "var(--c-vital-mana-text)"):
            self.assertIn(part, drawn)
        self.assertNotIn('class="numbers', artist.bar(bars.replace(mine, without=("numbers",))))
        self.assertNotIn("at-end", artist.bar(bars.replace(mine, resource=())), "no resource, no number of it")

    def test_a_flagged_player_has_the_flag_on_each_side(self):
        for tone in ("self", "ally", "hostile"):
            artist = bars.Artist(LOOK)
            flagged = artist.bar(bars.Bar(tone, who="pvp"))
            self.assertIn("s-pvp-filled", flagged, tone)
            self.assertNotIn("s-person", flagged, tone)
            self.assertIn("s-person-filled", artist.bar(bars.Bar(tone, who="player")), tone)
        self.assertIn("s-pvp-filled", section("chi"))


@unittest.skipUnless(PILLOW, "no Pillow: the page is not made")
class FromTheData(unittest.TestCase):
    def marks(self, greatest, size="md", **more):
        drawn = bars.Artist(LOOK).marks(bars.Bar("self", greatest=greatest, **more), size, 0, 0, LOOK["sizes"]["healthBar"][size]["width"] - 2)
        heights = [float(h) for h in re.findall(r'height="([\d.]+)"', drawn)]
        height = LOOK["sizes"]["healthBar"][size]["height"]
        return sum(h < height for h in heights), sum(h == height for h in heights)

    def test_the_marks(self):
        self.assertEqual(self.marks(61), (3, 0))
        self.assertEqual([self.marks(n) for n in (156, 200)], [(0, 0), (0, 0)], "from 101 to 200 there is none")
        self.assertEqual(self.marks(3400), (13, 3))
        self.assertEqual(self.marks(9096), (36, 9))
        self.assertEqual(self.marks(10000), (40, 9))
        self.assertEqual(self.marks(10001), (4, 1))
        self.assertEqual(self.marks(3400, "sm"), (0, 3))
        self.assertEqual(self.marks(999, "sm"), (4, 0))
        self.assertEqual(self.marks(3400, without=("shortMarks",)), (0, 3))
        self.assertEqual(self.marks(9096, nearest=4), (0, 9), "a choice of the page")
        self.assertEqual(self.marks(0), (0, 0), "not known")

    def test_what_a_mark_is_worth(self):
        for greatest, size, worth in ((61, "md", "20"), (999, "md", "200"), (9096, "md", "200"), (9096, "sm", "1k"), (45000, "md", "2k"),
                                      (4000000, "md", "200k"), (40000000, "md", "2m")):
            self.assertIn(f">{worth}</span>", bars.Artist(LOOK).bar(bars.Bar("hostile", greatest=greatest), size), (greatest, size))
        for greatest in (156, 200):   # no mark, so no ruler and no number
            self.assertNotIn("worth", bars.Artist(LOOK).bar(bars.Bar("hostile", greatest=greatest)))

    def test_a_value_changed_in_the_file_changes_the_page(self):
        for old, new in (('["health-self"] = "#F5D13B"', '["health-self"] = "#123456"'), ("square = 28", "square = 29")):
            source = data.SOURCE.replace(old, new, 1)
            self.assertNotEqual(source, data.SOURCE)
            self.assertNotEqual(bars_page.build(source), PAGE)

    def test_no_colour_is_written_by_hand(self):
        for name in FILES:
            text = data.read(*name.split("/"))
            self.assertNotRegex(text, r"#[0-9A-Fa-f]{6}\b", name)
            self.assertNotRegex(text, r"(?i)accord\b|threatwarden|unspoken|prestige|finland|chronicle|[A-Z]:[\\/]", name)

    def test_every_variable_that_is_used_is_made(self):
        made = set(re.findall(r"(--[a-z][\w-]*):", PAGE))
        ours = data.read("tools", "look", "bars.css") + PAGE.split("</style>")[1]
        used = {name for name, fallback in re.findall(r"var\((--[a-z][\w-]*)(,)?", ours) if not fallback}
        self.assertEqual(used - made, set())


@unittest.skipUnless(PILLOW, "no Pillow: the page is not made")
class File(unittest.TestCase):
    def test_nothing_is_loaded(self):
        self.assertNotRegex(PAGE, r"@import|url\((?!#|data:)|\bfetch\(|XMLHttpRequest|<link|<script src|https?://")

    def test_every_link_of_the_page_has_its_place(self):
        ids = re.findall(r'\bid="([^"]+)"', PAGE)
        self.assertEqual([i for i in ids if ids.count(i) > 1], [])
        self.assertEqual(set(re.findall(r'href="#([^"]+)"', PAGE)) - set(ids), set())


if __name__ == "__main__":
    unittest.main()
