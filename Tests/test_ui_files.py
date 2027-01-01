"""Tests of the files of UI/ together: Kit.xml, which an addon includes, and what loading them does.

  python -X utf8 Tests/test_ui_files.py

It needs the Python package lupa. The files load in a plain Lua 5.1 without the functions of the game: asking for one is an error, so the
test also says that nothing is made in the game before it is used."""
import contextlib
import io
import os
import re
import sys
import unittest
import xml.etree.ElementTree as ElementTree

from lupa import lua51

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import check_structure  # noqa: E402
import lua_source as source  # noqa: E402


def read(path):
    with open(os.path.join(ROOT, *path.split("/")), encoding="utf-8") as f:
        return f.read()


def files():
    """The files of Kit.xml, in its order, with slashes."""
    return [one.get("file").replace("\\", "/") for one in ElementTree.fromstring(read("Kit.xml"))]


def families():
    """The files of the families, each after the list of its family names it."""
    out = []
    for path in check_structure.lists(ROOT):
        folder = path.rpartition("/")[0]
        out += [f"{folder}/{one}" for one in source.xml_files(read(path)) if one.endswith(".lua")]
    return out


class Files(unittest.TestCase):
    def test_kit_xml_names_every_file_once(self):
        there = [f"UI/{name}" for name in os.listdir(os.path.join(ROOT, "UI")) if name.endswith(".lua")]
        self.assertEqual(sorted(files()), sorted(there))

    def test_each_file_of_a_family_is_in_its_list_once(self):
        there = [f"UI/{folder}/{name}" for folder in os.listdir(os.path.join(ROOT, "UI")) if os.path.isdir(os.path.join(ROOT, "UI", folder))
                 for name in os.listdir(os.path.join(ROOT, "UI", folder)) if name.endswith(".lua")]
        self.assertEqual(sorted(families()), sorted(there))

    def test_the_page_gives_the_lines_of_a_toc_in_their_order(self):
        lines = re.findall(r"^Libs\\AzerothKit\\(\S+)$", read("UI/README.md"), re.M)
        self.assertEqual([line.replace("\\", "/") for line in lines], ["Kit.xml", *check_structure.lists(ROOT)])

    def test_the_tests_load_them_in_the_same_order(self):
        in_test = re.search(r"local FILES = \{(.*?)\}", read("Tests/test_theme.lua"), re.S)[1]
        self.assertEqual(re.findall(r'"([^"]+)"', in_test), files())

    def test_an_arrow_or_a_triangle_is_an_icon_never_a_letter(self):
        # The readable and the narrow font lack them: a widget would fall back to another font to write one (ThemeText.lua).
        for top in ("UI", "Gallery"):
            for folder, _, names in os.walk(os.path.join(ROOT, top)):
                for name in names:
                    path = os.path.relpath(os.path.join(folder, name), ROOT).replace(os.sep, "/")
                    if name.endswith(".lua"):
                        self.assertNotRegex(read(path), "[\u2190-\u2193\u25b2\u25bc]", path)

    def test_loading_asks_nothing_of_the_game_and_writes_only_in_the_kit(self):
        lua = lua51.LuaRuntime(encoding=None)
        load = lua.eval(b"""(function()
            local given = { name = "Example Addon", prefix = "ExampleAddon", path = "Interface\\\\AddOns\\\\ExampleAddon\\\\Libs\\\\AzerothKit\\\\" }
            for _, name in ipairs({ "get", "set", "watch", "text" }) do given[name] = function() error(name .. " was called") end end
            local ns = { KitSettings = given }
            Enum = {}   -- the game's constants may be read
            setmetatable(_G, { __index = function(_, name) error("asked for " .. tostring(name), 2) end,
                __newindex = function(_, name) error("wrote the global " .. tostring(name), 2) end })
            return function(source, name)
                assert(loadstring(source, name))("ExampleAddon", ns)
                for key in pairs(ns) do assert(key == "Kit" or key == "KitSettings", key) end
            end
        end)()""")
        for path in files() + families():
            with self.subTest(path):
                load(read(path).encode(), b"@" + path.encode())

    def test_a_family_without_its_core_says_so_in_every_file(self):
        # A folder that takes a family and was not given the Kit of the core (ADR 0001, point 16): words, and never a nil.
        for path in check_structure.lists(ROOT):
            lua = lua51.LuaRuntime(encoding=None)
            ns = lua.eval(b"{}")
            run = lua.eval(b"""function(text, name, ns)
                local ok, said = pcall(assert(loadstring(text, name)), "ExampleAddon_Reports", ns)
                return ok, tostring(said)
            end""")
            folder = path.rpartition("/")[0]
            for name in source.xml_files(read(path)):
                with self.subTest(path, file=name):
                    ok, said = run(read(f"{folder}/{name}").encode(), b"@" + name.encode(), ns)
                    self.assertFalse(ok, "it loaded in silence")
                    self.assertIn(b"AzerothKit: this family is of", said)

    def test_the_measure_of_the_theme_runs(self):
        # It is no test and is run by hand: this one only says that its stand-ins still have what the kit calls.
        import measure_theme
        with contextlib.redirect_stdout(io.StringIO()) as printed:
            measure_theme.main()
        self.assertIn("another scale", printed.getvalue())


if __name__ == "__main__":
    unittest.main()
