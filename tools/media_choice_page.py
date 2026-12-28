"""Writes the page from which the owner chooses the icons and the fonts to add (K3.15): docs/media-choices.html, one file that opens
without a network. It proposes: nothing of it is in Media/, in UI/ or in a package until the owner says yes.

  media_choice_data.py    what is proposed, and the pins of its sources
  media_choice_page.py    the drawings, the weights, the file
  look/choices.css        where things are; the colours are those of UI/ThemeData.lua

Usage: python -X utf8 tools/media_choice_page.py [--cache <folder>] [--offline] [--out <file>]
It needs the packages lupa and fontTools. The sources (google/fonts and google/material-design-icons at the commits of
media_sources.py, twbs/icons) are downloaded once into the cache and checked against their SHA-256. The words are in Italian.
"""
import argparse
import base64
import html
import io
import os
import re
import sys
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(ROOT, "tools"), os.path.join(ROOT, "Tests")]

import look_page   # noqa: E402
import make_fonts   # noqa: E402
import media_choice_data as data   # noqa: E402
import media_sources as sources   # noqa: E402
import test_look as measures   # noqa: E402

OUT = os.path.join(ROOT, "docs", "media-choices.html")
NAMES = [f"F{i + 1}" for i in range(len(data.FONTS))]

# --- the words of the samples ----------------------------------------------------------------------------------------------------

TITLE = "Banca di gilda"
BODY = "Sei lingotti di torio sono pronti: passa a ritirarli prima di sera, perché più tardi città e banca chiudono."
LABEL = "Chiedi il prelievo"
SMALL = "Aggiornato un minuto fa · 12 oggetti, già così"
FIGURES = "1.204 · 9.999 · 00:41 · 87 %"
CONFUSED = "Il1| O0 Ss5 B8 rn m cl d"
RUSSIAN = "Банк гильдии: 12 предметов, всё готово"
BOOK = "Il libro delle imprese"
BIG = "Nuovo livello"
WORTH = "9096"
BAR = "5.9K / 9.1K · 2.8K"
ROWS = (("Frammento d'anima maggiore", "12", "3 min"), ("Pozione di rigenerazione superiore", "5", "1 g"), ("Lingotto di torio incantato", "20", "12 g"))
HEAD = ("Oggetto", "N.", "Scade")
# what the width of a font is measured on
MEASURE = {"text": BODY, "narrow": BODY, "title": "BANCA DI GILDA", "number": FIGURES + BAR}
TODAY = {"text": "Outfit-Regular", "narrow": "Outfit-Regular", "title": "Orbitron-Bold", "number": "JetBrainsMono-Regular"}
TODAY_STYLES = {
    "text": (("Outfit-Regular", 400), ("Outfit-Medium", 500), ("Outfit-SemiBold", 600)),
    "narrow": (("Outfit-Regular", 400), ("Outfit-Medium", 500), ("Outfit-SemiBold", 600)),
    "title": (("Orbitron-Bold", 700),),
    "number": (("JetBrainsMono-Regular", 400), ("JetBrainsMono-Medium", 500)),
}
ROLE_WORDS = {"text": "testi", "narrow": "tabelle", "title": "titoli", "number": "numeri"}
LANGUAGES = (
    ("italiano", "àèéìòùÈ"), ("tedesco", "äöüßÄÖÜ"), ("francese", "àâçéèêëîïôœùûüŒ«»"), ("spagnolo", "áéíóúñü¿¡"), ("portoghese", "ãõáâàçéêíóôú"),
    ("polacco", "ąćęłńóśźżĄĆĘŁŃŚŹŻ"), ("ceco", "áčďéěíňóřšťúůýž"), ("ungherese", "őűŐŰ"), ("turco", "ğışİĞŞ"), ("romeno", "ășțâîȘȚ"),
    ("nordiche", "åæøÅÆØ"), ("russo", "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя"), ("greco", "ΑΒΓΔΩαβγδω"),
)
LABEL_OPTIONS = {
    "A": ("I due fogli di oggi, alti il doppio", "512×1024 e 1024×2048: 800 celle. Cambia solo make_icons.py (oggi fa solo fogli quadrati) e le prove."),
    "B": ("Fogli quadrati più grandi", "1024×1024 e 2048×2048: 1600 celle. Lo fa già lo strumento, ma pesa 4 volte."),
    "C": ("Un secondo foglio solo per le nuove", "Lo prende solo l'addon che vuole. Serve codice nuovo in Media.lua, IconData.lua e nel pacchetto."),
    "D": ("Celle più piccole, 20 e 40 px", "576 celle negli stessi fogli, niente MB in più: ma le icone si disegnano meno nitide."),
}


def esc(text):
    return html.escape(text, quote=True)


# --- the drawings -----------------------------------------------------------------------------------------------------------------

def svg(symbols, key, size, label=""):
    units, inside = symbols[key]
    title = f'<title>{esc(label)}</title>' if label else ""
    return f'<svg width="{size}" height="{size}" viewBox="0 0 {units} {units}" aria-hidden="true">{title}{inside}</svg>'


def bootstrap_drawing(text):
    """(units, what is inside the <svg>) of a drawing of Bootstrap Icons."""
    view = re.search(r'viewBox="0 0 (\d+) \1"', text)
    inside = re.search(r"<svg[^>]*>(.*)</svg>", text, re.S)
    return int(view[1]), re.sub(r"\s*\n\s*", "", inside[1])


def drawings(cache, download):
    """{(name, filled): (units, svg)} of every icon of the page, and of the few of the two styles."""
    sources.fetch("symbols-font", cache, download)
    sources.fetch("symbols-codepoints", cache, download)
    sources.fetch("outlined-font", cache, download)
    sources.fetch("outlined-codepoints", cache, download)
    listed = data.icons()
    material = [(n, f) for _, _, n, _, filled, _ in listed if n not in data.BOOTSTRAP for f in (False, *([True] if filled else []))]
    material += [(near, False) for near in data.BOOTSTRAP.values()] + [(n, False) for n in data.STYLES]
    found = look_page.draw_symbols(sorted(set(material)), sources.cached_path("symbols-font", cache))
    outlined = look_page.draw_symbols([(n, False) for n in data.STYLES], sources.cached_path("outlined-font", cache))
    found.update({("outlined:" + n, False): v for (n, _), v in outlined.items()})
    for name in data.BOOTSTRAP:
        found[name, False] = bootstrap_drawing(sources.fetch("bootstrap-" + name, cache, download).decode("utf-8"))
    missing = [u for u in set(material) if u not in found] + [(n, False) for n in data.STYLES if ("outlined:" + n, False) not in found]
    if missing:
        raise SystemExit(f"Material Symbols has no drawing for {sorted(missing)}")
    same = [n for _, _, n, _, filled, _ in listed if filled and found[n, False] == found[n, True]]
    if same:
        raise SystemExit(f"the filled form draws the same as the outlined one: {same}")
    return found


# --- the weights of the icons -----------------------------------------------------------------------------------------------------

def new_cells(recommended_only):
    """How many cells the icons of the page would add: each one at rest, and its filled form when it has one."""
    return sum(1 + filled for _, _, _, recommended, filled, _ in data.icons() if recommended or not recommended_only)


# --- the fonts --------------------------------------------------------------------------------------------------------------------

def static(source_font, weight):
    """One style of a family: an instance of the variable font, or the file as it is."""
    from fontTools.ttLib import TTFont
    if weight is None:
        return TTFont(io.BytesIO(source_font), recalcTimestamp=False)
    return make_fonts.instance(source_font, weight)


def kit_cut(source_font, weight, keep=None):
    """The bytes of a style, cut as make_fonts.py cuts Outfit and JetBrains Mono, or to `keep` for the page."""
    font = static(source_font, weight)
    make_fonts.cut(font, keep or make_fonts.LATIN_TEXT, [0, 1, 2, 3, 4, 5, 6, 13, 14], ["kern", "liga", "calt", "tnum", "ccmp", "locl"])
    return make_fonts.saved(font)


def width_of(font_bytes, text):
    from fontTools.ttLib import TTFont
    font = TTFont(io.BytesIO(font_bytes))
    cmap, hmtx, upm = font.getBestCmap(), font["hmtx"], font["head"].unitsPerEm
    return sum(hmtx[cmap.get(ord(c), ".notdef")][0] for c in text) / upm


def used_characters():
    words = [TITLE, BODY, LABEL, SMALL, FIGURES, CONFUSED, RUSSIAN, BOOK, BIG, WORTH, BAR, *HEAD, *(c for row in ROWS for c in row), "0123456789…"]
    return {ord(c) for w in words for c in w + w.upper()}


def media(name):
    with open(os.path.join(ROOT, "Media", "Fonts", name + ".ttf"), "rb") as f:
        return f.read()


def fonts(cache, download):
    """What the page needs of each family: facts, weights, and the styles cut to the letters of the samples."""
    from fontTools.ttLib import TTFont
    keep, out = used_characters(), []
    for code, name, folder, styles, role, recommended, character, note in data.FONTS:
        raw = {style: sources.fetch(key, cache, download) for style, (key, _) in styles.items()}
        licence = sources.fetch(folder + "-OFL", cache, download).decode("utf-8", "replace")
        first = TTFont(io.BytesIO(raw[next(iter(raw))]))
        cmap = first.getBestCmap()
        regular = next(iter(styles))
        weight = styles[regular][1]
        hmtx = static(raw[regular], weight)["hmtx"]
        digits = {hmtx[cmap[ord(c)]][0] for c in "0123456789"}
        cut = {style: kit_cut(raw[style], w) for style, (_, w) in styles.items()}
        all_widths = width_of(kit_cut(raw[regular], weight), MEASURE[role]) / width_of(media(TODAY[role]), MEASURE[role])
        out.append({
            "code": code, "name": name, "folder": folder, "role": role, "recommended": recommended, "character": character, "note": note,
            "copyright": licence.split("\n")[0].strip(), "licence": licence,
            "languages": [(who, all(ord(c) in cmap for c in letters)) for who, letters in LANGUAGES],
            "digits": len(digits) == 1,
            "disk": sum(len(b) for b in cut.values()), "zip": sum(len(zlib.compress(b, 9)) for b in cut.values()),
            "styles": [style for style in styles], "width": all_widths,
            "page": {w or 700: kit_cut(raw[style], w, keep) for style, (_, w) in styles.items()},
        })
    return out


def today_fonts():
    keep = used_characters()
    out = {}
    for name in ("Outfit-Regular", "Outfit-Medium", "Outfit-SemiBold", "JetBrainsMono-Regular", "JetBrainsMono-Medium"):
        out[name] = kit_cut(media(name), None, keep)
    out["Orbitron-Bold"] = media("Orbitron-Bold")   # whole: its name is reserved, it is not cut
    return out


def face(family, weight, font_bytes):
    return (f"@font-face{{font-family:'{family}';font-weight:{weight};"
            f"src:url(data:font/ttf;base64,{base64.b64encode(font_bytes).decode()}) format('truetype')}}")


def font_faces(listed):
    css = []
    now = today_fonts()
    css += [face("Kit text", 400, now["Outfit-Regular"]), face("Kit text-medium", 500, now["Outfit-Medium"]),
            face("Kit text-strong", 600, now["Outfit-SemiBold"]), face("Kit number", 400, now["JetBrainsMono-Regular"]),
            face("Kit number-medium", 500, now["JetBrainsMono-Medium"]), face("Kit title", 700, now["Orbitron-Bold"]),
            face("now-text", 400, now["Outfit-Regular"]), face("now-text", 500, now["Outfit-Medium"]), face("now-text", 600, now["Outfit-SemiBold"]),
            face("now-number", 400, now["JetBrainsMono-Regular"]), face("now-number", 500, now["JetBrainsMono-Medium"]),
            face("now-title", 700, now["Orbitron-Bold"])]
    for one in listed:
        css += [face("new-" + one["code"], weight, b) for weight, b in one["page"].items()]
    return "".join(css)


def line(text, family, weight, size, cls="", up=False):
    style = f"font-family:'{family}';font-weight:{weight};font-size:{size}px;line-height:1.35" + (";text-transform:uppercase" if up else "")
    return f'<div class="{cls}" style="{style}">{esc(text)}</div>'


def table(family, weights_):
    head = "".join(f'<span class="head{" r" if i else ""}">{esc(h)}</span>' for i, h in enumerate(HEAD))
    rows = "".join(f'<span>{esc(a)}</span><span class="r">{b}</span><span class="r">{esc(c)}</span>' for a, b, c in ROWS)
    return f'<div class="mini-table" style="font-family:\'{family}\';font-weight:{weights_[0]}">{head}{rows}</div>'


def sample(role, family, one=None):
    """One side of a comparison: the words of this role, in this family. `one` is the family of the page, or None for today's."""
    weights_ = sorted(one["page"]) if one else {"now-text": [400, 500, 600], "now-number": [400, 500], "now-title": [700]}[family]
    low, mid, high = weights_[0], weights_[min(1, len(weights_) - 1)], weights_[-1]
    russian = one is not None and dict(one["languages"])["russo"]
    out = []
    if role == "text":
        out += [line(TITLE, family, high, 18), line(BODY, family, low, 13, "wraps"), line(LABEL, family, mid, 13), line(SMALL, family, low, 12, "t2"),
                line(SMALL, family, low, 10, "t3"), line(FIGURES, family, low, 13), line(CONFUSED, family, low, 13)]
    elif role == "narrow":
        out += [table(family, weights_), line(SMALL, family, low, 10, "t3"), line(FIGURES, family, low, 13), line(CONFUSED, family, low, 13)]
    elif role == "title":
        out += [line(BOOK, family, high, 22, up=True), line(BIG, family, high, 28, up=True), line(TITLE, family, high, 18, up=True),
                line(TITLE, family, high, 15, up=True), line(CONFUSED, family, high, 15)]
    else:
        out += [line(WORTH, family, high, 28), line(FIGURES, family, mid, 13), line(FIGURES, family, low, 12, "t2"), line(BAR, family, low, 11, "bar-number"),
                line(BAR, family, low, 10, "t3"), line(CONFUSED, family, low, 13)]
    if russian and role in ("text", "narrow"):
        out.append(line(RUSSIAN, family, low, 13))
    return "".join(out)


def font_card(one, themes):
    role = one["role"]
    now = {"text": "now-text", "narrow": "now-text", "title": "now-title", "number": "now-number"}[role]
    now_name = {"text": "Outfit", "narrow": "Outfit", "title": "Orbitron", "number": "JetBrains Mono"}[role]
    tag = '<span class="tag rec">raccomandata</span>' if one["recommended"] else '<span class="tag">facoltativa</span>'
    langs = "".join(f'<span class="{"" if has else "no"}">{esc(who)}</span>' for who, has in one["languages"])
    boxes = "".join(
        f'<div class="theme t-{t["id"]}"><div class="label">Tema {esc(t["name"])}</div>'
        f'<div class="side"><div class="who">Oggi · {now_name}</div>{sample(role, now)}</div>'
        f'<div class="side"><div class="who">{one["code"]} · {esc(one["name"])}</div>{sample(role, "new-" + one["code"], one)}</div></div>' for t in themes)
    percent = round((one["width"] - 1) * 100)
    change = f"{percent:+d} %".replace("-", "−") if percent else "uguale"
    facts = (f'<span>Licenza SIL OFL 1.1</span><span>Peso: {kb(one["disk"])} su disco, {kb(one["zip"])} compressa ({", ".join(one["styles"])})</span>'
             f'<span>Larghezza rispetto a {now_name}: {change}</span><span>Cifre larghe uguali: {"sì" if one["digits"] else "no"}</span>')
    return (f'<article class="card" id="{one["code"]}" data-font="{one["code"]}"><h3><span class="n">{one["code"]}</span> {esc(one["name"])} '
            f'· per {ROLE_WORDS[role]} {tag}</h3><p>{esc(one["character"])} <span class="muted">{esc(one["note"])}</span></p>'
            f'<div class="facts">{facts}</div><div class="facts langs">{langs}</div><div class="themes">{boxes}</div>'
            f'<div class="faint">{esc(one["copyright"])}</div></article>')


# --- the sections -----------------------------------------------------------------------------------------------------------------

def mb(n):
    return f"{n / 1_000_000:.2f} MB".replace(".", ",")


def kb(n):
    return f"{n / 1000:.0f} KB"


def icon_card(found, number, name, recommended, filled, meaning):
    drawn = svg(found, (name, False), 40, name) + svg(found, (name, False), 24) + svg(found, (name, False), 16)
    if filled:
        drawn += f'<span class="was">piena {svg(found, (name, True), 24)}</span>'
    if name in data.BOOTSTRAP:
        near = data.BOOTSTRAP[name]
        drawn += f'<span class="was">Material: {esc(near)} {svg(found, (near, False), 24)}</span>'
    source = "Bootstrap" if name in data.BOOTSTRAP else "Material"
    tag = '<span class="tag rec">raccomandata</span>' if recommended else '<span class="tag">facoltativa</span>'
    return (f'<div class="icon{" rec" if recommended else ""}" data-icon="{number}"><span class="n">{number}</span><span class="name">{esc(name)} · {source} {tag}</span>'
            f'<div class="drawings">{drawn}</div><div class="meaning">{esc(meaning)}</div></div>')


def icon_section(found):
    listed = data.icons()
    out = []
    for group, (title, why, _) in enumerate(data.GROUPS):
        cards = "".join(icon_card(found, n, name, rec, filled, meaning) for n, g, name, rec, filled, meaning in listed if g == group)
        numbers = [n for n, g, *_ in listed if g == group]
        out.append(f'<h3 class="question">{esc(title)} <span class="faint">({numbers[0]}–{numbers[-1]})</span></h3><p class="muted">{esc(why)}</p>'
                   f'<div class="grid">{cards}</div>')
    return "".join(out)


def styles_section(found):
    rows = "".join(f'<tr><th>{word}</th>' + "".join(f"<td>{svg(found, (prefix + n, False), 56, n)}</td>" for n in data.STYLES) + "</tr>"
                   for word, prefix in (("Rounded (oggi)", ""), ("Outlined", "outlined:")))
    return ('<div class="card"><h3>Perché Rounded e non Outlined</h3><p>Il link che hai dato apre lo stile <i>Outlined</i>. Qui le stesse icone nei due stili. '
            'La differenza è negli angoli: Rounded li ha tondi, Outlined a spigolo. Consiglio di restare su <b>Rounded</b>: le 238 icone di oggi sono così, gli angoli tondi vanno con i pulsanti tondi, e un misto si nota.</p>'
            f'<div class="wide"><table class="styles">{rows}</table></div></div>')


def weight_section(rec, total):
    sizes, used = data.WEIGHTS, data.USED
    counts = {"rec": new_cells(True), "all": new_cells(False)}

    def row(name, key, option_):
        holds, files, disk, zipped = option_
        pixels = " · ".join(f"{w}×{h}" for w, h in files)
        cells = used + counts.get(key, 0)
        return (f'<tr><th>{name}</th><td class="num">{cells}</td><td class="num">{holds}</td><td>{pixels}</td>'
                f'<td class="num">{mb(disk)}</td><td class="num">{mb(zipped)}</td></tr>')

    rows = [row("Oggi", "", sizes["today"][""])]
    for letter, (words, _) in LABEL_OPTIONS.items():
        for key, what in (("rec", f"le {rec} raccomandate"), ("all", f"tutte le {total}")):
            if key in sizes[letter]:
                rows.append(row(f"{letter}. {words} — {what}", key, sizes[letter][key]))
    listed = "".join(f"<p><b>{letter}. {esc(words)}.</b> <span class=\"muted\">{esc(why)}</span></p>" for letter, (words, why) in LABEL_OPTIONS.items())
    free = 400 - used
    return (f'<p>Oggi i due fogli tengono 400 celle e ne usano {used}: <b>ne restano {free}</b>. Le {rec} raccomandate con la loro forma piena ne '
            f'vogliono {counts["rec"]}: senza cambiare niente non ci stanno.</p>'
            f'<div class="wide"><table><tr><th>Modo</th><th class="num">Celle usate</th><th class="num">Celle che tiene</th><th>Fogli (pixel)</th>'
            f'<th class="num">Su disco, per addon</th><th class="num">Nello zip</th></tr>{"".join(rows)}</table></div>{listed}'
            '<p><b>Consiglio A.</b> <span class="muted">È il cambiamento più piccolo (Media.lua legge già larghezza e altezza di ogni foglio) e lascia '
            'posto per le prossime. Pesa il doppio su disco e in memoria video, ma nello scaricamento poco, perché i fogli sono quasi vuoti. Se il peso su '
            f'disco conta di più, C aggiunge {mb(sizes["C"]["rec"][2] - sizes["today"][""][2])} invece di {mb(sizes["A"]["rec"][2] - sizes["today"][""][2])}, '
            'ma vuole più codice. Non provato nel gioco: un foglio non quadrato con lati a potenze '
            'di due è il formato normale del client.</span></p>')


def summary(listed):
    rows = "".join(
        f'<tr><th><a href="#{o["code"]}">{o["code"]}</a></th><td>{esc(o["name"])}</td><td>{ROLE_WORDS[o["role"]]}</td>'
        f'<td>{"raccomandata" if o["recommended"] else "facoltativa"}</td><td class="num">{kb(o["disk"])}</td><td class="num">{kb(o["zip"])}</td>'
        f'<td>{"sì" if dict(o["languages"])["russo"] else "no"}</td><td>{"sì" if o["digits"] else "no"}</td></tr>' for o in listed)
    return ('<div class="wide"><table><tr><th>N.</th><th>Carattere</th><th>Per</th><th></th><th class="num">Su disco</th><th class="num">Compresso</th>'
            f'<th>Russo</th><th>Cifre uguali</th></tr>{rows}</table></div>')


def meaning_section(listed):
    total = [o for o in listed if o["recommended"]]
    disk, zipped = sum(o["disk"] for o in total), sum(o["zip"] for o in total)
    today_disk = sum(len(media(n)) for n in ("Outfit-Regular", "Outfit-Medium", "Outfit-SemiBold", "JetBrainsMono-Regular",
                                              "JetBrainsMono-Medium", "Orbitron-Bold"))
    names = " + ".join(f"{o['code']} {o['name']}" for o in total)
    return (f'<div class="card"><h3>Peso</h3><p>Le raccomandate, {esc(names)}: <b>{kb(disk)}</b> su disco per addon, {kb(zipped)} compressi. '
            f'I caratteri di oggi pesano {kb(today_disk)}: rispetto alle icone è poco.</p></div>'
            '<div class="card"><h3>Per chi gioca</h3>'
            '<p><b>Un carattere che il giocatore sceglie</b> (F1, F2): l\'impostazione «carattere» oggi ha <i>del kit</i> e <i>del gioco</i>; ne avrebbe una terza, '
            '<i>leggibile</i>. Cambia testi e titoletti; i numeri e i titoli grandi restano.</p>'
            '<p><b>Un carattere per le tabelle</b> (F6): il giocatore non sceglie niente, le tabelle strette mostrano più testo.</p>'
            '<p><b>Un carattere di un tema</b> (F3, F4, F5, F7, F8, F9): un tema in più (K5) lo usa; i tre temi di oggi non cambiano.</p></div>'
            '<div class="card"><h3>Cosa serve nel kit</h3>'
            '<p>Per ogni carattere: la sua riga in make_fonts.py e media_sources.py con commit e SHA-256, i file in Media/Fonts con la sua licenza, '
            'Media/README.md e le prove. Per la scelta leggibile: il valore nuovo in ThemeData, il motore dei temi che prende i file di quella scelta, la terza '
            'voce in AppearanceForm e il testo <i>KIT_FONT_READABLE</i> da tradurre in ogni addon. Per le tabelle: un nome nuovo, <i>text-narrow</i>, che usa la '
            'Table. Il russo, dove manca, lo scrive Noto Sans come oggi (la cartella degli altri alfabeti).</p></div>'
            '<p class="faint">I campioni li disegna il browser: il gioco disegna le lettere in modo un po\' diverso, e non usa le funzioni del carattere '
            '(per esempio le cifre tutte uguali a richiesta). Nessuno di questi caratteri è stato provato nel gioco.</p>')


QUESTIONS = (
    ("Quali icone?", "Tutte le raccomandate, più le facoltative che ti piacciono."),
    ("Dove le mettiamo (A, B, C o D della tabella dei pesi)?", "A: gli stessi fogli alti il doppio."),
    ("Le due icone di Bootstrap (la piuma e «anonimo»)?", "No: un solo stile. Material ha già disegni vicini."),
    ("F1 Atkinson Hyperlegible Next come terza scelta, «leggibile»?", "Sì: aiuta chi fa fatica a leggere e pesa poco."),
    ("F6 Roboto Condensed per le tabelle strette?", "Sì, solo per le tabelle: nella stessa larghezza sta più testo."),
    ("Un carattere fantasy per i titoli (F7 o F8)?", "No per ora: Orbitron resta nei tre temi; un fantasy può entrare con un tema in più."),
)


def questions_section():
    return "".join(f'<div class="card question" data-question="Q{i}"><h3><span class="n">Q{i}</span> {esc(q)}</h3>'
                   f'<p><b>Consiglio:</b> {esc(a)}</p></div>' for i, (q, a) in enumerate(QUESTIONS, 1))


def sources_section(listed, cache, download):
    mit = sources.fetch("bootstrap-LICENSE", cache, download).decode("utf-8")
    ofl = listed[0]["licence"]
    ofl = ofl[ofl.find("This Font Software is licensed"):]
    rows = "".join(f"<li>{esc(o['name'])}: <i>ofl/{o['folder']}</i> di google/fonts al commit {sources.ORIGINS['google-fonts'][1]}. {esc(o['copyright'])}</li>"
                   for o in listed)
    return (f'<p>Icone Material Symbols: google/material-design-icons al commit {sources.ORIGINS["material-symbols"][1]}, licenza Apache 2.0 '
            '(il testo è in Media/Icons/MaterialSymbols-LICENSE.txt). Bootstrap Icons: twbs/icons al commit '
            f'{data.BOOTSTRAP_COMMIT}, licenza MIT. Outfit, JetBrains Mono e Orbitron: Media/Fonts, con le loro licenze.</p><ul class="muted">{rows}</ul>'
            '<p class="muted">I caratteri in questa pagina sono ritagli per i soli campioni, sotto la SIL Open Font License 1.1.</p>'
            f'<details><summary>Licenza MIT di Bootstrap Icons</summary><pre>{esc(mit)}</pre></details>'
            f'<details><summary>SIL Open Font License 1.1</summary><pre>{esc(ofl)}</pre></details>')


def theme_css(look):
    with open(os.path.join(ROOT, "tools", "look", "choices.css"), encoding="utf-8") as f:
        css = f.read()
    tokens = sorted(set(re.findall(r"var\(--c-([a-z0-9-]+)\)", css)))   # only those the page uses: the others can change without it
    first = look["themes"][0]["id"]
    out = []
    for theme in look["themes"]:
        values = "".join(f"--c-{t}:{look_page.css_colour(look_page.value_of(look, theme, 'standard', t, False))};" for t in tokens)
        out.append(f".t-{theme['id']}{{{values}color-scheme:{'dark' if theme['dark'] else 'light'}}}")
    return "".join(out), first, css


SCRIPT = """for (const b of document.querySelectorAll("[data-theme]")) b.addEventListener("click", () => {
  document.body.classList.remove(...[...document.body.classList].filter(c => c.startsWith("t-")));
  document.body.classList.add("t-" + b.dataset.theme);
  for (const other of document.querySelectorAll("[data-theme]")) other.setAttribute("aria-pressed", other === b);
});
const big = document.querySelector("[data-big]");
big.addEventListener("click", () => big.setAttribute("aria-pressed", document.body.classList.toggle("big")));"""


def build(source, cache=sources.CACHE, download=True):
    """The whole page from the text of UI/ThemeData.lua and the pinned sources."""
    data.pin()
    look = measures.plain(measures.run_lua(source)[0]["Kit"]["ThemeData"])
    found = drawings(cache, download)
    listed = fonts(cache, download)
    looks, first, css = theme_css(look)
    icons = data.icons()
    rec, total = sum(1 for i in icons if i[3]), len(icons)
    buttons = "".join(f'<button type="button" data-theme="{t["id"]}" aria-pressed="{str(t["id"] == first).lower()}">{esc(t["name"])}</button>'
                      for t in look["themes"])
    body = (
        f'<div class="top"><b>Icone e caratteri da aggiungere</b><span>{buttons} <button type="button" data-big aria-pressed="false">Ingrandisci</button></span>'
        '<a href="#icone">Icone</a><a href="#pesi">Peso</a><a href="#caratteri">Caratteri</a><a href="#domande">Domande</a><a href="#fonti">Fonti</a></div><main>'
        '<h1>Cosa vuoi aggiungere al kit?</h1>'
        f'<p>Qui {total} icone ({rec} raccomandate) e {len(listed)} caratteri. <b>Niente entra nel kit prima del tuo sì.</b></p>'
        '<div class="card"><h3>Come rispondere</h3><p>Le icone hanno un numero, i caratteri una sigla (F1…), le domande una sigla (Q1…). Per esempio: '
        '«tutte le raccomandate tranne 12 e 30, più 45», «F1 e F6», «Q2 A, Q3 no».</p></div>'
        f'<h2 id="icone">Icone</h2>{styles_section(found)}{icon_section(found)}'
        f'<h2 id="pesi">Quanto pesano</h2>{weight_section(rec, total)}'
        f'<h2 id="caratteri">Caratteri</h2><p>Grandezze vere del gioco (un punto è un pixel con lo zoom del browser al 100 %). Accanto, il carattere di oggi.</p>'
        f'{summary(listed)}{"".join(font_card(o, look["themes"]) for o in listed)}{meaning_section(listed)}'
        f'<h2 id="domande">Domande rimaste</h2>{questions_section()}'
        f'<h2 id="fonti">Fonti e licenze</h2>{sources_section(listed, cache, download)}</main>')
    return ('<!DOCTYPE html>\n<html lang="it"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f"<title>Icone e caratteri del kit</title><style>\n{font_faces(listed)}\n{looks}\n{css}</style></head>\n"
            f'<body class="t-{first}">{body}\n<script>\n{SCRIPT}\n</script></body></html>\n')


def main():
    parser = argparse.ArgumentParser(description="Writes the page from which the owner chooses icons and fonts.")
    parser.add_argument("--cache", default=sources.CACHE, help="folder of the downloaded sources (default: tools/.cache)")
    parser.add_argument("--offline", action="store_true", help="never download: fail when a source is not in the cache")
    parser.add_argument("--out", default=OUT)
    args = parser.parse_args()
    with open(os.path.join(ROOT, "UI", "ThemeData.lua"), encoding="utf-8") as f:
        source = f.read()
    page = build(source, args.cache, not args.offline)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8", newline="\n") as f:
        f.write(page)
    print(f"{os.path.abspath(args.out)}  {len(page.encode('utf-8')) // 1024} KB")


if __name__ == "__main__":
    main()
