"""Tests of tools/check_pr_docs.py. Usage: python -X utf8 Tests/test_check_pr_docs.py"""
import unittest

import repos
import check_pr_docs as rule

FOLDERS = ["Addon", "Addon_Extra"]


class Rule(unittest.TestCase):
    def kept(self, files, labels=()):
        return rule.evaluate(files, list(labels), FOLDERS)[0]

    def test_the_rule(self):
        self.assertTrue(self.kept(["docs/x.md", "tools/a.py", "Addon.txt"]))
        self.assertFalse(self.kept(["Addon/Core.lua"]))
        self.assertFalse(self.kept(["Addon_Extra\\Core.lua", "CHANGELOG.md"]))
        self.assertFalse(self.kept(["Addon/Core.lua", "README.md"]))
        for document in ("docs/wiki/Home.md", "README.md", "README.it.md", "ROADMAP.md", "Addon/PACK.md"):
            self.assertTrue(self.kept(["Addon/Core.lua", "CHANGELOG.md", document]), document)
        self.assertTrue(self.kept(["Addon/PACK.md"]))
        self.assertTrue(self.kept(["Addon/Core.lua"], ["no-docs-needed"]))


class Command(repos.Case):
    def test_what_differs_from_the_base_in_a_second_working_copy(self):
        main = self.repository("repo", repos.ADDON)
        second = self.path("second")
        self.git(main, "worktree", "add", "-b", "step/x", second)

        def check(*arguments):
            return self.run_main(rule, "--root", second, "--base", "main", *arguments)

        self.assertEqual(check()[0], 0)
        self.write(second, {"ExampleAddon/New.lua": "-- new\n"})   # not committed yet counts too
        self.assertEqual(check()[0], 1)
        self.commit(second, {"CHANGELOG.md": "x\n", "docs/a.md": "a\n"})
        self.assertEqual(check()[0], 0)

    def test_lists_of_files_and_labels_with_a_bom(self):
        root = self.repository("repo", repos.ADDON)
        self.write(self.tmp, {"files.txt": "\ufeffExampleAddon/Core.lua\n", "labels.txt": "\ufeffno-docs-needed\n"})
        arguments = ("--root", root, "--files", self.path("files.txt"))
        self.assertEqual(self.run_main(rule, *arguments)[0], 1)
        self.assertEqual(self.run_main(rule, *arguments, "--labels", self.path("labels.txt"))[0], 0)
        self.assertEqual(self.run_main(rule, "--root", self.path("nothing"))[0], 2)


if __name__ == "__main__":
    unittest.main()
