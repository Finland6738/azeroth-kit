"""Tests of docs/catalogue.csv against docs/catalogue.md. Usage: python -X utf8 Tests/test_catalogue.py"""
import collections
import csv
import os
import re
import unittest

DOCS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs")
WHEN = ["first version", "later", "future"]
KINDS = {"type", "same", "variant", "state", "behaviour", "part", "use", "composition"}
NOTES = ["view of an addon", "the game has one", "the client may not allow it"]
BEHAVIOUR_ONLY = {"Keyboard"}   # what every component does, and no component of its own


def names(cell):
    return set(re.findall(r"\w+", cell))


class Catalogue(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(os.path.join(DOCS, "catalogue.csv"), encoding="utf-8", newline="") as f:
            cls.rows = list(csv.DictReader(f))
        with open(os.path.join(DOCS, "catalogue.md"), encoding="utf-8") as f:
            cls.page = f.read()
        cls.when = {}
        for r in cls.rows:
            cls.when[r["component"]] = min(cls.when.get(r["component"], 9), WHEN.index(r["when"]))

    def test_every_name_is_placed_once(self):
        self.assertEqual([int(r["number"]) for r in self.rows], list(range(1, 956)))

    def test_every_row_is_complete(self):
        for r in self.rows:
            self.assertIn(r["as"], KINDS, r)
            self.assertIn(r["note"], NOTES + [""], r)
            self.assertTrue(r["family"] and re.fullmatch(r"[A-Z]\w+", r["component"]), r)

    def test_a_component_has_one_family_and_one_name_of_its_own(self):
        families = collections.defaultdict(set)
        for r in self.rows:
            families[r["component"]].add(r["family"])
        self.assertEqual({c: f for c, f in families.items() if len(f) > 1}, {})
        own = {r["component"] for r in self.rows if r["as"] in ("type", "composition")}
        self.assertEqual(set(families) - own, BEHAVIOUR_ONLY)

    def test_the_counts_of_the_page(self):
        counts = collections.Counter(r["when"] for r in self.rows)
        parts = collections.Counter(self.when.values())
        for i, (title, more) in enumerate((("First version", ""), ("Later", "more "), ("Future", "more "))):
            self.assertIn(f"| {title} | {counts[WHEN[i]]} | **{parts[i]} {more}components**", self.page)
        notes = collections.Counter(r["note"] for r in self.rows)
        for note in NOTES:
            self.assertIn(f"| `{note}` | {notes[note]} |", self.page)

    def test_the_families_of_the_page(self):
        expected = collections.defaultdict(lambda: [set(), set(), set()])
        for r in self.rows:
            expected[r["family"]][self.when[r["component"]]].add(r["component"])
        table = self.page.split("## The families")[1].split("## The first version")[0]
        found = {m[1]: [names(c) for c in m[2].split("|")]
                 for m in re.finditer(r"^\| \*\*(\w+)\*\* \| (.+) \|$", table, re.M)}
        self.assertEqual(found, dict(expected))

    def test_the_table_of_the_first_version(self):
        table = self.page.split("## The first version")[1].split("## Later and future")[0]
        self.assertEqual(set(re.findall(r"\*\*(\w+)\*\*", table)), {c for c, w in self.when.items() if w == 0})


if __name__ == "__main__":
    unittest.main()
