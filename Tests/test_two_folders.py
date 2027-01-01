"""An addon of two folders (ADR 0001, point 16): Tests/example_two_folders, fetched from an archive of the kit as it is here and taken through
tools/kit.py, as an addon does. The tools accept it and refuse the wrong ones, and its own tests, on the mock client, load the second folder on
demand. No test uses the network.
Usage: python -X utf8 Tests/test_two_folders.py

run_tests: whole
"""
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile

import repos

EXAMPLE = os.path.join(repos.KIT, "Tests", "example_two_folders")
MAIN = "ExampleAddon/ExampleAddon.toc"
REPORTS = "ExampleAddon_Reports/ExampleAddon_Reports.toc"
# The tags of the example, and another one: both hold the kit as it is here.
TAG, OTHER = "v0.1.0", "v0.2.0"
BASE = """  ExampleAddon_Reports/Libs/AzerothKitBase:
    url: https://github.com/Finland6738/azeroth-kit
    tag: v0.1.0
    path: UI/Base
"""


def kit_files():
    """The files of the kit as a tag of this folder would hold them, but the fonts of the other alphabets, which nobody here takes."""
    done = subprocess.run(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=repos.KIT, capture_output=True,
                          encoding="utf-8", check=True)
    return [p for p in done.stdout.split("\0") if p and not p.startswith(("Media/Alphabets/", "docs/"))
            and os.path.isfile(os.path.join(repos.KIT, *p.split("/")))]


class TwoFolders(unittest.TestCase):
    """One fetched addon for all: it is what takes time. A test of a wrong one changes a copy."""

    @classmethod
    def setUpClass(cls):
        temporary = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        cls.addClassCleanup(temporary.cleanup)
        cls.tmp = os.path.realpath(temporary.name)
        archives = os.path.join(cls.tmp, "archives")
        files = kit_files()
        for tag in (TAG, OTHER):
            path = os.path.join(archives, "Finland6738", "azeroth-kit", tag + ".zip")
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with zipfile.ZipFile(path, "w", zipfile.ZIP_STORED) as archive:
                for name in files:
                    archive.write(os.path.join(repos.KIT, *name.split("/")), f"azeroth-kit/{name}")
        cls.environment = dict(repos.environment(cls.tmp), KIT_ARCHIVES=archives)
        cls.addon = os.path.join(cls.tmp, "addon")
        shutil.copytree(EXAMPLE, cls.addon)
        os.makedirs(os.path.join(cls.addon, "tools"))
        shutil.copyfile(os.path.join(repos.TOOLS, "kit.py"), os.path.join(cls.addon, "tools", "kit.py"))
        cls.git(cls.addon, "init", "-b", "main")
        cls.git(cls.addon, "add", "-A")
        cls.git(cls.addon, "-c", f"user.name={repos.NAME}", "-c", f"user.email={repos.EMAIL}", "commit", "-m", "start")
        cls.made = 0
        code, output = cls.command(cls.addon, "fetch")
        assert code == 0, output

    @classmethod
    def git(cls, folder, *args):
        subprocess.run(["git", *args], cwd=folder, env=cls.environment, capture_output=True, check=True)

    @classmethod
    def command(cls, folder, *arguments):
        done = subprocess.run([sys.executable, "-I", "-X", "utf8", os.path.join(folder, "tools", "kit.py"), *arguments], cwd=folder,
                              env=cls.environment, capture_output=True, encoding="utf-8", errors="replace")
        return done.returncode, done.stdout + done.stderr

    def passes(self, folder, *arguments):
        code, output = self.command(folder, *arguments)
        self.assertEqual(code, 0, output)
        return output

    def refused(self, folder, expected, *arguments):
        code, output = self.command(folder, *arguments)
        self.assertEqual(code, 1, output)
        self.assertIn(expected, output)
        return output

    def changed(self, path, old, new):
        """A copy of the fetched addon with `old` replaced by `new` in one file."""
        type(self).made += 1
        folder = os.path.join(self.tmp, f"wrong{self.made}")
        shutil.copytree(self.addon, folder)
        file = os.path.join(folder, *path.split("/"))
        with open(file, "rb") as f:
            data = f.read().replace(b"\r\n", b"\n")
        self.assertIn(old.encode(), data, path)
        with open(file, "wb") as f:
            f.write(data.replace(old.encode(), new.encode(), 1))
        return folder

    def test_the_tools_accept_it(self):
        self.passes(self.addon, "fetch")
        self.passes(self.addon, "check")
        self.passes(self.addon, "check-addon")
        self.passes(self.addon, "check-package")
        listed = self.passes(self.addon, "check-package", "--list").splitlines()
        self.assertIn("ExampleAddon_Reports/ExampleAddon_Reports.toc", listed)
        self.assertIn("ExampleAddon_Reports/Libs/AzerothKitCharts/LineChart.xml", listed)
        self.assertIn("ExampleAddon/Libs/AzerothKit/Kit.xml", listed)
        # the second folder holds families and nothing else of the kit: no core, no media
        self.assertFalse([p for p in listed if p.startswith("ExampleAddon_Reports/") and p.endswith((".tga", ".ttf", "Kit.xml"))])
        self.passes(self.addon, "build-package")

    def test_its_own_tests_load_the_second_folder_on_demand(self):
        output = self.passes(self.addon, "test")
        self.assertIn("ok    Tests/test_reports.lua", output)

    def test_a_family_in_both_folders(self):
        folder = self.changed(".pkgmeta", "externals:\n", "externals:\n" + BASE)
        toc = os.path.join(folder, *REPORTS.split("/"))
        with open(toc, "rb") as f:
            data = f.read().replace(b"\r\n", b"\n")
        with open(toc, "wb") as f:
            f.write(data.replace(b"Join.lua\n", b"Join.lua\nLibs\\AzerothKitBase\\Base.xml\n"))
        self.passes(folder, "fetch")
        self.refused(folder, f"{REPORTS}: Libs\\AzerothKitBase\\Base.xml is the list Base, which {MAIN} loads already: a family is "
                             "in one folder only", "check-addon")

    def test_another_tag_in_one_folder(self):
        folder = self.changed(".pkgmeta", "tag: v0.1.0\n    path: UI/Charts", "tag: v0.2.0\n    path: UI/Charts")
        self.passes(folder, "fetch")
        self.refused(folder, "two places name different tags of the kit", "check")
        self.refused(folder, "the externals of the kit name different tags (v0.1.0, v0.2.0)", "check-package")

    def test_a_folder_that_is_not_in_the_package(self):
        folder = self.changed(".pkgmeta", "  ExampleAddon/ExampleAddon_Reports: ExampleAddon_Reports\n", "")
        self.refused(folder, "the game would not see it, its folder is not at the top: `move-folders` of .pkgmeta has to bring it to "
                             "ExampleAddon_Reports/ExampleAddon_Reports.toc", "check-package")

    def test_a_list_whose_needs_nobody_loads(self):
        folder = self.changed(REPORTS, "Libs\\AzerothKitFeedback\\Progress.xml\n", "")
        self.refused(folder, f"{REPORTS}: lacks Libs\\AzerothKitFeedback\\Progress.xml, before Libs\\AzerothKitCharts\\LineChart.xml, "
                             f"which needs it: neither this folder nor {MAIN} loads it", "check-addon")
        folder = self.changed(MAIN, "Libs\\AzerothKit\\UI\\Inputs\\Inputs.xml\n", "")
        self.refused(folder, f"{REPORTS}: lacks UI\\Inputs\\Inputs.xml, before Libs\\AzerothKitData\\Data.xml, which needs it",
                     "check-addon")

    def test_a_folder_that_does_not_say_where_its_core_is(self):
        folder = self.changed(REPORTS, "## Dependencies: ExampleAddon\n", "")
        self.refused(folder, "takes families of the kit and no core: name Kit.xml before them, or in ## Dependencies", "check-addon")


if __name__ == "__main__":
    unittest.main()
