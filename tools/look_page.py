"""Writes the page on which the owner approves the look (K2.2): build/look.html, one file that opens without a network.

Everything the page draws comes from UI/ThemeData.lua: colours, sizes, radii, states, spaces and sizes of the texts become CSS variables here,
and nothing else in this tool holds one (Tests/test_look_page.py). Two other sources give what is only compared or proposed: docs/look.md the
values of the theme Comet starts from and those Aurora had before its corrections, ADR 0004 the values of today and the colours proposed for
a player's bars.

  look_page.py             data -> CSS variables, fonts, icons, the file
  look/draw.py             the pieces and the 46 components, each with its cases
  look/samples.py          the windows, the decisions, the comparisons
  look/*.css, look/*.js    how a piece uses the variables, the frame of the page, the switches

Fonts and icons are not in the kit yet (K2.4). They are read, never written, from a git repository that has them: --media, or `media` in
tools/local.ini. Fonts: <any folder>/Media/Fonts/ at origin/main. Icons: Material Symbols Rounded in its git-ignored tools/.cache/, only when
the file is the one named below. Without them the page works and says what is missing.

Usage: python -X utf8 tools/look_page.py [--media <repository>] [--out <file>]
It needs the package lupa, and fontTools for the icons.
"""
import argparse
import base64
import configparser
import copy
import glob
import hashlib
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(ROOT, "tools"), os.path.join(ROOT, "Tests")]

import test_look as measures   # noqa: E402  the reading of the data file, the matrices and the distances
from look import samples   # noqa: E402

FULL = "9999px"        # "full": half the height, whatever the height is
LINE_HEIGHT = 1.3      # of a browser: the client has its own
SYMBOLS_SHA256 = "7e74e36533ccee12c2b81e75bfcf3ccf123d3bb7e7e46d65d94445f23db0c97c"   # github.com/google/material-design-icons, Apache 2.0
SYMBOLS = {"wght": 400, "GRAD": 0, "opsz": 24}

# What Material does not have, on a grid of 16: drawn from the same shapes the owner's addons use, same author, GPL-3.0. The final drawings come
# with K2.4.
OWN_ICONS = {
    "state_safe": '<path fill-rule="evenodd" d="M8 .8 14.6 3.2 14 9.4 8 15.4 2 9.4 1.4 3.2ZM5.4 7.1 4.1 8.4 7.1 11.5 12.1 6 10.7 4.8 7 8.8Z"/>',
    "state_warning": '<path fill-rule="evenodd" d="M8 .8 15.6 14.6H.4ZM7 5.2V10H9V5.2ZM7 11.2V13.2H9V11.2Z"/>',
    "state_danger": '<path fill-rule="evenodd" d="M4.9.6H11.1L15.4 4.9V11.1L11.1 15.4H4.9L.6 11.1V4.9ZM4.6 3.6V9.2H6.6V3.6ZM9.4 3.6V9.2H11.4V3.6ZM4.6 '
                    '10.6V12.6H6.6V10.6ZM9.4 10.6V12.6H11.4V10.6Z"/>',
    "state_unknown": '<circle cx="8" cy="8" r="6.6" fill="none" stroke="currentColor" stroke-width="1.6" stroke-dasharray="3.4 1.8"/>',
    "near_careful": '<circle cx="8" cy="8" r="6" fill="none" stroke="currentColor" stroke-width="1.9"/><path d="M2 8H14A6 6 0 0 1 2 8Z"/>',
    "near_may": '<path fill-rule="evenodd" d="M8 1A7 7 0 1 1 8 15 7 7 0 0 1 8 1ZM4.1 6.3V9.2L8 12.8 11.9 9.2V6.3L8 9.9Z"/>',
    "near_ghost": '<circle cx="8" cy="8" r="6" fill="none" stroke="currentColor" stroke-width="1.6" stroke-dasharray="2.4 2.3"/><circle cx="8" cy="8" r="2"/>',
}


def read(*path):
    with open(os.path.join(ROOT, *path), encoding="utf-8") as f:
        return f.read()


# --- the data as CSS variables ---------------------------------------------------------------------------------------------------

def value_of(look, theme, palette, token, high):
    """The value of a token with its opacity, as the head of the data file says."""
    token = look["highContrast"].get(token, token) if high else token
    for where in (theme, look["shared"]):
        for colours in (where["palettes"].get(palette, {}), where["colours"]):
            if token in colours:
                return colours[token]
    raise KeyError(token)


def css_colour(value):
    if isinstance(value, str):
        return value
    r, g, b = (int(value[0][i:i + 2], 16) for i in (1, 3, 5))
    return f"rgb({r} {g} {b} / {value[1]})"


def look_class(theme_id, palette, high):
    return f"l-{theme_id}-{palette}-{'high' if high else 'usual'}"


def css_looks(look, themes):
    """One class for each theme, palette and contrast."""
    tokens = [t for g in look["groups"] for t in g["tokens"]]
    out = []
    for theme in themes:
        for palette in look["palettes"]:
            for high in (False, True):
                values = "".join(f"--c-{t}:{css_colour(value_of(look, theme, palette, t, high))};" for t in tokens)
                bar = look["measures"]["highContrastBar"] if high else 0
                out.append(f".{look_class(theme['id'], palette, high)}{{{values}--bar-more:{bar}px;color-scheme:{'dark' if theme['dark'] else 'light'}}}")
    return "\n".join(out)


def css_font(look, name, size):
    """The `font` of a kind of text in a size of component."""
    t = look["type"][name]
    points = t.get("sm", t["size"]) if size == "sm" else t["size"]
    return f"{points}px/{LINE_HEIGHT} 'Kit {t['font']}',{'monospace' if t['font'].startswith('number') else 'sans-serif'}"


def css_sizes(look, scope=""):
    """One class for each size: the measures of every kind of thing, and every kind of text. A size a thing does not have is `md`."""
    out = []
    for size in look["sizeOrder"]:
        values = []
        for kind, sizes in look["sizes"].items():
            for key, v in {**sizes["md"], **sizes.get(size, {})}.items():
                values.append(f"--z-{kind}-{key}:{css_font(look, v, size if size in sizes else 'md') if key == 'font' else f'{v}px'};")
        for name, t in look["type"].items():
            values.append(f"--ty-{name}:{css_font(look, name, size)};")
        out.append(f"{scope}.z-{size}{{{''.join(values)}}}")
    return "\n".join(out)


def css_constants(look):
    """What is the same in every theme and size."""
    values = [f"--s-{k}:{v}px;" for k, v in look["space"].items()]
    values += [f"--r-{k}:{FULL if v == 'full' else f'{v}px'};" for k, v in look["radius"].items()]
    values += [f"--m-{k}:{v}px;" for k, v in look["measures"].items()]
    values += [f"--l-{k}:{v}px;" for k, v in look["line"].items()]
    values += [f"--v-{k}:{v * 100:g}%;" for k, v in look["veils"].items()]
    values += [f"--l-frame:{look['frame']['lineWidth']}px;"]
    for state, s in look["states"].items():
        for k, v in s.items():
            if isinstance(v, bool) or isinstance(v, str):
                continue
            unit = f"{v}px" if k.endswith("Width") or k == "ringGap" else str(v) if k == "shrink" else f"{v * 100:g}%"
            values.append(f"--st-{state}-{k}:{unit};")
    out = [f":root{{{''.join(values)}}}"]
    out += [f".ty-{n}{{font:var(--ty-{n})}}" + (f".ty-{n}{{text-transform:uppercase}}" if t.get("capitals") else "") for n, t in look["type"].items()]
    tokens = [t for g in look["groups"] for t in g["tokens"]]
    out += [f".ink-{t}{{color:var(--c-{t})}}.on-{t}{{background:var(--c-{t})}}" for t in tokens]
    line, light = look["frame"]["line"], look["frame"]["highlight"]
    out.append(f".win{{border-color:var(--c-{line})}}" + (".win::before{background:var(--c-highlight)}" if light else ""))
    return "\n".join(out)


def css_state_colours(look):
    """The tokens a state takes: a rule for each one that names some."""
    s = look["states"]

    def token(name, opacity=None):
        return f"color-mix(in srgb,var(--c-{name}) {opacity * 100:g}%,transparent)" if opacity else f"var(--c-{name})"
    d = s["disabled"]
    return (".look,.alt{"
            f"--on-fill:{token(s['on']['fill'])};--on-text:{token(s['on']['text'])};"
            f"--sel-fill:{token(s['selected']['fill'])};--sel-text:{token(s['selected']['text'])};"
            f"--ring:{token(s['focus']['ring'])};--err-line:{token(s['error']['line'])};"
            f"--ro-fill:{token(s['readonly']['fill'])};--ro-line:{token(s['readonly']['line'])};"
            f"--off-fill:{token(d['fill'], d['fillOpacity'])};--off-text:{token(d['text'], d['textOpacity'])};"
            f"--menu-chosen:{token('control-active', look['veils']['menuChosen'])};--text-chosen:{token('control-active', look['veils']['textSelected'])}}}")


# --- what is compared -------------------------------------------------------------------------------------------------------------

def older_theme(look, rules):
    """The theme Comet starts from: Comet with the values of the table of docs/look.md. (name, theme)"""
    title = re.search(r"^### Comet beside (\w+)$", rules, re.M)
    theme = copy.deepcopy(next(t for t in look["themes"] if t["id"] == "comet"))
    theme.update(id="before-comet", name=title[1])
    rows = [r for r in measures.rows(rules, title[0]) if r[1].startswith("`#")]
    for name, was, _ in rows:
        token, _, palette = name.partition(", ")
        colour, _, opacity = was.partition(" ")
        value = colour.strip("`") if not opacity else [colour.strip("`"), int(opacity.split()[0]) / 100]
        (theme["palettes"][palette] if palette else theme["colours"])[token.strip("`")] = value
    return theme


def theme_before(look, rules):
    """Aurora as it was before the corrections of K2.2, from the table of what changed in docs/look.md, and the changes:
    (theme, {palette or "": {token: (was, is)}})."""
    theme = copy.deepcopy(next(t for t in look["themes"] if t["id"] == "aurora"))
    theme.update(id="aurora-before", name="Aurora")
    changes = {}
    for who, tokens, was, now, why in (r for r in measures.rows(rules, "## Where the values come from") if len(r) == 5):
        name, _, palette = who.partition(", ")
        if name != "Aurora" or not why.startswith("K2.2"):
            continue
        values = theme["palettes"][palette] if palette else theme["colours"]
        for token, old, new in zip(*(re.findall(r"`([^`]+)`", cell) for cell in (tokens, was, now))):
            values[token] = old
            changes.setdefault(palette, {})[token] = (old, new)
    return theme, changes


def with_vital(look, decision):
    """The look with the group ADR 0004 proposes for a player's bars, as if it were in the data file: a copy."""
    title = "### The colours of a player's bars (proposed)"
    rows = measures.rows(decision, title)[1:]
    tokens = [r[0].strip("`") for r in rows]
    other = copy.deepcopy(look)
    other["groups"].append({"id": "vital", "shared": True, "palette": True, "tokens": tokens})
    for row in rows:
        token, usual = row[0].strip("`"), row[1].strip("`")
        other["shared"]["colours"][token] = usual
        for palette, cell in zip(look["palettes"][1:], row[2:]):
            other["shared"]["palettes"][palette][token] = usual if cell == "same" else cell.strip("`")
    fills = [t for t in tokens if t != "vital-back"]
    other["contrast"].append({"text": fills, "on": ["vital-back"], "kind": "sign", "least": look["leastContrast"]["sign"]})
    other["distance"].append({"tokens": fills, "least": 10})
    return other


def as_today(look, decision):
    """The look with the smallest texts and the disabled opacity the addons have today, from the table of ADR 0004."""
    sm, md = (int(n) for n in re.search(r"(\d+) and (\d+) in a large window", decision).groups())
    other = copy.deepcopy(look)
    for t in other["type"].values():
        t["size"] = md if t["size"] == look["leastText"]["md"] else t["size"]
        if "sm" in t:
            t["sm"] = sm if t["sm"] == look["leastText"]["sm"] else t["sm"]
    other["states"]["disabled"]["textOpacity"] = int(re.search(r"at (\d+) % a text", decision)[1]) / 100
    other["leastText"].update(md=md, sm=sm)
    return other


# --- fonts and icons ----------------------------------------------------------------------------------------------------------------

def git_show(repository, *arguments):
    done = subprocess.run(["git", "-C", repository, *arguments], capture_output=True)
    return done.stdout if done.returncode == 0 else None


def read_fonts(look, repository):
    """{file: bytes} of the fonts that are there."""
    if not repository:
        return {}
    listed = (git_show(repository, "ls-tree", "-r", "--name-only", "origin/main") or b"").decode("utf-8", "replace").splitlines()
    found = {}
    for font in look["fonts"].values():
        path = next((p for p in listed if p.endswith(f"Media/Fonts/{font['file']}.ttf")), None)
        data = git_show(repository, "show", f"origin/main:{path}") if path else None
        if data:
            found[font["file"]] = data
    return found


def css_fonts(look, fonts):
    return "\n".join(f"@font-face{{font-family:'Kit {n}';src:url(data:font/ttf;base64,{base64.b64encode(fonts[f['file']]).decode()})}}"
                     for n, f in look["fonts"].items() if f["file"] in fonts)


def symbols_file(repository):
    """The font of Material Symbols in the cache of the repository, or None when it is not there or is another one."""
    for path in glob.glob(os.path.join(glob.escape(repository), "tools", ".cache", "material-symbols", "*", "MaterialSymbolsRounded*.ttf")) if repository else ():
        with open(path, "rb") as f:
            if hashlib.sha256(f.read()).hexdigest() == SYMBOLS_SHA256:
                return path
    return None


def draw_symbols(names, path):
    """{(name, filled): drawing} of the Material icons, at the weight of the rules."""
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.ttLib import TTFont
    found = {}
    with TTFont(path, lazy=True) as font:
        with open(re.sub(r"\.ttf$", ".codepoints", path), encoding="utf-8") as f:
            points = dict(line.split() for line in f if line.strip())
        glyphs, units = font.getBestCmap(), font["head"].unitsPerEm
        sets = {filled: font.getGlyphSet(location={"FILL": int(filled), **SYMBOLS}) for filled in (False, True)}
        for name, filled in names:
            glyph = glyphs.get(int(points.get(name, "0"), 16))
            if glyph:
                pen = SVGPathPen(sets[filled], ntos=lambda v: str(round(v)))
                sets[filled][glyph].draw(pen)
                found[name, filled] = (units, f'<path transform="matrix(1 0 0 -1 0 {units})" d="{pen.getCommands()}"/>')
    return found


def sprite(body, repository):
    """The drawings of the icons the page uses, and the names of those that are missing."""
    used = sorted({(n, bool(f)) for n, f in re.findall(r'href="#i-([a-z0-9_]+)(-f)?"', body)})
    drawings = {(n, f): (16, OWN_ICONS[n]) for n, f in used if n in OWN_ICONS}
    path = symbols_file(repository)
    if path:
        try:
            drawings |= draw_symbols([u for u in used if u[0] not in OWN_ICONS], path)
        except ImportError:
            print("look_page: without fontTools the page has no icons", file=sys.stderr)
    missing = [u for u in used if u not in drawings]
    empty = (16, '<rect x="3" y="3" width="10" height="10" fill="none" stroke="currentColor" stroke-dasharray="2 2"/>')
    symbols = "".join('<symbol id="i-{}{}" viewBox="0 0 {} {}">{}</symbol>'.format(n, "-f" if f else "", *[drawings.get((n, f), empty)[0]] * 2,
                                                                                  drawings.get((n, f), empty)[1]) for n, f in used)
    return symbols, sorted({n for n, _ in missing})


def eye_filters():
    """The matrices of Tests/test_look.py as filters of the page. SVG works in linear RGB, as they do."""
    return "".join(f'<filter id="eyes-{n}" color-interpolation-filters="linearRGB"><feColorMatrix values="'
                   + " ".join(" ".join(map(str, row)) + " 0 0" for row in m) + ' 0 0 0 1 0"/></filter>' for n, m in measures.MATRICES.items())


# --- the page -----------------------------------------------------------------------------------------------------------------------

def build(source, media=None):
    """The whole page from the text of UI/ThemeData.lua."""
    look = measures.plain(measures.run_lua(source)[0]["Kit"]["ThemeData"])
    rules, decision = read("docs", "look.md"), read("docs", "adr", "0004-the-rules-of-the-look.md")
    older = older_theme(look, rules)
    before, corrections = theme_before(look, rules)
    proposed = with_vital(look, decision)
    today = as_today(look, decision)
    fonts = read_fonts(look, media)
    missing_fonts = sorted({f["file"] for f in look["fonts"].values()} - set(fonts))
    page = samples.Page(look, older, before, corrections, today, measures, look_class)
    body = samples.body(page)
    symbols, missing_icons = sprite(body, media)
    body = body.replace(samples.MISSING, samples.missing_note(missing_fonts, missing_icons))
    today_state = f".alt-today{{--st-disabled-textOpacity:{today['states']['disabled']['textOpacity'] * 100:g}%}}"
    round_ = look["radius"]["tableHeader"]
    fields = ("field", "select", "menu", "choiceChip")
    css = [css_fonts(look, fonts), css_constants(proposed), css_looks(proposed, [*look["themes"], older, before]), css_sizes(look),
           css_state_colours(look), css_sizes(today, ".alt-today "), css_sizes(today, ".alt-today"), today_state,
           css_state_colours(today).replace(".look,.alt{", ".alt-today{"),
           ".alt-accent{--c-control-active:var(--c-accent);--on-text:var(--c-on-accent)}",
           f".alt-round{{{''.join(f'--r-{k}:{round_}px;' for k in fields)}--r-checkbox:{look['radius']['snackbar']}px}}",
           read("tools", "look", "kit.css"), read("tools", "look", "page.css")]
    first = look_class(look["choices"]["theme"]["default"], look["choices"]["palette"]["default"], look["choices"]["highContrast"]["default"])
    return ('<!DOCTYPE html>\n<html lang="it"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f"<title>Aspetto del kit</title><style>\n{chr(10).join(css)}\n</style></head>\n"
            f'<body class="look z-md effects moves {first}">'
            f'<svg width="0" height="0" class="hidden"><defs>{eye_filters()}</defs>{symbols}</svg>\n{body}\n'
            f"<script>\n{read('tools', 'look', 'page.js')}\n</script></body></html>\n")


def media_folder(option):
    config = configparser.ConfigParser(interpolation=None)
    config.read(os.path.join(ROOT, "tools", "local.ini"), encoding="utf-8-sig")
    return option or config.get("paths", "media", fallback="") or None


def main():
    parser = argparse.ArgumentParser(description="Writes the page on which the owner approves the look.")
    parser.add_argument("--media", help="a git repository with the fonts and the icons, only read")
    parser.add_argument("--out", default=os.path.join(ROOT, "build", "look.html"))
    options = parser.parse_args()
    media = media_folder(options.media)
    if not media:
        print("look_page: no --media and no `media` in tools/local.ini: the page will have no fonts and no icons", file=sys.stderr)
    page = build(read("UI", "ThemeData.lua"), media)
    os.makedirs(os.path.dirname(os.path.abspath(options.out)), exist_ok=True)
    with open(options.out, "w", encoding="utf-8", newline="\n") as f:
        f.write(page)
    print(f"{os.path.abspath(options.out)}  {len(page) // 1024} KB")


if __name__ == "__main__":
    main()
