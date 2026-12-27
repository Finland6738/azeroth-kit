"""Tests of tools/check_docs.py. Usage: python -X utf8 Tests/test_check_docs.py"""
import os
import subprocess
import sys
import unittest

import repos
import check_docs as docs


class Links(unittest.TestCase):
    def check(self, pages):
        return docs.link_problems(pages, lambda p: p in pages or p == "UI")

    def test_good_links(self):
        self.assertEqual(self.check({
            "A.md": "[b](docs/B.md) [h](docs/B.md#two-words--more) [own](#top) [w](https://example.com) [d](UI)\n# Top",
            "docs/B.md": "[a](../A.md)\n## Two words — more\n"}), [])

    def test_broken_links(self):
        self.assertEqual(len(self.check({"A.md": "[x](missing.md)"})), 1)
        self.assertEqual(len(self.check({"A.md": "[x](#nowhere)\n# Here"})), 1)
        self.assertEqual(len(self.check({"docs/A.md": "[x](../../outside.md)"})), 1)
        self.assertEqual(len(self.check({"A.md": "![image](missing.png)"})), 1)

    def test_code_is_not_a_link(self):
        self.assertEqual(self.check({"A.md": "`[x](missing.md)`\n```\n[x](missing.md)\n```"}), [])

    def test_line_number_counts_code(self):
        self.assertIn("A.md:4:", self.check({"A.md": "```\ncode\n```\n[x](missing.md)"})[0])

    def test_repeated_heading(self):
        self.assertEqual(docs.anchors("# One\n# One\n"), {"one", "one-1"})


class Indexes(unittest.TestCase):
    def test_missing_and_extra(self):
        found = docs.index_problems("i", "[a](0001-a.md) [c](0003-c.md)", ["0001-a.md", "0002-b.md"],
                                    r"\((\d{4}-[^)#]+\.md)")
        self.assertEqual(len(found), 2)

    def test_steps(self):
        good = "### K1.1 — A\n- Done when:\n  - [ ] It works.\n"
        self.assertEqual(docs.step_problems("p", good), [])
        self.assertEqual(len(docs.step_problems("p", good + "### K1.R — Release\n- Scope: x\n")), 1)
        self.assertEqual(docs.step_problems("p", "### Notes\ntext\n"), [])


class Privacy(unittest.TestCase):
    def test_email(self):
        self.assertEqual(len(docs.privacy_problems("a.md", "write to somebody@mail.org")), 1)
        self.assertEqual(docs.privacy_problems("a.md", "1+x@users.noreply.github.com noreply@anthropic.com"), [])

    def test_a_lookalike_address_is_refused(self):
        self.assertEqual(len(docs.privacy_problems("a.md", "x@evilusers.noreply.github.com")), 1)

    def test_font_licence_keeps_its_address(self):
        text = "Copyright somebody@mail.org"
        self.assertEqual(docs.privacy_problems("Media/Fonts/Outfit-OFL.txt", text), [])
        self.assertEqual(len(docs.privacy_problems("UI/Outfit-OFL.txt", text)), 1)

    def test_path(self):
        for text in (r"C:\Users\somebody", "c:/users/somebody", r"C:\\Users\\somebody", "/home/somebody", "/Users/Some"):
            self.assertEqual(len(docs.privacy_problems("a.py", text)), 1, text)
        self.assertEqual(docs.privacy_problems("a.md", "<WoW folder>/Interface/AddOns"), [])

    def test_names_are_whole_words_and_never_printed(self):
        found = docs.privacy_problems("a.md", "Hello Mario-Realm", ["mario"])
        self.assertEqual(len(found), 1)
        self.assertNotIn("mario", found[0].lower())
        self.assertEqual(docs.privacy_problems("a.md", "Marioland", ["mario"]), [])


class Repository(repos.Case):
    """The script on a repository that is not the kit."""

    def check(self, root, cwd, **variables):
        done = subprocess.run([sys.executable, "-I", "-X", "utf8", "-B", os.path.join(repos.TOOLS, "check_docs.py")], cwd=cwd,
                              capture_output=True, encoding="utf-8", env=dict(os.environ, **variables), timeout=60)
        return done.returncode, done.stdout + done.stderr

    def test_it_checks_the_addon_not_the_folder_of_the_kit(self):
        addon = self.repository("addon", {"BROKEN.md": "[x](missing.md)\n"})
        for cwd, variables in ((repos.KIT, {"KIT_ADDON_ROOT": addon}), (addon, {})):
            code, said = self.check(addon, cwd, **variables)
            self.assertEqual(code, 1, said)
            self.assertIn("BROKEN.md:1: broken link", said)

    def test_names_of_the_main_copy_in_a_second_working_copy_with_a_bom_and_a_percent(self):
        main = self.repository("addon", {"a.md": "Hello Zorbo\n", ".gitignore": "tools/local.ini\n"})
        self.write(main, {"tools/local.ini": "\ufeff[paths]\naddons = 100%\n[privacy]\nnames = zorbo\n"})
        second = self.path("second")
        self.git(main, "worktree", "add", "--detach", second)
        code, said = self.check(second, second)
        self.assertEqual(code, 1, said)
        self.assertIn("a.md: a name listed in tools/local.ini", said)


if __name__ == "__main__":
    unittest.main()
