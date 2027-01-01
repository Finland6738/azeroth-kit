"""Tests of tools/check_structure.py: for each rule, a small kit that breaks it is refused and one that keeps it passes; then
the kit itself.
Usage: python -X utf8 Tests/test_check_structure.py
"""
import unittest

import repos
import check_structure
import release_notes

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
                 "UI/Two/Two.xml": LIST % '<!-- needs: One --><Script file="Desk.lua"/>',
                 "UI/Two/Desk.lua": component("Desk", "Two", "Kit.Widgets.Lamp()\n")}
        return dict(files, **(changes or {}))

    def test_a_family_is_loaded_by_its_own_list_and_names_those_it_needs(self):
        self.passes(self.kit())
        self.refused("UI/Two/Desk.lua:8: uses Lamp, and UI/Two/Two.xml does not need UI/One/One.xml",
                     self.kit({"UI/Two/Two.xml": LIST % '<Script file="Desk.lua"/>'}))
        self.refused("there is no component Chair", self.kit({"UI/Two/Desk.lua": component("Desk", "Two", "Kit.Widgets.Chair()\n")}))

    def test_what_a_list_needs_is_there_is_used_and_is_no_circle(self):
        self.refused("UI/Two/Two.xml: needs UI/Six/Six.xml: there is no such list",
                     self.kit({"UI/Two/Two.xml": LIST % '<!-- needs: One, Six --><Script file="Desk.lua"/>'}))
        self.refused("UI/Two/Two.xml: needs UI/One/One.xml, which its files do not use", self.kit({"UI/Two/Desk.lua": component("Desk", "Two")}))
        self.refused("UI/One/One.xml: needs itself", self.kit({"UI/One/One.xml": LIST % '<!-- needs: Two --><Script file="Lamp.lua"/>',
                                                              "UI/One/Lamp.lua": component("Lamp", "One", "Kit.Widgets.Desk()\n")}))

    def test_a_list_loads_no_other_list(self):
        self.refused("UI/Two/Two.xml: loads UI/One/One.xml: a list says what it needs in its line `needs:`",
                     self.kit({"UI/Two/Two.xml": LIST % '<Include file="..\\One\\One.xml"/><Script file="Desk.lua"/>'}))

    def test_a_file_is_loaded_once_in_all(self):
        self.refused("UI/One/One.xml: loads UI/One/Lamp.lua, which UI/One/One.xml loads already",
                     self.kit({"UI/One/One.xml": LIST % '<Script file="Lamp.lua"/><Script file="Lamp.lua"/>'}))
        self.refused("UI/Two/Two.xml: loads UI/Data.lua, which Kit.xml loads already",
                     self.kit({"UI/Two/Two.xml": LIST % '<!-- needs: One --><Script file="Desk.lua"/><Script file="..\\Data.lua"/>'}))

    def test_a_part_of_a_family_has_a_list_of_its_own(self):
        part = {"UI/One/Bulb.xml": LIST % '<Script file="Bulb.lua"/>', "UI/One/Bulb.lua": component("Bulb", "One"),
                "UI/One/One.xml": LIST % '<!-- needs: One/Bulb --><Script file="Lamp.lua"/>',
                "UI/Two/Two.xml": LIST % '<!-- needs: One/Bulb --><Script file="Desk.lua"/>',
                "UI/Two/Desk.lua": component("Desk", "Two", "Kit.Widgets.Bulb()\n")}
        self.passes(self.kit(part))
        self.refused("UI/One/One.xml: does not need UI/One/Bulb.xml, which is a part of it",
                     self.kit(dict(part, **{"UI/One/One.xml": LIST % '<Script file="Lamp.lua"/>'})))

    def test_what_a_family_puts_in_the_kit_is_needed_too(self):
        lamp = {"UI/One/Lamp.lua": component("Lamp", "One", "Kit.Glow = {}\n"), "UI/Two/Desk.lua": component("Desk", "Two", "Kit.Glow.On()\n")}
        self.passes(self.kit(lamp))
        self.refused("UI/Two/Desk.lua:8: uses Kit.Glow, and UI/Two/Two.xml does not need UI/One/One.xml",
                     self.kit(dict(lamp, **{"UI/Two/Two.xml": LIST % '<Script file="Desk.lua"/>'})))

    def test_the_lists_are_in_the_order_of_a_toc(self):
        order = check_structure.lists(repos.KIT)
        for path in order:
            with open(repos.os.path.join(repos.KIT, *path.split("/")), encoding="utf-8") as f:
                for one in check_structure.source.needs(path, f.read()):
                    self.assertLess(order.index(one), order.index(path), path)
        self.assertEqual(len(order), len(set(order)))

    def test_kit_xml_does_not_load_a_family(self):
        self.refused("Kit.xml: loads UI/One/One.xml", self.kit(
            {"Kit.xml": KIT_XML.replace("</Ui>", '    <Include file="UI\\One\\One.xml"/>\n</Ui>')}))

    def test_a_file_no_list_names_and_a_component_out_of_its_place(self):
        self.refused("UI/One/Extra.lua: Kit.xml does not load it", self.kit({"UI/One/Extra.lua": HEAD}))
        self.refused("the component Bulb of the family One is in UI/One/Bulb.lua", self.kit({"UI/One/Lamp.lua": component("Bulb", "One")}))


class Versions(Case):
    """UI/Version.lua, the newest version of CHANGELOG.md and the first file of each list say one number (ADR 0001, point 16)."""

    def kit(self, changes=None, version="1.0.0", changelog="## Unreleased\n\n- more\n\n## v1.0.0 — 2027-01-01\n\nthe first\n"):
        guard = check_structure.GUARD.format(version=version, name="One")
        files = {"UI/Version.lua": check_structure.NS_LINE + 'ns.Kit = ns.Kit or {}\nns.Kit.version = "' + version + '"\n',
                 "Kit.xml": KIT_XML.replace("<!-- data -->", '<!-- data -->\n    <Script file="UI\\Version.lua"/>'),
                 "UI/Ground.lua": GOOD["UI/Ground.lua"] + "Kit.Registry = {}\nKit.Widgets = {}\nfunction Kit.Family() end\n",
                 "UI/One/One.xml": LIST % '<Script file="Lamp.lua"/><Script file="Wick.lua"/>',
                 "UI/One/Lamp.lua": component("Lamp", "One").replace(check_structure.NS_LINE, check_structure.NS_LINE + guard),
                 "UI/One/Wick.lua": HEAD, "CHANGELOG.md": changelog}
        return dict(files, **(changes or {}))

    def test_one_number_in_all(self):
        self.passes(self.kit())
        self.refused("UI/Version.lua: 1.0.0, and the newest version of CHANGELOG.md is 1.1.0",
                     self.kit(changelog="## Unreleased\n\n## 1.1.0 - 2027-02-01\n\nnew\n\n## v1.0.0\n\nfirst\n"))
        self.refused('UI/Version.lua: no line ns.Kit.version = "x.y.z"', self.kit({"UI/Version.lua": HEAD}))

    def test_the_first_file_of_a_list_has_the_lines(self):
        words = "UI/One/Lamp.lua: the first file of the list One has not, after `local _, ns = ...`, the lines of GUARD"
        self.refused(words, self.kit({"UI/One/Lamp.lua": component("Lamp", "One")}))
        guard = check_structure.GUARD.format(version="0.9.0", name="One")     # the number of another time
        self.refused(words, self.kit({"UI/One/Lamp.lua": component("Lamp", "One").replace(check_structure.NS_LINE,
                                                                                          check_structure.NS_LINE + guard)}))
        # the name is that of the list, and the lines come before the first use of the kit
        guard = check_structure.GUARD.format(version="1.0.0", name="Two")
        self.refused(words, self.kit({"UI/One/Lamp.lua": component("Lamp", "One").replace(check_structure.NS_LINE,
                                                                                          check_structure.NS_LINE + guard)}))

    def test_the_names_of_the_lists(self):
        self.assertEqual(check_structure.list_name("UI/Base/Base.xml"), "Base")
        self.assertEqual(check_structure.list_name("UI/Charts/LineChart.xml"), "Charts/LineChart")
        first = check_structure.first_files(repos.KIT)
        self.assertEqual(first["UI/Charts/ChartData.lua"], "Charts/LineChart")
        self.assertEqual(len(first), len(check_structure.lists(repos.KIT)))

    def test_a_release_writes_the_new_number_everywhere(self):
        folder = self.path("release")
        self.write(folder, dict(GOOD, **self.kit()))
        code, output = self.run_main(release_notes, "--root", folder, "--promote", "1.1.0", "--date", "2027-02-01")
        self.assertEqual(code, 0, output)
        self.assertIn("UI/: the version is now 1.1.0", output)
        self.assertIn('ns.Kit.version = "1.1.0"', self.read("release/UI/Version.lua"))
        lamp = self.read("release/UI/One/Lamp.lua")
        self.assertIn(check_structure.GUARD.format(version="1.1.0", name="One"), lamp)
        self.assertNotIn("1.0.0", lamp)
        self.assertEqual(check_structure.run(folder), [])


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
