"""Tests of docs/catalogue.csv against docs/catalogue.md. Usage: python -X utf8 Tests/test_catalogue.py"""
import collections
import csv
import os
import re
import unittest

DOCS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs")
RESULTS = {"First version": "first version", "Later": "later", "In an addon": "in an addon",
           "The game has it": "the game has it", "No": "no"}
KINDS = {"type", "same", "variant", "state", "behaviour", "part", "use", "composition"}


class Catalogue(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(os.path.join(DOCS, "catalogue.csv"), encoding="utf-8", newline="") as f:
            cls.rows = list(csv.DictReader(f))
        with open(os.path.join(DOCS, "catalogue.md"), encoding="utf-8") as f:
            cls.page = f.read()

    def of(self, result):
        return {r["component"] for r in self.rows if r["result"] == result and r["component"]}

    def test_every_name_is_placed_once(self):
        self.assertEqual([int(r["number"]) for r in self.rows], list(range(1, 956)))

    def test_every_row_is_complete(self):
        for r in self.rows:
            self.assertIn(r["result"], RESULTS.values(), r)
            placed = r["result"] in ("first version", "later")
            self.assertEqual(bool(r["component"]), placed, r)
            self.assertTrue(r["as"] in KINDS if placed else r["as"] == "", r)

    def test_the_counts_of_the_page(self):
        counts = collections.Counter(r["result"] for r in self.rows)
        for title, result in RESULTS.items():
            self.assertIn(f"| {title} | {counts[result]} |", self.page)

    def test_the_components_of_the_page(self):
        first = self.of("first version")
        later = self.of("later") - first
        table = self.page.split("## The first version")[1].split("## Later")
        self.assertEqual(set(re.findall(r"\*\*(\w+)\*\*", table[0])), first)
        self.assertEqual(set(re.findall(r"\w+", table[1].strip().split("\n\n")[0])), later)
        self.assertIn(f"**{len(first)} components**", self.page)
        self.assertIn(f"**{len(later)} more components**", self.page)


if __name__ == "__main__":
    unittest.main()
