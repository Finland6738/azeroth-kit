"""The tools as an addon runs them: through its tools/kit.py, from the fetched copy of the kit.
Usage: python -X utf8 Tests/test_tools_in_addon.py
"""
import io
import os
import subprocess
import sys
import unittest
import zipfile

import repos

COPY = "ExampleAddon/Libs/AzerothKit"


class InAnAddon(repos.Case):
    def setUp(self):
        super().setUp()
        pkgmeta = f"externals:\n  {COPY}:\n    url: https://github.com/Finland6738/azeroth-kit\n    tag: v0.1.0\n"
        with open(os.path.join(repos.TOOLS, "kit.py"), "rb") as f:
            entry = f.read()
        self.addon = self.repository("addon", dict(repos.ADDON, **{
            ".pkgmeta": pkgmeta, ".gitignore": "ExampleAddon/Libs/\ntools/.cache/\ntools/local.ini\n", "tools/kit.py": entry,
            "BROKEN.md": "[x](missing.md)\n", "CHANGELOG.md": "## Unreleased\n\n- a\n"}))
        archive = io.BytesIO()
        with zipfile.ZipFile(archive, "w") as z:   # the kit of this working copy, its tools only
            for name in os.listdir(repos.TOOLS):
                if name.endswith(".py"):
                    z.write(os.path.join(repos.TOOLS, name), f"azeroth-kit-v0.1.0/tools/{name}")
        self.write(self.tmp, {"archives/Finland6738/azeroth-kit/v0.1.0.zip": archive.getvalue()})
        os.environ.update(KIT_ARCHIVES=self.path("archives"), GITHUB_REPOSITORY="owner/name")
        self.assertEqual(self.kit("fetch")[0], 0)

    def kit(self, *arguments):
        done = subprocess.run([sys.executable, "-I", "-X", "utf8", os.path.join(self.addon, "tools", "kit.py"), *arguments],
                              cwd=self.tmp, capture_output=True, encoding="utf-8", timeout=60)
        return done.returncode, done.stdout + done.stderr

    def test_the_documentation_check_checks_the_addon(self):
        code, said = self.kit("check-docs")
        self.assertEqual(code, 1, said)
        self.assertIn("BROKEN.md:1: broken link -> missing.md", said)
        direct = subprocess.run([sys.executable, "-I", "-X", "utf8", "-B", os.path.join(self.addon, COPY, "tools", "check_docs.py")],
                                cwd=self.addon, capture_output=True, encoding="utf-8", timeout=60)
        self.assertIn("BROKEN.md:1: broken link", direct.stdout + direct.stderr)

    def test_every_tool_is_a_command(self):
        for command in ("ship-step", "sync-wiki", "release-notes", "check-pr-docs", "install-addon"):
            code, said = self.kit(command, "--help")
            self.assertEqual(code, 0, said)
            self.assertIn("usage: " + command.replace("-", "_"), said)
        code, said = self.kit("release-notes", "v1.0.0")
        self.assertEqual(code, 0, said)
        self.assertIn("- a", said)
        code, said = self.kit("check-pr-docs", "--base", "HEAD")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.kit("check")[0], 0)   # nothing was written inside the copy


if __name__ == "__main__":
    unittest.main()
