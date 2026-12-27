"""Tests of tools/kit.py, on a copy of Tests/example_addon in a temporary folder whose path has spaces.
No test uses the network: the archives are made here and taken through KIT_ARCHIVES.
Usage: python -X utf8 Tests/test_kit.py
"""
import contextlib
import email.message
import http.client
import io
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import unittest
import urllib.error
import urllib.request
import zipfile
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
KIT_PY = os.path.join(os.path.dirname(HERE), "tools", "kit.py")
EXAMPLE = os.path.join(HERE, "example_addon")
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(KIT_PY))
import kit  # noqa: E402

COPY = "ExampleAddon/Libs/AzerothKit"
ALPHABETS = "ExampleAddon/Libs/AzerothKitAlphabets"
ACE = "ExampleAddon/Libs/Ace3"
WORKFLOW = ".github/workflows/docs-check.yml"

HELLO = """import json, os, sys
print(json.dumps({"args": sys.argv[1:], "cwd": os.getcwd(), "root": os.environ["KIT_ADDON_ROOT"],
                  "kit": os.environ["KIT_DIR"]}))
sys.exit(3 if "fail" in sys.argv else 0)
"""
SETTINGS = """import os
import kit
print("prefix:", kit.read_settings(os.environ["KIT_ADDON_ROOT"]).prefix)
"""


def no_network(*_args, **_kwargs):
    raise AssertionError("a test tried to use the network")


urllib.request.urlopen = no_network


def read(path):
    with open(path, "rb") as f:
        return f.read()


def write(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data.encode("utf-8") if isinstance(data, str) else data)


def snapshot(folder):
    """{relative path: content} of everything in a folder, tools/.cache apart."""
    found = {}
    for here, dirs, files in os.walk(folder):
        dirs[:] = [d for d in dirs if d != ".cache"]
        for name in files:
            path = os.path.join(here, name)
            found[os.path.relpath(path, folder).replace(os.sep, "/")] = read(path)
    return found


def zipped(entries):
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        for name, data in entries.items():
            archive.writestr(name, data)
    return buffer.getvalue()


def kit_files(tag):
    """What the archive of a tag of the kit holds. kit.py is the real one, with a line that names the tag."""
    return {
        "tools/kit.py": read(KIT_PY) + f"# the one of {tag}\n".encode(),
        "tools/hello.py": HELLO,
        "tools/run_tests.py": HELLO,
        "tools/show_settings.py": SETTINGS,
        "Kit.xml": f"<!-- {tag} -->\n",
        "UI/Theme.lua": f"-- {tag}\n",
        "Media/Alphabets/alphabet.txt": f"{tag}\n",
        ".pkgmeta": "package-as: AzerothKit\n",
    }


class Case(unittest.TestCase):
    """An example addon and a folder of archives, fresh for each test."""

    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.tmp = os.path.realpath(temporary.name)
        self.root = os.path.join(self.tmp, "a folder with spaces", "Example Addon")
        self.archives = os.path.join(self.tmp, "the archives")
        shutil.copytree(EXAMPLE, self.root)
        write(os.path.join(self.root, "tools", "kit.py"), read(KIT_PY) + b"# the one of v0.1.0\n")
        self.publish_kit("v0.1.0")
        self.publish("WoWUIDev/Ace3", "Release-r1403", {"LibStub/LibStub.lua": "-- LibStub\n", "Ace3.toc": "r1403\n"})

    def publish(self, repo, tag, files):
        data = zipped({f"{repo.split('/')[1]}-{tag}/{name}": content for name, content in files.items()})
        write(os.path.join(self.archives, *repo.split("/"), tag + ".zip"), data)

    def publish_kit(self, tag, files=None):
        self.publish("Finland6738/azeroth-kit", tag, kit_files(tag) if files is None else files)

    def run_kit(self, *arguments):
        """(exit code, everything printed) of tools/kit.py of the addon, started from another folder."""
        done = subprocess.run([sys.executable, "-I", "-X", "utf8", self.path("tools/kit.py"), *arguments],
                              capture_output=True, encoding="utf-8", cwd=self.tmp, timeout=60,
                              env=dict(os.environ, KIT_ARCHIVES=self.archives))
        return done.returncode, done.stdout + done.stderr

    def ok(self, *arguments):
        code, output = self.run_kit(*arguments)
        self.assertEqual(code, 0, output)
        return output

    def refused(self, *arguments):
        code, output = self.run_kit(*arguments)
        self.assertEqual(code, 1, output)
        self.assertNotIn("Traceback", output)
        return output

    def path(self, name):
        return os.path.join(self.root, *name.split("/"))

    def text(self, name):
        return read(self.path(name)).decode("utf-8")

    def edit(self, name, old, new, count=1):
        text = self.text(name)
        self.assertIn(old, text)
        write(self.path(name), text.replace(old, new, count))

    def leftovers(self):
        cache = self.path("tools/.cache")
        return [n for n in os.listdir(cache) if n.startswith("fetch-")] if os.path.isdir(cache) else []


class Fetch(Case):
    def test_kit_and_libraries_at_their_tags(self):
        self.ok("fetch")
        self.assertEqual(self.text(COPY + "/Kit.xml"), "<!-- v0.1.0 -->\n")
        self.assertTrue(os.path.isfile(self.path(ACE + "/LibStub/LibStub.lua")))
        self.assertEqual(sorted(os.listdir(self.path(ALPHABETS))), [".fetched", "alphabet.txt"])   # only the folder of path:
        self.assertEqual(json.loads(self.text(COPY + "/.fetched"))["tag"], "v0.1.0")
        self.assertEqual(self.leftovers(), [])
        self.assertEqual(self.text("tools/.cache/.gitignore"), "*\n")

    def test_fetches_again_only_when_a_tag_changed(self):
        self.ok("fetch")
        self.assertEqual(self.ok("fetch").count("already present"), 3)
        self.publish("WoWUIDev/Ace3", "Release-r2000", {"Ace3.toc": "r2000\n"})
        self.edit(".pkgmeta", "Release-r1403", "Release-r2000")
        output = self.ok("fetch")
        self.assertIn("fetching Release-r2000", output)
        self.assertEqual(output.count("already present"), 2)
        self.assertEqual(self.text(ACE + "/Ace3.toc"), "r2000\n")
        self.assertFalse(os.path.exists(self.path(ACE + "/LibStub")), "a file of the old tag stayed")

    def test_the_stamp_of_the_old_fetch_libs_is_replaced(self):
        write(self.path(ACE + "/.fetched"), "https://github.com/WoWUIDev/Ace3 Release-r1403")
        write(self.path(ACE + "/old.lua"), "old")
        self.ok("fetch")
        self.assertFalse(os.path.exists(self.path(ACE + "/old.lua")))

    def test_a_folder_the_tool_did_not_make_is_not_deleted(self):
        for content in ("mine", '{"by": "somebody else"}'):
            write(self.path(ACE + "/.fetched"), content)
            before = snapshot(self.root)
            self.assertIn("was not made by this tool", self.refused("fetch", "--force"))
            self.assertEqual(snapshot(self.root), before)

    def test_a_link_in_place_of_a_copy_is_not_followed(self):
        real = os.path.join(self.tmp, "somewhere else")
        write(os.path.join(real, "keep.txt"), "keep")
        write(os.path.join(real, ".fetched"), "https://github.com/WoWUIDev/Ace3 Release-r1403")
        os.makedirs(os.path.dirname(self.path(ACE)))
        if os.name == "nt":
            import _winapi
            _winapi.CreateJunction(real, self.path(ACE))
        else:
            os.symlink(real, self.path(ACE))
        self.addCleanup(lambda: os.path.lexists(self.path(ACE)) and (os.rmdir if os.name == "nt" else os.remove)(self.path(ACE)))
        self.assertRegex(self.refused("fetch", "--force"), "is a link|leads outside")
        self.assertEqual(sorted(os.listdir(real)), [".fetched", "keep.txt"])

    def test_without_the_kit_in_pkgmeta(self):
        self.edit(".pkgmeta", "Finland6738/azeroth-kit", "Finland6738/other", 2)
        self.assertIn("exactly once", self.refused("check"))

    def test_an_external_inside_the_copy(self):
        self.edit(".pkgmeta", ALPHABETS, COPY + "/Fonts")
        self.ok("fetch")
        self.ok("check")                                             # the inner folder is not a hand-made change
        self.publish_kit("v0.2.0")
        self.ok("raise", "v0.2.0")
        self.assertEqual(self.text(COPY + "/Fonts/alphabet.txt"), "v0.2.0\n")


class HandChanges(Case):
    def setUp(self):
        super().setUp()
        self.ok("fetch")

    def test_reported_and_not_overwritten_without_force(self):
        write(self.path(COPY + "/UI/Theme.lua"), "-- mine\n")
        write(self.path(COPY + "/new.lua"), "new")
        os.remove(self.path(COPY + "/Kit.xml"))
        before = snapshot(self.root)
        for command in ("check", "fetch"):
            output = self.refused(command)
            for name in ("UI/Theme.lua", "new.lua", "Kit.xml"):
                self.assertIn(name, output)
        self.assertEqual(snapshot(self.root), before)
        self.ok("fetch", "--force")
        self.assertEqual(self.text(COPY + "/UI/Theme.lua"), "-- v0.1.0\n")
        self.assertFalse(os.path.exists(self.path(COPY + "/new.lua")))
        self.ok("check")

    def test_raise_does_not_overwrite_them_either(self):
        write(self.path(COPY + "/new.lua"), "new")
        self.publish_kit("v0.2.0")
        before = snapshot(self.root)
        self.assertIn("changed by hand", self.refused("raise", "v0.2.0"))
        self.assertEqual(snapshot(self.root), before)

    def test_what_python_and_windows_leave_is_no_change(self):
        write(self.path(COPY + "/tools/__pycache__/kit.cpython-311.pyc"), "x")
        write(self.path(COPY + "/Thumbs.db"), "x")
        self.ok("check")

    def test_the_own_file_of_the_addon(self):
        write(self.path("tools/kit.py"), read(self.path("tools/kit.py")).replace(b"\n", b"\r\n"))
        self.ok("check")                                             # line endings are not a difference
        write(self.path("tools/kit.py"), read(self.path("tools/kit.py")) + b"# mine\r\n")
        self.assertIn("tools/kit.py is not the one of the kit", self.refused("check"))
        self.ok("raise", "v0.1.0")
        self.ok("check")


class Tags(Case):
    def setUp(self):
        super().setUp()
        self.ok("fetch")
        self.publish_kit("v0.2.0")

    def test_check_passes_after_a_fetch(self):
        self.assertIn("ok", self.ok("check"))

    def test_raise(self):
        write(self.path(WORKFLOW), self.text(WORKFLOW).replace("\n", "\r\n")
              + "    # uses: Finland6738/azeroth-kit/.github/workflows/old.yml@v0.0.1\r\n")
        self.ok("raise", "v0.2.0")
        pkgmeta = self.text(".pkgmeta")
        self.assertEqual(pkgmeta.count("tag: v0.2.0"), 2)
        self.assertIn("# Raised with:", pkgmeta)          # the comment stays
        self.assertIn("tag: Release-r1403", pkgmeta)
        self.assertNotIn("\r", pkgmeta)
        self.assertIn(b"docs.yml@v0.2.0\r\n", read(self.path(WORKFLOW)))
        self.assertIn(b"old.yml@v0.0.1", read(self.path(WORKFLOW)))    # a comment names no tag
        self.assertEqual(read(self.path("tools/kit.py")), kit_files("v0.2.0")["tools/kit.py"])
        self.assertEqual(self.text(COPY + "/Kit.xml"), "<!-- v0.2.0 -->\n")
        self.assertEqual(self.text(ALPHABETS + "/alphabet.txt"), "v0.2.0\n")
        self.ok("check")

    def test_a_workflow_that_names_another_tag_is_refused(self):
        self.edit(WORKFLOW, "@v0.1.0", "@v0.2.0")
        output = self.refused("check")
        self.assertIn("different tags", output)
        self.assertIn(WORKFLOW + ":14: v0.2.0", output)
        self.assertIn(".pkgmeta:12: v0.1.0", output)

    def test_two_externals_of_the_kit_that_differ_are_refused(self):
        text = self.text(".pkgmeta")
        last = text.rindex("v0.1.0")
        write(self.path(".pkgmeta"), text[:last] + "v0.2.0" + text[last + 6:])
        self.assertIn("different tags", self.refused("check"))

    def test_a_tag_changed_in_pkgmeta_is_seen_before_a_tool_runs(self):
        self.edit(".pkgmeta", "v0.1.0", "v0.2.0", 2)
        self.assertIn("kit.py fetch", self.refused("test"))
        self.assertIn("kit.py fetch", self.refused("check"))

    def test_raise_to_a_tag_that_is_not_there_changes_nothing(self):
        before = snapshot(self.root)
        self.assertIn("no archive", self.refused("raise", "v0.9.0"))
        self.assertIn("vX.Y.Z", self.refused("raise", "main"))
        self.assertEqual(snapshot(self.root), before)

    def test_raise_to_a_kit_without_kit_py_changes_nothing(self):
        self.publish_kit("v0.3.0", {"Kit.xml": "x", "Media/Alphabets/a.txt": "a"})
        before = snapshot(self.root)
        self.assertIn("no tools/kit.py", self.refused("raise", "v0.3.0"))
        self.assertEqual(snapshot(self.root), before)
        self.assertEqual(self.leftovers(), [])


class Stopped(Case):
    """A fetch that does not reach the end leaves every old copy whole."""

    def setUp(self):
        super().setUp()
        self.ok("fetch")
        self.publish_kit("v0.2.0")
        self.publish("WoWUIDev/Ace3", "Release-r2000", {"Ace3.toc": "r2000\n"})
        self.edit(".pkgmeta", "v0.1.0", "v0.2.0", 2)
        self.edit(".pkgmeta", "Release-r1403", "Release-r2000")
        self.before = snapshot(self.root)

    def assert_nothing_moved(self):
        self.assertEqual(snapshot(self.root), self.before)
        self.assertEqual(self.leftovers(), [])

    def test_an_archive_cut_short(self):
        archive = os.path.join(self.archives, "Finland6738", "azeroth-kit", "v0.2.0.zip")
        data = read(archive)
        write(archive, data[:len(data) // 2])
        self.assertIn("damaged or incomplete", self.refused("fetch"))
        self.assert_nothing_moved()               # the library, whose archive was whole, did not move either

    def test_an_archive_that_is_missing(self):
        os.remove(os.path.join(self.archives, "WoWUIDev", "Ace3", "Release-r2000.zip"))
        self.refused("fetch")
        self.assert_nothing_moved()

    def in_process(self):
        return contextlib.redirect_stdout(io.StringIO()), mock.patch.dict(os.environ, KIT_ARCHIVES=self.archives)

    def test_stopped_by_the_user_while_unpacking(self):
        silent, environment = self.in_process()
        with silent, environment, mock.patch.object(kit.shutil, "copyfileobj", side_effect=KeyboardInterrupt):
            with self.assertRaises(KeyboardInterrupt):
                kit.fetch(self.root)
        self.assert_nothing_moved()

    def test_a_folder_that_cannot_be_renamed_puts_every_one_back(self):
        real, placed = os.rename, []

        def rename(source, destination):
            if source.endswith("new"):
                if destination not in placed:
                    placed.append(destination)
                if placed.index(destination) == 1:            # one copy is already in place
                    raise PermissionError("open in another program")
            real(source, destination)

        silent, environment = self.in_process()
        with silent, environment, mock.patch.object(kit.os, "rename", rename):
            with self.assertRaisesRegex(kit.KitError, "nothing was changed"):
                kit.fetch(self.root)
        self.assert_nothing_moved()

    def test_stopped_by_the_user_between_two_renames(self):
        for stop_at in range(1, 7):            # three folders, an old one out and a new one in for each
            with self.subTest(rename=stop_at):
                real, seen = os.rename, []

                def rename(source, destination):
                    seen.append(source)
                    if len(seen) == stop_at:
                        raise KeyboardInterrupt
                    real(source, destination)

                silent, environment = self.in_process()
                with silent, environment, mock.patch.object(kit.os, "rename", rename):
                    with self.assertRaises(KeyboardInterrupt):
                        kit.fetch(self.root)
                self.assert_nothing_moved()

    def test_what_a_killed_fetch_left_is_removed_later(self):
        left = self.path("tools/.cache/fetch-left")
        write(os.path.join(left, kit.STAGING_MARKER), "")
        os.utime(os.path.join(left, kit.STAGING_MARKER), (0, 0))
        foreign = self.path("tools/.cache/fetch-mine/file.txt")
        write(foreign, "not made by the tool")
        self.ok("fetch")
        self.assertFalse(os.path.exists(left))
        self.assertTrue(os.path.exists(foreign))


class Unsafe(Case):
    def test_names_that_leave_the_folder_or_change_on_windows(self):
        names = ["top/../../evil.lua", "top/a/../../../evil.lua", "../evil.lua", "/evil.lua", "C:/evil.lua",
                 "top\\..\\..\\evil.lua", "top/..\\evil.lua", "top//evil.lua", "top/a/.. /evil.lua", "top/.../evil.lua",
                 "top/CON", "top/nul.txt", "top/file.lua:stream", "top/dot./x"]
        for name in names:
            with self.subTest(name=name):
                destination = os.path.join(self.tmp, "out", "inner")
                entry = zipfile.ZipInfo("top/placeholder")
                entry.filename = name          # as written, without the rewriting of zipfile on Windows
                buffer = io.BytesIO()
                with zipfile.ZipFile(buffer, "w") as archive:
                    archive.writestr("top/good.lua", "good")
                    archive.writestr(entry, "evil")
                with self.assertRaises(kit.KitError):
                    kit.unpack(buffer.getvalue(), destination)
                self.assertFalse(os.path.exists(destination), "something was written")

    def test_two_top_folders_two_cases_and_nothing(self):
        for entries in ({"a/x": "", "b/y": ""}, {"a/X.lua": "1", "a/x.lua": "2"}, {"a/": ""}, {"loose": ""}):
            with self.subTest(entries=list(entries)), self.assertRaises(kit.KitError):
                kit.unpack(zipped(entries), os.path.join(self.tmp, "out"))

    def test_a_symbolic_link_is_left_out(self):
        link = zipfile.ZipInfo("top/link")
        link.external_attr = (stat.S_IFLNK | 0o777) << 16
        buffer = io.BytesIO()
        with zipfile.ZipFile(buffer, "w") as archive:
            archive.writestr("top/file", "x")
            archive.writestr(link, "../../secret")
        destination = os.path.join(self.tmp, "out")
        kit.unpack(buffer.getvalue(), destination)
        self.assertEqual(os.listdir(destination), ["file"])

    def test_a_hostile_archive_through_the_command(self):
        self.publish("WoWUIDev/Ace3", "Release-r1403", {"../../../evil.lua": "evil"})
        self.assertIn("unsafe path", self.refused("fetch"))
        self.assertFalse(os.path.exists(self.path("ExampleAddon/Libs")))
        self.assertEqual([p for p in snapshot(self.tmp) if p.endswith("evil.lua")], [])

    def test_pkgmeta(self):
        whole = "externals:\n  {}:\n    url: {}\n    tag: {}\n"
        good = ("A/Libs/X", "https://github.com/o/x", "v1")
        bad = [(0, t) for t in ("../X", "A/../../X", "/X", "C:/X", "A\\X", ".git/hooks", "A/./X", "")]
        bad += [(1, u) for u in ("https://gitlab.com/o/x", "https://github.com/../x", "file:///x", "http://github.com/o/x")]
        bad += [(2, t) for t in ("../v1", "-v1", "v1;x", "a b")]
        for place, value in bad:
            values = list(good)
            values[place] = value
            with self.subTest(value=value), self.assertRaises(kit.KitError):
                kit.parse_externals(whole.format(*values))
        for text in (whole.format(*good) + "    path: ../x\n", whole.format(*good) + "    branch: main\n",
                     "externals:\n  A/Libs/X: https://github.com/o/x\n", whole.format(*good) * 1 + "  A/Libs/x:\n",
                     "externals:\n  A/Libs/X:\n    url: https://github.com/o/x\n"):
            with self.subTest(text=text), self.assertRaises(kit.KitError):
                kit.parse_externals(text)

    def test_a_comment_at_the_end_of_a_tag_line_is_refused(self):
        for tag in ("v1 # pin", "'v1'   #pin"):
            with self.subTest(tag=tag), self.assertRaisesRegex(kit.KitError, "line 4: .*a line of its own"):
                kit.parse_externals(f"externals:\n  A/Libs/X:\n    url: https://github.com/o/x\n    tag: {tag}\n")
        found = kit.parse_externals("externals:\n  A/Libs/X:\n    url: https://github.com/o/x\n    # pin\n    tag: v1\n")
        self.assertEqual([e.tag for e in found], ["v1"])

    def test_pkgmeta_as_it_is_written_today(self):
        found = kit.parse_externals("\ufeffpackage-as: A\r\nexternals: \r\n    'A/Libs/X':   # why\r\n"
                                    "        url: \"https://github.com/o/x.git\"\r\n        tag: 'v1'\r\n"
                                    "        curse-slug: x\r\nignore:\r\n  - docs\r\n".lstrip("\ufeff"))
        self.assertEqual([(e.target, e.repo, e.tag) for e in found], [("A/Libs/X", "x", "v1")])

    def test_a_token_is_never_printed(self):
        token = "ghp_" + "0123456789abcdefABCD"
        self.edit(".pkgmeta", "https://github.com/WoWUIDev", "https://user:" + token + "@" + "github.com/WoWUIDev")
        output = self.refused("fetch")
        self.assertNotIn(token, output)
        self.assertNotIn("user:", output)
        self.assertNotIn(token, kit.redact(f"failed with {token}"))


class Use(Case):
    def setUp(self):
        super().setUp()
        self.ok("fetch")
        self.local = os.path.join(self.tmp, "my kit of today")
        for name, content in kit_files("local").items():
            write(os.path.join(self.local, *name.split("/")), content)
        for name in (".git/config", ".claude/worktrees/w/x.lua", "tools/local.ini", "tools/.cache/x", "build/x"):
            write(os.path.join(self.local, *name.split("/")), "not part of a tag")

    def test_there_and_back(self):
        write(self.path("tools/local.ini"), "; mine\n[paths]\naddons = somewhere 100%\n")
        self.ok("use", self.local)
        self.assertEqual(self.text(COPY + "/Kit.xml"), "<!-- local -->\n")
        self.assertEqual(self.text(ALPHABETS + "/alphabet.txt"), "local\n")
        for name in (".git", ".claude", "tools/local.ini", "tools/.cache", "build"):
            self.assertFalse(os.path.exists(self.path(f"{COPY}/{name}")), name)
        self.assertIn("a local kit is in use", self.refused("check"))
        self.assertIn("use --off", self.refused("raise", "v0.2.0"))

        write(os.path.join(self.local, "Kit.xml"), "<!-- edited -->\n")
        self.ok("hello")                                              # sees what was just edited
        self.assertEqual(self.text(COPY + "/Kit.xml"), "<!-- edited -->\n")
        os.remove(os.path.join(self.local, "UI", "Theme.lua"))
        self.ok("fetch")
        self.assertFalse(os.path.exists(self.path(COPY + "/UI/Theme.lua")))

        self.ok("use", "--off")
        self.assertEqual(self.text(COPY + "/Kit.xml"), "<!-- v0.1.0 -->\n")
        self.assertEqual(self.text("tools/local.ini"), "; mine\n[paths]\naddons = somewhere 100%\n")
        self.ok("check")

    def test_without_a_local_ini_before_none_is_left(self):
        self.ok("use", self.local)
        self.ok("use", "--off")
        self.assertFalse(os.path.exists(self.path("tools/local.ini")))

    def test_a_folder_that_is_no_kit_changes_nothing(self):
        before = snapshot(self.root)
        for folder in (self.tmp, os.path.join(self.tmp, "nowhere"), self.root, self.path(COPY)):
            self.refused("use", folder)
        self.assertEqual(snapshot(self.root), before)

    def test_a_copy_changed_by_hand_stays(self):
        self.ok("use", self.local)
        write(self.path(COPY + "/Kit.xml"), "mine")
        self.assertIn("changed by hand", self.refused("hello"))
        self.assertIn("changed by hand", self.refused("use", "--off"))
        self.assertIn("a local kit is in use", self.refused("check"))        # still on
        self.ok("use", "--off", "--force")
        self.ok("check")

    def test_the_addon_inside_the_kit_folder(self):
        """The gallery addon of the kit lies in the folder of the kit: it is not copied into itself."""
        shutil.copytree(self.local, os.path.dirname(self.root), dirs_exist_ok=True)
        self.ok("use", os.path.dirname(self.root))
        self.assertTrue(os.path.isfile(self.path(COPY + "/Kit.xml")))
        self.assertFalse(os.path.exists(self.path(COPY + "/Example Addon")))


class PassedCommands(Case):
    def setUp(self):
        super().setUp()
        self.ok("fetch")

    def test_arguments_folder_and_exit_code(self):
        for command in ("hello", "test"):
            said = json.loads(self.ok(command, "one", "two words", "--force", "check"))
            self.assertEqual(said["args"], ["one", "two words", "--force", "check"])
            self.assertEqual(os.path.realpath(said["cwd"]), self.root)
            self.assertEqual(os.path.realpath(said["root"]), self.root)
            self.assertEqual(os.path.realpath(said["kit"]), self.path(COPY))
        self.assertEqual(self.run_kit("hello", "fail")[0], 3)

    def test_a_tool_reads_kit_toml_through_kit_py(self):
        self.assertIn("prefix: ExampleAddon", self.ok("show-settings"))
        self.ok("check")                                                # running a tool leaves no trace in the copy
        self.assertFalse(os.path.exists(self.path(COPY + "/tools/__pycache__")))

    def test_a_tool_that_is_missing(self):
        output = self.refused("package")
        self.assertIn("v0.1.0 has no tools/package.py", output)
        self.assertIn("hello", output)
        for command in ("kit", "../evil", "A", "--force"):
            self.assertIn("unknown command", self.refused(command))

    def test_before_a_fetch(self):
        shutil.rmtree(self.path("ExampleAddon/Libs"))
        self.assertIn("kit.py fetch", self.refused("test"))
        self.assertIn("kit.py fetch", self.refused("check"))

    def test_a_wrong_kit_toml_stops_the_tool(self):
        self.edit("kit.toml", "prefix", "prefxi")
        output = self.refused("test")
        self.assertIn("prefxi", output)
        self.assertNotIn('"args"', output)
        self.assertIn("missing entry 'prefix'", self.refused("check"))

    def test_usage(self):
        self.assertIn("fetch", self.ok("help"))
        self.assertEqual(self.run_kit()[0], 2)
        for arguments in (("raise",), ("use",), ("fetch", "now"), ("check", "all")):
            self.assertEqual(self.run_kit(*arguments)[0], 2, arguments)


class KitToml(Case):
    def error(self, text):
        write(self.path("kit.toml"), text)
        with self.assertRaises(kit.KitError) as caught:
            kit.read_settings(self.root)
        return str(caught.exception)

    def test_the_example(self):
        settings = kit.read_settings(self.root)
        self.assertEqual((settings.name, settings.prefix, settings.folders, settings.languages),
                         ("Example Addon", "ExampleAddon", ["ExampleAddon"], ["enUS", "itIT"]))
        self.assertEqual(settings.toc, ["ExampleAddon/ExampleAddon.toc"])
        self.assertEqual((settings.skip, settings.allow, settings.locales), ({}, {}, []))

    def test_skip_may_be_absent_and_a_bom_is_read(self):
        text = self.text("kit.toml")
        write(self.path("kit.toml"), "\ufeff" + text[:text.index("\n[skip]")])
        self.assertEqual(kit.read_settings(self.root).skip, {})

    def test_each_missing_entry_is_named(self):
        good = self.text("kit.toml")
        for entry in ("name", "prefix", "folders", "toc", "languages"):
            without = "".join(line for line in good.splitlines(keepends=True) if not line.startswith(entry + " "))
            self.assertIn(f"missing entry '{entry}'", self.error(without), entry)

    def test_each_wrong_entry_is_named(self):
        good = self.text("kit.toml")
        cases = {
            "name": ('""', "1"),
            "prefix": ('"1x"', '"My Addon"', '"Addön"', "[]"),
            "folders": ('"ExampleAddon"', "[]", '["Nowhere"]', '["../Example Addon"]', '["ExampleAddon", "ExampleAddon"]'),
            "toc": ('["ExampleAddon/Missing.toc"]', '["ExampleAddon/KitSettings.lua"]', "[1]"),
            "languages": ('["english"]', '"enUS"', "[]"),
        }
        for entry, values in cases.items():
            for value in values:
                lines = [f"{entry} = {value}\n" if line.startswith(entry + " ") else line
                         for line in good.splitlines(keepends=True)]
                self.assertIn(f"entry '{entry}'", self.error("".join(lines)), f"{entry} = {value}")

    def test_a_toc_outside_the_folders(self):
        write(self.path("Other.toc"), "")
        self.assertIn("entry 'toc'", self.error(self.text("kit.toml").replace('["ExampleAddon/ExampleAddon.toc"]',
                                                                              '["Other.toc"]')))

    def test_skip_needs_a_reason(self):
        good = self.text("kit.toml")
        self.assertIn("entry 'skip.colours'", self.error(good + 'colours = ""\n'))
        self.assertIn("entry 'skip.links'", self.error(good + "links = true\n"))
        self.assertIn("entry 'skip'", self.error(good[:good.index("\n[skip]")] + "\nskip = []\n"))

    def test_locales_and_allow(self):
        good = self.text("kit.toml")
        os.makedirs(self.path("ExampleAddon/Texts"), exist_ok=True)

        def with_(lines):
            return good.replace("\n[skip]", lines + "\n[skip]")

        write(self.path("kit.toml"), with_('locales = ["ExampleAddon/Texts"]\n[allow.globals]\nName = "why"\n'))
        settings = kit.read_settings(self.root)
        self.assertEqual((settings.locales, settings.allow), (["ExampleAddon/Texts"], {"globals": {"Name": "why"}}))
        self.assertIn("entry 'locales'", self.error(with_('locales = ["ExampleAddon/Nowhere"]\n')))
        self.assertIn("entry 'allow'", self.error(with_("allow = 1\n")))
        self.assertIn("entry 'allow.globals'", self.error(with_('[allow]\nglobals = "why"\n')))
        self.assertIn("entry 'allow.globals.Name'", self.error(with_('[allow.globals]\nName = " "\n')))

    def test_every_problem_at_once(self):
        message = self.error('name = "x"\nextra = 1\n[table]\n')
        for word in ("'extra'", "'table'", "'prefix'", "'folders'", "'toc'", "'languages'"):
            self.assertIn(word, message)

    def test_not_toml_and_not_there(self):
        self.assertIn("not valid TOML", self.error("name ="))
        os.remove(self.path("kit.toml"))
        with self.assertRaisesRegex(kit.KitError, "missing"):
            kit.read_settings(self.root)


class Response(io.BytesIO):
    def __init__(self, data, promised_and_not_sent=0):
        super().__init__(data)
        self.length = promised_and_not_sent


class Download(unittest.TestCase):
    def fetch(self, *answers):
        answers, waits = list(answers), []

        def opener(_url):
            answer = answers.pop(0)
            if isinstance(answer, BaseException):
                raise answer
            return answer

        with contextlib.redirect_stdout(io.StringIO()):
            data = kit.fetch_bytes("https://example.com/x.zip", opener=opener, sleep=waits.append)
        return data, waits

    def http_error(self, code, retry_after=None):
        headers = email.message.Message()
        if retry_after:
            headers["Retry-After"] = retry_after
        error = urllib.error.HTTPError("https://example.com/x.zip", code, "no", headers, io.BytesIO())
        self.addCleanup(error.close)
        return error

    def test_retries_what_may_pass(self):
        data, waits = self.fetch(self.http_error(503), self.http_error(429, "30"), ConnectionError("reset"),
                                 Response(b"half", promised_and_not_sent=4), Response(b"whole"))
        self.assertEqual((data, waits), (b"whole", [2.0, 30, 8.0, 16.0]))

    def test_gives_up(self):
        with self.assertRaises(urllib.error.HTTPError):
            self.fetch(self.http_error(404))
        with self.assertRaises(http.client.IncompleteRead):
            self.fetch(*[Response(b"half", promised_and_not_sent=4) for _ in range(kit.ATTEMPTS)])


if __name__ == "__main__":
    unittest.main()
