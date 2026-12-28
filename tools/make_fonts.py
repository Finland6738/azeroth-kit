"""Makes the fonts of Media/Fonts/ and Media/Alphabets/ from the sources of tools/media_sources.py.

  Media/Fonts/      Outfit (Regular, Medium, SemiBold), JetBrains Mono (Regular, Medium), Atkinson Hyperlegible Next (Regular,
                    Medium, SemiBold: the font that is easier to read) and Roboto Condensed (Regular, Medium: tables in the size sm):
                    static instances of the variable fonts, cut to Latin. None declares a Reserved Font Name, so a cut file may
                    keep the name.
                    Orbitron Bold: the author's file, WHOLE AND UNMODIFIED, because its licence reserves the name "Orbitron".
  Media/Alphabets/  Noto Sans for the other alphabets, one weight (400) each: Latin, Greek and Cyrillic; Korean; Simplified
                    and Traditional Chinese; Japanese. An addon that does not speak them leaves this folder out. The only
                    Reserved Font Name of these families is "Source", which the files do not use.
Each family has its licence (SIL OFL 1.1) beside it.

Adapted from tools/make_fonts.py of Azeroth Unspoken and tools/make_script_fonts.py of Azeroth Accord, same owner, GPL-3.0.
The same sources and the same fontTools give the same bytes (written with fontTools 4.68).

Usage: python -X utf8 tools/make_fonts.py [--offline] [family ...]   (needs fontTools; a network only for what is not cached)
"""
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import media_sources as sources

FONTS, ALPHABETS = os.path.join("Media", "Fonts"), os.path.join("Media", "Alphabets")

# family -> (source, name as the font says it, {style: weight})
LATIN_FAMILIES = {
    "Outfit": ("Outfit", "Outfit", {"Regular": 400, "Medium": 500, "SemiBold": 600}),
    "JetBrainsMono": ("JetBrainsMono", "JetBrains Mono", {"Regular": 400, "Medium": 500}),
    "AtkinsonHyperlegibleNext": ("AtkinsonHyperlegibleNext", "Atkinson Hyperlegible Next",
                                 {"Regular": 400, "Medium": 500, "SemiBold": 600}),
    "RobotoCondensed": ("RobotoCondensed", "Roboto Condensed", {"Regular": 400, "Medium": 500}),
}
ALPHABET_FAMILIES = ("NotoSans", "NotoSansKR", "NotoSansSC", "NotoSansTC", "NotoSansJP")
ORBITRON = "Orbitron"


def span(first, last):
    return set(range(first, last + 1))


# What the Latin families keep: ASCII, Latin-1, Latin Extended-A, the Romanian letters with a comma, the punctuation,
# the middle dot, the arrows and the two triangles the addons write.
LATIN_TEXT = (span(0x20, 0x7E) | span(0xA0, 0x17F) | span(0x218, 0x21B) | span(0x2190, 0x2193)
              | {0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2026, 0x20AC, 0x2212, 0x25B2, 0x25BC})

# What the Noto files keep (those of Azeroth Accord, ADR 0045 there): what players type, not only the words of the addon.
WIDE_LATIN = (span(0x20, 0x7E) | span(0xA0, 0x24F) | span(0x2000, 0x206F) | span(0x20A0, 0x20BF) | span(0x2100, 0x214F)
              | span(0x2190, 0x22FF) | span(0x25A0, 0x25FF))
CYRILLIC = span(0x400, 0x52F)
CJK_PUNCTUATION = span(0x3000, 0x303F) | span(0xFF00, 0xFFEF)


def decoded(codec, leads, trails):
    """The characters a two-byte codec of the standard library gives for these lead and trail bytes."""
    found = set()
    for high in leads:
        for low in trails:
            try:
                text = bytes([high, low]).decode(codec)
            except UnicodeDecodeError:
                continue
            if len(text) == 1:
                found.add(ord(text))
    return found


def gb2312():
    return decoded("gb2312", range(0xA1, 0xF8), range(0xA1, 0xFF))


def big5_level1():
    """The 5,401 hanzi of Big5 level 1 (lead bytes 0xA4 to 0xC6), the forms Taiwan writes every day, and two of level 2."""
    found = decoded("big5", range(0xA4, 0xC7), list(range(0x40, 0x7F)) + list(range(0xA1, 0xFF)))
    return {c for c in found if 0x4E00 <= c <= 0x9FFF} | {0x994B, 0x95BE}


def jis_x_0208():
    """Every character of JIS X 0208 (kana, symbols, 6,355 kanji) and three joyo kanji it does not have."""
    return decoded("euc_jp", range(0xA1, 0xFF), range(0xA1, 0xFF)) | {0x9830, 0x20B9F, 0x525D}


def characters(family):
    if family == "NotoSans":
        return WIDE_LATIN | CYRILLIC | span(0x370, 0x3FF) | span(0x1E00, 0x1EFF)
    wide = WIDE_LATIN | CYRILLIC | CJK_PUNCTUATION
    if family == "NotoSansKR":
        return wide | span(0x1100, 0x11FF) | span(0x3130, 0x318F) | span(0xAC00, 0xD7A3)
    if family == "NotoSansSC":
        return wide | gb2312()
    if family == "NotoSansTC":
        return wide | big5_level1()
    return wide | span(0x3040, 0x30FF) | span(0x31F0, 0x31FF) | jis_x_0208()   # NotoSansJP


def instance(data, weight):
    """The static font at `weight`, the other axes at their normal value. Its time of change is the one of the source."""
    from fontTools.ttLib import TTFont
    from fontTools.varLib import instancer

    font = TTFont(io.BytesIO(data), recalcTimestamp=False)
    axes = {a.axisTag: (weight if a.axisTag == "wght" else a.defaultValue) for a in font["fvar"].axes}
    font = instancer.instantiateVariableFont(font, axes)
    font.recalcTimestamp = False
    return font


def cut(font, keep, names, features):
    from fontTools import subset

    options = subset.Options()
    options.hinting = False
    options.glyph_names = False
    options.notdef_outline = True
    options.layout_features = features
    options.name_IDs = names
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=keep)
    subsetter.subset(font)


def saved(font):
    out = io.BytesIO()
    font.save(out)
    return out.getvalue()


def latin(data, family, style, weight):
    """One static instance of a Latin family, cut to Latin, named after its family and style."""
    font = instance(data, weight)
    cut(font, LATIN_TEXT, [0, 1, 2, 3, 4, 5, 6, 13, 14], ["kern", "liga", "calt", "tnum", "ccmp", "locl"])
    words = {1: family, 2: style, 4: f"{family} {style}", 6: f"{family}-{style}".replace(" ", "")}
    for record in font["name"].names:
        if record.nameID in words:
            record.string = words[record.nameID]
    font["OS/2"].usWeightClass = weight
    return saved(font)


def alphabet(data, family):
    font = instance(data, 400)
    cut(font, characters(family), ["*"], [])   # keep the names: copyright and licence
    return saved(font)


def files(wanted, cache, download):
    """[(path from the root, bytes)] of what `wanted` asks for, or of everything."""
    families = list(LATIN_FAMILIES) + [ORBITRON] + list(ALPHABET_FAMILIES)
    unknown = [w for w in wanted if w not in families]
    if unknown:
        raise SystemExit(f"unknown family {unknown}: one of {families}")

    def get(key):
        return sources.fetch(key, cache, download)

    for family in wanted or families:
        folder = ALPHABETS if family in ALPHABET_FAMILIES else FONTS
        if family == ORBITRON:
            yield os.path.join(folder, "Orbitron-Bold.ttf"), get(ORBITRON)
        elif family in LATIN_FAMILIES:
            key, name, styles = LATIN_FAMILIES[family]
            data = get(key)
            for style, weight in styles.items():
                yield os.path.join(folder, f"{family}-{style}.ttf"), latin(data, name, style, weight)
        else:
            yield os.path.join(folder, f"{family}-Regular.ttf"), alphabet(get(family), family)
        yield os.path.join(folder, f"{family}-OFL.txt"), sources.licence_text(get(f"{family}-OFL"))


def main(argv=None):
    args = sources.arguments(__doc__.splitlines()[0], argv)
    total = 0
    for name, data in files(args.names, args.cache, not args.offline):
        sources.write(os.path.join(args.out, name), data)
        total += len(data)
        print(f"{name.replace(os.sep, '/')}: {len(data)} bytes")
    print(f"total {total} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
