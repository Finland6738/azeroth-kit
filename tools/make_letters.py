"""Makes UI/LetterData.lua: which letters each font of Media/ draws, read from the fonts themselves.

The game cannot say which letters a font has, so the theme engine asks this table (UI/Letters.lua) before it writes a text. The letters
are sorted in classes: those of a class are drawn by the same fonts and are of the same alphabet. The 20,992 Han characters of
U+4E00 to U+9FFF are scattered, so each has a figure of its own, two in a letter.

Left out, because they never change a font: the plain letters every font draws, those no font draws (Arabic, Thai, an emoji: a box in
any of them), the private ones, and the marks nobody sees.

The idea and the order of the alphabets come from tools/check_fonts.py and Core/TextScript.lua of Azeroth Threatwarden, same owner, GPL-3.0.
The Han characters font by font are new. Tests/test_media.py reads the fonts again and compares.

Usage: python -X utf8 tools/make_letters.py   (needs fontTools; nothing from the network)
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLE = os.path.join("UI", "LetterData.lua")
FOLDERS = (os.path.join("Media", "Fonts"), os.path.join("Media", "Alphabets"))
HAN = range(0x4E00, 0xA000)
HAN_FONTS = ("NotoSansSC", "NotoSansTC", "NotoSansJP")   # what the three bits of a Han character say: 1, 2, 4
FIRST = 48       # the letter of the figure 0; two characters make a figure from 0 to 63
IN_A_LINE = 256  # Han characters, 128 letters
FEW = ("Orbitron",)   # draws little more than English: a hidden text is not trusted to it

UNSEEN = {0xAD, *range(0x200B, 0x2010), *range(0x2028, 0x202F), *range(0x2060, 0x2070), 0xFEFF}
# The alphabets, by their blocks; what is in none of them is "latin", the signs too.
BLOCKS = (("hangul", ((0x1100, 0x11FF), (0x3130, 0x318F), (0xAC00, 0xD7A3), (0xFFA0, 0xFFDC))),
          ("japanese", ((0x3040, 0x30FF), (0x31F0, 0x31FF), (0xFF66, 0xFF9F))),
          ("han", ((0x3000, 0x303F), (0x3100, 0x312F), (0x3200, 0x33FF), (0x3400, 0x9FFF), (0xFF00, 0xFFEF), (0x20000, 0x2FFFF))),
          ("cyrillic", ((0x400, 0x52F),)),
          ("greek", ((0x370, 0x3FF), (0x1F00, 0x1FFF))))


def script_of(code):
    return next((name for name, blocks in BLOCKS if any(first <= code <= last for first, last in blocks)), "latin")


def drawn():
    """{family: the code points it draws}. The weights of a family have the same letters, or this stops."""
    from fontTools.ttLib import TTFont
    out = {}
    for folder in FOLDERS:
        for name in sorted(os.listdir(os.path.join(ROOT, folder))):
            if not name.endswith(".ttf"):
                continue
            with TTFont(os.path.join(ROOT, folder, name)) as font:
                codes = {c for c in font.getBestCmap() if c >= 32 and not 0xE000 <= c <= 0xF8FF and c not in UNSEEN}
            if out.setdefault(name.split("-")[0], codes) != codes:
                raise SystemExit(f"{name}: not the letters of the other weights of its family")
    return out


def ranges(codes):
    out = []
    for code in sorted(codes):
        if out and out[-1][1] == code - 1:
            out[-1][1] = code
        else:
            out.append([code, code])
    return " ".join(f"{a:X}" if a == b else f"{a:X}-{b:X}" for a, b in out)


def table_text():
    fonts = drawn()
    classes = {}
    for code in sorted(set().union(*fonts.values())):
        who = tuple(name for name in fonts if code in fonts[name])
        if code not in HAN and len(who) < len(fonts):
            classes.setdefault((script_of(code), who), []).append(code)
    plain = [chr(c) for c in range(33, 127) if any(c not in codes for codes in fonts.values())]
    figures = [sum(1 << i for i, name in enumerate(HAN_FONTS) if code in fonts[name]) for code in HAN]
    letters = ["\\\\" if (c := chr(FIRST + figures[i] * 8 + figures[i + 1])) == "\\" else c for i in range(0, len(figures), 2)]
    lines = ["".join(letters[i:i + IN_A_LINE // 2]) for i in range(0, len(letters), IN_A_LINE // 2)]
    return ("-- Which letters each font of Media/ draws, by family, whatever the weight. Read by Letters.lua.\n"
            "-- Made by tools/make_letters.py from the fonts: do not edit. Lua 5.1, no function. GPL-3.0.\n"
            "local _, ns = ...\n"
            "ns.Kit = ns.Kit or {}\n\n"
            "ns.Kit.LetterData = {\n"
            f'\tfonts = "{" ".join(fonts)}",\n'
            "\t-- fonts with so few letters that a text nobody can read is not written in them\n"
            f"\tfew = {{ {', '.join(f'{name} = true' for name in FEW)} }},\n"
            "\t-- finds a letter that some font lacks: a text without one is drawn by all of them\n"
            f'\tsome = "[{"".join("%" + c for c in plain)}\\128-\\255]",\n'
            "\t-- { alphabet, the fonts that draw them, the letters as code points }\n"
            "\tclasses = {\n"
            + "".join(f'\t\t{{ "{script}", "{" ".join(who)}",\n\t\t\t"{ranges(codes)}" }},\n' for (script, who), codes in classes.items()) +
            "\t},\n"
            f"\t-- The Han characters from U+{HAN[0]:X}, {IN_A_LINE} in a line, two in a letter: its byte less {FIRST} is 8 times the figure of the first and\n"
            "\t-- that of the second. A figure is the sum of 1, 2 and 4 for the fonts of `hanFonts` that draw it.\n"
            f"\thanFirst = {HAN[0]}, hanLine = {IN_A_LINE}, hanZero = {FIRST},\n"
            f"\thanFonts = {{ {', '.join(chr(34) + name + chr(34) for name in HAN_FONTS)} }},\n"
            "\than = {\n" + "".join(f'\t\t"{line}",\n' for line in lines) + "\t},\n"
            "}\n")


def main():
    data = table_text().encode("utf-8")
    with open(os.path.join(ROOT, TABLE), "wb") as f:
        f.write(data)
    print(f"{TABLE.replace(os.sep, '/')}: {len(data)} bytes")


if __name__ == "__main__":
    sys.exit(main())
