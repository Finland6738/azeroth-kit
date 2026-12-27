"""Tests of tools/release_notes.py. Usage: python -X utf8 Tests/test_release_notes.py"""
import os
import unittest

import repos
import release_notes as notes

URL = "https://github.com/owner/name"
SAMPLE = "# Changelog\n\n## [Unreleased]\n\n- b\n\n## [0.9.0] - 2026-01-01\n\n- a\n"


class Notes(unittest.TestCase):
    def test_the_section_of_a_tag(self):
        self.assertEqual(notes.notes_for("v0.9.0", SAMPLE, URL), ("- a\n", "0.9.0"))
        self.assertEqual(notes.notes_for("v0.9.0-beta.1", SAMPLE, URL)[1], "0.9.0")
        self.assertEqual(notes.notes_for("v1.0.0", SAMPLE, URL), ("- b\n", "Unreleased"))
        plain = "## Unreleased\n\n## 0.2.0 - 2026-01-01\n\n- c\n"
        self.assertEqual(notes.notes_for("v0.2.0", plain, URL), ("- c\n", "0.2.0"))
        text, used = notes.notes_for("v1.0.0", "# Changelog\n", URL)
        self.assertIsNone(used)
        self.assertIn(f"]({URL}/blob/v1.0.0/CHANGELOG.md)", text)

    def test_links_work_outside_the_repository(self):
        body = ("## 1.0.0\n\n[a](docs/x.md#two) [b](/docs/y.md) ![i](./img/a.png \"T\") [c](#here) [web](https://semver.org/) "
                "[up](../out.md) `[code](docs/z.md)`\n```\n[f](docs/z.md)\n```\n[ref]: docs/r.md\n")
        said = notes.notes_for("v1.0.0", body, URL)[0]
        for wanted in (f"[a]({URL}/blob/v1.0.0/docs/x.md#two)", f"[b]({URL}/blob/v1.0.0/docs/y.md)",
                       f'![i]({URL}/raw/v1.0.0/img/a.png "T")', f"[c]({URL}/blob/v1.0.0/CHANGELOG.md#here)",
                       "[web](https://semver.org/)", "[up](../out.md)", "`[code](docs/z.md)`", "```\n[f](docs/z.md)\n```",
                       f"[ref]: {URL}/blob/v1.0.0/docs/r.md"):
            self.assertIn(wanted, said)

    def test_long_notes_are_cut_at_a_line_with_a_link(self):
        long = "## 1.0.0\n\n```\n" + "a line of the list\n" * 8000 + "```\n"
        said = notes.notes_for("v1.0.0", long, URL)[0]
        self.assertLessEqual(len(said), notes.MAX_NOTES)
        self.assertGreater(len(said), notes.MAX_NOTES - 100)
        self.assertIn("a line of the list\n```\n\n...", said)
        self.assertTrue(said.endswith(f"[CHANGELOG.md]({URL}/blob/v1.0.0/CHANGELOG.md).\n"))
        self.assertEqual(notes.cut("short\n", URL), "short\n")


class Command(repos.Case):
    def test_from_a_second_working_copy_with_a_bom(self):
        main = self.repository("repo", {"CHANGELOG.md": "\ufeff## [Unreleased]\n\n- [d](docs/d.md) 100%\n"})
        self.git(main, "remote", "add", "origin", "https://github.com/owner/name.git")
        second = self.path("second")
        self.git(main, "worktree", "add", "--detach", second)
        out = self.path("notes.md")
        code, said = self.run_main(notes, "v1.0.0", "--out", out, "--root", second)
        self.assertEqual(code, 0, said)
        self.assertEqual(self.read("notes.md"), f"- [d]({URL}/blob/v1.0.0/docs/d.md) 100%\n")

        code, said = self.run_main(notes, "--promote", "1.0.0", "--date", "2026-02-02", "--root", second)
        self.assertEqual(code, 0, said)
        self.assertEqual(self.read("second/CHANGELOG.md"),
                         "## [Unreleased]\n\n## [1.0.0] - 2026-02-02\n\n- [d](docs/d.md) 100%\n")
        for arguments in (("--promote", "1.0.0"), ("--promote", "1.1.0"), ("--promote", "v2"), ("1.0.0",)):
            self.assertEqual(self.run_main(notes, *arguments, "--root", second)[0], 1, arguments)
        self.assertTrue(os.path.isfile(out))


if __name__ == "__main__":
    unittest.main()
