"""The components together (docs/components.md, ADR 0003): the page agrees with them and with the catalogue; and a component made up here,
in a family made up here, enters a copy of the kit with new files only: page, structure, common tests and gallery find it.
Usage: python -X utf8 Tests/test_components.py"""
import json
import os
import re
import shutil
import subprocess
import sys
import unittest

import repos
import check_structure
import components_page
import gallery_addon
import repo

KIT = repos.KIT
BEHAVIOUR_ONLY = {"Keyboard"}


def read(path, root=KIT):
    with open(os.path.join(root, *path.split("/")), encoding="utf-8") as f:
        return f.read()


def first_version():
    """{component: (variants of its row, sizes)} from the table of docs/catalogue.md."""
    out = {}
    for line in read("docs/catalogue.md").split("## The first version")[1].splitlines():
        cells = [c.strip() for c in line.split("|")[1:-1]]
        if len(cells) == 5:
            for name in re.findall(r"\*\*(\w+)\*\*", cells[0]):
                sizes = ["sm", "md"] if cells[3] == "by role" else [s for s in re.split(r"[,\s]+", cells[3]) if s not in ("", "—")]
                # a variant of more than one word is written with hyphens in the code, without its article: "with a number" is with-number;
                # "—" is one variant, "plain"
                said = "plain" if cells[1] == "—" else cells[1]
                out[name] = ([v.replace(" a ", " ").replace(" ", "-") for v in re.split(r"[,;]\s*", said)], sizes)
    return out


class ThePage(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.page = read("docs/components.md")
        cls.components = {one["name"]: one for one in components_page.loaded(KIT)}

    def test_it_is_the_one_the_components_make_and_the_names_agree(self):
        self.assertEqual(components_page.run(KIT, True)[1], [])

    def test_every_component_of_the_first_version_is_in_it(self):
        names = components_page.names(self.page)
        first = set(first_version()) - BEHAVIOUR_ONLY
        self.assertEqual(len(first), 54)
        said = {name for _, who in names.values() for name in who.split(", ")}
        self.assertEqual(first - said - set(self.components), set())
        self.assertEqual({name for name in said if not name.startswith("all")} - first, set(), "a name that is no component")

    def test_the_components_have_the_family_the_variants_and_the_sizes_of_the_catalogue(self):
        table = first_version()
        families = read("docs/catalogue.md").split("## The families")[1].split("## The first version")[0]
        for name, one in self.components.items():
            with self.subTest(name):
                self.assertRegex(families, rf"\| \*\*{one['family']}\*\* \|.*\b{name}\b")
                variants, sizes = table[name]
                self.assertEqual(set(one["variants"]) - set(variants), set())
                self.assertEqual(one["sizes"], sizes)
        built = [set(one["variants"]) for one in self.components.values()]
        for name in self.components:
            self.assertEqual(set(table[name][0]) - set().union(*built), set(), f"{name}: a variant of the catalogue is not there")

    def test_what_does_not_agree_is_said(self):
        table = {"variant": ("choice", "all"), "text": ("text", "Lamp"), "width": ("number", "Desk"), "gap": ("space", "Lamp")}
        lamp = {"name": "Lamp", "options": {"variant": {"kind": "choice"}, "text": {"kind": "number"}, "width": {"kind": "number"}, "label": {"kind": "text"}}}
        said = "\n".join(components_page.compare([lamp], table))
        for words in ("Lamp: text takes number", "Lamp: it has the option width", "the option label is in no table", "gives it the option gap"):
            self.assertIn(words, said)

    def test_what_waits_for_a_step_is_not_missing(self):
        table = {"gap": ("space", "Lamp, Desk"), "menu": ("list", "Lamp")}
        later = components_page.waiting("## Not there yet\n\n| Option | Components | Step |\n|---|---|---|\n| `gap` | Lamp | K9.1 |\n| `menu` | all | K9.2 |\n\n## After\n| `no` | all | K9.3 |\n")
        self.assertEqual(later, {"gap": ("Lamp", "K9.1"), "menu": ("all", "K9.2")})
        lamp = {"name": "Lamp", "options": {}}
        desk = {"name": "Desk", "options": {}}
        said = components_page.compare([lamp, desk], table, later)
        self.assertEqual(len(said), 1)
        self.assertIn("Desk: docs/components.md gives it the option gap", said[0])
        # an option that has arrived is taken out of the table
        said = components_page.compare([{"name": "Lamp", "options": {"gap": {"kind": "space"}}}], table, later)
        self.assertIn("take it out", "\n".join(said))


# A family nobody wrote anything for: a lamp that is pressed, held by a stand of the family Base.
FAMILY = {
    "UI/Lights/Lights.xml": """<Ui xmlns="http://www.blizzard.com/wow/ui/">
	<!-- needs: Base -->
	<!-- components -->
	<Script file="Lamp.lua"/>
</Ui>
""",
    # The first file of a new list begins with the lines that look for the core (ADR 0001, point 16).
    "UI/Lights/Lamp.lua": """-- Component: a lamp, made up for a test.
local _, ns = ...
""" + check_structure.GUARD.format(version=check_structure.version_of(KIT), name="Lights") + """local Kit = ns.Kit
local Registry, States, Widgets = Kit.Registry, Kit.States, Kit.Widgets

Registry.Add({
	name = "Lamp", family = "Lights", kind = "Button",
	variants = { { id = "warm", fill = "accent", text = "on-accent", height = 32 }, { id = "cold", line = "outline", text = "text-1", height = 24 } },
	sizes = { "sm", "md" }, states = { "loading", "error" }, behaviours = { "pressable", "focusable", "selectable" },
	options = { text = { kind = "text" }, width = { kind = "number", least = 0 } },
}, {}, {
	build = function(self)
		States.Box(self, "button", 32)
		self.kit.label = Widgets.Text(self, { variant = "label", wrap = false })
		self.kit.label:SetPoint("CENTER")
		self.kit.parts.texts = { self.kit.label.kit.text }
	end,
	fill = function(self, options)
		local kit = self.kit
		Registry.Pass(options, kit.label, "text", "width")
		States.Height(self, kit.variant.height)
		Registry.Resize(self, options.width or kit.label:GetWidth() + 32, kit.variant.height)
	end,
})
""",
}


ROW = '{ id = "cold", '


class MadeUp(repos.Case):
    """One copy of the kit for all: it is what takes time."""

    def lua_tests(self, tools, folder, file, wanted):
        """The tests of one file in Lua, by the runner of `tools`, on `folder`."""
        done = self.run_in(folder, "-c", "import json, os, sys; sys.path.insert(0, sys.argv[1]); import run_tests; "
                           "print(json.dumps(run_tests.lua_tests('.', *sys.argv[2:])), flush=True); os._exit(0)", os.path.join(tools, "tools"), file, wanted)
        return json.loads(done.stdout) if done.stdout else {"failed": [done.stderr], "passed": []}

    def run_in(self, folder, *command):
        return subprocess.run([sys.executable, "-X", "utf8", *command], cwd=folder, capture_output=True, encoding="utf-8", errors="replace", timeout=300)

    def copy(self):
        folder = self.path("kit")
        for path in repo.git(KIT, "ls-files", "-z", "--cached", "--others", "--exclude-standard").stdout.split("\0"):
            if path and os.path.isfile(os.path.join(KIT, *path.split("/"))):
                target = os.path.join(folder, *path.split("/"))
                os.makedirs(os.path.dirname(target), exist_ok=True)
                shutil.copyfile(os.path.join(KIT, *path.split("/")), target)
        self.write(folder, FAMILY)
        for command in (("init", "-q", "-b", "main"), ("add", "-A"),
                        ("-c", f"user.name={repos.NAME}", "-c", f"user.email={repos.EMAIL}", "commit", "-q", "-m", "Made up")):
            repo.git(folder, *command)
        return folder

    def test_a_family_enters_with_new_files_only(self):
        folder = self.copy()
        with self.subTest("the structure"):
            self.assertEqual(check_structure.run(folder), [])
        with self.subTest("the page"):
            done = self.run_in(folder, "tools/components_page.py")
            page = read("docs/components.md", folder)
            self.assertIn("### Lamp", page, done.stdout + done.stderr)
            self.assertIn("variants `warm`, `cold`; sizes `sm`, `md`; states `disabled`, `loading`, `error`", page)
        with self.subTest("the common tests"):
            result = self.lua_tests(folder, folder, "Tests/test_components.lua", "> Lamp >")
            self.assertEqual(result["failed"], [])
            of_text = len(re.findall(r'^\t\tit\("', read("Tests/test_components.lua"), re.M))
            self.assertEqual(len(result["passed"]), of_text)
        with self.subTest("the common tests in parts: the new component is in one of them"):
            done = self.run_in(folder, "-c", "import json, os, sys; sys.path.insert(0, 'tools'); import run_tests; file = 'Tests/test_components.lua'; "
                               "n = run_tests.lua_parts('.', file); "
                               "print(json.dumps([len(run_tests.lua_tests('.', file, '> Lamp >', part=(i, n))['passed']) for i in range(1, n + 1)]), "
                               "flush=True); os._exit(0)")
            counts = json.loads(done.stdout)
            self.assertGreater(len(counts), 1, "the common tests are divided")
            self.assertEqual(sorted(counts), [0] * (len(counts) - 1) + [of_text], done.stdout + done.stderr)
        lamp = FAMILY["UI/Lights/Lamp.lua"]
        with self.subTest("a variant added to it, in the common tests"):
            self.write(folder, {"UI/Lights/Lamp.lua": lamp.replace(ROW, '{ id = "broken", fill = "no-such-token", height = 24 }, ' + ROW)})
            failed = self.lua_tests(folder, folder, "Tests/test_components.lua", "Lamp > is made in every case")["failed"]
            self.assertIn("no-such-token", str(failed))
        with self.subTest("a wrong state or token in the look of one of its variants"):
            for look, name in (("burning = { fill = \"accent\" }", "burning"), ("hover = { fill = \"no-such-token\" }", "no-such-token")):
                self.write(folder, {"UI/Lights/Lamp.lua": lamp.replace(ROW, ROW + "look = { " + look + " }, ")})
                failed = self.lua_tests(folder, folder, "Tests/test_components.lua", "Lamp > is described")["failed"]
                self.assertIn(name, str(failed))
            self.write(folder, {"UI/Lights/Lamp.lua": lamp})
        with self.subTest("the gallery"):
            out = self.path("gallery")
            done = self.run_in(folder, "tools/gallery_addon.py", out)
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            toc = read("AzerothKitGallery/AzerothKitGallery.toc", out)
            self.assertIn("\nLibs\\AzerothKit\\UI\\Lights\\Lights.xml\n", toc)
            shows = read("Gallery/Tests/test_look.lua").split('describe("the window of the look"')[0] + """
describe("the gallery", function()
	it("shows the lamp in every case", function()
		load()
		command("look components")
		ns.ComponentsPage.Show("Lamp")
		local shown = texts(ns.Look.pages.components.content)
		for _, label in ipairs({ "warm sm", "cold md", "warm md pressed", "cold sm disabled", "warm md selected", "text, long" }) do
			truthy(shown[label], label)
		end
	end)
end)
"""
            self.write(out, {"Tests/test_lamp.lua": shows})
            result = self.lua_tests(folder, out, "Tests/test_lamp.lua", "")
            self.assertEqual((result["failed"], len(result["passed"])), ([], 1))
        with self.subTest("a variant added to it, in the gallery"):
            self.write(out, {"AzerothKitGallery/Libs/AzerothKit/UI/Lights/Lamp.lua": lamp.replace(ROW, '{ id = "cool", text = "text-1", height = 24 }, ' + ROW),
                             "Tests/test_lamp.lua": shows.replace('"cold md"', '"cool md"')})
            result = self.lua_tests(folder, out, "Tests/test_lamp.lua", "")
            self.assertEqual((result["failed"], len(result["passed"])), ([], 1))

    def test_the_toc_of_the_gallery_has_one_place_for_the_families(self):
        toc = read(f"Gallery/{gallery_addon.TOC}")
        made = gallery_addon.with_families(toc, ["UI/Base/Base.xml", "UI/Lights/Lights.xml"])
        self.assertIn("Kit.xml\nLibs\\AzerothKit\\UI\\Base\\Base.xml\nLibs\\AzerothKit\\UI\\Lights\\Lights.xml\nChecks.lua", made)
        self.assertNotIn("@families@", made)
        with self.assertRaises(repo.ToolError):
            gallery_addon.with_families("Core.lua\n", [])


if __name__ == "__main__":
    unittest.main()
