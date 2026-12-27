"""The trial of the workflows on the computer: the addon of tools/trial_addon.py made of Tests/example_addon, and on it the
commands the jobs run, but the packager (Tests/test_packager.py). No network. Usage: python -X utf8 Tests/test_trial_addon.py
"""
import os
import subprocess
import sys
import unittest

import repos
import trial_addon

EXAMPLE = os.path.join(repos.KIT, "Tests", "example_addon")


class Trial(repos.Case):
    def test_the_commands_of_the_jobs(self):
        addon, environment = trial_addon.make(EXAMPLE, self.path("trial"))
        os.environ.update(environment, GITHUB_REPOSITORY="Finland6738/azeroth-kit", GITHUB_ACTIONS="true",
                          http_proxy="http://127.0.0.1:9", https_proxy="http://127.0.0.1:9")    # nothing leaves the computer

        def kit(*arguments):
            done = subprocess.run([sys.executable, "-I", "-X", "utf8", os.path.join(addon, "tools", "kit.py"), *arguments],
                                  cwd=addon, capture_output=True, encoding="utf-8", timeout=300)
            self.assertEqual(done.returncode, 0, f"{arguments}\n{done.stdout}{done.stderr}")
            return done.stdout

        kit("fetch")
        kit("check")
        kit("check-docs")
        kit("check-package")
        said = kit("sync-wiki", "--dry-run", "--warn-if-missing")
        self.assertIn("write  Home.md", said)
        kit("release-plan", "--event=pull_request", "--ref=refs/pull/1/merge", "--draft-tag=v0.0.1-alpha.1")
        notes = self.path("notes.md")
        kit("release-notes", "v0.0.1-alpha.1", "--out", notes)
        self.assertIn("The first version", self.read("notes.md"))
        changed = self.path("changed.txt")
        self.write(self.tmp, {"changed.txt": "ExampleAddon/KitSettings.lua\nCHANGELOG.md\ndocs/wiki/Home.md\n"})
        kit("check-pr-docs", "--files", changed)

        # Nothing was made of what a publication makes: no tag, here or in the copies, and the wiki is as it was.
        for folder in (addon, self.path("trial/kit")):
            self.assertEqual(self.git(folder, "tag"), "")
        self.assertEqual(self.git(self.path("trial/kit.wiki.git"), "rev-list", "--count", "HEAD"), "1")

    def test_a_folder_that_is_no_example_and_one_that_is_not_empty(self):
        code, said = self.run_main(trial_addon, self.tmp, self.path("out"))
        self.assertEqual(code, 1, said)
        self.assertIn("no example addon", said)
        code, said = self.run_main(trial_addon, EXAMPLE, self.tmp)
        self.assertEqual(code, 1, said)
        self.assertIn("is not empty", said)


if __name__ == "__main__":
    unittest.main()
