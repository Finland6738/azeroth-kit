"""Tests of tools/install_addon.py, with a temporary folder in the place of the game's. Usage: python -X utf8 Tests/test_install_addon.py"""
import os
import unittest
from unittest import mock

import repos
import install_addon
import kit

KIT = "ExampleAddon/Libs/AzerothKit"
FILES = dict(repos.ADDON, **{
    ".gitignore": "ExampleAddon/Libs/\ntools/local.ini\n",
    ".pkgmeta": f"externals:\n  {KIT}:\n    url: https://github.com/Finland6738/azeroth-kit\n    tag: v0.1.0\n"
                "ignore:\n  - ExampleAddon/Dev   # only for us\n  - \"*.bak\"\n",
    "ExampleAddon/Dev/probe.lua": "", "ExampleAddon/old.bak": "", "ExampleAddon/notes.md": "", "ExampleAddon/.hidden": ""})
COPY = {f"{KIT}/{name}": text for name, text in {
    ".pkgmeta": "package-as: AzerothKit\nignore:\n  - Tests\n  - tools\n", ".fetched": "{}", "Kit.xml": "<Ui/>\n",
    "LICENSE": "x\n", "Tests/a.lua": "", "tools/a.py": ""}.items()}


class Install(repos.Case):
    def setUp(self):
        super().setUp()
        self.repo = self.repository("repo", FILES)
        self.write(self.repo, COPY)
        self.addons = self.path("Game folder 100%/AddOns")
        os.makedirs(self.addons)

    def ini(self, folder):
        self.write(folder, {"tools/local.ini": f"\ufeff[paths]\naddons = \"{self.addons}\"\n"})

    def installed(self):
        found = []
        for here, _, files in os.walk(self.addons):
            found += [os.path.relpath(os.path.join(here, f), self.addons).replace(os.sep, "/") for f in files]
        return sorted(found)

    def test_what_the_package_would_hold_and_nothing_else(self):
        self.ini(self.repo)
        self.write(self.addons, {"ExampleAddon/gone.lua": "", "Another/keep.lua": ""})
        self.git(self.repo, "tag", "v1.2.3")
        code, said = self.run_main(install_addon, "--root", self.repo)
        self.assertEqual(code, 0, said)
        self.assertEqual(self.installed(), ["Another/keep.lua", "ExampleAddon/Core.lua", "ExampleAddon/ExampleAddon.toc",
                                            "ExampleAddon/Libs/AzerothKit/Kit.xml", "ExampleAddon/Libs/AzerothKit/LICENSE"])
        self.assertIn("## Version: v1.2.3+dev\n", self.read("Game folder 100%/AddOns/ExampleAddon/ExampleAddon.toc"))
        self.assertEqual(sorted(os.listdir(self.addons)), ["Another", "ExampleAddon"])

    def test_an_ignore_entry_with_a_slash_at_its_end_leaves_nothing_out(self):
        self.ini(self.repo)
        self.write(self.repo, {".pkgmeta": FILES[".pkgmeta"].replace("ExampleAddon/Dev   #", "ExampleAddon/Dev/   #")})
        code, said = self.run_main(install_addon, "--root", self.repo)
        self.assertEqual(code, 0, said)
        self.assertIn("ExampleAddon/Dev/probe.lua", self.installed())    # the packager ships it, so it is installed

    def test_a_second_working_copy_takes_the_local_ini_of_the_main_one(self):
        self.ini(self.repo)
        second = self.path("second")
        self.git(self.repo, "worktree", "add", "--detach", second)
        self.write(second, COPY)
        code, said = self.run_main(install_addon, "--root", second)
        self.assertEqual(code, 0, said)
        self.assertIn("ExampleAddon/Core.lua", self.installed())

    def two_folders(self):
        """An addon of two folders, both installed before, and a third addon beside them."""
        self.write(self.repo, {"kit.toml": repos.SETTINGS.replace('["ExampleAddon"]', '["ExampleAddon", "Module"]'),
                               "Module/Module.toc": "new\n"})
        self.write(self.addons, {"ExampleAddon/old.lua": "old a", "Module/old.lua": "old b", "Another/keep.lua": "c"})
        return self.snapshot()

    def snapshot(self):
        found = {}
        for name in self.installed():
            with open(os.path.join(self.addons, name), "rb") as f:
                found[name] = f.read()
        return found, sorted(os.listdir(self.addons))

    def install_failing(self, name, times):
        """The install, with the first `times` moves into the folder of `name` failing, as with a file held open."""
        real, left = kit.rename, [times]

        def rename(source, destination):
            if destination == os.path.join(self.addons, name) and left[0]:
                left[0] -= 1
                raise PermissionError("held by another program")
            return real(source, destination)

        with mock.patch.object(kit, "rename", rename):
            code, said = self.run_main(install_addon, "--root", self.repo, "--addons", self.addons)
        self.assertEqual(code, 1, said)
        return said

    def test_a_folder_that_cannot_be_replaced_leaves_everything_as_it_was(self):
        before = self.two_folders()
        for name in ("ExampleAddon", "Module"):   # the new one of the first folder, then of the second
            said = self.install_failing(name, 1)
            self.assertEqual(self.snapshot(), before, name)
            self.assertIn("nothing was changed", said)

    def test_an_old_copy_that_cannot_be_put_back_is_kept_and_named(self):
        self.two_folders()
        said = self.install_failing("Module", 2)
        kept = [n for n in os.listdir(self.addons) if n.startswith(".kit-install-")]
        self.assertEqual(len(kept), 1, said)
        self.assertIn(os.path.join(self.addons, kept[0]), said)
        self.assertIn(b"old b", self.snapshot()[0].values())

    def test_what_is_refused_changes_nothing(self):
        def refused(words, *arguments):
            code, said = self.run_main(install_addon, "--root", self.repo, *arguments)
            self.assertEqual(code, 1, said)
            self.assertIn(words, said)

        refused("tools/local.ini")
        refused("does not exist", "--addons", self.path("nowhere"))
        refused("into the repository", "--addons", self.repo)
        self.assertTrue(os.path.isfile(os.path.join(self.repo, "ExampleAddon", "Core.lua")))
        self.write(self.addons, {"ExampleAddon": "a file"})
        refused("is a file", "--addons", self.addons)
        os.remove(os.path.join(self.addons, "ExampleAddon"))
        os.rename(os.path.join(self.repo, *KIT.split("/")), self.path("away"))
        refused("fetch", "--addons", self.addons)
        self.assertEqual(self.installed(), [])


if __name__ == "__main__":
    unittest.main()
