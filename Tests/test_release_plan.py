"""Tests of tools/release_plan.py, on small repositories. Usage: python -X utf8 Tests/test_release_plan.py"""
import os
import unittest

import repos
import release_plan

TOC = "ExampleAddon/ExampleAddon.toc"


class Plan(repos.Case):
    def setUp(self):
        super().setUp()
        self.repo = self.repository("repo", repos.ADDON)
        self.git(self.repo, "update-ref", "refs/remotes/origin/main", "HEAD")

    def plan(self, event="push", ref="refs/tags/v1.0.0", *more):
        self.output = self.path("output")
        if os.path.exists(self.output):
            os.remove(self.output)
        os.environ["GITHUB_OUTPUT"] = self.output
        return self.run_main(release_plan, "--root", self.repo, f"--event={event}", f"--ref={ref}", *more)

    def answers(self, *arguments):
        code, said = self.plan(*arguments)
        self.assertEqual(code, 0, said)
        return dict(line.split("=", 1) for line in self.read("output").splitlines())

    def test_a_tag_on_main_publishes(self):
        self.assertEqual(self.answers(), {"tag": "v1.0.0", "publish": "release", "prerelease": "false",
                                          "curseforge": "false"})
        self.assertEqual(self.answers("push", "refs/tags/v1.0.0-beta.1")["prerelease"], "true")

    def test_an_older_commit_of_main_is_on_main(self):
        first = self.git(self.repo, "rev-parse", "HEAD")
        self.commit(self.repo, {"more.txt": "x"})
        self.git(self.repo, "update-ref", "refs/remotes/origin/main", "HEAD")
        self.git(self.repo, "checkout", "-q", first)
        self.assertEqual(self.answers()["publish"], "release")

    def test_a_commit_that_is_not_on_main_is_refused(self):
        self.git(self.repo, "checkout", "-q", "-b", "side")
        self.commit(self.repo, {"more.txt": "x"})
        for arguments in (("push", "refs/tags/v1.0.0"), ("workflow_dispatch", "refs/heads/side", "--draft-tag=v1.0.0")):
            with self.subTest(arguments=arguments):
                code, said = self.plan(*arguments)
                self.assertEqual(code, 1, said)
                self.assertIn("is not on main", said)
                self.assertFalse(os.path.exists(self.output))

    def test_without_the_main_branch_nothing_is_released(self):
        code, said = self.plan("push", "refs/tags/v1.0.0", "--main=release")
        self.assertEqual(code, 1, said)
        self.assertIn("origin/release is not known", said)

    def test_what_is_not_a_version_is_refused(self):
        for tag in ("v1", "1.0.0", "v1.0.0-final", "v1.0.0;x"):
            with self.subTest(tag=tag):
                code, said = self.plan("push", "refs/tags/" + tag)
                self.assertEqual(code, 1, said)
                self.assertIn("is not a version tag", said)

    def test_a_run_of_a_branch_publishes_nothing(self):
        self.assertEqual(self.answers("workflow_dispatch", "refs/heads/main")["publish"], "none")
        self.assertEqual(self.answers("push", "refs/heads/main")["publish"], "none")
        self.assertEqual(self.answers("pull_request", "refs/pull/1/merge", "--draft-tag=v0.0.1-alpha.1")["publish"], "draft")

    def test_curseforge(self):
        self.commit(self.repo, {TOC: "## X-Curse-Project-ID: 123\r\nCore.lua\r\n"})
        self.git(self.repo, "update-ref", "refs/remotes/origin/main", "HEAD")
        self.assertEqual(self.answers()["curseforge"], "true")
        self.assertEqual(self.answers("push", "refs/tags/v1.0.0-rc.1")["curseforge"], "false")
        self.assertEqual(self.answers("push", "refs/heads/main", "--draft-tag=v1.0.0")["curseforge"], "false")


if __name__ == "__main__":
    unittest.main()
