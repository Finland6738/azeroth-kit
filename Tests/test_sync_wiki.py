"""Tests of tools/sync_wiki.py, with a bare repository in the place of the wiki. Usage: python -X utf8 Tests/test_sync_wiki.py"""
import os
import unittest
from unittest import mock

import repos
import sync_wiki

PAGE = ("\ufeff# Home 100%\r\n\r\n![i](../img/a.png) <img src=\"../img/b.png\"> [p](Other) [q](Other.md) "
        "[r](../adr/x.md#y) [w](https://example.com)\r\n")


class Wiki(repos.Case):
    def setUp(self):
        super().setUp()
        self.repo = self.repository("repo", {"docs/wiki/Home.md": PAGE, "docs/wiki/Other.md": "other\n",
                                             "docs/img/a.png": b"a", "docs/img/b.png": b"b", "docs/adr/x.md": "# y\n"})
        seed = self.repository("seed", {"Home.md": "old\n", "Gone.md": "gone\n", "images/gone.png": b"g"})
        self.wiki = self.path("wiki.git")
        self.git(self.tmp, "clone", "--bare", seed, self.wiki)
        os.environ["GITHUB_REPOSITORY"] = "owner/name"

    def sync(self, *arguments, root=None):
        return self.run_main(sync_wiki, "--root", root or self.repo, "--wiki-url", self.wiki, *arguments)

    def show(self, path):
        return self.git(self.wiki, "show", f"main:{path}")

    def files(self):
        return self.git(self.wiki, "ls-tree", "-r", "--name-only", "main").split()

    def test_publishes_from_a_second_working_copy(self):
        second = self.path("second")
        self.git(self.repo, "worktree", "add", "--detach", second)
        code, said = self.sync(root=second)
        self.assertEqual(code, 0, said)
        self.assertEqual(self.files(), ["Home.md", "Other.md", "images/a.png", "images/b.png"])
        home = self.show("Home.md")
        image = "https://raw.githubusercontent.com/wiki/owner/name/images/"
        for wanted in ("Generated from docs/wiki", "# Home 100%", f"![i]({image}a.png)", f'<img src="{image}b.png">',
                       "[p](Other)", "[q](Other.md)", "[r](https://github.com/owner/name/blob/main/docs/adr/x.md#y)",
                       "[w](https://example.com)"):
            self.assertIn(wanted, home)
        self.assertEqual(self.git(self.wiki, "log", "-1", "--format=%ae %ce", "main"), f"{repos.EMAIL} {repos.EMAIL}")
        self.assertIn("already up to date", self.sync()[1])

    def test_dry_run_and_no_push_publish_nothing(self):
        before = self.git(self.wiki, "rev-parse", "main")
        code, said = self.sync("--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn("remove Gone.md", said)
        clone = self.path("clone")
        self.git(self.tmp, "clone", self.wiki, clone)
        self.assertEqual(self.sync("--wiki-dir", clone, "--no-push")[0], 0)
        self.assertEqual(self.git(self.wiki, "rev-parse", "main"), before)

    def test_what_is_refused(self):
        self.git(self.repo, "config", "user.email", "somebody@example.com")
        code, said = self.sync()
        self.assertEqual(code, 1)
        self.assertIn("noreply", said)
        self.git(self.repo, "config", "user.email", repos.EMAIL)
        self.write(self.repo, {"docs/wiki/Home.md": "![x](../img/none.png)\n"})
        self.assertIn("is not a file of the repository", self.sync()[1])

    def test_a_missing_wiki_and_a_token_that_is_never_printed(self):
        secret = "ghp_" + "s" * 30
        with mock.patch.dict(os.environ, {"WIKI_TOKEN": secret}):
            code, said = self.run_main(sync_wiki, "--root", self.repo, "--wiki-url", self.path("none.git"))
            self.assertIn(code, (1, 2))
            self.assertNotIn(secret, said)
        with mock.patch.object(sync_wiki, "remote_git") as git:
            git.return_value = mock.Mock(returncode=128, stdout="", stderr="ERROR: Repository not found.")
            self.assertEqual(self.sync()[0], 2)
            code, said = self.sync("--warn-if-missing")
            self.assertEqual(code, 0)
            self.assertIn("WARNING", said)


if __name__ == "__main__":
    unittest.main()
