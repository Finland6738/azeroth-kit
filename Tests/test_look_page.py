"""Tests of the page on which the owner approves the look (K2.2): tools/look_page.py and tools/look/.

  python -X utf8 Tests/test_look_page.py

They ask three things: that every component of the first version is there with all the catalogue says of it, that everything drawn comes
from UI/ThemeData.lua, and that the page opens without a network. They need the package lupa, and no font and no icon: those are asked only
for the message that says they are missing. How the page looks is checked with the eyes.
"""
import copy
import csv
import os
import re
import sys
import unittest
from html.parser import HTMLParser

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(ROOT, "tools"), os.path.join(ROOT, "Tests")]

import look_page   # noqa: E402
import test_look as data   # noqa: E402

CLICK = {"normal", "hover", "focus", "pressed", "disabled"}
# Those a player clicks as one thing. The others are made of these, or answer to nothing.
CLICKABLE = {"Button", "IconButton", "SegmentedButtons", "Checkbox", "RadioGroup", "Switch", "Select", "Slider", "TextBox", "TextArea", "Navigation", "Menu", "Tabs",
             "Chip", "Card", "Disclosure", "List", "Table", "IconSlot"}
WITHOUT_TEXT = {"Icon", "Divider", "Layout", "Skeleton", "Spinner", "Keyboard", "IconButton", "AppearanceForm"}
FILES = ["tools/look_page.py", *(f"tools/look/{f}" for f in ("draw.py", "samples.py", "kit.css", "page.css", "page.js"))]


class Reader(HTMLParser):
    """The components of the page with their cases, every attribute that loads something, and every class."""

    def __init__(self, page):
        super().__init__()
        self.components, self.loads, self.classes, self.sets, self.ids = {}, [], set(), {}, []
        self.feed(page)

    def handle_starttag(self, tag, attributes):
        a = dict(attributes)
        self.classes |= set((a.get("class") or "").split())
        self.loads += [a[k] for k in ("src", "href", "srcset", "action", "data") if a.get(k)]
        if "id" in a:
            self.ids.append(a["id"])
        if "data-set" in a:
            self.sets.setdefault(a["data-set"], set()).add(a["data-value"])
        if "data-component" in a:
            self.cases = []
            self.components[a["data-component"]] = (a["data-family"], tuple(a["data-sizes"].split()), self.cases)
        if "data-state" in a and "data-shows" in a:
            self.cases.append((a["data-variant"], a["data-state"], [w for w in a["data-shows"].split("|") if w], "data-long" in a))


def first_version():
    """{component: (variants, more words, sizes)} from the table of docs/catalogue.md. A row of two components belongs to both."""
    def words(cell):
        return [w.strip() for w in re.split(r"[,;]", cell.split(":")[0]) if w.strip() not in ("", "—")]
    out = {}
    for names, variants, more, sizes, _ in data.rows(data.read("docs", "catalogue.md"), "## The first version")[1:]:
        for name in re.findall(r"\*\*(\w+)\*\*", names):
            out[name] = (words(variants), words(more), ("sm", "md") if sizes == "by role" else tuple(words(sizes)), len(re.findall(r"\*\*(\w+)\*\*", names)))
    return out


def variables(page, selector):
    """The CSS variables of a rule."""
    found = {}
    for rule in re.findall(r"(?:^|\n|\})" + re.escape(selector) + r"\{([^}]*)\}", page):
        found.update(v.split(":", 1) for v in rule.split(";") if v.startswith("--"))
    return found


SOURCE = data.SOURCE
PAGE = look_page.build(SOURCE)
SEEN = Reader(PAGE)


class Components(unittest.TestCase):
    def test_they_are_those_of_the_catalogue(self):
        with open(os.path.join(ROOT, "docs", "catalogue.csv"), encoding="utf-8", newline="") as f:
            expected = {r["component"]: r["family"] for r in csv.DictReader(f) if r["when"] == "first version"}
        self.assertEqual({n: family for n, (family, _, _) in SEEN.components.items()}, expected)
        self.assertEqual(len(expected), 46)

    def test_each_has_the_variants_the_words_and_the_sizes_of_the_catalogue(self):
        shared = {}
        for name, (variants, more, sizes, together) in first_version().items():
            _, drawn_sizes, cases = SEEN.components[name]
            self.assertEqual(drawn_sizes, sizes, name)
            drawn, shown = {c[0] for c in cases} - {""}, {w for c in cases for w in c[2]} | {c[1] for c in cases}
            if together > 1:   # one row for two or three: their words are counted together
                row = shared.setdefault(tuple(variants), (set(), set(), variants, more))
                row[0].update(drawn)
                row[1].update(shown)
            else:
                self.assertEqual(set(variants) - drawn - shown, set(), name)
                self.assertEqual(drawn - set(variants), set(), name)
                self.assertEqual(set(more) - shown, set(), name)
        for drawn, shown, variants, more in shared.values():
            self.assertEqual(set(variants) - drawn, set())
            self.assertEqual(set(more) - shown, set(), variants)

    def test_what_is_clicked_has_every_state_of_a_click(self):
        for name in CLICKABLE:
            self.assertEqual(CLICK - {c[1] for c in SEEN.components[name][2]}, set(), name)

    def test_every_state_of_the_data_is_drawn(self):
        drawn = {c[1] for _, _, cases in SEEN.components.values() for c in cases}
        self.assertEqual(set(data.LOOK["stateOrder"]) - drawn - {"dragged"}, set())
        self.assertIn("is-dragged", SEEN.classes)
        self.assertEqual(drawn - set(data.LOOK["stateOrder"]) - {"normal"}, set())

    def test_each_with_a_text_has_a_long_one(self):
        self.assertEqual({n for n, (_, _, cases) in SEEN.components.items() if not any(c[3] for c in cases)} - WITHOUT_TEXT, set())

    def test_an_id_is_used_once(self):
        self.assertEqual([i for i in SEEN.ids if SEEN.ids.count(i) > 1], [])


class FromTheData(unittest.TestCase):
    def test_every_colour_in_every_theme_palette_and_contrast(self):
        for theme in data.LOOK["themes"]:
            for palette in data.LOOK["palettes"]:
                for high in (False, True):
                    found = variables(PAGE, "." + look_page.look_class(theme["id"], palette, high))
                    for token in data.TOKENS:
                        value = look_page.value_of(data.LOOK, theme, palette, token, high)
                        self.assertEqual(found[f"--c-{token}"], look_page.css_colour(value))
                        colour = value if isinstance(value, str) else value[0]
                        self.assertEqual(data.rgb(colour), data.rgb(data.hex_of(data.colour_of(data.LOOK, theme, palette, token, high))), (theme["id"], palette, token))

    def test_the_switches_offer_every_choice(self):
        self.assertEqual(SEEN.sets["theme"], {t["id"] for t in data.LOOK["themes"]})
        self.assertEqual(SEEN.sets["palette"], set(data.LOOK["palettes"]))
        self.assertEqual(SEEN.sets["size"], set(data.LOOK["sizeOrder"]))
        self.assertEqual(SEEN.sets["eyes"], {"none", *data.MATRICES})
        for key in ("high", "moves", "effects"):
            self.assertEqual(len(SEEN.sets[key]), 2, key)

    def test_a_colour_changed_in_the_file_changes_the_page(self):
        old = data.LOOK["themes"][0]["colours"]["surface-1"]
        source = SOURCE.replace(old, "#123456", 1)
        self.assertNotEqual(source, SOURCE)
        page = look_page.build(source)
        self.assertNotIn("#123456", PAGE)
        self.assertIn("--c-surface-1:#123456", page)

    def test_a_size_a_radius_a_state_and_a_text_change_the_page(self):
        look = copy.deepcopy(data.LOOK)
        look["sizes"]["control"]["md"]["height"] = 77
        look["radius"]["button"] = 3
        look["states"]["hover"]["layer"] = 0.33
        look["type"]["body-medium"]["size"] = 41
        look["space"]["md"] = 13
        css = "\n".join((look_page.css_sizes(look), look_page.css_constants(look)))
        for piece in ("--z-control-height:77px", "--r-button:3px", "--st-hover-layer:33%", "--ty-body-medium:41px/", "--s-md:13px"):
            self.assertIn(piece, css)
            self.assertNotIn(piece, PAGE)

    def test_every_variable_that_is_used_is_made(self):
        made = set(re.findall(r"(--[a-z][\w-]*):", PAGE))
        used = {name for name, fallback in re.findall(r"var\((--[a-z][\w-]*)(,)?", PAGE) if not fallback}
        self.assertEqual(used - made, set())

    def test_no_value_of_the_look_is_written_by_hand(self):
        for name in FILES:
            text = data.read(*name.split("/"))
            if name.endswith((".py", ".js")):
                text = "\n".join(line for line in text.splitlines() if "SHA256 =" not in line)
            self.assertNotRegex(text, r"#[0-9A-Fa-f]{6}\b", name)
            if name.endswith(".css"):
                self.assertNotRegex(text, r"#(?!eyes-)[0-9A-Fa-f]{3,8}\b|\b(?:rgba?|hsla?|oklch|lab)\(|(?<![\w-])(?:white|black|red|green|blue|grey|gray)(?![\w-])", name)
                self.assertNotRegex(text, r"font-size|font:\s*[\d.]", name)
                self.assertNotRegex(text, r"radius:[^;}]*[1-9][^;}]*(?:px|rem)", name)
        # Lengths in the pieces: only a variable, a part of one, or the width of a sample.
        self.assertNotRegex(data.read("tools", "look", "kit.css").replace("*1px", ""), r"\d(?:px|rem|pt)\b")

    def test_the_eyes_are_the_published_matrices(self):
        for name, matrix in data.MATRICES.items():
            values = [float(v) for v in re.search(f'id="eyes-{name}" color-interpolation-filters="linearRGB"><feColorMatrix values="([^"]*)"', PAGE)[1].split()]
            self.assertEqual([tuple(values[i:i + 3]) for i in (0, 5, 10)], [tuple(r) for r in matrix])


class Compared(unittest.TestCase):
    """What is beside the data comes from the documents."""

    def test_the_theme_comet_starts_from(self):
        theme = look_page.older_theme(data.LOOK, data.read("docs", "look.md"))
        table = {r[0]: r[1] for r in data.rows(data.read("docs", "look.md"), f"### Comet beside {theme['name']}")[1:] if r[1].startswith("`#")}
        self.assertGreater(len(table), 5)
        self.assertEqual(theme["colours"]["surface-1"], table["`surface-1`"].strip("`"))
        self.assertIn(".l-before-comet-standard-usual", PAGE)

    def test_aurora_before_its_corrections(self):
        theme, changes = look_page.theme_before(data.LOOK, data.read("docs", "look.md"))
        self.assertEqual(sorted(changes), ["", "blue-yellow"])
        self.assertNotEqual(data.too_close(data.LOOK, [theme]), [])
        self.assertEqual(data.too_close(data.LOOK, [data.LOOK["themes"][1]]), [])
        # The page draws the four pairs that were too close, and each is far enough now.
        self.assertEqual(len(re.findall(r"distanza \d", PAGE)), 8)

    def test_the_proposed_colours_of_the_bars_keep_the_rules_of_a_group(self):
        look = look_page.with_vital(data.LOOK, data.read("docs", "adr", "0004-the-rules-of-the-look.md"))
        group = look["groups"][-1]
        self.assertEqual(group["tokens"], [f"vital-{n}" for n in ("health", "mana", "rage", "energy", "experience", "shield", "back")])
        self.assertEqual(data.missing_or_wrong(look) + data.unreadable(look) + data.too_close(look), [])
        self.assertNotIn(group["id"], [g["id"] for g in data.LOOK["groups"]], "accepted: the page does not need the proposal any more")

    def test_six_decisions_the_new_one_first(self):
        self.assertEqual(re.findall(r'data-decision="(\d)"', PAGE), list("612345"))
        chosen = re.findall(r'class="seg lay live is-on"[^>]*data-answer="(\d)" data-value="(\w)"', PAGE)
        self.assertEqual(dict(chosen), {"1": "A", "2": "A", "3": "A", "4": "A", "5": "B"}, "what the owner chose, and nothing for the new one")
        self.assertEqual(PAGE.count("consigliata"), 1)


class File(unittest.TestCase):
    def test_nothing_is_loaded(self):
        self.assertEqual([u for u in SEEN.loads if not u.startswith("#")], [])
        self.assertNotRegex(PAGE, r"@import|url\((?!#|data:)|\bfetch\(|XMLHttpRequest|<link|<script src")
        self.assertNotRegex(re.sub(r'xmlns="[^"]*"', "", PAGE), r"https?://")

    def test_every_link_of_the_page_has_its_place(self):
        self.assertEqual({u[1:] for u in SEEN.loads if u.startswith("#")} - set(SEEN.ids), set())

    def test_it_says_what_is_missing(self):
        for font in data.LOOK["fonts"].values():
            self.assertRegex(PAGE, "Mancano questi caratteri[^<]*" + re.escape(font["file"]))
        self.assertRegex(PAGE, r"Mancano \d+ disegni delle icone")
        self.assertNotIn("Mancano", look_page.samples.missing_note([], []))

    def test_an_icon_is_one_of_the_rules(self):
        names = {r[0].strip("`") for r in data.rows(data.read("docs", "look.md"), "## Icons") if r[0].startswith("`")}
        used = {re.sub(r"^i-|-f$", "", u[1:]) for u in SEEN.loads if u.startswith("#i-")}
        self.assertEqual(used - names, set())

    def test_no_addon_and_no_folder_is_named(self):
        for name in FILES:
            self.assertNotRegex(data.read(*name.split("/")), r"(?i)accord\b|threatwarden|unspoken|prestige|finland|chronicle|[A-Z]:[\\/]", name)

    def test_the_same_data_give_the_same_page(self):
        self.assertEqual(look_page.build(SOURCE), PAGE)


if __name__ == "__main__":
    unittest.main()
