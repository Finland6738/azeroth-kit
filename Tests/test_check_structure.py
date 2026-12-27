"""Tests of tools/check_structure.py: for each rule, a small kit that breaks it is refused and one that keeps it passes; then
the kit itself.
Usage: python -X utf8 Tests/test_check_structure.py
"""
import unittest

import repos
import check_structure

KIT_XML = """<!-- The files of the kit. -->
<Ui xmlns="http://www.blizzard.com/wow/ui/">
    <!-- data -->
    <Script file="UI\\Data.lua"/>
    <!-- ground -->
    <Script file="UI\\Ground.lua"/>
    <!-- services -->
    <Include file="UI\\Services.xml"/>
    <!-- components -->
    <Script file="UI\\Button.lua"/>
</Ui>
"""
HEAD = "local _, ns = ...\nns.Kit = ns.Kit or {}\nlocal Kit = ns.Kit\n"
GOOD = {
    "Kit.xml": KIT_XML,
    "UI/Data.lua": HEAD + 'Kit.Data = { accent = "#FF8800", list = {} }\n',
    "UI/Ground.lua": HEAD + "local Client = {}\nKit.Client = Client\n"
                            "function Client.Fighting() return InCombatLockdown() and _G.Enum end\n"
                            "function Client.Later() return Kit.Signal end\n"     # of its own layer, though loaded later
                            "function Client.Other() Kit.Signal = {} end\n",
    "UI/Services.xml": '<Ui>\n    <Script file="Theme.lua"/>\n    <Script file="Motion.lua"/>\n</Ui>\n',
    "UI/Theme.lua": HEAD + "local Theme = {}\nKit.Theme = Theme\n"
                           "function Theme.Get() return Kit.Data.accent, Kit.Motion, Kit.Client.Fighting() end\n",
    "UI/Motion.lua": HEAD + "Kit.Motion = {}\n",
    "UI/Button.lua": HEAD + """function Kit.Button(parent)
    local frame = CreateFrame("Button", nil, parent or UIParent)
    frame.kit = { at = GetTime(), font = CreateFont("KitFont"), colour = CreateColor(1, 1, 1) }
    frame:SetText(string.format("%d", math.floor(1)))
    return Kit.Theme.Get(), frame
end
""",
}


class Case(repos.Case):
    def check(self, changes=None):
        self.made = getattr(self, "made", 0) + 1
        folder = self.path(f"kit{self.made}")
        files = dict(GOOD, **(changes or {}))
        self.write(folder, {name: text for name, text in files.items() if text is not None})
        return self.run_main(check_structure, "--root", folder)

    def passes(self, changes=None):
        code, output = self.check(changes)
        self.assertEqual(code, 0, output)

    def refused(self, expected, changes):
        code, output = self.check(changes)
        self.assertEqual(code, 1, output)
        self.assertIn(expected, output)

    def add(self, file, line):
        return {file: GOOD[file] + line + "\n"}


class Loaded(Case):
    def test_a_good_kit_passes(self):
        self.passes()

    def test_a_file_that_is_not_loaded_or_not_there(self):
        self.refused("UI/Extra.lua: Kit.xml does not load it", {"UI/Extra.lua": HEAD})
        self.refused("loads UI\\Data.lua: the file is not there".replace("\\", "/"), {"UI/Data.lua": None})

    def test_a_file_under_no_layer(self):
        self.refused("UI/Data.lua is under no comment that names its layer",
                     {"Kit.xml": KIT_XML.replace("<!-- data -->", "")})


class Layers(Case):
    def test_a_layer_uses_only_those_under_it(self):
        self.refused("a file of the layer services uses Kit.Button, of the layer components above it",
                     self.add("UI/Theme.lua", "function Theme.Bad() return Kit.Button end"))
        self.refused("a file of the layer data uses Kit.Client, of the layer ground above it",
                     self.add("UI/Data.lua", "Kit.Data.client = Kit.Client"))
        self.refused("uses Kit.Theme", self.add("UI/Data.lua", "Kit.Data.theme = ns.Kit.Theme"))

    def test_a_name_that_no_file_defines(self):
        self.refused("Kit.Sound is defined by no file of UI/", self.add("UI/Button.lua", "Kit.Sound.Play()"))

    def test_no_back_door(self):
        self.refused("gives ns.Kit the name K", self.add("UI/Theme.lua", "local K = ns.Kit"))
        self.refused("reads Kit[...]", self.add("UI/Theme.lua", 'local b = Kit["Button"]'))
        self.refused("writes ns.Button", self.add("UI/Button.lua", "ns.Button = Kit.Button"))


LIST = '<Ui>\n    <!-- components -->\n    %s\n</Ui>\n'


def component(name, family, more=""):
    return HEAD + f'Kit.Registry.Add({{\n    name = "{name}", family = "{family}",\n    variants = {{ {{ id = "one" }} }},\n}})\n{more}'


class Families(Case):
    def kit(self, changes=None):
        files = {"UI/Ground.lua": GOOD["UI/Ground.lua"] + "Kit.Registry, Kit.Widgets = {}, {}\nKit.Registry = {}\nKit.Widgets = {}\n",
                 "UI/One/One.xml": LIST % '<Script file="Lamp.lua"/>', "UI/One/Lamp.lua": component("Lamp", "One"),
                 "UI/Two/Two.xml": LIST % '<Include file="..\\One\\One.xml"/><Script file="Desk.lua"/>',
                 "UI/Two/Desk.lua": component("Desk", "Two", "Kit.Widgets.Lamp()\n")}
        return dict(files, **(changes or {}))

    def test_a_family_is_loaded_by_its_own_list_and_names_those_it_needs(self):
        self.passes(self.kit())
        self.refused("UI/Two/Desk.lua:8: uses Lamp, and UI/Two/Two.xml does not include the list of its family",
                     self.kit({"UI/Two/Two.xml": LIST % '<Script file="Desk.lua"/>'}))
        self.refused("there is no component Chair", self.kit({"UI/Two/Desk.lua": component("Desk", "Two", "Kit.Widgets.Chair()\n")}))

    def test_kit_xml_does_not_load_a_family(self):
        self.refused("Kit.xml: loads UI/One/One.xml", self.kit(
            {"Kit.xml": KIT_XML.replace("</Ui>", '    <Include file="UI\\One\\One.xml"/>\n</Ui>')}))

    def test_a_file_no_list_names_and_a_component_out_of_its_place(self):
        self.refused("UI/One/Extra.lua: Kit.xml does not load it", self.kit({"UI/One/Extra.lua": HEAD}))
        self.refused("the component Bulb of the family One is in UI/One/Bulb.lua", self.kit({"UI/One/Lamp.lua": component("Bulb", "One")}))


class Client(Case):
    def test_only_the_ground_calls_the_client(self):
        for line, expected in (("local t = C_Timer", "calls the client (C_Timer)"),
                               ("local c = InCombatLockdown()", "calls the client (InCombatLockdown)"),
                               ("local g = _G.print", "reads _G"),
                               ("wipe({})", "calls the client (wipe)")):
            self.refused(expected, self.add("UI/Button.lua", line))
        self.refused("calls the client (GetLocale)", self.add("UI/Data.lua", "Kit.Data.locale = GetLocale()"))

    def test_no_global(self):
        for file in ("UI/Ground.lua", "UI/Button.lua"):
            self.refused("writes the global Loose", self.add(file, "Loose = 1"))
        self.refused("writes the global KitThing", self.add("UI/Ground.lua", "_G.KitThing = 1"))
        self.refused("writes a global with a computed name", self.add("UI/Ground.lua", "_G[...] = 1"))

    def test_a_file_that_does_not_compile(self):
        self.refused("does not compile with Lua 5.1", self.add("UI/Motion.lua", "local ="))


class Data(Case):
    def test_colours_are_only_in_the_data(self):
        for file in ("UI/Ground.lua", "UI/Theme.lua", "UI/Button.lua"):
            self.refused("colours are data", self.add(file, 'local c = "#123456"'))
        self.passes(self.add("UI/Data.lua", "Kit.Data.more = { r = 0.1, g = 0.2, b = 0.3 }"))

    def test_the_only_link_is_ko_fi(self):
        self.refused("(only Ko-fi)", self.add("UI/Data.lua", 'Kit.Data.home = "https://example.com"'))
        self.passes(self.add("UI/Data.lua", 'Kit.Data.home = "https://ko-fi.com/finland6738"'))


class Length(Case):
    def test_a_long_file_says_why(self):
        long = GOOD["UI/Motion.lua"] + "-- line\n" * 500
        self.refused("UI/Motion.lua: 504 lines: divide it", {"UI/Motion.lua": long})
        self.passes({"UI/Motion.lua": "-- Over 500 lines: one table of numbers, read as one.\n" + long})
        self.refused("divide it", {"UI/Motion.lua": long + "-- Over 500 lines: said too late to be seen.\n"})
        self.passes({"UI/Motion.lua": GOOD["UI/Motion.lua"] + "-- line\n" * 496})


class TheKit(unittest.TestCase):
    def test_the_kit_itself(self):
        self.assertEqual(check_structure.run(repos.KIT), [])


if __name__ == "__main__":
    unittest.main()
