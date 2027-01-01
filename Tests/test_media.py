"""Tests of the media: the files of Media/, the tables that name them, and the tools that make them.

  python -X utf8 Tests/test_media.py

The names of the icons are those of docs/look.md; the places of the atlas are inside it and do not overlap; no two names draw the same;
every font of the look has its file and its licence; numbers have digits of one width; Media/README.md lists every file with its SHA-256; the tools make the same bytes again.

It needs the Python package lupa. The tools need Pillow (icons and shapes) and fontTools (fonts), and the sources in tools/.cache/, which
they download when run without --offline: where one of these is missing the rebuild is skipped, and the line says why.
The rebuild of the other alphabets, which takes minutes, is in test_media_alphabets.py.
"""
import hashlib
import importlib.util
import math
import os
import re
import struct
import sys
import unittest

from lupa import lua51

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, "Media")
sys.path.insert(0, os.path.join(ROOT, "tools"))

import make_fonts
import make_icons
import make_letters
import make_shapes
import media_sources
import own_glyphs


def read(*path):
    with open(os.path.join(ROOT, *path), "rb") as f:
        return f.read()


def kit_table(name):
    """The table ns.Kit.<name> of UI/<name>.lua, as Python values."""
    lua = lua51.LuaRuntime()
    ns = lua.table()
    source = read("UI", name + ".lua").decode("utf-8")
    lua.eval("function(s, ns, chunk) assert(loadstring(s, chunk))('AnyAddon', ns) end")(source, ns, "@" + name)

    def plain(value):
        if lua51.lua_type(value) != "table":
            return value
        out = {k: plain(v) for k, v in value.items()}
        if out and list(out) and all(isinstance(k, int) for k in out) and sorted(out) == list(range(1, len(out) + 1)):
            return [out[i] for i in range(1, len(out) + 1)]
        return out

    return plain(ns["Kit"][name])


ICON_DATA, MEDIA_DATA, THEME_DATA = kit_table("IconData"), kit_table("MediaData"), kit_table("ThemeData")


def icons_of_the_page():
    """[(name, meaning)] of the section Icons of docs/look.md."""
    text = read("docs", "look.md").decode("utf-8")
    section = text.split("\n## Icons\n", 1)[1].split("\n## ", 1)[0]
    return re.findall(r"^\| `([a-z0-9_]+)` \| (.*) \|$", section, re.M)


def alpha(*path):
    """The sides of a TGA and its alpha, a bytes for each row from the top. It has to be 32-bit and uncompressed."""
    data = read(*path)
    if (data[0], data[1], data[2], data[16]) != (0, 0, 2, 32):
        raise AssertionError(f"{path[-1]}: not a 32-bit uncompressed TGA")
    width, height = struct.unpack_from("<HH", data, 12)
    rows = [data[18 + y * width * 4 + 3:18 + (y + 1) * width * 4:4] for y in range(height)]
    if not data[17] & 0x20:   # the first row of the file is the bottom one
        rows.reverse()
    return width, height, rows


def files_of_media():
    """The files of Media/ but its README, as paths from Media/ with forward slashes."""
    return sorted(os.path.relpath(os.path.join(folder, name), MEDIA).replace(os.sep, "/")
                  for folder, _, names in os.walk(MEDIA) for name in names if name != "README.md")


class Names(unittest.TestCase):
    def test_the_page_the_tool_and_the_table_have_the_same_icons(self):
        page = [name for name, _ in icons_of_the_page()]
        self.assertEqual(len(page), len(set(page)), "a name twice in docs/look.md")
        self.assertEqual(sorted(page), sorted(make_icons.NAMES))
        self.assertEqual(len(make_icons.NAMES), len(set(make_icons.NAMES)))
        self.assertEqual(sorted(ICON_DATA["places"]), sorted(page + list(make_icons.CALLS)))

    def test_the_call_signs_are_those_of_the_look(self):
        group = next(g for g in THEME_DATA["groups"] if g["id"] == "call")
        self.assertEqual(list(make_icons.CALLS), group["tokens"])

    def test_what_the_page_calls_an_own_drawing_is_one(self):
        marked = {name for name, meaning in icons_of_the_page() if "own drawing" in meaning.lower()}
        self.assertEqual(marked | set(make_icons.CALLS), set(own_glyphs.NAMES))

    def test_the_filled_ones_are_icons(self):
        self.assertEqual(sorted(ICON_DATA["filled"]), sorted(make_icons.FILLED))
        self.assertEqual(len(make_icons.FILLED), len(set(make_icons.FILLED)))
        self.assertEqual(set(make_icons.FILLED) - set(make_icons.NAMES), set())
        self.assertEqual(set(make_icons.FILLED) & set(make_icons.SOLID), set(), "a solid icon has one form")

    def test_the_shapes_under_a_sign_are_of_icons(self):
        self.assertEqual(sorted(ICON_DATA["under"]), sorted(make_icons.UNDER))
        self.assertEqual(set(make_icons.UNDER) - set(own_glyphs.NAMES), set())

    def test_the_table_is_what_the_tool_writes(self):
        self.assertEqual(read("UI", "IconData.lua"), make_icons.table_text().encode("utf-8"))


class Atlas(unittest.TestCase):
    def cells(self):
        return list(ICON_DATA["places"].values()) + list(ICON_DATA["filled"].values()) + list(ICON_DATA["under"].values())

    def test_each_place_is_used_once(self):
        cells = self.cells()
        self.assertEqual(sorted(cells), list(range(len(cells))))

    def test_each_place_is_inside_each_sheet(self):
        for sheet in ICON_DATA["sheets"]:
            last = max(self.cells())
            row = last // ICON_DATA["columns"]
            self.assertGreater(sheet["pitch"], sheet["cell"], "an empty line is between two cells")
            self.assertLessEqual(ICON_DATA["columns"] * sheet["pitch"], sheet["width"], sheet["file"])
            self.assertLessEqual((row + 1) * sheet["pitch"], sheet["height"], sheet["file"])

    def test_each_place_has_a_drawing_and_everything_outside_the_cells_is_empty(self):
        columns, cells = ICON_DATA["columns"], len(self.cells())
        for sheet in ICON_DATA["sheets"]:
            width, height, rows = alpha("Media", "Icons", sheet["file"] + ".tga")
            self.assertEqual((width, height), (sheet["width"], sheet["height"]))
            self.assertEqual((width & (width - 1), height & (height - 1)), (0, 0), "sides are powers of two")
            cell, pitch = sheet["cell"], sheet["pitch"]
            left = [bytearray(row) for row in rows]
            for i in range(cells):
                x, y = (i % columns) * pitch, (i // columns) * pitch
                ink = max(max(row[x:x + cell]) for row in rows[y:y + cell])
                self.assertGreater(ink, 128, f"{sheet['file']}: nothing at place {i}")
                for row in left[y:y + cell]:
                    row[x:x + cell] = bytes(cell)
            self.assertEqual(max(max(row) for row in left), 0, f"{sheet['file']}: ink outside the cells of the icons")

    def test_no_two_names_draw_the_same(self):
        width, _, rows = alpha("Media", "Icons", ICON_DATA["sheets"][-1]["file"] + ".tga")
        cell, pitch, columns = ICON_DATA["sheets"][-1]["cell"], ICON_DATA["sheets"][-1]["pitch"], ICON_DATA["columns"]

        def picture(place):
            x, y = (place % columns) * pitch, (place // columns) * pitch
            return b"".join(row[x:x + cell] for row in rows[y:y + cell])

        drawn = {}
        for name, place in ICON_DATA["places"].items():
            drawn.setdefault(picture(place), []).append(name)
        self.assertEqual([sorted(names) for names in drawn.values() if len(names) > 1], [])
        # a later batch has a filled form only where it is another drawing
        for name in make_icons.BATCHES[-1][1]:
            self.assertNotEqual(picture(ICON_DATA["filled"][name]), picture(ICON_DATA["places"][name]), name)

    def test_the_sheets_are_from_the_smallest(self):
        sheets = ICON_DATA["sheets"]
        self.assertEqual([s["cell"] for s in sheets], sorted(s["cell"] for s in sheets))
        self.assertEqual([s["file"] for s in sheets if "upTo" not in s], [sheets[-1]["file"]])


class Shapes(unittest.TestCase):
    def test_the_table_names_the_files_there_are(self):
        self.assertEqual(MEDIA_DATA["radii"], list(make_shapes.RADII))
        marks = dict.fromkeys(make_shapes.marks(), 0)
        slices = {f"slice_{hole}": 0 for hole in make_shapes.SLICE["holes"]}
        self.assertEqual(MEDIA_DATA["pieces"], {"circle": 0, "fade": 0, **marks, **slices, **{n: v[4] for n, v in make_shapes.BLURRED.items()}})
        self.assertEqual({**MEDIA_DATA["slices"], "holes": tuple(MEDIA_DATA["slices"]["holes"])}, make_shapes.SLICE)
        self.assertEqual(MEDIA_DATA["margins"], [make_shapes.margin_of(r) for r in make_shapes.RADII])
        self.assertEqual([side for side, _ in MEDIA_DATA["discs"]], list(make_shapes.DISCS))
        self.assertEqual(MEDIA_DATA["heights"], list(make_shapes.HEIGHTS))
        wanted = [f"Shapes/{kind}_{radius}.tga" for kind in MEDIA_DATA["nine"] for radius in MEDIA_DATA["radii"]]
        wanted += [f"Shapes/{name}.tga" for _, name in MEDIA_DATA["discs"] if name not in MEDIA_DATA["pieces"]]
        wanted += [f"Shapes/{name}{height}.tga" for name in MEDIA_DATA["rounds"].values() for height in MEDIA_DATA["heights"]]
        wanted += [f"Shapes/{name}.tga" for name in MEDIA_DATA["pieces"]]
        self.assertEqual(sorted(wanted), [f for f in files_of_media() if f.startswith("Shapes/")])

    def test_each_is_a_white_picture_with_sides_that_are_powers_of_two(self):
        for file in (f for f in files_of_media() if f.startswith("Shapes/")):
            width, height, rows = alpha("Media", file)
            self.assertEqual((width, width & (width - 1)), (height, 0), file)
            self.assertEqual(set(read("Media", file)[18:18 + width * height * 4:4]), {255}, file)

    def test_a_piece_is_round_and_its_margin_leaves_a_middle(self):
        for radius, margin in zip(MEDIA_DATA["radii"], MEDIA_DATA["margins"]):
            side, _, rows = alpha("Media", "Shapes", f"fill_{radius}.tga")
            self.assertLess(2 * margin, side)
            self.assertLessEqual(side, max(16, 4 * radius - 1), "no larger than its corners ask: on a smaller thing they shrink with it (G13)")
            self.assertEqual((rows[0][0], rows[side // 2][side // 2]), (0, 255), radius)
            self.assertGreaterEqual(rows[0][side // 2], 250, radius)
            for kind, width in (("ring", 1), ("ring2", 2)):
                _, _, ring = alpha("Media", "Shapes", f"{kind}_{radius}.tga")
                line = [ring[y][side // 2] for y in range(side // 2)]
                self.assertEqual((sum(line) + 127) // 255, width, f"{kind}_{radius}: the width of its edge")

    def test_a_quarter_of_a_ring_is_round_has_its_hole_and_is_cut_softly_on_one_side_only(self):
        slices = MEDIA_DATA["slices"]
        side, centre, radius = slices["side"], slices["centre"], slices["radius"]
        self.assertGreaterEqual(side - centre, 1.147 * radius, "room for the corners of the widest piece (UI/Slices.lua)")
        for hole in slices["holes"]:
            _, _, rows = alpha("Media", "Shapes", f"slice_{hole}.tga")

            def at(x, y):
                return rows[side - 1 - (centre + y)][centre + x]

            for degrees in range(5, 90, 5):
                line = [at(int(r * math.cos(math.radians(degrees))), int(r * math.sin(math.radians(degrees)))) for r in range(side - centre - 1)]
                self.assertAlmostEqual(sum(line) / 255, radius * (1 - hole / 100), delta=1.6, msg=f"slice_{hole} at {degrees}")
            middle = int(radius * (1 + hole / 100) / 2)
            self.assertEqual([at(middle, y) for y in (-2, -1, 0, 1)], [0, 0, 255, 255], "cut at the centre")
            self.assertEqual([at(x, middle) for x in (-centre, -1, 0, 1)], [255] * 4, "and not on the other side")
            if hole:
                self.assertEqual(at(0, 1), 0, "nothing in the hole")

    def test_a_disc_and_the_edge_of_each_height_are_as_round_and_the_line_has_its_points(self):
        for side, name in MEDIA_DATA["discs"]:
            width, _, rows = alpha("Media", "Shapes", f"{name}.tga")
            self.assertEqual(width, side)
            area = sum(map(sum, rows)) / 255
            self.assertAlmostEqual(area / (math.pi * side * side / 4), 1, delta=0.02, msg=name)
        for height in MEDIA_DATA["heights"]:
            for kind, points in (("ring", 1), ("ring2", 2)):
                name = f"{MEDIA_DATA['rounds'][kind]}{height}"
                side, _, rows = alpha("Media", "Shapes", f"{name}.tga")
                self.assertEqual(side, make_shapes.disc_for(height), name)
                self.assertGreaterEqual(side, height, name)
                # it is drawn four times larger, so its line is right to a quarter of a pixel of the file
                line = sum(rows[y][side // 2] for y in range(side // 2)) / 255
                self.assertAlmostEqual(line * height / side, points, delta=0.15, msg=f"{name}: the width of its line, in points")


def font_specs():
    """Every { file, game } of the look: those of the kit, the readable ones and those of a narrow table."""
    return [spec for field in ("fonts", "readableFonts", "narrowFonts") for spec in THEME_DATA[field].values()]


class Fonts(unittest.TestCase):
    def test_every_font_of_the_look_and_of_the_alphabets_has_its_file_and_no_other_is_there(self):
        wanted = {f"Fonts/{spec['file']}.ttf" for spec in font_specs()}
        wanted |= {f"Alphabets/{name}.ttf" for name in MEDIA_DATA["alphabets"].values()}
        self.assertEqual(sorted(wanted), [f for f in files_of_media() if f.endswith(".ttf")])
        for file in wanted:
            self.assertEqual(read("Media", file)[:4], b"\x00\x01\x00\x00", f"{file}: not a TrueType font")

    def test_each_family_has_its_licence_beside_it(self):
        for file in (f for f in files_of_media() if f.endswith(".ttf")):
            licence = read("Media", file.rsplit("-", 1)[0] + "-OFL.txt")
            self.assertRegex(licence, rb"(?i)SIL Open Font License,? Version 1\.1", file)

    def test_no_cut_family_reserves_its_name(self):
        for family in make_fonts.LATIN_FAMILIES:
            licence = read("Media", "Fonts", family + "-OFL.txt")
            self.assertNotIn(b"Reserved Font Name", licence.split(b"This Font Software", 1)[0], family)

    def test_the_readable_and_the_narrow_fonts_take_the_place_of_fonts_there_are(self):
        for field in ("readableFonts", "narrowFonts"):
            self.assertEqual(set(THEME_DATA[field]) - set(THEME_DATA["fonts"]), set(), field)
            for spec in THEME_DATA[field].values():
                self.assertEqual(set(spec), {"file", "game"}, field)

    def test_the_digits_of_a_number_have_one_width(self):
        if not importlib.util.find_spec("fontTools"):
            self.skipTest("the Python package fontTools is not installed")
        from fontTools.ttLib import TTFont
        numbers = {spec["font"] for name, spec in THEME_DATA["type"].items() if spec["font"].startswith("number")}
        files = {THEME_DATA[field][font]["file"] for font in numbers for field in ("fonts", "readableFonts", "narrowFonts")
                 if font in THEME_DATA[field]}
        self.assertGreater(len(files), 2)
        for file in files:
            with TTFont(os.path.join(MEDIA, "Fonts", file + ".ttf")) as font:
                cmap, widths = font.getBestCmap(), font["hmtx"]
                self.assertEqual(len({widths[cmap[ord(digit)]][0] for digit in "0123456789"}), 1, file)

    def test_the_icons_have_their_licence(self):
        licence = read("Media", "Icons", make_icons.LICENCE)
        self.assertIn(b"Apache License", licence)
        self.assertIn(b"Version 2.0", licence)

    def test_orbitron_is_the_file_of_its_author(self):
        # Its licence reserves the name: a cut or changed file could not keep it.
        self.assertEqual(hashlib.sha256(read("Media", "Fonts", "Orbitron-Bold.ttf")).hexdigest(),
                         media_sources.SOURCES["Orbitron"][3])


def letters_of(font):
    """What a font of Media/, open, draws, without the characters for private use."""
    return {code for code in font.getBestCmap() if code >= 32 and not 0xE000 <= code <= 0xF8FF}


@unittest.skipUnless(importlib.util.find_spec("fontTools"), "the Python package fontTools is not installed")
class Letters(unittest.TestCase):
    """What UI/Letters.lua says of a letter is what the files draw: the game cannot say it. It is the code of the kit that is asked."""

    @classmethod
    def setUpClass(cls):
        from fontTools.ttLib import TTFont
        cls.fonts, cls.metrics, cls.ink = {}, {}, {}
        for file in (f for f in files_of_media() if f.endswith(".ttf")):
            with TTFont(os.path.join(MEDIA, file)) as font:
                name, unit = file.split("/")[1][:-len(".ttf")], font["head"].unitsPerEm
                cls.fonts[name] = letters_of(font)
                cls.metrics[name] = font["hhea"].ascent / unit, font["hhea"].descent / unit
                cmap, glyphs = font.getBestCmap(), font["glyf"]
                # the letters of a name: not the signs, nor the forms one above the other of Vietnamese capitals
                cls.ink[name] = [(getattr(glyphs[cmap[c]], "yMax", 0) / unit, getattr(glyphs[cmap[c]], "yMin", 0) / unit)
                                 for c in cmap if 0x30 <= c <= 0x24F or 0x370 <= c <= 0x52F or 0x3041 <= c <= 0x30FF or 0x4E00 <= c <= 0xD7A3]
        lua = lua51.LuaRuntime(encoding=None)
        ns = lua.eval(b"""{ Kit = { Client = { Locale = function() return "enUS" end } } }""")
        for name in ("ThemeData", "MediaData", "LetterData", "Letters"):
            lua.eval(b"function(s, ns, chunk) assert(loadstring(s, chunk))('AnyAddon', ns) end")(read("UI", name + ".lua"), ns, b"@" + name.encode())
        # nil when every font draws it, or no font does; else the fonts that do, of those asked, and the alphabet chosen
        cls.ask = staticmethod(lua.eval(b"""function(ns, files)
            local Letters, names = ns.Kit.Letters, {}
            for name in files:gmatch("%S+") do names[#names + 1] = name end
            return function(text)
                local state = Letters.Of(text)
                if not state then return "" end
                local out = {}
                for _, name in ipairs(names) do if Letters.Draws(state, name) then out[#out + 1] = name end end
                return table.concat(out, " ") .. "|" .. Letters.Alphabet(state)
            end
        end""")(ns, " ".join(cls.fonts).encode()))

    def said(self, text):
        """(the files that draw `text`, the file it is written in when a usual one does not), or (None, None)."""
        answer = self.ask(text.encode("utf-8")).decode()
        if not answer:
            return None, None
        files, alphabet = answer.split("|")
        return set(files.split()), MEDIA_DATA["alphabets"][alphabet]

    def test_the_table_is_what_the_tool_makes(self):
        self.assertEqual(read("UI", "LetterData.lua"), make_letters.table_text().encode("utf-8"))

    def test_every_letter_of_every_font_is_said_to_be_in_the_fonts_that_have_it_and_in_no_other(self):
        wrong = []
        for code in sorted(set().union(*self.fonts.values())):
            there = {name for name, codes in self.fonts.items() if code in codes}
            files, chosen = self.said(chr(code))
            if files is None:
                # nothing is said of a letter all have, and of a mark nobody sees
                if there != set(self.fonts) and code not in make_letters.UNSEEN:
                    wrong.append(f"U+{code:04X}: nothing is said, and only {len(there)} fonts have it")
            elif files != there:
                wrong.append(f"U+{code:04X}: said {sorted(files ^ there)}")
            elif chosen not in there and not any(name.startswith(("Outfit", "JetBrains")) for name in there) \
                    and there & set(MEDIA_DATA["alphabets"].values()):
                wrong.append(f"U+{code:04X}: written in {chosen}, which has it not")
        self.assertEqual(wrong[:20], [], f"{len(wrong)} letters")

    def test_the_font_of_a_title_is_one_with_few_letters(self):
        titles = {spec["font"] for spec in THEME_DATA["type"].values() if spec.get("capitals")}
        self.assertEqual({THEME_DATA["fonts"][font]["file"].split("-")[0] for font in titles}, set(make_letters.FEW))

    def test_a_letter_that_is_in_no_font_says_nothing(self):
        every = set().union(*self.fonts.values())
        codes = [c for c in range(0x80, 0x30000) if c not in every and not 0xD800 <= c <= 0xF8FF]
        wrong = [f"U+{c:04X}" for c in codes if self.ask(chr(c).encode("utf-8"))]
        self.assertEqual(wrong[:20], [], f"{len(wrong)} letters")

    def test_a_name_is_written_in_a_font_that_has_it_whole(self):
        for name in ("Łucjożółw", "Ĝojĉuo", "Ngọcbảo", "Ελπινίκος", "Мирослад", "Ґалїєна", "가온누리", "さくらんぼ", "カーミラ", "桜ノ宮の騎士",
                     "龙骑风", "龍騎風", "Lv 60 가온누리", "Мирослад (60)", "Zoë 龙骑风"):
            _, chosen = self.said(name)
            self.assertEqual({c for c in name if ord(c) not in self.fonts[chosen]}, set(), f"{name} in {chosen}")

    def test_a_name_in_another_alphabet_stays_in_the_line_of_a_usual_text(self):
        # The line of these fonts is higher (1.45 of the size, Outfit 1.26). In the middle of a row what is seen must take no more room.
        usual = min(above - below for above, below in (self.metrics[spec["file"]] for spec in THEME_DATA["fonts"].values() if spec["file"] != "Orbitron-Bold"))
        for name in set(MEDIA_DATA["alphabets"].values()):
            above, below = self.metrics[name]
            middle = (above + below) / 2
            out = [ink for ink in self.ink[name] if ink[0] - middle > usual / 2 or middle - ink[1] > usual / 2]
            self.assertLessEqual(len(out), len(self.ink[name]) * 0.02, f"{name}: {len(out)} of {len(self.ink[name])}")


class Package(unittest.TestCase):
    def test_the_other_alphabets_are_left_out_of_the_zip_and_nothing_else_of_the_media(self):
        ignored = re.findall(r'^  - "?([^"\n]+?)"?$', read(".pkgmeta").decode("utf-8"), re.M)
        # A slash at the end would leave the folder out of an external with `path: Media/Alphabets` too (Media/README.md).
        self.assertEqual([i for i in ignored if i.startswith("Media") or i == "UI"], ["Media/Alphabets"])


class Readme(unittest.TestCase):
    def test_every_file_is_listed_with_its_hash(self):
        listed = {}
        for line in read("Media", "README.md").decode("utf-8").splitlines():
            found = re.match(r"\| `([^`]+)` \|.*\| `([0-9a-f]{64})` \|$", line)
            if found:
                self.assertNotIn(found[1], listed)
                listed[found[1]] = found[2]
        there = {f: hashlib.sha256(read("Media", f)).hexdigest() for f in files_of_media()}
        self.assertEqual(listed, there)


class Rebuild(unittest.TestCase):
    def rebuild(self, package, made):
        """Runs `made`, a function that gives (path from the root, bytes), and compares with what is committed."""
        if not importlib.util.find_spec(package):
            self.skip(f"the Python package {package} is not installed")
        count = 0
        try:
            for path, data in made():
                with self.subTest(path.replace(os.sep, "/")):
                    self.assertTrue(data == read(path), "not the same bytes (the files were written with "
                                    "Pillow 12.3.0 and fontTools 4.68.0)")
                count += 1
        except media_sources.Missing as missing:
            self.skip(f"{missing}: run the tool once without --offline")
        self.assertGreater(count, 0)

    def skip(self, why):
        print(f"SKIPPED, the media were not made again: {why}", file=sys.stderr)
        self.skipTest(why)

    def test_the_shapes(self):
        self.rebuild("PIL", make_shapes.files)

    def test_the_icons(self):
        self.rebuild("PIL", lambda: make_icons.files(media_sources.CACHE, False))

    def test_the_latin_fonts(self):
        families = list(make_fonts.LATIN_FAMILIES) + [make_fonts.ORBITRON]
        self.rebuild("fontTools", lambda: make_fonts.files(families, media_sources.CACHE, False))


if __name__ == "__main__":
    unittest.main()
