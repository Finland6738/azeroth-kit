"""Tests of tools/check_package.py: for each rule, an addon or a made package that breaks it is refused and one that keeps
it passes. The fetched libraries and the fetched kit are written by hand: no test uses the network.
Usage: python -X utf8 Tests/test_check_package.py
"""
import os
import unittest
import zipfile

import repos
import check_package

PKGMETA = """package-as: ExampleAddon
externals:
  ExampleAddon/Libs/Other:
    url: https://github.com/someone/Other
    tag: v1
  ExampleAddon/Libs/AzerothKit:
    url: https://github.com/Finland6738/azeroth-kit
    tag: v0.1.0
  ExampleAddon/Libs/AzerothKitAlphabets:
    url: https://github.com/Finland6738/azeroth-kit
    tag: v0.1.0
    path: Media/Alphabets
move-folders:
  ExampleAddon/ExampleAddon: ExampleAddon
ignore:
  - docs
  - Tests
  - tools
  - "*.md"
  - kit.toml
"""
TOC = "## Version: @project-version@\nCore.lua\nLibs\\Other\\Other.lua\nLibs\\AzerothKit\\Kit.xml\n"
TRACKED = {
    ".gitignore": "ExampleAddon/Libs/\n",
    ".pkgmeta": PKGMETA,
    "kit.toml": repos.SETTINGS,
    "LICENSE": "GPL-3.0\n",
    "README.md": "# Example\n",
    "docs/design.txt": "design\n",
    "Tests/test_core.lua": "-- test\n",
    "tools/kit.py": "# kit\n",
    "ExampleAddon/ExampleAddon.toc": TOC,
    "ExampleAddon/Core.lua": "-- core\n",
    "ExampleAddon/Media/icon.tga": b"\0\0\2",
    "ExampleAddon/Media/Outfit-Medium.ttf": b"font",
    "ExampleAddon/Media/Outfit-OFL.txt": "OFL\n",
}
KIT_IGNORE = "package-as: AzerothKit\nignore:\n  - Tests\n  - tools\n  - \"*.md\"\n  - Media/Alphabets\n"
FETCHED = {
    "Other/Other.lua": "-- a library\n",
    "Other/README.md": "# Other\n",
    "Other/Tests/test_other.lua": "-- a library ships as its authors made it\n",
    "Other/LICENSE.txt": "MIT\n",
    "AzerothKit/.pkgmeta": KIT_IGNORE,
    "AzerothKit/.fetched": "v0.1.0\n",
    "AzerothKit/LICENSE": "GPL-3.0\n",
    "AzerothKit/README.md": "# Kit\n",
    "AzerothKit/Kit.xml": '<Ui>\n<Script file="UI\\A.lua"/>\n</Ui>\n',
    "AzerothKit/UI/A.lua": "-- a\n",
    "AzerothKit/Tests/test_a.lua": "-- test\n",
    "AzerothKit/tools/kit.py": "# kit\n",
    "AzerothKit/Media/Alphabets/NotoSans-Regular.ttf": b"font",
    "AzerothKit/Media/Alphabets/NotoSans-OFL.txt": "OFL\n",
    "AzerothKitAlphabets/NotoSans-Regular.ttf": b"font",
    "AzerothKitAlphabets/NotoSans-OFL.txt": "OFL\n",
}
PACKAGE = sorted("ExampleAddon/" + name for name in (
    "Core.lua", "ExampleAddon.toc", "LICENSE", "Media/icon.tga", "Media/Outfit-Medium.ttf", "Media/Outfit-OFL.txt",
    "Libs/Other/Other.lua", "Libs/Other/LICENSE.txt", "Libs/Other/Tests/test_other.lua",
    "Libs/AzerothKit/LICENSE", "Libs/AzerothKit/Kit.xml", "Libs/AzerothKit/UI/A.lua",
    "Libs/AzerothKitAlphabets/NotoSans-Regular.ttf", "Libs/AzerothKitAlphabets/NotoSans-OFL.txt"))


class Case(repos.Case):
    def addon(self, tracked=None, fetched=None):
        """A repository of the addon with its fetched folders; None takes a file away."""
        self.addons = getattr(self, "addons", 0) + 1
        files = dict(TRACKED, **(tracked or {}))
        folder = self.repository(f"addon{self.addons}", {k: v for k, v in files.items() if v is not None})
        libs = dict(FETCHED, **(fetched or {}))
        self.write(os.path.join(folder, "ExampleAddon", "Libs"), {k: v for k, v in libs.items() if v is not None})
        return folder

    def check(self, tracked=None, fetched=None, *arguments):
        return self.run_main(check_package, "--root", self.addon(tracked, fetched), *arguments)

    def passes(self, tracked=None, fetched=None):
        code, output = self.check(tracked, fetched)
        self.assertEqual(code, 0, output)
        return output

    def refused(self, expected, tracked=None, fetched=None):
        code, output = self.check(tracked, fetched)
        self.assertEqual(code, 1, output)
        self.assertIn(expected, output)
        return output


class Sources(Case):
    def test_a_good_addon_passes_and_holds_only_the_game_and_the_licences(self):
        code, output = self.check(None, None, "--list")
        self.assertEqual(code, 0, output)
        self.assertEqual(sorted(line for line in output.splitlines() if line.startswith("ExampleAddon/")), PACKAGE)

    def test_tests_tools_and_documents(self):
        for entry, shipped in (("  - docs\n", "docs/design.txt"), ("  - Tests\n", "Tests/test_core.lua"),
                               ("  - tools\n", "tools/kit.py"), ('  - "*.md"\n', "README.md")):
            self.refused(f"ExampleAddon/{shipped} would ship", {".pkgmeta": PKGMETA.replace(entry, "")})

    def test_a_slash_at_the_end_takes_nothing_away(self):
        self.refused("ExampleAddon/docs/design.txt would ship", {".pkgmeta": PKGMETA.replace("- docs", "- docs/")})

    def test_a_comment_at_the_end_of_a_line(self):
        self.refused(".pkgmeta:", {".pkgmeta": PKGMETA.replace("  - docs\n", "  - docs  # ours\n")})
        self.refused("the packager reads it as part of the value",
                     {".pkgmeta": PKGMETA.replace("  - docs\n", "  - docs # a\n")})
        # On a `tag:` line kit.py itself refuses it, before the package is looked at.
        self.refused("a comment at the end of a `tag:` line", {".pkgmeta": PKGMETA.replace("    tag: v1\n", "    tag: v1 # a\n")})
        self.passes({".pkgmeta": PKGMETA.replace("ignore:\n", "# a comment\nignore:\n  # another\n")})

    def test_tests_of_the_kit(self):
        kit = KIT_IGNORE.replace("  - Tests\n", "")
        self.refused("Libs/AzerothKit/Tests/test_a.lua would ship", None, {"AzerothKit/.pkgmeta": kit})

    def test_a_file_taken_away_by_mistake(self):
        self.refused("ExampleAddon/Media/icon.tga is not in the package: a file of the addon",
                     {".pkgmeta": PKGMETA + '  - "*.tga"\n'})
        self.refused("Libs/AzerothKit/Kit.xml: loads UI/A.lua: the file is not there",      # by the list of the kit
                     None, {"AzerothKit/.pkgmeta": KIT_IGNORE + "  - UI\n"})
        self.refused("loads Libs\\Other\\Other.lua: the file is not there".replace("\\", "/"),
                     {".pkgmeta": PKGMETA + "  - ExampleAddon/Libs/Other/Other.lua\n"})

    def test_a_file_the_toc_loads_that_git_does_not_track(self):
        self.refused("loads Gone.lua: the file is not there",
                     {"ExampleAddon/ExampleAddon.toc": TOC + "Gone.lua\n"})

    def test_the_licences(self):
        self.refused("the addon has no LICENSE at its root", {"LICENSE": None})
        self.refused("Libs/AzerothKit/LICENSE is not in the package: a licence of",
                     {".pkgmeta": PKGMETA + "  - ExampleAddon/Libs/AzerothKit/LICENSE\n"})
        self.refused("the font has no licence", {"ExampleAddon/Media/Outfit-OFL.txt": None})

    def test_only_the_shipped_folders(self):
        self.refused("Other/ is not a shipped folder of kit.toml",
                     {".pkgmeta": PKGMETA.replace("ExampleAddon/ExampleAddon: ExampleAddon", "ExampleAddon/ExampleAddon: Other")})

    def test_a_second_folder_has_to_be_at_the_top(self):
        settings = repos.SETTINGS.replace('folders = ["ExampleAddon"]', 'folders = ["ExampleAddon", "ExampleAddon_B"]').replace(
            'toc = ["ExampleAddon/ExampleAddon.toc"]', 'toc = ["ExampleAddon/ExampleAddon.toc", "ExampleAddon_B/ExampleAddon_B.toc"]')
        moved = PKGMETA.replace("move-folders:\n", "move-folders:\n  ExampleAddon/ExampleAddon_B: ExampleAddon_B\n")
        files = {"kit.toml": settings, "ExampleAddon_B/ExampleAddon_B.toc": "Two.lua\n", "ExampleAddon_B/Two.lua": "-- two\n"}
        self.passes(dict(files, **{".pkgmeta": moved}))
        self.refused("ExampleAddon/ExampleAddon_B/ExampleAddon_B.toc: the game would not see it, its folder is not at the top: "
                     "`move-folders` of .pkgmeta has to bring it to ExampleAddon_B/ExampleAddon_B.toc", files)

    def test_the_kit_at_two_tags(self):
        self.refused("the externals of the kit name different tags (v0.1.0, v0.2.0)",
                     {".pkgmeta": PKGMETA.replace("    tag: v0.1.0\n    path", "    tag: v0.2.0\n    path")})

    def test_externals_that_are_not_fetched(self):
        self.refused("is missing: run", None, {name: None for name in FETCHED})

    def test_an_exception_with_its_reason(self):
        allow = '[allow.package]\n"ExampleAddon/docs/" = "the licences of the pictures"\n'
        self.passes({".pkgmeta": PKGMETA.replace("  - docs\n", ""), "kit.toml": repos.SETTINGS + allow})


class MadePackage(Case):
    """A package made by hand from the sources, as the packager would, then changed."""

    def package(self, root, changes=None):
        sources = check_package.Sources(root)
        files = {}
        for place, path in sources.shipped.items():
            with open(os.path.join(root, path), "rb") as f:
                files[place] = f.read().replace(b"@project-version@", b"v0.1.0")
        files["ExampleAddon/CHANGELOG.md"] = b"# written by the packager\n"
        files.update(changes or {})
        made = root + ".zip"
        with zipfile.ZipFile(made, "w") as archive:
            for name, data in files.items():
                if data is not None:
                    archive.writestr(name, data)
        return made

    def made(self, changes=None):
        root = self.addon()
        return self.run_main(check_package, "--root", root, "--package", self.package(root, changes))

    def test_a_good_package_passes(self):
        code, output = self.made()
        self.assertEqual(code, 0, output)

    def test_what_is_wrong_in_it(self):
        for changes, expected in (
                ({"ExampleAddon/Tests/test_core.lua": b"--"}, "Tests/test_core.lua would ship"),
                ({"ExampleAddon/Extra.lua": b"--"}, "Extra.lua is in the package, the sources would not ship it"),
                ({"ExampleAddon/Core.lua": None}, "Core.lua is not in the package, the sources would ship it"),
                ({"ExampleAddon/LICENSE": None}, "LICENSE is not in the package: a licence of the addon"),
                ({"ExampleAddon/ExampleAddon.toc": TOC.encode()}, "the version is not filled in")):
            code, output = self.made(changes)
            self.assertEqual(code, 1, output)
            self.assertIn(expected, output)

    def test_a_folder_of_packages(self):
        root = self.addon()
        folder = root + "-release"
        with zipfile.ZipFile(self.package(root)) as archive:
            archive.extractall(folder)
        code, output = self.run_main(check_package, "--root", root, "--package", folder)
        self.assertEqual(code, 0, output)


class AsThePackagerReads(unittest.TestCase):
    def test_an_entry_of_a_folder_of_a_file_and_of_nothing(self):
        root = repos.KIT
        patterns = check_package.packager_patterns(["tools", "LICENSE", "docs/", "*.md", "Media/Alphabets/*"], root)
        self.assertEqual(patterns, ["tools/*", "LICENSE", "docs//*", "*.md", "*.md/*", "Media/Alphabets/*"])

    def test_of_a_library_with_path(self):
        items = ["tools", "Media/Alphabets/NotoSans-OFL.txt", "Media/Alphabets"]
        self.assertEqual(check_package.packager_patterns(items, repos.KIT, "Libs/A", "Media/Alphabets"),
                         ["Libs/A/NotoSans-OFL.txt"])


if __name__ == "__main__":
    unittest.main()
