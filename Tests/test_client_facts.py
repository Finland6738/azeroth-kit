"""Tests of docs/client-facts.md: each fact has a test and says how sure it is, and the lines for the game can be typed.
Usage: python -X utf8 Tests/test_client_facts.py"""
import os
import re
import unittest

from lupa import lua51

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAGE = "docs/client-facts.md"
LEVELS = {"seen", "read", "guessed", "unknown", "chosen"}


def read(path):
    with open(os.path.join(KIT, *path.split("/")), encoding="utf-8") as f:
        return f.read()


def cells(line):
    return [cell.strip() for cell in re.split(r"(?<!\\)\|", line)[1:-1]]


class ClientFacts(unittest.TestCase):
    def setUp(self):
        page = read(PAGE)
        self.facts, self.checks = [], []
        for line in page.splitlines():
            if re.match(r"\| [A-Z]\d+ \|", line):
                self.facts.append(cells(line))
            elif re.match(r"\| \d+ \|", line):
                self.checks.append(cells(line))
        self.ids = [fact[0] for fact in self.facts]
        self.assertGreater(len(self.facts), 40)
        self.assertGreater(len(self.checks), 10)

    def test_each_fact_has_its_source_and_says_how_sure_it_is(self):
        self.assertEqual(len(self.ids), len(set(self.ids)), "an id is used twice")
        for fact in self.facts:
            self.assertEqual(len(fact), 6, fact)
            self.assertNotIn("", fact, fact[0])
            self.assertIn(fact[5], LEVELS, fact[0])
            if fact[4].startswith("none"):
                self.assertIn(fact[5], ("guessed", "unknown"), f"{fact[0]} has no source")

    def test_each_fact_has_a_test_and_each_test_a_fact(self):
        tested = set()
        for name in os.listdir(os.path.join(KIT, "Tests")):
            if re.fullmatch(r"test_mock_\w+\.lua", name):
                tested.update(re.findall(r'\bit\("([A-Z]\d+) ', read("Tests/" + name)))
        self.assertEqual(sorted(tested), sorted(self.ids))

    def test_a_fact_named_in_the_mock_client_is_in_the_page(self):
        for folder, _, names in os.walk(os.path.join(KIT, "Mock")):
            for name in names:
                if name.endswith(".lua"):
                    path = os.path.relpath(os.path.join(folder, name), KIT).replace(os.sep, "/")
                    self.assertLessEqual(set(re.findall(r"\b[BCDEGHIJKMNOQRSTVWXYZ]\d+\b", read(path))), set(self.ids), path)

    def test_what_is_guessed_or_unknown_is_asked_to_the_game(self):
        asked = set(re.findall(r'"([A-Z]\d+)"', " ".join(check[1] for check in self.checks)))
        # or by a step of the walk through the components, which the fact names
        steps = set(re.findall(r'\bid = "(\w+)"', read("Gallery/AzerothKitGallery/Stops.lua")))
        for fact in self.facts:
            named = set(re.findall(r"[Tt]he step `(\w+)` of the gallery", fact[4]))
            self.assertLessEqual(named, steps, fact[0])
            if named:
                asked.add(fact[0])
        self.assertLessEqual(asked, set(self.ids))
        self.assertEqual([fact[0] for fact in self.facts if fact[5] in ("guessed", "unknown") and fact[0] not in asked], [])

    def test_the_lines_for_the_game_can_be_typed(self):
        lua = lua51.LuaRuntime(encoding=None)
        for number, line, _ in self.checks:
            self.assertRegex(line, r"^`/run [^`]+`$", number)
            line = line.strip("`")
            self.assertLessEqual(len(line.encode()), 255, f"line {number}: the chat takes 255 bytes")
            lua.compile(line.removeprefix("/run ").encode())


if __name__ == "__main__":
    unittest.main()
