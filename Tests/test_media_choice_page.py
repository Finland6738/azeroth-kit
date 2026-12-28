"""Tests of the page from which the owner chooses icons and fonts (K3.15): tools/media_choice_page.py and docs/media-choices.html.

  python -X utf8 Tests/test_media_choice_page.py

They ask that every proposal has a number to answer with, that the list is the one the owner answered on, that the page opens without a
network and is small, and that the file in docs/ is the one the tool makes. Whether a proposal has entered the kit since is not their
matter. They need the package lupa. The last one needs fontTools and the
sources in tools/.cache/, or in the folder of KIT_CHOICE_CACHE: without them it is skipped, and says so. How the page looks is checked with
the eyes.
"""
import importlib.util
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(ROOT, "tools"), os.path.join(ROOT, "Tests")]

import test_look as data_of_the_look   # noqa: E402

import media_choice_data as data   # noqa: E402
import media_sources as sources   # noqa: E402

PAGE_FILE = os.path.join(ROOT, "docs", "media-choices.html")
FILES = ("tools/media_choice_page.py", "tools/media_choice_data.py", "tools/look/choices.css")
CACHE = os.environ.get("KIT_CHOICE_CACHE") or sources.CACHE

with open(PAGE_FILE, "rb") as f:
    RAW = f.read()
PAGE = RAW.decode("utf-8")
data.pin()


def missing_for_a_rebuild():
    """Why the page cannot be made again here, or None."""
    for package in ("fontTools",):
        if importlib.util.find_spec(package) is None:
            return f"no {package}"
    needed = ["Atkinson", "Lexend", "Inter", "Sora", "Nunito", "RobotoCondensed", "Cinzel", "AlegreyaSC-Bold", "Oxanium", "symbols-font",
              "symbols-codepoints", "outlined-font", "outlined-codepoints", "bootstrap-feather", "bootstrap-incognito", "bootstrap-LICENSE"]
    needed += [folder + "-OFL" for _, _, folder, *_ in data.FONTS]
    absent = [key for key in needed if not os.path.isfile(sources.cached_path(key, CACHE))]
    return f"{len(absent)} sources are not in the cache" if absent else None


class Proposals(unittest.TestCase):
    def test_every_icon_has_one_number(self):
        listed = data.icons()
        self.assertEqual([int(n) for n in re.findall(r'data-icon="(\d+)"', PAGE)], list(range(1, len(listed) + 1)))
        for number, _, name, *_ in listed:
            self.assertIn(f'data-icon="{number}"><span class="n">{number}</span><span class="name">{name} · ', PAGE)

    def test_a_useful_number_of_icons(self):
        listed = data.icons()
        self.assertTrue(60 <= len(listed) <= 150, len(listed))
        self.assertTrue(0 < sum(i[3] for i in listed) < len(listed), "recommended and optional")

    def test_the_list_the_owner_answered_on(self):
        # the numbers are what the answer and the roadmap name: a line added or moved would change what was chosen
        chosen = [*range(1, 8), *range(20, 28), *range(31, 37), *range(41, 46), *range(49, 53), *range(58, 64), *range(66, 69), 70, 82, 83]
        self.assertEqual([i[0] for i in data.icons() if i[3]], chosen)
        self.assertEqual(len(data.icons()), 96)
        names = [i[2] for i in data.icons()]
        self.assertEqual([n for n in set(names) if names.count(n) > 1], [])

    def test_no_two_with_one_meaning(self):
        meanings = [i[5].lower() for i in data.icons()]
        self.assertEqual([m for m in set(meanings) if meanings.count(m) > 1], [])

    def test_bootstrap_only_beside_a_material_one(self):
        names = {i[2] for i in data.icons()}
        for name, near in data.BOOTSTRAP.items():
            self.assertIn(name, names)
            self.assertIn(f"Material: {near} ", PAGE)

    def test_the_families_of_fonts(self):
        codes = re.findall(r'data-font="(F\d+)"', PAGE)
        self.assertEqual(codes, [one[0] for one in data.FONTS])
        self.assertTrue(6 <= len(codes) <= 10)
        self.assertLessEqual(sum(one[5] for one in data.FONTS), 3, "recommended")

    def test_each_font_on_each_theme_beside_that_of_today(self):
        for part in PAGE.split('data-font="')[1:]:
            code, card = part.split('"', 1)
            card = card.split("</article>")[0]
            for theme in data_of_the_look.LOOK["themes"]:
                self.assertEqual(card.count(f'class="theme t-{theme["id"]}"'), 1, code)
            self.assertEqual(card.count('<div class="who">Oggi · '), 3, code)
            self.assertEqual(card.count(f'<div class="who">{code} · '), 3, code)

    def test_every_question_has_an_answer_proposed(self):
        parts = PAGE.split('data-question="')[1:]
        self.assertTrue(parts)
        for number, part in enumerate(parts, 1):
            self.assertTrue(part.startswith(f'Q{number}"'))
            self.assertIn("Consiglio:", part.split("</div>")[0])


class File(unittest.TestCase):
    def test_small(self):
        self.assertLess(len(RAW), 2 * 1024 * 1024)
        self.assertNotIn(b"\r\n", RAW)

    def test_nothing_is_loaded_and_nothing_links_out(self):
        self.assertNotRegex(PAGE, r'@import|url\((?!data:)|\bfetch\(|XMLHttpRequest|<link|<script src| src="|href="(?!#)')

    def test_every_colour_the_page_uses_is_in_each_theme(self):
        used = set(re.findall(r"var\((--c-[a-z0-9-]+)\)", PAGE))
        for theme in data_of_the_look.LOOK["themes"]:
            block = re.search(r"\.t-%s\{([^}]*)\}" % theme["id"], PAGE)[1]
            self.assertEqual({u for u in used if u + ":" not in block}, set(), theme["id"])

    def test_every_link_of_the_page_has_its_place(self):
        ids = re.findall(r'\bid="([^"]+)"', PAGE)
        self.assertEqual([i for i in ids if ids.count(i) > 1], [])
        self.assertEqual(set(re.findall(r'href="#([^"]+)"', PAGE)) - set(ids), set())

    def test_the_tool_names_no_addon_and_writes_no_colour(self):
        for name in FILES:
            text = data_of_the_look.read(*name.split("/"))
            self.assertNotRegex(text, r"#[0-9A-Fa-f]{6}\b", name)
            self.assertNotRegex(text, r"(?i)accord\b|threatwarden|unspoken|prestige|finland|chronicle|\b[A-Z]:[\\/]", name)


@unittest.skipIf(missing_for_a_rebuild(), f"the page is not made again: {missing_for_a_rebuild()}")
class Rebuild(unittest.TestCase):
    def test_the_file_is_the_one_the_tool_makes(self):
        import media_choice_page
        with open(os.path.join(ROOT, "UI", "ThemeData.lua"), encoding="utf-8") as f:
            made = media_choice_page.build(f.read(), CACHE, download=False)
        self.assertEqual(made, PAGE, "run python -X utf8 tools/media_choice_page.py again")


if __name__ == "__main__":
    unittest.main()
