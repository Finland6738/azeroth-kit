"""Tests of tools/check_addon.py: for each rule, an addon that breaks it is refused and one that keeps it passes.
Usage: python -X utf8 Tests/test_check_addon.py
"""
import unittest

import repos
import check_addon

TOC = """## Title: Example Addon
## SavedVariables: ExampleAddonDB
## X-Website: https://ko-fi.com/finland6738
Locales\\enUS.lua
Locales\\itIT.lua
Core.lua [AllowLoadGameType: mainline]
Views\\Views.xml
"""
CORE = """local _, ns = ...
local L = ns.L
-- A comment may say #FF0000, |cffff0000 and https://example.com: the player does not see it.
ExampleAddonDB = ExampleAddonDB or {}
local frame = CreateFrame("Frame", "ExampleAddonFrame", UIParent, "BackdropTemplate")
_G.ExampleAddonApi = { frame = _G.UIParent, name = "Example Addon" }
_G.SlashCmdList.EXAMPLEADDON = function() frame:Show() end
local label = frame:CreateFontString()
label:SetText(L["OPEN"])
label:SetText("%d/%d")
label:SetTextColor(1, 1, 1)
label:SetTextColor(ns.colour.r, ns.colour.g, ns.colour.b)
frame:SetAlpha(0.5)
frame:SetBackdropColor(0, 0, 0, 0)
ns.tint = { r = 1, g = 1, b = 1 }
assert(frame, "the frame could not be made")
print(L["OPEN"])
"""
ADDON = {
    "kit.toml": repos.SETTINGS.replace('["enUS"]', '["enUS", "itIT"]'),
    ".pkgmeta": "package-as: ExampleAddon\nexternals:\n  ExampleAddon/Libs/Other:\n    url: https://github.com/x/y\n"
                "    tag: v1\nignore:\n  - ExampleAddon/Tests\n",
    "ExampleAddon/ExampleAddon.toc": TOC,
    "ExampleAddon/Core.lua": CORE,
    "ExampleAddon/Bindings.xml": "<Bindings/>\n",
    "ExampleAddon/Locales/enUS.lua": 'local _, ns = ...\nns.L = {}\nlocal L = ns.L\nL["OPEN"] = "Open the window"\n'
                                     'L.CLOSE = "Close"\n',
    "ExampleAddon/Locales/itIT.lua": 'local _, ns = ...\nlocal L = ns.L\nL["OPEN"] = "Apri la finestra"\nL.CLOSE = "Chiudi"\n',
    "ExampleAddon/Views/Views.xml": '<Ui xmlns="http://www.blizzard.com/wow/ui/">\n<!-- <Color r="1"/> -->\n'
                                    '<Script file="Main.lua"/>\n<FontString text="OKAY"/>\n</Ui>\n',
    "ExampleAddon/Views/Main.lua": "-- main\n",
    # Not the addon's own: what is fetched and what `ignore:` keeps out may break every rule.
    "ExampleAddon/Libs/Other/Other.lua": 'Other = "#FF0000 https://example.com"\n',
    "ExampleAddon/Tests/test_core.lua": 'fails = "#FF0000 https://example.com"\n',
}


class Case(repos.Case):
    def check(self, changes=None, more_settings=""):
        """(exit code, what is printed) of the check of the addon with these files changed; None takes a file away."""
        files = dict(ADDON, **(changes or {}))
        files["kit.toml"] += more_settings
        self.made = getattr(self, "made", 0) + 1
        folder = self.path(f"addon{self.made}")     # a new one each time: what was taken away stays away
        self.write(folder, {name: text for name, text in files.items() if text is not None})
        return self.run_main(check_addon, "--root", folder)

    def passes(self, changes=None, more_settings=""):
        code, output = self.check(changes, more_settings)
        self.assertEqual(code, 0, output)
        return output

    def refused(self, expected, changes=None, more_settings=""):
        code, output = self.check(changes, more_settings)
        self.assertEqual(code, 1, output)
        self.assertIn(expected, output)
        return output

    def core(self, line):
        return {"ExampleAddon/Core.lua": CORE + line + "\n"}


class Files(Case):
    def test_a_good_addon_passes(self):
        self.assertIn("Addon check: 0 problem(s).", self.passes())

    def test_a_file_that_is_not_there(self):
        self.refused("loads Views\\Gone.lua".replace("\\", "/"), {"ExampleAddon/ExampleAddon.toc": TOC + "Views\\Gone.lua\n"})
        self.refused("Views/Views.xml: loads Main.lua: the file is not there", {"ExampleAddon/Views/Main.lua": None})

    def test_capital_letters(self):
        self.refused("the file is written ExampleAddon/Core.lua", {"ExampleAddon/ExampleAddon.toc": TOC.replace("Core.", "core.")})

    def test_a_forgotten_file(self):
        self.refused("ExampleAddon/Extra.lua: no .toc loads it", {"ExampleAddon/Extra.lua": "-- extra\n"})
        self.refused("ExampleAddon/Views/Bindings.xml: no .toc loads it", {"ExampleAddon/Views/Bindings.xml": "<Bindings/>\n"})

    def test_a_file_loaded_twice(self):
        self.refused("ExampleAddon.toc: loads Views/Views.xml: loaded twice, ExampleAddon/ExampleAddon.toc loads it already",
                     {"ExampleAddon/ExampleAddon.toc": TOC + "Views\\Views.xml\n"})
        self.refused("loads Views/Main.lua: loaded twice, ExampleAddon/Views/Views.xml loads it already",
                     {"ExampleAddon/ExampleAddon.toc": TOC + "Views\\Main.lua\n"})

    def test_a_toc_that_kit_toml_does_not_name(self):
        self.refused("Other.toc: not in `toc` of kit.toml", {"ExampleAddon/Other.toc": "Core.lua\n"})

    def test_an_exception_with_its_reason(self):
        self.passes({"ExampleAddon/Extra/One.lua": "-- one\n"},
                    '[allow.files]\n"ExampleAddon/Extra/" = "loaded on demand by the game"\n')


KIT = "ExampleAddon/Libs/AzerothKit/"
LINES = [f"Libs\\AzerothKit\\{path}\n" for path in ("Kit.xml", "UI\\One\\One.xml", "UI\\Two\\Bulb.xml", "UI\\Two\\Two.xml")]


class Families(Case):
    """An addon with a copy of a kit of two families: Two needs One and its own part Bulb, which needs One."""

    def kit(self, lines):
        files = {KIT + path: text for path, text in {
            "Kit.xml": "<Ui/>\n", "UI/One/One.xml": "<Ui/>\n", "UI/Two/Bulb.xml": "<Ui>\n<!-- needs: One -->\n</Ui>\n",
            "UI/Two/Two.xml": "<Ui>\n<!-- needs: One, Two/Bulb -->\n</Ui>\n"}.items()}
        return dict(files, **{"ExampleAddon/ExampleAddon.toc": TOC + "".join(lines),
                              ".pkgmeta": ADDON[".pkgmeta"].replace("externals:\n", "externals:\n  ExampleAddon/Libs/AzerothKit:\n"
                                                                    "    url: https://github.com/Finland6738/azeroth-kit\n    tag: v0.1.0\n")})

    def test_all_or_only_some_in_their_order(self):
        self.passes(self.kit(LINES))
        self.passes(self.kit(LINES[:2]))
        self.passes(self.kit(LINES[:3]))
        self.passes(self.kit(LINES[:1]))

    def test_one_that_is_missing_is_said_with_those_it_needs(self):
        said = self.refused("ExampleAddon.toc: lacks Libs\\AzerothKit\\UI\\Two\\Bulb.xml, before Libs\\AzerothKit\\UI\\Two\\Two.xml, which needs it",
                            self.kit([LINES[0], LINES[3]]))
        self.assertIn("2 problem(s)", said)
        self.assertLess(said.index("One.xml"), said.index("lacks Libs\\AzerothKit\\UI\\Two\\Bulb.xml"), "in the order of the lines to write")

    def test_the_wrong_order(self):
        self.refused("Libs\\AzerothKit\\UI\\Two\\Bulb.xml comes before Libs\\AzerothKit\\UI\\One\\One.xml, which it needs",
                     self.kit([LINES[0], LINES[2], LINES[1], LINES[3]]))
        self.refused("One.xml comes before Libs\\AzerothKit\\Kit.xml", self.kit([LINES[1], LINES[0]]))
        self.refused("lacks Libs\\AzerothKit\\Kit.xml, before the families", self.kit([LINES[1]]))


MAIN_TOC = "ExampleAddon/ExampleAddon.toc"
B_TOC, C_TOC = "ExampleAddon_B/ExampleAddon_B.toc", "ExampleAddon_C/ExampleAddon_C.toc"


class TwoFolders(Case):
    """The kit of Families in the first folder, and a second that loads on demand and takes UI/Two with an external of its own (ADR 0001,
    point 16). A third, C, takes the same."""

    kit = Families.kit

    def folders(self, main=LINES[:2], second=("Bulb", "Two"), depends="## Dependencies: ExampleAddon\n", third=None):
        files = self.kit(main)
        names = ["ExampleAddon", "ExampleAddon_B"] + (["ExampleAddon_C"] if third is not None else [])
        tocs = [f"{name}/{name}.toc" for name in names]
        files["kit.toml"] = ADDON["kit.toml"].replace('folders = ["ExampleAddon"]', f"folders = {names}").replace(
            'toc = ["ExampleAddon/ExampleAddon.toc"]', f"toc = {tocs}").replace("'", '"')
        for name, lists in zip(names[1:], (second, third)):
            files[".pkgmeta"] = files[".pkgmeta"].replace("externals:\n", f"externals:\n  {name}/Libs/Two:\n"
                                                           "    url: https://github.com/Finland6738/azeroth-kit\n    tag: v0.1.0\n"
                                                           "    path: UI/Two\n")
            files[f"{name}/{name}.toc"] = "## Title: Example Addon\n" + depends + "## LoadOnDemand: 1\n" + "".join(
                f"Libs\\Two\\{one}.xml\n" for one in lists)
            files[f"{name}/Libs/Two/Bulb.xml"] = files[KIT + "UI/Two/Bulb.xml"]
            files[f"{name}/Libs/Two/Two.xml"] = files[KIT + "UI/Two/Two.xml"]
        return files

    def test_a_second_folder_takes_what_the_first_does_not_load(self):
        self.passes(self.folders())
        self.passes(self.folders(second=("Bulb",)))
        # what it needs may be in either folder
        self.passes(self.folders(main=LINES[:3], second=("Two",)))
        self.passes(self.folders(depends="## RequiredDeps: Other, ExampleAddon\n"))

    def test_a_list_in_both_folders(self):
        said = self.refused(f"{B_TOC}: Libs\\Two\\Bulb.xml is the list Two/Bulb, which {MAIN_TOC} loads already: a family is in one "
                            "folder only", self.folders(main=LINES[:3]))
        self.assertIn("1 problem(s)", said)

    def test_a_list_in_two_folders_that_share_a_core(self):
        said = self.refused(f"{C_TOC}: Libs\\Two\\Bulb.xml is the list Two/Bulb, which {B_TOC} takes too",
                            self.folders(second=("Bulb",), third=("Bulb",)))
        self.assertIn("1 problem(s)", said)

    def test_needs_that_nobody_loads(self):
        self.refused(f"{B_TOC}: lacks Libs\\Two\\Bulb.xml, before Libs\\Two\\Two.xml, which needs it: neither this folder nor "
                     f"{MAIN_TOC} loads it", self.folders(second=("Two",)))
        self.refused(f"{B_TOC}: lacks UI\\One\\One.xml, before Libs\\Two\\Bulb.xml", self.folders(main=LINES[:1]))

    def test_the_wrong_order_in_the_second_folder(self):
        self.refused("Libs\\Two\\Two.xml comes before Libs\\Two\\Bulb.xml, which it needs", self.folders(second=("Two", "Bulb")))

    def test_without_a_dependency_there_is_no_core(self):
        self.refused(f"{B_TOC}: takes families of the kit and no core: name Kit.xml before them, or in ## Dependencies",
                     self.folders(depends=""))
        self.refused("takes families of the kit and no core", self.folders(depends="## OptionalDeps: ExampleAddon\n"))


class Globals(Case):
    def test_each_way_of_writing_a_global_is_refused(self):
        for line, expected in (("Loose = 1", "the global Loose"),
                               ("function Helper() end", "the global Helper"),
                               ("local function f() a, Deep = 1, 2 end", "the global Deep"),
                               ("_G.Sneaky = 1", "the global Sneaky"),
                               ('_G["Sneaky2"] = 1', "the global Sneaky2"),
                               ('rawset(_G, "Sneaky3", 1)', "the global Sneaky3"),
                               ("_G[ns.name] = 1", "a global with a computed name"),
                               ('SLASH_EXAMPLEADDON1 = "/example"', "the global SLASH_EXAMPLEADDON1")):
            self.refused(expected, self.core(line))

    def test_names_with_the_prefix_and_saved_variables_pass(self):
        self.passes(self.core('ExampleAddonWindow = 1\n_G["ExampleAddonRow" .. ns.n] = frame\nExampleAddonDB.x = 1\n'
                              "local t = { _G.print, a = 1 }\nif _G.ExampleAddonX == 1 then end"))

    def test_a_file_that_does_not_compile(self):
        self.refused("does not compile with Lua 5.1", self.core("local ="))

    def test_an_exception_with_its_reason(self):
        allow = '[allow.globals]\nSLASH_EXAMPLEADDON1 = "the slash command"\n'
        self.passes(self.core('SLASH_EXAMPLEADDON1 = "/example"'), allow)
        self.refused("the global Loose", self.core("Loose = 1"), allow)


class Colours(Case):
    def test_each_way_of_writing_a_colour_is_refused(self):
        for line in ('local c = "#FF8800"', 'label:SetText("|cffff0000" .. L.CLOSE)', "label:SetTextColor(1, 0.5, 0)",
                     "label:SetColorTexture(0, 0, 0, 0.5)", "local c = CreateColor(1, 1, 1, 0.3)",
                     "local c = { r = 0.1, g = 0.2, b = 0.3 }", 'GameTooltip:AddLine(L.CLOSE, 1, 0, 0)',
                     "local c = CreateColorFromHexString('FF00FF00')"):
            self.refused("Addon check: 1 problem(s).", self.core(line))

    def test_a_colour_in_the_xml(self):
        xml = ADDON["ExampleAddon/Views/Views.xml"].replace("</Ui>", '<Color r="1" g="0" b="0"/>\n</Ui>')
        self.refused("a colour written in the XML", {"ExampleAddon/Views/Views.xml": xml})

    def test_an_exception_with_its_reason(self):
        self.passes(self.core('local c = "#FF8800"'),
                    '[allow.colours]\n"ExampleAddon/Core.lua" = "the colours of the classes of a test"\n')


class Texts(Case):
    def test_a_text_the_player_reads_is_refused(self):
        for line in ('label:SetText("Open")', 'label:SetFormattedText("Open %d", 1)', 'print("Opened")',
                     'local b = { text = "Open" }', 'ns.message = "Something went wrong here"',
                     'GameTooltip:AddDoubleLine(L.CLOSE, "Never")'):
            self.refused("a text written in the code", self.core(line))

    def test_what_is_not_read_by_the_player_passes(self):
        self.passes(self.core('local t = { ["Some long key here"] = 1 }\nerror("this should never happen")\n'
                              'label:SetText("")\nframe:RegisterEvent("PLAYER_LOGIN")\nlabel:SetText("Example Addon")\n'
                              'label:SetPoint("TOPLEFT", 1, -1)'))

    def test_a_text_in_the_xml(self):
        xml = ADDON["ExampleAddon/Views/Views.xml"].replace('text="OKAY"', 'text="Okay"')
        self.refused("a text written in the code: 'Okay'", {"ExampleAddon/Views/Views.xml": xml})

    def test_an_exception_with_its_reason(self):
        self.passes(self.core('label:SetText("Open")'), '[allow.texts]\n"ExampleAddon/Core.lua" = "for who develops"\n')


class Languages(Case):
    ITALIAN = ADDON["ExampleAddon/Locales/itIT.lua"]

    def italian(self, text):
        return {"ExampleAddon/Locales/itIT.lua": text}

    def test_a_key_that_is_missing_or_too_many(self):
        self.refused("itIT.lua: lacks the key CLOSE", self.italian(self.ITALIAN.replace('L.CLOSE = "Chiudi"\n', "")))
        self.refused("the key MORE is not in enUS", self.italian(self.ITALIAN + 'L["MORE"] = "Altro"\n'))
        self.refused("the key OPEN is there twice", self.italian(self.ITALIAN + 'L["OPEN"] = "Apri"\n'))

    def placed(self, english, italian):
        return {"ExampleAddon/Locales/enUS.lua": ADDON["ExampleAddon/Locales/enUS.lua"] + f'L.COUNT = {english}\n',
                "ExampleAddon/Locales/itIT.lua": self.ITALIAN + f'L.COUNT = {italian}\n'}

    def test_placeholders_that_differ_are_refused(self):
        for english, italian in (('"%d of %s"', '"%s di %d"'),           # swapped
                                 ('"%d of %s"', '"%d di"'),              # lost
                                 ('"%d left"', '"%s rimasti"'),          # another kind
                                 ('"%.1f s"', '"%d s"'),
                                 ('"open"', '"apri %s"'),                # added
                                 ('"%d left"', '"%d rimasti % "'),       # a lone % in a format
                                 ('"%s and %s"', '"%1$s e %s"'),         # numbered mixed with others
                                 ('"%s of %d"', '"%1$d di %2$s"'),       # numbered, but the wrong kinds
                                 ('"%s " .. "%d"', '"%s"')):             # a text joined in the code
            with self.subTest(english=english, italian=italian):
                self.refused("COUNT has the placeholders", self.placed(english, italian))

    def test_placeholders_that_are_the_same_pass(self):
        for english, italian in (('"%d of %s"', '"%d di %s"'),
                                 ('"%s of %d"', '"%2$d di %1$s"'),       # numbered may change place
                                 ('"%1$s then %2$s"', '"%2$s dopo %1$s"'),
                                 ('"100% sure"', '"sicuro al 100%"'),    # no format at all
                                 ('"%d%%"', '"%d %%"'),
                                 ('"%s " .. "%d"', '"%s %d"'),
                                 ('true', '"COUNT"'),
                                 ('ns.other', '"%s"')):                  # not a text that can be read
            with self.subTest(english=english, italian=italian):
                self.passes(self.placed(english, italian))

    def test_the_keys_of_a_table(self):
        self.passes({"ExampleAddon/Locales/enUS.lua": 'local _, ns = ...\nns.L = { OPEN = "Open", ["CLOSE"] = "Close" }\n'})

    def test_a_language_without_its_file(self):
        self.refused("itIT.lua: the file of the language is not there",
                     {"ExampleAddon/Locales/itIT.lua": None,
                      "ExampleAddon/ExampleAddon.toc": TOC.replace("Locales\\itIT.lua\n", "")})

    def test_a_file_without_its_language(self):
        self.refused("deDE is not in `languages`",
                     {"ExampleAddon/Locales/deDE.lua": self.ITALIAN,
                      "ExampleAddon/ExampleAddon.toc": TOC + "Locales\\deDE.lua\n"})

    def test_no_language_files(self):
        none = {"ExampleAddon/Locales/enUS.lua": None, "ExampleAddon/Locales/itIT.lua": None,
                "ExampleAddon/ExampleAddon.toc": TOC.replace("Locales\\enUS.lua\nLocales\\itIT.lua\n", "")}
        self.refused("kit.toml: no language files", none)

    def test_an_exception_with_its_reason(self):
        self.passes(self.italian(self.ITALIAN.replace('L.CLOSE = "Chiudi"\n', "")),
                    '[allow.languages]\nitIT = "translated by others, a release later"\n')


class Links(Case):
    def test_another_link_is_refused(self):
        for line in ('local u = "https://github.com/someone"', 'local u = "see www.example.org today"',
                     'local u = "discord.gg/abc"'):
            self.refused("(only Ko-fi)", self.core(line))

    def test_a_link_in_the_toc_and_in_the_xml(self):
        self.refused("the link https://example.com (only Ko-fi)",
                     {"ExampleAddon/ExampleAddon.toc": "## X-Other: https://example.com\n" + TOC})
        xml = ADDON["ExampleAddon/Views/Views.xml"].replace('text="OKAY"', 'text="EXAMPLE.COM"')
        self.refused("(only Ko-fi)", {"ExampleAddon/Views/Views.xml": xml})

    def test_ko_fi_passes(self):
        self.passes(self.core('local u = "https://ko-fi.com/finland6738"\nlocal v = "ko-fi.com/finland6738"'))

    def test_an_exception_with_its_reason(self):
        self.passes(self.core('local u = "https://example.com/rules"'),
                    '[allow.links]\n"https://example.com/rules" = "a link the author of a font asks for"\n')


class SkipAndAllow(Case):
    def test_a_check_left_out_is_said(self):
        output = self.passes(self.core('local c = "#FF8800"'), '[skip]\ncolours = "an addon of colours"\n')
        self.assertIn("not checked: colours (an addon of colours)", output)

    def test_a_name_that_is_no_check(self):
        self.refused("[skip] fonts: there is no check of this name", None, '[skip]\nfonts = "no font"\n')
        self.refused("[allow.colors]: there is no check of this name", None, '[allow.colors]\na = "b"\n')


if __name__ == "__main__":
    unittest.main()
