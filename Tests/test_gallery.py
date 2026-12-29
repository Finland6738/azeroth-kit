"""The gallery (Gallery/README.md): its checks agree with docs/client-facts.md word for word, and from an empty folder three
commands fetch the kit, run its tests and build its package, which passes the check of a package. No network: there is no tag
of the kit, so the gallery takes the local one (`kit.py use`).
Usage: python -X utf8 Tests/test_gallery.py
"""
import os
import re
import subprocess
import sys
import unittest
import zipfile

from lupa import lua51

import repos
import gallery_addon

KIT = repos.KIT
CHECKS = "Gallery/AzerothKitGallery/Checks.lua"


def read(path):
    with open(os.path.join(KIT, *path.split("/")), encoding="utf-8", newline="") as f:
        return f.read().replace("\r\n", "\n")


def cells(line):
    return [cell.strip() for cell in re.split(r"(?<!\\)\|", line)[1:-1]]


def table(value):
    return [value[i] for i in range(1, len(value) + 1)]


class Data(unittest.TestCase):
    """The data of the checks and the document say the same."""

    def setUp(self):
        self.rows = {int(c[0]): c for c in (cells(l) for l in read("docs/client-facts.md").splitlines() if re.match(r"\| \d+ \|", l))}
        lua = lua51.LuaRuntime(encoding="utf-8")
        ns = lua.eval("{}")
        lua.eval("function(text, ns) assert(loadstring(text))('AzerothKitGallery', ns) end")(read(CHECKS), ns)
        self.checks = {check["n"]: check for check in table(ns["Checks"])}

    def test_each_line_of_the_document_is_there_once_with_its_words(self):
        self.assertEqual(sorted(self.checks), sorted(self.rows))
        for n, row in self.rows.items():
            with self.subTest(line=n):
                self.assertEqual(self.checks[n]["code"], row[1].strip("`"))
                self.assertEqual(self.checks[n]["expected"], row[2])
                self.assertEqual(table(self.checks[n]["ids"]), list(dict.fromkeys(re.findall(r'"([A-Z]\d+)"', row[1]))))

    def test_each_line_says_who_runs_it_and_the_bars_are_lines_45_to_53_64_and_65(self):
        for n, check in self.checks.items():
            self.assertIn(check["mode"], ("auto", "eye", "paste"), n)
            self.assertEqual(check["group"] == "bars", 45 <= n <= 53 or n in (64, 65), n)
            if check["mode"] == "auto":
                self.assertGreater(check["wait"], 0, n)
        self.assertEqual([n for n, c in sorted(self.checks.items()) if c["mode"] == "paste"], [7])


class Copy(unittest.TestCase):
    def test_the_entry_point_of_the_gallery_is_the_one_of_the_kit(self):
        self.assertEqual(read("Gallery/tools/kit.py"), read("tools/kit.py"))


class ThreeCommands(repos.Case):
    PART = 300   # seconds for each file of the gallery's tests, which has a process of its own; alone the longest takes about 50

    def run_in(self, folder, *command, limit=300):
        done = subprocess.run([sys.executable, *command], cwd=folder, capture_output=True, encoding="utf-8",
                              errors="replace", timeout=limit)
        self.assertEqual(done.returncode, 0, f"{command}\n{done.stdout}{done.stderr}")
        return done.stdout

    def test_from_an_empty_folder_fetch_the_kit_run_the_tests_and_build_the_package(self):
        folder = self.path("empty")
        os.makedirs(folder)
        said = self.run_in(folder, "-I", "-X", "utf8", os.path.join(KIT, "tools", "gallery_addon.py"), ".")
        self.assertIn("with the local kit", said)
        said = self.run_in(folder, "-I", "-X", "utf8", "tools/kit.py", "test", "--stall", str(self.PART),
                           limit=3 * self.PART)   # eight files, four at a time: each is stopped by its own limit before this one
        self.assertRegex(said, r"\d+ passed, 0 failed, in 8 files")
        self.run_in(folder, "-I", "-X", "utf8", "tools/kit.py", "build-package")

        out = os.path.join(folder, "build", "AzerothKitGallery.zip")
        said = self.run_in(folder, "-I", "-X", "utf8", "tools/kit.py", "check-package", "--package", out)
        self.assertIn("0 problem(s)", said)
        self.run_in(folder, "-I", "-X", "utf8", "tools/kit.py", "check-addon")
        with zipfile.ZipFile(out) as archive:
            names = archive.namelist()
            toc = archive.read("AzerothKitGallery/AzerothKitGallery.toc").decode("utf-8")
        self.assertIn("AzerothKitGallery/Libs/AzerothKit/Kit.xml", names)
        self.assertIn("AzerothKitGallery/Libs/AzerothKit/UI/Theme.lua", names)
        self.assertIn("AzerothKitGallery/LICENSE", names)
        self.assertEqual([n for n in names if re.search(r"/(Tests|Mock|Gallery|tools|docs)/|\.(md|py)$", n)], [])
        self.assertRegex(toc, r"## Version: kit-\w+(\+changes)?\n")

    def test_the_folder_must_be_empty(self):
        self.write(self.tmp, {"full/a.txt": "a"})
        code, said = self.run_main(gallery_addon, self.path("full"))
        self.assertEqual(code, 1, said)
        self.assertIn("is not empty", said)

    def test_install_copies_it_in_the_folder_of_the_game(self):
        code, said = self.run_main(gallery_addon, self.path("gallery"), "--install", "--addons", self.path("none"))
        self.assertEqual(code, 1, said)
        self.assertFalse(os.path.exists(self.path("gallery")))
        addons = self.path("Game/AddOns")
        os.makedirs(addons)
        code, said = self.run_main(gallery_addon, self.path("gallery"), "--install", "--addons", addons)
        self.assertEqual(code, 0, said)
        for name in ("AzerothKitGallery.toc", "Checks.lua", "Libs/AzerothKit/Kit.xml", "Libs/AzerothKit/Media"):
            self.assertTrue(os.path.exists(os.path.join(addons, "AzerothKitGallery", name)), name)
        self.assertIn("Close the game if it is open and start it again", said)
        self.assertEqual(os.listdir(addons), ["AzerothKitGallery"])
        self.assertFalse(os.path.exists(os.path.join(addons, "AzerothKitGallery", "Libs", "AzerothKit", "Tests")))


if __name__ == "__main__":
    unittest.main()
