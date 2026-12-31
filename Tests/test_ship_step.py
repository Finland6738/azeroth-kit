"""Tests of tools/ship_step.py: a bare repository in place of GitHub's, a function in place of `gh`.
Usage: python -X utf8 Tests/test_ship_step.py
"""
import json
import os
import subprocess
import unittest
from unittest import mock

import repos
import ship_step as ship

OTHER = "Co-Authored-By: Claude Sonnet <noreply@anthropic.com>"


class Message(unittest.TestCase):
    def test_title_above_and_the_trailer_last(self):
        self.assertEqual(ship.commit_message(f"Words\n\n{OTHER}\n\nMore.", title="T: x"), f"T: x\n\nWords\n\nMore.\n\n{OTHER}")

    def test_trailers_of_every_commit_once_and_none_is_invented(self):
        self.assertEqual(ship.commit_message("A", [f"b\r\n\r\n{OTHER}", f"c\n\n{OTHER.lower()}"]), f"A\n\n{OTHER}")
        self.assertEqual(ship.commit_message("A"), "A")

    def test_co_author_argument_and_the_block_of_trailers(self):
        self.assertEqual(ship.commit_message("A\n\nSigned-off-by: B", co_author=OTHER.split(": ", 1)[1]),
                         f"A\n\nSigned-off-by: B\n{OTHER}")
        self.assertEqual(ship.commit_message("Tools: x", co_author=OTHER), f"Tools: x\n\n{OTHER}")
        self.assertEqual(ship.commit_message(f"T\n\n{OTHER}", title="T"), f"T\n\n{OTHER}")


class Case(repos.Case):
    def setUp(self):
        super().setUp()
        self.repo = self.repository("repo", {"README.md": "# Repo\n"}, bare_origin=True)
        self.git(self.repo, "switch", "-c", "step/k1-x")
        self.body = self.path("body.md")
        self.write(self.tmp, {"body.md": "what and why\n"})
        self.calls, self.pulls, self.check_code, self.listed = [], [], 0, "1"
        self.checked = []
        for name, value in (("gh", self.gh), ("local_checks", lambda root, *_: self.checked.append(root)), ("PAUSE", 0)):
            patch = mock.patch.object(ship, name, value)
            patch.start()
            self.addCleanup(patch.stop)

    def gh(self, root, *args, check=True, capture=True):
        """The stand-in for `gh`."""
        self.calls.append(args)
        out, code = "", 0
        if args[:2] == ("pr", "list"):
            out = json.dumps(self.pulls)
        elif args[:2] == ("pr", "create"):
            branch = args[args.index("--head") + 1]
            self.pulls.append({"number": 7, "headRefName": branch, "headRefOid": self.remote(branch)})
        elif args[:2] == ("pr", "view"):
            out = json.dumps({"number": 7, "state": "MERGED"}, separators=(",", ":"))
        elif args[:2] == ("pr", "checks"):
            out, code = (self.listed, 0) if "--json" in args else ("", self.check_code)
        return subprocess.CompletedProcess(args, code, out, "")

    def remote(self, branch):
        found = self.git(self.repo, "ls-remote", "origin", f"refs/heads/{branch}")
        return found.split()[0] if found else None

    def ship(self, *arguments, root=None):
        return self.run_main(ship, "--root", root or self.repo, *arguments)

    def prepare(self, *arguments, **options):
        return self.ship("--title", "K1: words", "--body-file", self.body, *arguments, **options)


class Prepare(Case):
    def test_one_commit_on_main_by_the_identity_and_main_stays(self):
        start = self.remote("main")
        self.commit(self.repo, {"a.txt": "a\n"}, f"first\n\n{OTHER}")
        self.commit(self.repo, {"b.txt": "b\n"}, f"second\n\n{OTHER}")
        code, said = self.prepare()
        self.assertEqual(code, 0, said)
        sha = self.remote("step/k1-x")
        self.assertEqual(self.remote("main"), start)
        self.assertEqual(self.git(self.repo, "log", "-1", "--format=%P", sha), start)
        self.assertEqual(self.git(self.repo, "log", "-1", "--format=%an %ae %cn %ce", sha),
                         f"{repos.NAME} {repos.EMAIL} {repos.NAME} {repos.EMAIL}")
        message = self.git(self.repo, "log", "-1", "--format=%B", sha)
        self.assertTrue(message.startswith("K1: words\n\nfirst"), message)
        self.assertEqual(message.splitlines()[-1], OTHER)
        self.assertEqual(message.count(OTHER), 1)
        self.assertIn(f"--merge {sha}", said)
        self.assertEqual(self.checked, [self.repo])
        self.assertFalse([c for c in self.calls if "merge" in c])

    def test_a_commit_without_the_noreply_identity_stops_it(self):
        for variable in ("GIT_AUTHOR_EMAIL", "GIT_COMMITTER_EMAIL"):
            with self.subTest(variable):
                self.git(self.repo, "reset", "--hard", "origin/main")
                with mock.patch.dict(os.environ, {variable: "somebody@example.com"}):
                    self.commit(self.repo, {variable: "a\n"})
                code, said = self.prepare()
                self.assertEqual(code, 1, said)
                self.assertIn("not the noreply identity", said)
                self.assertNotIn("somebody", said)
                self.assertIsNone(self.remote("step/k1-x"))
                self.assertEqual((self.calls, self.checked), ([], []))

    def test_commit_takes_the_identity_whatever_git_says(self):
        self.git(self.repo, "config", "user.email", "somebody@example.com")
        self.write(self.repo, {"a.txt": "a\n"})
        code, said = self.prepare()
        self.assertEqual(code, 1)
        self.assertIn("not committed", said)
        code, said = self.prepare("--commit", "K1: a", "--co-author", "Claude Sonnet <noreply@anthropic.com>")
        self.assertEqual(code, 0, said)
        sha = self.remote("step/k1-x")
        self.assertEqual(self.git(self.repo, "log", "-1", "--format=%ae %ce", sha), f"{repos.EMAIL} {repos.EMAIL}")
        self.assertEqual(self.git(self.repo, "log", "-1", "--format=%B", sha), f"K1: a\n\n{OTHER}")

    def test_main_that_moved_is_merged_and_the_step_stays_one_commit(self):
        self.commit(self.repo, {"a.txt": "a\n"}, "mine")
        self.git(self.repo, "switch", "main")
        moved = self.commit(self.repo, {"other.txt": "o\n"}, "another step")
        self.git(self.repo, "push", "origin", "main")
        self.git(self.repo, "switch", "step/k1-x")
        code, said = self.prepare()
        self.assertEqual(code, 0, said)
        sha = self.remote("step/k1-x")
        self.assertEqual(self.git(self.repo, "log", "-1", "--format=%P", sha), moved)
        self.assertEqual(self.git(self.repo, "log", "-1", "--format=%B", sha), "K1: words\n\nmine")

    def test_what_is_refused(self):
        code, said = self.prepare()
        self.assertEqual(code, 1)
        self.assertIn("changes nothing", said)
        self.git(self.repo, "switch", "main")
        code, said = self.prepare()
        self.assertEqual(code, 1)
        self.assertIn("never on main", said)

    def test_checks_on_github(self):
        self.commit(self.repo, {"a.txt": "a\n"})
        self.listed = ""
        code, said = self.prepare()
        self.assertEqual(code, 1)
        self.assertIn("has no check", said)
        code, said = self.prepare("--no-checks")
        self.assertEqual(code, 0, said)
        self.assertIn("already open", said)
        self.listed, self.check_code = "1", 1
        code, said = self.prepare()
        self.assertEqual(code, 1)
        self.assertIn("not green", said)

    def test_dry_run_changes_nothing(self):
        self.write(self.repo, {"a.txt": "a\n"})
        head = self.git(self.repo, "rev-parse", "HEAD")
        code, said = self.prepare("--commit", "K1: a", "--dry-run")
        self.assertEqual(code, 0, said)
        self.assertEqual((self.git(self.repo, "rev-parse", "HEAD"), self.remote("step/k1-x"), self.calls, self.checked),
                         (head, None, [], []))

    def test_the_whole_suite_is_the_choice_of_the_user(self):
        self.write(self.repo, {"Tests/test_x.py": "", "a.txt": "a\n"})
        head = self.git(self.repo, "rev-parse", "HEAD")
        chosen = []
        patch = mock.patch.object(ship, "local_checks", lambda root, no_docs_needed, suite: chosen.append(suite))
        patch.start()
        self.addCleanup(patch.stop)

        def stdin(terminal, answer):
            return mock.patch("sys.stdin", mock.Mock(isatty=lambda: terminal)), mock.patch("builtins.input", side_effect=[answer])

        # nobody to ask: no terminal, no input at all, or the null device of Windows, which says it is a terminal
        for stand in ((stdin(False, "y")), (mock.patch("sys.stdin", None), stdin(True, "y")[1]), (stdin(True, EOFError()))):
            with stand[0], stand[1]:
                code, said = self.prepare("--commit", "K1: a")
            self.assertEqual(code, 1, said)
            self.assertIn("--suite or --no-suite", said)
            self.assertEqual((self.git(self.repo, "rev-parse", "HEAD"), self.remote("step/k1-x"), self.calls), (head, None, []))
        self.assertEqual(chosen, [])
        self.assertEqual(self.prepare("--commit", "K1: a", "--no-suite")[0], 0)
        self.assertEqual(self.prepare("--suite")[0], 0)
        for answer in ("y", " YES ", "", "n", "what"):
            with stdin(True, answer)[0], stdin(True, answer)[1]:
                self.assertEqual(self.prepare()[0], 0)
        self.assertEqual(chosen, [False, True, True, True, False, False, False])


class Merge(Case):
    def reviewed(self):
        self.commit(self.repo, {"a.txt": "a\n"}, f"K1: words\n\n{OTHER}")
        code, said = self.prepare()
        self.assertEqual(code, 0, said)
        self.calls.clear()
        return self.remote("step/k1-x")

    def test_main_moves_to_the_reviewed_commit_and_gh_never_merges(self):
        sha = self.reviewed()
        code, said = self.ship("--merge", sha[:10])
        self.assertEqual(code, 0, said)
        self.assertEqual(self.remote("main"), sha)
        self.assertIsNone(self.remote("step/k1-x"))
        self.assertTrue(self.calls)
        self.assertFalse([c for c in self.calls if "merge" in c])

    def test_from_a_second_working_copy_the_main_copy_is_left_alone(self):
        sha = self.reviewed()
        second = self.path("second")
        self.git(self.repo, "switch", "main")
        before = self.git(self.repo, "rev-parse", "HEAD")
        self.git(self.repo, "worktree", "add", "--detach", second, sha)
        code, said = self.ship("--merge", sha, root=second)
        self.assertEqual(code, 0, said)
        self.assertEqual(self.remote("main"), sha)
        self.assertEqual(self.git(self.repo, "rev-parse", "HEAD"), before)

    def test_only_what_was_reviewed_moves_main(self):
        sha, start = self.reviewed(), self.remote("main")
        unreviewed = self.commit(self.repo, {"b.txt": "b\n"})
        code, said = self.ship("--merge", unreviewed)
        self.assertEqual(code, 1)
        self.assertIn("not the head of an open pull request", said)
        self.check_code = 1
        self.assertEqual(self.ship("--merge", sha)[0], 1)
        self.assertEqual(self.remote("main"), start)

    def test_a_reviewed_commit_of_another_identity_is_refused(self):
        with mock.patch.dict(os.environ, {"GIT_AUTHOR_EMAIL": "somebody@example.com"}):
            sha = self.commit(self.repo, {"a.txt": "a\n"})
        self.git(self.repo, "push", "origin", "step/k1-x")
        self.pulls.append({"number": 7, "headRefName": "step/k1-x", "headRefOid": sha})
        code, said = self.ship("--merge", sha)
        self.assertEqual(code, 1)
        self.assertIn("not the noreply identity", said)
        self.assertNotEqual(self.remote("main"), sha)


class Checks(repos.Case):
    """The real local checks, on a repository with a broken link: the documentation check of the kit looks at it."""

    def test_a_failed_check_pushes_nothing(self):
        repo = self.repository("repo", {"README.md": "# Repo\n"}, bare_origin=True)
        self.git(repo, "switch", "-c", "docs/x")
        self.commit(repo, {"BROKEN.md": "[x](missing.md)\n"})
        self.write(self.tmp, {"body.md": "x\n"})
        code, said = self.run_main(ship, "--root", repo, "--title", "T", "--body-file", self.path("body.md"))
        self.assertEqual(code, 1, said)
        self.assertIn("check_docs failed", said)
        self.assertEqual(self.git(repo, "ls-remote", "origin", "refs/heads/docs/x"), "")

    def test_the_suite_runs_only_when_it_was_chosen(self):
        root = self.repository("other", {"Tests/test_x.lua": ""})
        with mock.patch.object(ship, "run_tool") as run:
            for suite, tools in ((False, ["check_docs"]), (True, ["check_docs", "run_tests"])):
                run.reset_mock()
                ship.local_checks(root, suite=suite)
                self.assertEqual([call.args[1] for call in run.call_args_list], tools)


if __name__ == "__main__":
    unittest.main()
