"""Tests of the files of UI/ together: Kit.xml, which an addon includes, and what loading them does.

  python -X utf8 Tests/test_ui_files.py

It needs the Python package lupa. The files load in a plain Lua 5.1 without the functions of the game: asking for one is an error, so the
test also says that nothing is made in the game before it is used."""
import os
import re
import unittest
import xml.etree.ElementTree as ElementTree

from lupa import lua51

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read(path):
    with open(os.path.join(ROOT, *path.split("/")), encoding="utf-8") as f:
        return f.read()


def files():
    """The files of Kit.xml, in its order, with slashes."""
    return [one.get("file").replace("\\", "/") for one in ElementTree.fromstring(read("Kit.xml"))]


class Files(unittest.TestCase):
    def test_kit_xml_names_every_file_once(self):
        there = [f"UI/{name}" for name in os.listdir(os.path.join(ROOT, "UI")) if name.endswith(".lua")]
        self.assertEqual(sorted(files()), sorted(there))

    def test_the_tests_load_them_in_the_same_order(self):
        in_test = re.search(r"local FILES = \{(.*?)\}", read("Tests/test_theme.lua"), re.S)[1]
        self.assertEqual(re.findall(r'"([^"]+)"', in_test), files())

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
        for path in files():
            with self.subTest(path):
                load(read(path).encode(), b"@" + path.encode())


if __name__ == "__main__":
    unittest.main()
