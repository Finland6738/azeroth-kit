"""Tests of tools/build_package.py: the zip holds what the packager would ship, with its version, and passes the check of a
package; one that does not pass is not left. The fetched folders are written by hand: no network.
Usage: python -X utf8 Tests/test_build_package.py
"""
import os
import unittest
import zipfile

import repos
import build_package
import check_package

PKGMETA = """package-as: ExampleAddon
externals:
  ExampleAddon/Libs/AzerothKit:
    url: https://github.com/Finland6738/azeroth-kit
    tag: v0.1.0
move-folders:
  ExampleAddon/ExampleAddon: ExampleAddon
ignore:
  - tools
  - kit.toml
"""
TOC = "## Version: @project-version@\nCore.lua\nLibs\\AzerothKit\\Kit.xml\n"
TRACKED = {
    ".gitignore": "ExampleAddon/Libs/\nbuild/\n",
    ".pkgmeta": PKGMETA,
    "kit.toml": repos.SETTINGS,
    "LICENSE": "GPL-3.0\n",
    "tools/kit.py": "# kit\n",
    "ExampleAddon/ExampleAddon.toc": TOC,
    "ExampleAddon/Core.lua": "-- core\n",
}
FETCHED = {
    "AzerothKit/LICENSE": "GPL-3.0\n",
    "AzerothKit/Kit.xml": '<Ui>\n<Script file="A.lua"/>\n</Ui>\n',
    "AzerothKit/A.lua": "-- a\n",
}


class Build(repos.Case):
    def addon(self, tracked=None):
        folder = self.repository("addon", dict(TRACKED, **(tracked or {})))
        self.write(os.path.join(folder, "ExampleAddon", "Libs"), FETCHED)
        return folder

    def test_the_zip_holds_the_package_with_a_version_and_passes_the_check(self):
        folder = self.addon()
        code, said = self.run_main(build_package, "--root", folder)
        self.assertEqual(code, 0, said)
        out = os.path.join(folder, "build", "ExampleAddon.zip")
        with zipfile.ZipFile(out) as archive:
            names = sorted(archive.namelist())
            toc = archive.read("ExampleAddon/ExampleAddon.toc").decode()
        self.assertEqual(names, sorted("ExampleAddon/" + n for n in (
            "Core.lua", "ExampleAddon.toc", "LICENSE", "Libs/AzerothKit/A.lua", "Libs/AzerothKit/Kit.xml",
            "Libs/AzerothKit/LICENSE")))
        self.assertIn("## Version: dev\n", toc)
        code, said = self.run_main(check_package, "--root", folder, "--package", out)
        self.assertEqual(code, 0, said)
        self.assertEqual(os.listdir(os.path.join(folder, "build")), ["ExampleAddon.zip"])

    def test_the_version_is_the_last_tag_and_dev(self):
        folder = self.addon()
        self.git(folder, "tag", "v1.2.3")
        out = self.path("out/here.zip")
        code, said = self.run_main(build_package, "--root", folder, "--out", out)
        self.assertEqual(code, 0, said)
        with zipfile.ZipFile(out) as archive:
            self.assertIn(b"## Version: v1.2.3+dev\n", archive.read("ExampleAddon/ExampleAddon.toc"))

    def test_a_package_with_a_problem_is_not_left(self):
        folder = self.addon({"ExampleAddon/ExampleAddon.toc": TOC + "Gone.lua\n"})
        code, said = self.run_main(build_package, "--root", folder)
        self.assertEqual(code, 1, said)
        self.assertIn("Gone.lua", said)
        self.assertFalse(os.path.exists(os.path.join(folder, "build", "ExampleAddon.zip")))
        self.assertEqual(os.listdir(os.path.join(folder, "build")), [])

    def test_without_the_fetched_kit_it_says_so(self):
        folder = self.repository("addon", TRACKED)
        code, said = self.run_main(build_package, "--root", folder)
        self.assertEqual(code, 1, said)
        self.assertIn("fetch", said)


if __name__ == "__main__":
    unittest.main()
