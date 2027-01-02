"""Tests of the look: UI/ThemeData.lua, and the pages that describe it (docs/look.md, ADR 0004).

  python -X utf8 Tests/test_look.py              runs the tests
  python -X utf8 Tests/test_look.py --tables     prints the tables of docs/look.md that are made from the data file
  python -X utf8 Tests/test_look.py --measures   prints the closest pair and the least contrast of each rule

It needs the Python package lupa (Lua 5.1). The contrast is WCAG 2's. The distance is CIEDE2000, with normal eyes and with those a palette
is for, simulated with the matrices of Machado, Oliveira and Fernandes (2009, severity 1, in linear RGB).
Adapted from tools/check_colour_vision.py of the owner's addons, same author, GPL-3.0. Two of its copies have a wrong third row for tritan.
"""
import copy
import csv
import math
import os
import re
import sys
import unittest

from lupa import lua51

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MATRICES = {
    "protan": ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
    "deutan": ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
    "tritan": ((1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900)),
}
EYES = {"standard": (None,), "red-green": (None, "protan", "deutan"), "blue-yellow": (None, "tritan")}


# --- reading ---------------------------------------------------------------------------------------------------------------

def read(*path):
    with open(os.path.join(ROOT, *path), encoding="utf-8") as f:
        return f.read()


def run_lua(source):
    """Runs the data file as the client does. Gives the namespace and the names of the globals it wrote."""
    lua = lua51.LuaRuntime()
    before = set(lua.globals())
    ns = lua.table()
    lua.eval("function(s, ns) assert(loadstring(s, '@ThemeData.lua'))('AnyAddon', ns) end")(source, ns)
    return ns, set(lua.globals()) - before


def plain(v):
    """A Lua table as a list or a dictionary of Python."""
    if lua51.lua_type(v) != "table":
        return v
    keys = list(v.keys())
    if keys and all(isinstance(k, int) for k in keys):
        return [plain(v[i]) for i in range(1, len(keys) + 1)]
    return {k: plain(v[k]) for k in keys}


# --- colours ---------------------------------------------------------------------------------------------------------------

def rgb(colour):
    return tuple(int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5))


def linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def gamma(c):
    c = max(0.0, min(1.0, c))
    return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def seen_by(colour, eyes):
    if eyes is None:
        return colour
    v = [linear(x) for x in colour]
    return tuple(gamma(sum(a * b for a, b in zip(row, v))) for row in MATRICES[eyes])


def over(top, under, opacity):
    return tuple(a * opacity + b * (1 - opacity) for a, b in zip(top, under))


def contrast(a, b):
    def light(c):
        r, g, b = (linear(v) for v in c)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    x, y = sorted((light(a), light(b)))
    return (y + 0.05) / (x + 0.05)


def lab(colour):
    r, g, b = (linear(v) for v in colour)
    xyz = ((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047, 0.2126 * r + 0.7152 * g + 0.0722 * b,
           (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883)
    fx, fy, fz = (t ** (1 / 3) if t > 216 / 24389 else (24389 / 27 * t + 16) / 116 for t in xyz)
    return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)


def ciede2000(one, two):
    """Sharma, Wu and Dalal (2005), between two CIELAB colours."""
    (l1, a1, b1), (l2, a2, b2) = one, two
    cb = (math.hypot(a1, b1) + math.hypot(a2, b2)) / 2
    g = 0.5 * (1 - math.sqrt(cb ** 7 / (cb ** 7 + 25 ** 7)))
    a1, a2 = (1 + g) * a1, (1 + g) * a2
    c1, c2 = math.hypot(a1, b1), math.hypot(a2, b2)
    h1, h2 = math.degrees(math.atan2(b1, a1)) % 360, math.degrees(math.atan2(b2, a2)) % 360
    grey = c1 * c2 == 0
    dh = 0 if grey else (h2 - h1 + 180) % 360 - 180
    if grey:
        hb = h1 + h2
    elif abs(h1 - h2) <= 180:
        hb = (h1 + h2) / 2
    else:
        hb = (h1 + h2 + (360 if h1 + h2 < 360 else -360)) / 2
    dl, dc = l2 - l1, c2 - c1
    dh = 2 * math.sqrt(c1 * c2) * math.sin(math.radians(dh / 2))
    lb, cb = (l1 + l2) / 2, (c1 + c2) / 2
    t = (1 - 0.17 * math.cos(math.radians(hb - 30)) + 0.24 * math.cos(math.radians(2 * hb))
         + 0.32 * math.cos(math.radians(3 * hb + 6)) - 0.20 * math.cos(math.radians(4 * hb - 63)))
    sl = 1 + 0.015 * (lb - 50) ** 2 / math.sqrt(20 + (lb - 50) ** 2)
    sc, sh = 1 + 0.045 * cb, 1 + 0.015 * cb * t
    rt = (-math.sin(math.radians(60 * math.exp(-(((hb - 275) / 25) ** 2))))
          * 2 * math.sqrt(cb ** 7 / (cb ** 7 + 25 ** 7)))
    return math.sqrt((dl / sl) ** 2 + (dc / sc) ** 2 + (dh / sh) ** 2 + rt * (dc / sc) * (dh / sh))


def distance(a, b, eyes=None):
    return ciede2000(lab(seen_by(rgb(a), eyes)), lab(seen_by(rgb(b), eyes)))


# --- the rules of the data file ----------------------------------------------------------------------------------------------

def hex_of(value):
    return value if isinstance(value, str) else value[0]


def actives(look, tokens=None):
    """The values of the player's colour of what is on; only the first for a rule whose `tokens` none of them changes."""
    values = look["choices"]["activeColour"]["values"]
    swapped = {t for swap in look["activeColours"].values() for t in swap}
    return values if tokens is None or swapped & set(tokens) else values[:1]


def colour_of(look, theme, palette, token, high=False, active=None):
    """The colour a token has, as the head of the data file says. `active`: the player's colour of what is on."""
    if high:
        token = look["highContrast"].get(token, token)
    token = look["activeColours"].get(active, {}).get(token, token)
    for where in (theme, look["shared"]):
        for colours in (where["palettes"].get(palette, {}), where["colours"]):
            if token in colours:
                return hex_of(colours[token])
    raise KeyError(token)


def well_written(value):
    if isinstance(value, list):
        return len(value) == 2 and well_written(value[0]) and isinstance(value[1], float) and 0 < value[1] < 1
    return isinstance(value, str) and re.fullmatch(r"#[0-9A-F]{6}", value) is not None


def missing_or_wrong(look):
    """What is missing or wrong in the themes, one line each, with the name of the theme, the palette and the token."""
    found = wrong_groups(look)
    own = [t for g in look["groups"] if not g.get("shared") for t in g["tokens"]]
    own_palette = [t for g in look["groups"] if not g.get("shared") and g.get("palette") for t in g["tokens"]]
    shared = [t for g in look["groups"] if g.get("shared") for t in g["tokens"]]
    shared_palette = [t for g in look["groups"] if g.get("shared") and g.get("palette") for t in g["tokens"]]

    def check(who, values, tokens):
        for t in tokens:
            if t not in values:
                found.append(f"{who}: no value for the token {t}")
            elif not well_written(values[t]):
                found.append(f"{who}: {t} is not a colour: {values[t]}")
        for t in sorted(set(values) - set(tokens)):
            found.append(f"{who}: {t} is " + ("the same in every theme and cannot be changed" if t in shared else "not a token here"))

    for where, tokens, with_palette in [(t, own, own_palette) for t in look["themes"]] + [(look["shared"], shared, shared_palette)]:
        who = where.get("id", "shared")
        check(who, where["colours"], tokens)
        for p in look["palettes"][1:]:
            check(f"{who}, {p}", where["palettes"].get(p, {}), with_palette)
        for p in sorted(set(where["palettes"]) - set(look["palettes"][1:])):
            found.append(f"{who}: {p} is not a palette")
    family = True
    for t in look["themes"]:
        family = family and not t.get("extra")
        if not family and not t.get("extra"):
            found.append(f"{t['id']}: a theme of the family comes before the extra ones")
        for field in sorted(set(t) - {"id", "name", "dark", "extra", "colours", "palettes"}):
            found += [f"{t['id']}: {m}" for m in wrong_beside_colours(look, field, t[field])]
    return found


def wrong_beside_colours(look, field, values):
    """What is wrong in what a theme sets besides its colours."""
    if field not in look["themeMay"]:
        return [f"a theme cannot set {field}"]
    usual, tokens = look[look["themeMay"][field]], {t for g in look["groups"] for t in g["tokens"]}

    def layer(v):
        return (isinstance(v, dict) and set(v) == {"file", "size", "colour", "opacity", "move", "seconds", "count"}
                and isinstance(v["file"], str) and v["colour"] in tokens and v["move"] in look["ambientMoves"] and 0 < v["opacity"] <= 1
                and v["seconds"] > 0 and all(isinstance(v[k], int) and v[k] > 0 for k in ("size", "count")))

    def good(key, value):
        if field == "ambient":   # a list of layers; an empty table of Lua is read as an empty dictionary
            return value == {} or (isinstance(value, list) and all(layer(v) for v in value))
        if field == "shape":
            return value in look["radii"]
        if field == "font":
            return isinstance(value, dict) and set(value) == {"file", "game"}
        if key in ("corner", "band"):
            return value is False or (isinstance(value, dict) and set(value) == {"file", "size", "colour"} and value["colour"] in tokens)
        if key == "lineWidth":
            return isinstance(value, int) and value > 0
        return isinstance(value, bool) if key == "highlight" else value in tokens or (key == "inner" and value is False)
    return [f"{field} has no {k}" if k not in usual else f"{field}: {k} cannot be {v}" for k, v in sorted(values.items())
            if k not in usual or not good(k, v)]


def wrong_groups(look):
    """What a group of colours does not have, one line each."""
    found, seen = [], set()
    measured = {t for r in look["contrast"] for t in r["text"] + r["on"]}
    apart = {t for r in look["distance"] for t in r["tokens"]}
    for g in look["groups"]:
        for t in g["tokens"]:
            if t in seen:
                found.append(f"group {g['id']}: {t} is there twice")
            if (t in measured) == (t in g.get("decoration", [])):
                found.append(f"group {g['id']}: {t} needs a rule of contrast, or its name in decoration, and not both")
        if g.get("palette") and not apart & set(g["tokens"]):
            found.append(f"group {g['id']}: it changes for colour blindness and has no rule of distance")
        seen |= set(g["tokens"])
    return found + [f"a rule names {t}, which is not a token" for t in sorted((measured | apart) - seen)]


def wrong_component(look, described):
    """What the description of a component names and the look does not have. K3.1 decides the rest of a description."""
    name, found = described["name"], []
    pairs = {(t, on) for r in look["contrast"] if "veil" not in r for t in r["text"] for on in r["on"]}
    found += [f"{name}: {s} is not a state" for s in described["states"] if s not in look["stateOrder"]]
    found += [f"{name}: {s} is not a size" for s in described["sizes"] if s not in look["sizeOrder"]]
    found += [f"{name}: {text} on {on} is not allowed" for text, on in described["draws"] if (text, on) not in pairs]
    return found


def contrasts(look, theme, palette, high, active=None):
    """(rule, text, surface, contrast, least) of every permitted pair."""
    def value(token):
        return rgb(colour_of(look, theme, palette, token, high, active))
    for rule in look["contrast"]:
        least = rule.get("high", rule["least"]) if high else rule["least"]
        for text in rule["text"]:
            for surface in rule["on"]:
                top, under = value(text), value(surface)
                if "veil" in rule:
                    under = over(top if rule["veil"] == "self" else value(rule["veil"]), under, rule["at"])
                if "opacity" in rule:
                    top = over(top, under, rule["opacity"])
                yield rule, text, surface, contrast(top, under), least


def least_of(rule, theme, palette, active=None):
    own = rule.get("exceptOn", {}).get(active, {}).get(theme["id"], {}).get(palette)
    return own if own is not None else rule.get("except", {}).get(theme["id"], {}).get(palette, rule["least"])


def closest(look, theme, palette, rule, active=None):
    """(distance, token, token, eyes) of the closest pair of a rule."""
    tokens = rule["tokens"]
    if "from" in rule:
        pairs = [(a, b) for a in tokens for b in rule["from"]]
    else:
        pairs = [(a, b) for i, a in enumerate(tokens) for b in tokens[i + 1:]]
    eyes = (None,) if rule.get("normal") else EYES[palette]
    return min(((distance(colour_of(look, theme, palette, a, active=active), colour_of(look, theme, palette, b, active=active), e), a, b, e)
                for a, b in pairs for e in eyes), key=lambda m: m[0])


def unreadable(look, themes=None):
    found = []
    for t in themes or look["themes"]:
        for p in look["palettes"]:
            for high in (False, True):
                for n, active in enumerate(actives(look)):
                    for rule, text, on, c, least in contrasts(look, t, p, high, active):
                        # the other colour of what is on only changes the pairs that have it
                        if c < least and (n == 0 or len(actives(look, [text, on, rule.get("veil")])) > 1):
                            who = f"{t['id']}, {p}{', high contrast' if high else ''}{f', on in {active}' if n else ''}"
                            found.append(f"{who}: {text} on {on} {c:.2f}, under {least}")
    return found


def too_close(look, themes=None):
    found = []
    for t in themes or look["themes"]:
        for p in look["palettes"]:
            for rule in look["distance"]:
                for n, active in enumerate(actives(look, rule["tokens"] + rule.get("from", []))):
                    d, a, b, eyes = closest(look, t, p, rule, active)
                    if d < least_of(rule, t, p, active):
                        who = f"{t['id']}, {p}, {eyes or 'normal'} eyes{f', on in {active}' if n else ''}"
                        found.append(f"{who}: {a} and {b} {d:.1f}, under {least_of(rule, t, p, active)}")
    return found


# --- the pages ----------------------------------------------------------------------------------------------------------------

def shown(value):
    return f"`{value}`" if isinstance(value, str) else f"`{value[0]}` {round(value[1] * 100)} %"


def value_tables(look):
    """The tables of values of docs/look.md."""
    out = ["#### Of each theme", "", "| Token | " + " | ".join(t["name"] for t in look["themes"]) + " |",
           "|---" * (len(look["themes"]) + 1) + "|"]
    own = [g for g in look["groups"] if not g.get("shared")]
    for g in own:
        for token in g["tokens"]:
            out.append(f"| `{token}` | " + " | ".join(shown(t["colours"][token]) for t in look["themes"]) + " |")
    out += ["", "#### Of each theme, in the palettes for colour blindness", "",
            "| Token | " + " | ".join(f"{t['name']}, {p}" for t in look["themes"] for p in look["palettes"][1:]) + " |",
            "|---" * (len(look["themes"]) * 2 + 1) + "|"]
    for g in own:
        for token in g["tokens"] if g.get("palette") else []:
            out.append(f"| `{token}` | " + " | ".join(
                shown(t["palettes"][p][token]) for t in look["themes"] for p in look["palettes"][1:]) + " |")
    out += ["", "#### The same in every theme", "", "| Token | " + " | ".join(look["palettes"]) + " |", "|---|---|---|---|"]
    for g in look["groups"]:
        for token in g["tokens"] if g.get("shared") else []:
            values = [look["shared"]["colours"][token]]
            values += [look["shared"]["palettes"][p][token] if g.get("palette") else None for p in look["palettes"][1:]]
            out.append(f"| `{token}` | " + " | ".join(shown(v) if v else "same" for v in values) + " |")
    return "\n".join(out)


def size_tables(look):
    """The tables of sizes and of texts of docs/look.md."""
    def cell(m):
        return ", ".join(f"{k} {v}" for k, v in sorted(m.items(), key=lambda i: (i[0] != "height", i[0]))) if m else "—"
    out = ["| | " + " | ".join(f"`{s}`" for s in look["sizeOrder"]) + " |", "|---" * (len(look["sizeOrder"]) + 1) + "|"]
    out += [f"| `{kind}` | " + " | ".join(cell(s.get(k)) for k in look["sizeOrder"]) + " |" for kind, s in sorted(look["sizes"].items())]
    texts = ["| Text | Font | Points | In `sm` |", "|---|---|---|---|"]
    texts += [f"| `{n}` | `{t['font']}`{', capitals' if t.get('capitals') else ''} | {t['size']} | {t.get('sm', '—')} |"
              for n, t in sorted(look["type"].items(), key=lambda i: (-i[1]["size"], i[0]))]
    return "\n".join(out), "\n".join(texts)


def rows(page, title):
    """The rows of the tables between a heading and the next one of the same level or higher."""
    level = len(title.split(" ")[0])
    body = page.split("\n" + title + "\n")[1]
    body = re.split(r"^#{1,%d} " % level, body, flags=re.M)[0]
    return [[c.strip() for c in line.strip("|").split("|")] for line in body.splitlines()
            if line.startswith("|") and not line.startswith("|---")]


SOURCE = read("UI", "ThemeData.lua")
LOOK = plain(run_lua(SOURCE)[0]["Kit"]["ThemeData"])
TOKENS = [t for g in LOOK["groups"] for t in g["tokens"]]


# --- the tests -----------------------------------------------------------------------------------------------------------------

class Measures(unittest.TestCase):
    def test_the_matrices_keep_the_greys(self):
        for rows_ in MATRICES.values():
            for row in rows_:
                self.assertAlmostEqual(sum(row), 1, places=5)

    def test_ciede2000_against_the_published_pairs(self):
        for one, two, expected in (((50, 2.6772, -79.7751), (50, 0, -82.7485), 2.0425), ((50, 3.1571, -77.2803), (50, 0, -82.7485), 2.8615),
                                   ((50, 2.5, 0), (73, 25, -18), 27.1492), ((50, 2.5, 0), (50, 3.2972, 0), 1.0),
                                   ((60.2574, -34.0099, 36.2677), (60.4626, -34.1751, 39.4387), 1.2644)):
            self.assertAlmostEqual(ciede2000(one, two), expected, places=4)

    def test_contrast(self):
        self.assertAlmostEqual(contrast(rgb("#000000"), rgb("#FFFFFF")), 21)
        self.assertAlmostEqual(contrast(rgb("#777777"), rgb("#FFFFFF")), 4.48, places=2)


CLASSES = [f"class-{c}" for c in ("warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid")]
WOUNDS = ["wound-none", "wound-light", "wound-serious", "wound-grave"]
HARMS = ["harm-magic", "harm-curse", "harm-poison", "harm-disease"]
GAME_CLASSES = {"warrior": "#C69B6D", "paladin": "#F48CBA", "hunter": "#AAD372", "rogue": "#FFF468", "priest": "#FFFFFF",
                "shaman": "#0070DD", "mage": "#3FC7EB", "warlock": "#8788EE", "druid": "#FF7C0A"}


class File(unittest.TestCase):
    def test_it_writes_only_in_the_kit(self):
        ns, written = run_lua(SOURCE)
        self.assertEqual(written, set())
        self.assertEqual(list(ns.keys()), ["Kit"])
        self.assertEqual(list(ns["Kit"].keys()), ["ThemeData"])

    def test_it_is_only_data(self):
        self.assertNotRegex(re.sub(r"--.*", "", SOURCE), r"\b(function|for|while|if|CreateFrame|_G)\b")
        self.assertNotRegex(SOURCE, r"(?i)accord|threatwarden|unspoken|prestige|finland|chronicle")


class Themes(unittest.TestCase):
    def test_every_token_in_every_theme_and_palette(self):
        self.assertEqual(missing_or_wrong(LOOK), [])
        self.assertEqual(len(TOKENS), len(set(TOKENS)))
        self.assertEqual([t["id"] for t in LOOK["themes"] if not t.get("extra")], ["nebula", "aurora", "comet"])
        self.assertEqual(LOOK["palettes"], ["standard", "red-green", "blue-yellow"])

    def fourth(self):
        """A theme made up for the test: the colours of Nebula on plain greys."""
        theme = copy.deepcopy(LOOK["themes"][0])
        theme.update(id="slate", name="Slate")
        theme["colours"].update({"bg": "#09090A", "surface-1": "#0D0D0F", "surface-2": "#131315", "surface-3": "#19191C",
                                 "raised": "#222226", "text-1": "#F0F0F2"})
        return theme

    def test_a_fourth_theme_is_one_table(self):
        look = copy.deepcopy(LOOK)
        look["themes"].append(self.fourth())
        self.assertEqual(missing_or_wrong(look) + unreadable(look, look["themes"][3:]) + too_close(look, look["themes"][3:]), [])

    def test_a_missing_token_is_refused_by_name(self):
        look = copy.deepcopy(LOOK)
        look["themes"].append(self.fourth())
        del look["themes"][3]["colours"]["text-2"]
        del look["themes"][3]["palettes"]["red-green"]["graph-7"]
        self.assertEqual(missing_or_wrong(look), ["slate: no value for the token text-2",
                                                  "slate, red-green: no value for the token graph-7"])

    def test_what_is_not_a_token_is_refused_by_name(self):
        look = copy.deepcopy(LOOK)
        theme = self.fourth()
        theme["colours"].update({"state-safe": "#00FF00", "glitter": "#FFFFFF", "accent": "blue"})
        look["themes"].append(theme)
        self.assertEqual(missing_or_wrong(look), ["slate: accent is not a colour: blue", "slate: glitter is not a token here",
                                                  "slate: state-safe is the same in every theme and cannot be changed"])

    def test_a_bad_colour_is_found(self):
        look = copy.deepcopy(LOOK)
        theme = self.fourth()
        theme["colours"]["text-3"] = "#5A5A5A"
        theme["palettes"]["red-green"]["danger"] = theme["palettes"]["red-green"]["success"]
        look["themes"].append(theme)
        self.assertTrue(any("slate, standard: text-3 on bg" in m for m in unreadable(look)))
        self.assertTrue(any("slate, red-green, normal eyes: success and danger 0.0" in m for m in too_close(look)))

    def test_high_contrast_names_real_tokens(self):
        for token, other in LOOK["highContrast"].items():
            self.assertIn(token, TOKENS)
            self.assertIn(other, TOKENS)


class Colours(unittest.TestCase):
    def test_every_permitted_pair_can_be_read(self):
        self.assertEqual(unreadable(LOOK), [])

    def test_colours_that_mean_something_are_far_apart(self):
        self.assertEqual(too_close(LOOK), [])

    def test_no_rule_goes_under_its_kind(self):
        self.assertEqual(LOOK["leastContrast"], {"text": 4.5, "sign": 3, "disabled": 3, "fill": 1.3})
        for rule in LOOK["contrast"]:
            kind = rule.get("kind", "text")
            self.assertGreaterEqual(rule["least"], LOOK["leastContrast"][kind], rule["text"])
            self.assertEqual(kind == "disabled", "opacity" in rule, rule["text"])
        fills = [r for r in LOOK["contrast"] if r.get("kind") == "fill"]
        # and the heals on their way, an amount and never read, at half the colour of each health there is: with a least of their own
        heals = [r for r in fills if r.get("veil") == "self"]
        self.assertEqual([r["text"] for r in fills if r not in heals], [["secondary-container"]])
        self.assertEqual({(r["on"][0], len(r["on"]), r["at"], r["least"]) for r in heals}, {("health-trough", 1, 0.5, 1.6)})

    def test_an_exception_is_still_needed(self):
        for rule in LOOK["distance"]:
            for active, excepted in [(None, rule.get("except", {}))] + sorted(rule.get("exceptOn", {}).items()):
                for theme, palettes in excepted.items():
                    for palette, least in palettes.items():
                        t = next(t for t in LOOK["themes"] if t["id"] == theme)
                        d = closest(LOOK, t, palette, rule, active)[0]
                        self.assertTrue(least <= d < min(rule["least"], least + 1), (rule["tokens"], active, theme, palette, d))

    def test_the_other_colour_of_what_is_on_swaps_one_token_for_another(self):
        choice = LOOK["choices"]["activeColour"]
        self.assertEqual((choice["default"], choice["values"]), ("teal", ["teal", "theme"]))
        self.assertEqual(LOOK["activeColours"], {"theme": {"control-active": "accent"}})
        # and every pair that has it is measured with both: a token that changes nothing would measure the teal twice
        for theme in LOOK["themes"]:
            self.assertNotEqual(colour_of(LOOK, theme, "standard", "control-active", active="theme"),
                                colour_of(LOOK, theme, "standard", "control-active", active="teal"), theme["id"])

    def test_the_measures_see_the_other_colour_of_what_is_on(self):
        look = copy.deepcopy(LOOK)
        look["activeColours"]["theme"]["control-active"] = "surface-2"   # a colour nothing can be read in
        self.assertIn("nebula, standard, on in theme: control-active on bg", "\n".join(unreadable(look)))
        self.assertNotIn("on in teal", "\n".join(unreadable(look)))
        look["activeColours"]["theme"]["control-active"] = "success"
        self.assertIn("on in theme: control-active and success 0.0", "\n".join(too_close(look)))

    def test_the_decision_says_every_least_distance(self):
        """A minimum lowered in the data file and not in the ADR is found here."""
        page = read("docs", "adr", "0004-the-rules-of-the-look.md")
        written = [(r[0], r[1], r[2]) for r in rows(page, "### The least distances")[1:]]
        names = {t["id"]: t["name"] for t in LOOK["themes"]}
        expected = []
        for r in LOOK["distance"]:
            who = f"`{r['tokens'][0]}`" + (f" to `{r['tokens'][-1]}`" if len(r["tokens"]) > 1 else "")
            who += " from " + ", ".join(f"`{f}`" for f in r["from"]) if "from" in r else ""
            who += ", normal eyes" if r.get("normal") else ""
            ex = "; ".join([f"{names[t]} {p} {v}" for t, ps in sorted(r.get("except", {}).items()) for p, v in sorted(ps.items(), reverse=True)]
                           + [f"with `{active}`: {names[t]} {p} {v}" for active, themes in sorted(r.get("exceptOn", {}).items())
                              for t, ps in sorted(themes.items()) for p, v in sorted(ps.items(), reverse=True)])
            expected.append((who, str(r["least"]), ex or "none"))
        self.assertEqual(written, expected)

    def test_the_bars_of_a_player(self):
        """The same in every theme, on their own dark trough, and told apart in every palette."""
        group = next(g for g in LOOK["groups"] if g["id"] == "vital")
        fills = [f"vital-{n}" for n in ("mana", "rage", "energy", "experience", "shield")]
        written = [f"vital-{n}-text" for n in ("mana", "rage", "energy")]   # a resource as a number, lighter
        self.assertEqual(group["tokens"], fills + ["vital-back"] + written)
        self.assertTrue(group["shared"] and group["palette"])
        self.assertEqual([(r["on"], r["kind"], r["least"]) for r in LOOK["contrast"] if r["text"] == fills], [(["vital-back"], "sign", 3)])
        self.assertEqual([(r["least"], "normal" in r) for r in LOOK["distance"] if r["tokens"] == fills], [(10, False)])
        self.assertEqual([(r["on"], r["least"]) for r in LOOK["contrast"] if r["text"] == written], [(["vital-back"], 4.5)])

    def test_the_bars_of_who_is_on_the_screen(self):
        """You yellow, friends blue, enemies red: the same colours in every theme and palette, with the number of the level on a ground of its own."""
        groups = {g["id"]: g for g in LOOK["groups"]}
        for name in ("health", "plate", "loss", "guard", "mark"):
            self.assertTrue(groups[name]["shared"], name)
        self.assertNotIn("palette", groups["health"])
        for theme in LOOK["themes"]:
            for palette in LOOK["palettes"]:
                found = [colour_of(LOOK, theme, palette, t) for t in ("health-self", "health-ally", "plate-hostile", "plate-boss", "plate-neutral")]
                self.assertEqual(found, ["#F5D13B", "#3C86F6", "#E8483C", "#C0599F" if palette == "red-green" else "#9D60F2", "#E6E2D0" if palette == "red-green" else "#FF9A3C"])
        texts = {(t, on) for r in LOOK["contrast"] if r["least"] == 4.5 for t in r["text"] for on in r["on"]}
        for text, ground in (("health-self", "health-self-back"), ("health-ally", "health-ally-back"), ("plate-hostile", "plate-hostile-back"),
                             ("plate-boss", "plate-boss-back"), ("plate-neutral", "plate-neutral-back"), ("plate-tapped", "plate-other-back"), ("plate-unknown", "plate-other-back")):
            self.assertIn((text, ground), texts)

    def test_the_level_beside_the_players_own(self):
        """Six numbers, each on a dark form of its own colour: the same in every theme, those of the dark theme they come from."""
        rule = LOOK["levelScale"]
        self.assertEqual(rule["upTo"], [-7, -3, 2, 4, 6])
        self.assertEqual(rule["steps"], [[f"plate-level-{i}", f"plate-level-{i}-back"] for i in range(1, 7)])
        self.assertEqual(rule["hidden"], ["plate-unknown", "plate-other-back"])
        texts = {(t, on) for r in LOOK["contrast"] if r["least"] == 4.5 and "kind" not in r for t in r["text"] for on in r["on"]}
        for pair in rule["steps"] + [rule["hidden"]]:
            self.assertIn(tuple(pair), texts)
        numbers = [n for n, _ in rule["steps"]]
        self.assertEqual([(r.get("from"), r["least"]) for r in LOOK["distance"] if r["tokens"] == numbers], [(None, 7), (["plate-unknown"], 7)])
        nebula = LOOK["themes"][0]
        for palette in LOOK["palettes"]:
            for i, (number, ground) in enumerate(rule["steps"], 1):
                for theme in LOOK["themes"]:
                    self.assertEqual(colour_of(LOOK, theme, palette, number), colour_of(LOOK, nebula, palette, f"level-{i}"), (theme["id"], palette, i))
                faded = over(rgb(colour_of(LOOK, nebula, palette, number)), rgb(colour_of(LOOK, nebula, palette, "vital-back")), .22)
                for have, want in zip(rgb(colour_of(LOOK, nebula, palette, ground)), faded):
                    self.assertAlmostEqual(have, want, delta=.6 / 255, msg=(palette, ground))

    def test_the_white_of_a_shield_is_told_from_every_bar_it_covers(self):
        """One white for all, far from each colour of a health; where its contrast is low the dark line parts them."""
        bars = ["health-self", "health-ally", "plate-hostile", "plate-boss", "plate-neutral", "plate-tapped", "plate-unknown"]
        self.assertEqual([(r["from"], r["least"], "normal" in r) for r in LOOK["distance"] if r["tokens"] == ["health-absorb"]],
                         [(bars, 7, False), (CLASSES, 7, False), (WOUNDS, 10, False)])
        self.assertIn(("health-absorb", "vital-back"), {(t, on) for r in LOOK["contrast"] if r.get("kind") == "sign" and r["least"] == 3 for t in r["text"] for on in r["on"]})
        for theme in LOOK["themes"]:
            for palette in LOOK["palettes"]:
                self.assertEqual(colour_of(LOOK, theme, palette, "health-absorb"), "#FFFFFF")

    def test_the_colours_a_health_may_take_in_place_of_whose_it_is(self):
        """The classes and what is left of a health, and the four kinds of what harms: the same in every theme, seen on the bar and on its empty part."""
        groups = {g["id"]: g for g in LOOK["groups"]}
        self.assertEqual([groups[g]["tokens"] for g in ("class", "wound", "harm")], [CLASSES, WOUNDS, HARMS])
        self.assertTrue(all(groups[g]["shared"] and groups[g]["palette"] for g in ("class", "wound", "harm")))
        signs = {(t, on) for r in LOOK["contrast"] if r.get("kind") == "sign" and r["least"] == 3 and "veil" not in r for t in r["text"] for on in r["on"]}
        for fill in CLASSES + WOUNDS + ["health-self", "health-ally", "health-dead"]:
            self.assertTrue({(fill, "vital-back"), (fill, "health-trough")} <= signs, fill)
        for harm in HARMS:
            self.assertTrue({("on-state", harm), (harm, "vital-back")} <= signs, harm)
        least = {(tuple(r["tokens"]), "normal" in r): r["least"] for r in LOOK["distance"] if "from" not in r}
        self.assertEqual([least[tuple(g), n] for g, n in ((CLASSES, True), (CLASSES, False), (WOUNDS, False), (HARMS, False))], [10, 7, 10, 10])
        for theme in LOOK["themes"]:   # who sees every colour finds those of the game, and only the priest is not white
            found = {c[len("class-"):]: colour_of(LOOK, theme, "standard", c) for c in CLASSES}
            self.assertEqual({c: v for c, v in found.items() if v != GAME_CLASSES[c]}, {"priest": "#B9C1CC"})

    def test_the_heals_on_their_way(self):
        """In the colour of the health at half its strength (the owner, 2026-12-29): told from the health before them and from the empty bar after them."""
        at, fills = LOOK["veils"]["incoming"], ["health-self", "health-ally", *CLASSES, *WOUNDS]
        self.assertEqual(at, 0.5)
        beside = {t for r in LOOK["contrast"] if r.get("kind") == "fill" and r.get("veil") == "self" and r["at"] == at and r["on"] == ["health-trough"] for t in r["text"]}
        self.assertTrue(set(fills) <= beside)
        for theme in LOOK["themes"]:
            for palette in LOOK["palettes"]:
                for fill in fills:
                    empty = rgb(colour_of(LOOK, theme, palette, "health-trough"))
                    half = over(rgb(colour_of(LOOK, theme, palette, fill)), empty, at)
                    self.assertGreaterEqual(contrast(half, empty), LOOK["leastContrast"]["fill"], (theme["id"], palette, fill))

    def test_each_kind_of_harm_has_its_sign(self):
        """None is told by its colour alone, and what is on a button of the client is not painted again: the colours are the same everywhere."""
        self.assertEqual(sorted(token for token, _ in LOOK["harms"].values()), sorted(HARMS))
        self.assertEqual(len({sign for _, sign in LOOK["harms"].values()}), 4)
        for token in [*HARMS, "on-state", "vital-back"]:
            self.assertEqual(len({colour_of(LOOK, theme, palette, token) for theme in LOOK["themes"] for palette in LOOK["palettes"]}), 1, token)

    def test_what_is_left_of_a_health(self):
        """From the worst to the best, each colour once, inside the bar."""
        self.assertEqual([token for _, token in LOOK["woundScale"]], WOUNDS[::-1])
        stops = [at for at, _ in LOOK["woundScale"]]
        self.assertEqual(stops, sorted(set(stops)))
        self.assertTrue(0 < stops[0] and stops[-1] < 1)

    def test_the_players_own_level_is_yellow(self):
        """The owner, 2026-12-29: on every bar, and on the square of the frame."""
        self.assertEqual(LOOK["levelScale"]["own"], ["health-self", "health-self-back"])
        self.assertIn((["health-self"], "self", 4.5), [(r["text"], r.get("veil"), r["least"]) for r in LOOK["contrast"]])

    def test_the_square_of_a_frame(self):
        """Who it is and every number of a level are read on every ground of it, the colour of who it is over the dark one."""
        powers = LOOK["healthColours"]
        numbers = [n for n, _ in LOOK["levelScale"]["steps"]] + ["health-worth"]
        at = LOOK["veils"]["square"]
        rules = [(r["text"], r["veil"], r["least"]) for r in LOOK["contrast"] if r.get("veil") and r["on"] == ["vital-back"] and r["at"] == at]
        for who, token in powers.items():
            if who != "self":
                self.assertIn((numbers, token, 4.5), rules)
        self.assertIn((sorted(powers.values()), "self", 3), [(sorted(t), v, n) for t, v, n in rules])

    def test_the_resource_may_have_the_colour_of_the_health(self):
        """Rage under an enemy, mana under a friend, energy under you: the dark line between the two is what keeps them apart."""
        self.assertEqual({h for r in LOOK["distance"] for h in r["tokens"] + r.get("from", []) if h.startswith(("health-", "plate-"))
                          and any(v.startswith("vital-") for v in r["tokens"] + r.get("from", []))}, set())

    def test_on_is_not_the_colour_of_a_class(self):
        """The teal is far from every class. The colour of the theme is not: ADR 0004 names each one, with its number."""
        for theme in LOOK["themes"]:
            for name, colour in GAME_CLASSES.items():
                self.assertGreaterEqual(distance(theme["colours"]["control-active"], colour), 15, (theme["id"], name))
        near = []
        for theme in LOOK["themes"]:
            on = colour_of(LOOK, theme, "standard", "control-active", active="theme")
            near += [[theme["name"], name, f"{math.floor(distance(on, colour) * 10) / 10}"]
                     for name, colour in GAME_CLASSES.items() if distance(on, colour) < 15]
        page = rows(read("docs", "adr", "0004-the-rules-of-the-look.md"), "#### The theme's colour beside the classes")
        self.assertEqual(page[1:], near)

    def test_comet_is_greener_than_warden(self):
        page = rows(read("docs", "look.md"), "### Comet beside Warden")
        warden = {r[0].strip("`"): r[1].strip("`") for r in page[1:]}
        comet = LOOK["themes"][2]["colours"]

        def hue(colour):
            _, a, b = lab(rgb(colour))
            return math.degrees(math.atan2(b, a)) % 360   # 180 is green, 270 is blue
        steps = ["bg", "surface-1", "surface-2", "surface-3", "raised"]
        for s in steps:
            self.assertLess(hue(comet[s]), hue(warden[s]) - 5, s)
        for a, b in zip(steps, steps[1:]):
            self.assertGreaterEqual(contrast(rgb(comet[a]), rgb(comet[b])), 1.115, (a, b))


class Room(unittest.TestCase):
    """What comes later enters as data: a group of colours, a component, an extra theme."""

    def with_heat(self):
        look = copy.deepcopy(LOOK)
        like = {"heat-low": "level-2", "heat-mid": "level-3", "heat-high": "level-5"}
        look["groups"].append({"id": "heat", "palette": True, "tokens": list(like)})
        for theme in look["themes"]:
            for values in (theme["colours"], *theme["palettes"].values()):
                values.update({new: values[old] for new, old in like.items()})
        look["contrast"].append({"text": list(like), "on": ["bg", "surface-1"], "kind": "sign", "least": 3})
        look["distance"].append({"tokens": list(like), "least": 7})
        return look

    def test_a_new_group_enters_with_data_only(self):
        look = self.with_heat()
        self.assertEqual(missing_or_wrong(look) + unreadable(look) + too_close(look), [])
        self.assertIn("| `heat-mid` |", value_tables(look))

    def test_a_new_group_must_be_complete(self):
        look = self.with_heat()
        del look["themes"][2]["palettes"]["red-green"]["heat-mid"]
        self.assertEqual(missing_or_wrong(look), ["comet, red-green: no value for the token heat-mid"])
        look = self.with_heat()
        look["distance"].pop()
        self.assertEqual(missing_or_wrong(look), ["group heat: it changes for colour blindness and has no rule of distance"])
        look = self.with_heat()
        look["contrast"].pop()
        self.assertEqual(len(missing_or_wrong(look)), 3)
        self.assertIn("heat-low needs a rule of contrast", missing_or_wrong(look)[0])

    def test_a_new_component_enters_with_data_only(self):
        """It names states and sizes that are there, brings its own measures, and draws only permitted pairs."""
        dial = {"name": "Dial", "states": ["normal", "hover", "disabled"], "sizes": {"sm": {"height": 48}, "md": {"height": 96}},
                "draws": [("text-1", "surface-1"), ("control-active", "surface-2")]}
        self.assertEqual(wrong_component(LOOK, dial), [])
        dial.update(states=["melted"], sizes={"xxl": {}}, draws=[("accent", "level-1")])
        self.assertEqual(wrong_component(LOOK, dial), ["Dial: melted is not a state", "Dial: xxl is not a size",
                                                       "Dial: accent on level-1 is not allowed"])
        look = copy.deepcopy(LOOK)
        look["stateOrder"].insert(0, "melted")
        look["states"]["melted"] = {"layer": 0.2}
        look["sizeOrder"].append("xxl")
        dial["draws"] = []
        self.assertEqual(wrong_component(look, dial), [])

    def test_a_token_is_not_named_after_a_component(self):
        with open(os.path.join(ROOT, "docs", "catalogue.csv"), encoding="utf-8", newline="") as f:
            components = {r["component"].lower() for r in csv.DictReader(f)}
        for token in TOKENS:
            # A text is also a role, and so is an alert: the `alert-*` colours are those of the warnings over the game, older than the
            # component Alert (K3.12 gave it Bootstrap's name), which does not take them.
            words = set(token.split("-")) - {"text", "alert"}
            self.assertEqual(words & components, set(), token)

    def extra(self, **fields):
        look = copy.deepcopy(LOOK)
        theme = copy.deepcopy(look["themes"][0])
        theme.update(id="plate", name="Plate", extra=True, **fields)
        look["themes"].append(theme)
        return look

    LAYER = {"file": "ribbon", "size": 256, "colour": "accent", "opacity": 0.2, "move": "drift", "seconds": 14, "count": 3}

    def test_an_extra_theme_sets_shape_frame_font_and_what_moves(self):
        look = self.extra(shape={"button": 4, "window": 0}, font={"title": {"file": "Other-Bold", "game": "GameFontNormal"}},
                          ambient={"layers": [self.LAYER, dict(self.LAYER, file="flake", colour="text-1", move="rise", size=8, count=24)]},
                          frame={"line": "accent", "inner": "border", "corner": {"file": "corner-a", "size": 24, "colour": "accent"},
                                 "band": {"file": "band-a", "size": 64, "colour": "accent-2"}})
        self.assertEqual(missing_or_wrong(look), [])

    def test_an_extra_theme_sets_nothing_else(self):
        look = self.extra(shape={"button": 5, "wheel": 4}, frame={"line": "gold", "corner": {"file": "corner-a"}}, sizes={"row": 10},
                          font={"tilte": {"file": "a", "game": "b"}})
        self.assertEqual(missing_or_wrong(look), ["plate: font has no tilte", "plate: frame: corner cannot be {'file': 'corner-a'}",
                                                  "plate: frame: line cannot be gold", "plate: shape: button cannot be 5",
                                                  "plate: shape has no wheel", "plate: a theme cannot set sizes"])

    def test_what_moves_is_only_what_the_look_has(self):
        for key, value in (("colour", "gold"), ("move", "spin"), ("opacity", 2), ("seconds", 0), ("count", 1.5), ("speed", 3)):
            layers = [dict(self.LAYER, **{key: value})]
            self.assertEqual(missing_or_wrong(self.extra(ambient={"layers": layers})), [f"plate: ambient: layers cannot be {layers}"], key)
        self.assertEqual(missing_or_wrong(self.extra(ambient={"ribbons": True})), ["plate: ambient has no ribbons"])

    def test_extra_themes_come_after_the_family(self):
        look = self.extra()
        look["themes"].insert(0, look["themes"].pop())
        self.assertEqual(missing_or_wrong(look), [f"{t}: a theme of the family comes before the extra ones"
                                                  for t in ("nebula", "aurora", "comet")])

    def test_the_family_has_the_values_of_the_defaults(self):
        self.assertEqual([m for f, t in LOOK["themeMay"].items() for m in wrong_beside_colours(LOOK, f, LOOK[t])], [])
        for theme in LOOK["themes"]:
            if not theme.get("extra"):
                self.assertEqual(set(theme) & set(LOOK["themeMay"]), set(), theme["id"])


class Shapes(unittest.TestCase):
    def test_sizes(self):
        for kind, sizes in LOOK["sizes"].items():
            self.assertLessEqual(set(sizes), set(LOOK["sizeOrder"]), kind)
            self.assertLessEqual({"sm", "md"}, set(sizes), kind)
            for size, m in sizes.items():
                self.assertEqual(set(m) - set(sizes["md"]), set(), (kind, size))
                self.assertGreaterEqual(m.get("height", 99), sizes["sm"].get("height", 0), (kind, size))
                if "click" in m:
                    least = 32 if size != "sm" else 20 if kind == "row" else 24
                    self.assertGreaterEqual(m["click"], least, (kind, size))
                    self.assertGreaterEqual(m["click"], m["height"], (kind, size))
                if "font" in m:
                    self.assertIn(m["font"], LOOK["type"])
                for key in ("padding", "paddingIcon", "gap"):
                    self.assertIn(m.get(key, 4), LOOK["space"].values(), (kind, size, key))

    def test_texts(self):
        least = LOOK["leastText"]
        for name, t in LOOK["type"].items():
            self.assertIn(t["font"], LOOK["fonts"], name)
            # one exception, chosen by the owner: the numbers under your bar and your target's
            self.assertGreaterEqual(t["size"], 11 if name == "bar-number" else least["md"], name)
            self.assertGreaterEqual(t.get("sm", t["size"]), least["sm"], name)

    def test_states_and_radii(self):
        self.assertEqual(sorted(LOOK["stateOrder"]), sorted(LOOK["states"]))
        for name, state in LOOK["states"].items():
            for key in ("ring", "fill", "text", "line"):
                self.assertIn(state.get(key, "bg"), TOKENS, (name, key))
        self.assertEqual(set(LOOK["radius"].values()) - set(LOOK["radii"]), set())
        rules = {(r["veil"], r["at"]) for r in LOOK["contrast"] if "veil" in r}
        for least in (("text-1", LOOK["states"]["hover"]["layer"]), ("self", LOOK["veils"]["badge"]),
                      ("control-active", LOOK["veils"]["menuChosen"]), ("control-active", LOOK["veils"]["textSelected"]),
                      ("text-1", LOOK["states"]["disabled"]["fillOpacity"])):
            self.assertIn(least, rules)
        self.assertIn(LOOK["states"]["disabled"]["textOpacity"], {r.get("opacity") for r in LOOK["contrast"]})

    def test_the_marks_along_the_health(self):
        """Never more than 9 long and 40 short, whatever the greatest health is; and what the owner chose for the first scales."""
        m = LOOK["healthMarks"]

        def scale(health):
            if health <= m["little"]["upTo"]:
                return m["little"]["short"], m["little"]["short"] * m["longEvery"]
            short, limit = m["short"], m["upTo"]
            while health > limit:
                short, limit = short * m["times"], limit * m["times"]
            return short, short * m["longEvery"]

        def marks(health):
            short, long = scale(health)
            every = (health - 1) // short       # a mark at the very end of the bar is its edge
            return every - (health - 1) // long, (health - 1) // long
        self.assertEqual([scale(h) for h in (1, 100, 101, 10000, 10001, 100000, 100001)],
                         [(20, 100), (20, 100), (200, 1000), (200, 1000), (2000, 10000), (2000, 10000), (20000, 100000)])
        self.assertEqual([marks(h) for h in (61, 156, 9096, 10000)], [(3, 0), (0, 0), (36, 9), (40, 9)])
        worst = [marks(h) for h in [*range(1, 100001, 7), *(k * 10 ** n for n in range(2, 10) for k in range(1, 11))]]
        self.assertEqual((max(s for s, _ in worst), max(g for _, g in worst)), (40, 9))
        # in the small size short marks only up to a health of its own, and no two marks nearer than the rules say in either size
        self.assertEqual(m["shortUpTo"], {"sm": 1000})
        for size, measures_ in LOOK["sizes"]["healthBar"].items():
            length = measures_["width"] - 2
            for limit in (m["little"]["upTo"], m["shortUpTo"].get(size, m["upTo"]), m["upTo"]):
                short, long = scale(limit)
                every = long if limit > m["shortUpTo"].get(size, limit) else short
                self.assertGreaterEqual(length * every / limit, m["nearest"], (size, limit))

    def test_the_signs_of_a_bar(self):
        icons = {r[0].strip("`") for r in rows(read("docs", "look.md"), "## Icons") if r[0].startswith("`")}
        signs = LOOK["healthSigns"]
        drawn = [s for part in ("above", "shape", "loss") for s in signs[part].values()]
        drawn += [s for kind in signs["mark"].values() for s in kind.values()] + [signs["worth"]]
        names = [i for i, _ in drawn] + list(signs["who"].values())
        self.assertEqual(set(names) - icons, set())
        self.assertEqual({c for _, c in drawn} - set(TOKENS), set())
        self.assertEqual(len(names), len(set(names)), "a sign says one thing")
        self.assertEqual(len(signs["loss"]), 15)
        self.assertEqual(LOOK["healthCrowded"], ["numbers", "advice", "worth", "shortMarks", "mark", "resource", "name"])

    def test_the_rows_over_a_bar(self):
        rows_ = {r["id"]: r for r in LOOK["healthRows"]}
        self.assertEqual([r["id"] for r in LOOK["healthRows"]], ["name", "advice", "call"])
        # a row is centred on the health bar and stops short of the signs of armour and resistance, over the square
        for size, m in LOOK["sizes"]["healthBar"].items():
            past = m["square"] / 2 + .76 * m["mark"] + m["mark"] / 2 - m["square"]   # how far such a sign goes over the bar
            self.assertGreaterEqual(rows_["name"]["clear"], past, size)

    def test_the_measures_of_a_bar(self):
        """The proportions the owner approved: the square 1.2 times the two bars, the sign of a control as large as the square."""
        for size, m in LOOK["sizes"]["healthBar"].items():
            bars = m["height"] + 1 + m["resource"]
            self.assertTrue(1.2 <= m["square"] / bars <= 1.45, (size, m["square"] / bars))
            self.assertEqual(m["loss"], m["square"], size)
            self.assertGreater(m["percent"], m["loss"] / 2, "the sign does not touch the percentage")
            self.assertLess(m["lossIcon"] + 2 * m["ring"], m["loss"], "the ring does not touch the sign")

    def test_choices(self):
        choices = LOOK["choices"]
        self.assertEqual(choices["theme"]["default"], LOOK["themes"][0]["id"])
        self.assertEqual(choices["palette"]["default"], LOOK["palettes"][0])
        for key, c in choices.items():
            if isinstance(c.get("values"), list):
                self.assertIn(c["default"], c["values"], key)
        rows_ = {r[0].strip("`") for r in rows(read("docs", "look.md"), "### What the player chooses")[1:]}
        # three rows have no list of values: what is kept of one window, of one frame on the screen and of one table
        self.assertEqual(rows_, set(choices) | {"window.<id>", "frame.<id>", "table.<id>"})


class Page(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.page = read("docs", "look.md")

    def test_the_values_are_those_of_the_data(self):
        for table in (value_tables(LOOK), *size_tables(LOOK)):
            self.assertIn(table, self.page, "make the tables again with --tables")

    def test_what_changed_is_what_the_data_has(self):
        themes = {t["name"]: t for t in LOOK["themes"]}
        for row in rows(self.page, "## Where the values come from"):
            if len(row) == 5 and row[0] != "Theme, palette":
                name, _, palette = row[0].partition(", ")
                values = themes[name]["palettes"][palette] if palette else themes[name]["colours"]
                tokens, now = (re.findall(r"`([^`]+)`", cell) for cell in (row[1], row[3]))
                self.assertEqual([values[t] for t in tokens], now, row[0])

    def test_every_group_is_explained(self):
        groups = {r[0].strip("`") for r in rows(self.page, "### The groups")[1:]}
        self.assertEqual(groups, {g["id"] for g in LOOK["groups"]})

    def test_the_least_contrast_is_written(self):
        self.assertIn(f"{sum(len(r['text']) * len(r['on']) for r in LOOK['contrast'])} pairs", self.page)

    def test_an_icon_has_one_meaning(self):
        icons = [r for r in rows(self.page, "## Icons") if r[0].startswith("`")]
        for column in (0, 1):
            values = [r[column].lower() for r in icons]
            self.assertEqual([v for v in values if values.count(v) > 1], [])
        names = {r[0].strip("`") for r in icons}
        self.assertIn(f"{len(names)} icons", self.page)
        used = set(LOOK["signs"].values()) | {s["icon"] for s in LOOK["states"].values() if "icon" in s}
        self.assertEqual(used - names, set())


def print_measures():
    for t in LOOK["themes"]:
        for p in LOOK["palettes"]:
            for rule in LOOK["distance"]:
                d, a, b, eyes = closest(LOOK, t, p, rule)
                print(f"{t['id']:7} {p:12} {d:5.1f} of {least_of(rule, t, p):4}  {a} and {b}, {eyes or 'normal'} eyes")
            for high in (False, True):
                rest = min(contrasts(LOOK, t, p, high), key=lambda c: c[3] / c[4])
                print(f"{t['id']:7} {p:12} {rest[3]:5.2f} of {rest[4]:4}  {rest[1]} on {rest[2]}{', high contrast' if high else ''}")


if __name__ == "__main__":
    if "--tables" in sys.argv:
        print(*size_tables(LOOK), value_tables(LOOK), sep="\n\n")
    elif "--measures" in sys.argv:
        print_measures()
    else:
        unittest.main()
