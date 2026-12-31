"""The pieces of the page and the 53 components of the first version, each with its cases. Used by tools/look_page.py.

A piece is a small function that gives HTML; the look is all in kit.css, with the variables made from UI/ThemeData.lua. A case is one drawing of a
component: its variant, its state, and the words of docs/catalogue.md it shows (`shows`). Tests/test_look_page.py reads them from the page and
compares them with the catalogue, so a component, a variant or a state that is forgotten is found.

The file is longer than 500 lines because the list of the components is one thing: it is read next to the catalogue, in the same order.
"""
import html
import math
from typing import NamedTuple


class Case(NamedTuple):
    body: str
    variant: str = ""
    state: str = "normal"
    shows: tuple = ()      # words of the catalogue beside the variant
    note: str = ""         # written under the drawing, in place of the usual words
    long: bool = False


class Component(NamedTuple):
    name: str
    family: str
    says: str              # what it is, for the owner
    sizes: tuple
    cases: object          # a function that gives the list of cases


# The words of the catalogue and of the data file, for the owner.
WORDS = {
    "normal": "a riposo", "hover": "col puntatore sopra", "focus": "con la tastiera", "pressed": "premuto", "disabled": "disattivato",
    "loading": "in attesa", "error": "errore", "on": "acceso", "selected": "scelto", "readonly": "sola lettura", "indeterminate": "in parte",
    "dragged": "trascinato",
    "title": "titolo", "heading": "intestazione", "body": "testo", "caption": "didascalia", "label": "etichetta", "number": "numero",
    "outlined": "col contorno", "filled": "piena", "horizontal": "orizzontale", "vertical": "verticale", "row": "riga", "column": "colonna",
    "flow": "a capo", "grid": "griglia", "line": "riga", "block": "blocco", "ring": "anello", "primary": "principale", "secondary": "secondario",
    "outline": "col bordo", "text": "testo", "danger": "pericoloso", "plain": "semplice", "close": "chiudi", "neutral": "neutro", "accent": "accento",
    "success": "riuscito", "warning": "attenzione", "danger": "errore", "dot": "punto", "filter": "filtro", "choice": "scelta",
    "with title": "con titolo", "with a number": "con un numero", "one": "uno", "accordion": "a fisarmonica", "with text": "con testo",
    "group": "gruppo", "with words": "con le parole", "icon": "icona", "free": "libero", "with steps": "a passi", "second level": "secondo livello",
    "from a button": "da un pulsante", "from a right click": "dal tasto destro", "for sorting": "per ordinare", "more than one": "più di uno",
    "with search": "con ricerca", "search": "ricerca", "with prefix or suffix": "con prefisso o suffisso", "read only": "sola lettura",
    "with its bar": "con la sua barra", "with icons": "con icone", "title and lines": "titolo e righe", "message": "messaggio",
    "confirmation": "conferma", "question with a text": "domanda con un testo", "without backdrop": "senza velo", "right": "a destra", "left": "a sinistra",
    "info": "informazione", "empty": "vuoto", "offline": "non collegato", "no permission": "senza permesso", "full": "intera", "compact": "compatta",
    "side menu": "menu a lato", "icons only": "solo icone", "tree": "ad albero", "list": "elenco", "name and value": "nome e valore",
    "one line": "una riga", "one or more lines": "una o più linee", "columns": "colonne", "bars": "sdraiate", "ring": "anello", "pie": "torta", "rings": "più anelli", "radar": "radar", "polar": "area polare", "spark": "linea piccola", "points": "punti", "bubbles": "bolle", "grid": "griglia", "any control with label": "un controllo con etichetta", "health": "salute",
    "resource": "risorsa", "experience": "esperienza", "shield": "scudo", "item": "oggetto", "ability": "abilità", "buff": "beneficio",
    "debuff": "penalità", "member": "membro del gruppo", "main": "tu, bersaglio, focus", "pet": "animale",
}
LONG = "Un testo molto più lungo del solito, come capita in tedesco o in russo"
CLICK = ("normal", "hover", "focus", "pressed", "disabled")
ALL, SMALL, MIDDLE = ("sm", "md", "lg"), ("sm", "md"), ("md",)


# --- the pieces ------------------------------------------------------------------------------------------------------------------------

def esc(text):
    return html.escape(str(text), quote=True)


def el(cls, *kids, tag="div", **attributes):
    """An element. A name of an attribute has _ for -; `w` is the width of a sample, in points."""
    if "w" in attributes:
        attributes["style"] = f"--w:{attributes.pop('w')};" + attributes.get("style", "")
        cls += " w"
    more = "".join(f' {k.replace("_", "-")}="{esc(v)}"' for k, v in attributes.items() if v is not None)
    return f'<{tag} class="{cls}"{more}>{"".join(kids)}</{tag}>'


def t(text, role="body-medium", ink="text-1", cls=""):
    return f'<span class="t ty-{role} ink-{ink} {cls}">{esc(text)}</span>'


def raw(text, cls=""):
    """A text that takes font and colour from what it is in."""
    return f'<span class="t {cls}">{esc(text)}</span>'


def ic(name, filled=False, cls=""):
    return f'<svg class="ic {cls}" aria-hidden="true"><use href="#i-{name}{"-f" if filled else ""}"/></svg>'


def state(name):
    """The class of a state. What is at rest answers for real to the mouse and to the keyboard."""
    return " live" if name == "normal" else f" is-{name}"


def live(name, toggle=None):
    """The attributes of what can be clicked. `toggle`: self, one (of its group), next (the disclosure)."""
    return {"tabindex": "0", "data_toggle": toggle} if name == "normal" else {}


def spinner():
    return ic("progress_activity", cls="turns")


def button(text, variant="secondary", at="normal", icon=None, trail=None, cls="", **more):
    if at == "loading":
        inner = (spinner() + raw(text)) if icon else raw(text, "unseen") + el("over", spinner(), tag="span")
    else:
        inner = (ic(icon) if icon else "") + raw(text) + (ic(trail) if trail else "")
    side = (" lead" if icon else "") + (" trail" if trail else "")
    return el(f"btn btn-{variant} lay shrinks{side}{state(at)} {cls}", inner, tag="span", role="button", **{**live(at), **more})


def icon_button(icon, variant="plain", at="normal", says=""):
    return el(f"ibtn ibtn-{variant} lay shrinks{state(at)}", ic(icon, at == "on"), tag="span", role="button", aria_label=says or None, **live(at))


def badge(text, tone="neutral"):
    signs = {"success": "check_circle", "warning": "warning", "danger": "error"}
    if tone == "dot":
        return el("dotted", el("dot on-success", tag="i"), t(text, "label-small", "text-2"), tag="span")
    return el(f"badge badge-{tone}", ic(signs[tone], True) if tone in signs else "", raw(text), tag="span")


def chip(text, variant="choice", at="normal", icon=None, removable=False, on=False, count=None, toggle="self"):
    chosen = at == "on" or on
    after = badge(count, "number") if count else ""
    if variant == "filter":
        inner = tick(chosen, at) + (ic(icon, chosen) if icon else "") + raw(text) + after
    else:
        inner = (ic("check") if chosen and not icon else "") + (ic(icon, chosen) if icon else "") + raw(text) + after + (ic("close") if removable else "")
    cls = f"chip chip-{variant} lay shrinks{state(at)}{' is-on' if on else ''}"
    return el(cls, inner, tag="span", **live(at, toggle if variant != "label" else None))


def chip_group(words, variant="choice", chosen=(), at="normal", state_of=None, many=False, counts=None, w=None):
    """A row of chips. The state is of the chip `state_of`, or of all when the group is disabled or has an error."""
    kids = []
    for i, word in enumerate(words):
        this = at if state_of == i or at in ("disabled", "error") else "normal"
        kids.append(chip(word, variant, this, on=i in chosen, count=(counts or {}).get(i), toggle="self" if many else "one"))
    return el("inline wrap", *kids, **({"w": w} if w else {}))


def tick(on, at="normal"):
    """The square of a checkbox. on: True, False or None (in part)."""
    mark = "check_indeterminate_small" if on is None else "check"
    return el(f"tick{' is-on' if on or on is None else ''}{' is-error' if at == 'error' else ''}", ic(mark), tag="span")


def checkbox(text, on=False, at="normal"):
    on = None if at == "indeterminate" else on
    return el(f"check lay{state(at)}", tick(on, at), raw(text), tag="span", role="checkbox", **live(at, "tick"))


def radio(text, on=False, at="normal"):
    return el(f"check radio lay{state(at)}{' is-picked' if on else ''}", el(f"round{' is-error' if at == 'error' else ''}", tag="i"), raw(text), tag="span",
              role="radio", **live(at, "one"))


def switch(on=False, at="normal", words=""):
    body = el(f"switch lay{state(at)}{' is-on' if on else ''}", el("handle", tag="i"), tag="span", role="switch",
              data_words="Acceso|Spento" if words in ("Acceso", "Spento") else None, **live(at, "self"))
    return body if not words else el("inline", body, t(words, "body-medium", "text-1" if at != "disabled" else "text-3"), tag="span")


def segments(items, chosen=0, at="normal", state_of=None, icons=None, name=None):
    """items: words. The state is of the segment `state_of`, or of the whole when it is disabled."""
    kids = []
    for i, word in enumerate(items):
        this = at if (state_of == i or at == "disabled") else "normal"
        on = " is-on" if i == chosen else ""
        extra = live(this, "one")
        if name:
            extra |= {"data_set": name[0], "data_value": name[1][i]}
        kids.append(el(f"seg lay{state(this)}{on}", ic(icons[i], i == chosen) if icons else ic("check", cls="when-on"), raw(word) if word else "", tag="span", **extra))
    return el("segs", *kids, role="radiogroup")


def slider(value=40, at="normal", steps=0, shown=None):
    marks = "".join(f'<i class="mark" style="left:{100 * i / steps}%"></i>' for i in range(steps + 1)) if steps else ""
    track = el(f"slide{state(at)}", el("rail", tag="i"), marks, el("fill", tag="i"), el("grip lay" + state(at), tag="i"), tag="span",
               style=f"--at:{value}%", **live(at))
    return el("inline grow", track, t(shown, "number", "text-1" if at != "disabled" else "text-3") if shown else "", tag="span")


def tabs(items, chosen=0, at="normal", state_of=None, icons=None, new=None, level="", more=False):
    """items: words. `new`: {index: number or ""}, what is new on that tab."""
    kids = []
    for i, word in enumerate(items):
        this = at if state_of == i else "normal"
        mark = "" if not new or i not in new else badge(new[i], "number") if new[i] else el("dot on-danger", tag="i")
        kids.append(el(f"tab lay{state(this)}{' is-selected' if i == chosen else ''}", ic(icons[i], i == chosen) if icons else "", raw(word) if word else "",
                       mark, tag="span", **live(this, "one")))
    if more:
        kids.append(el("tab lay live", raw("Altre"), ic("expand_more"), tag="span", tabindex="0"))
    return el(f"tabs {level}", *kids)


def menu_row(text, at="normal", icon=None, chosen=False, note="", mark=None):
    label = el("two", raw(text), t(note, "label-small", "text-3") if note else "", tag="span") if note else raw(text)
    return el(f"mrow lay{state(at)}{' is-chosen' if chosen else ''}{' tall' if note else ''}", ic(icon) if icon else "", label,
              ic(mark or "check", cls="end") if chosen or mark else "", tag="div", role="menuitem", **live(at))


def menu(*rows, w=200, bar=False, top=""):
    return el("menu", top, el("scroll" if bar else "rows", el("rows", *rows), scrollbar() if bar else ""), w=w)


def scrollbar(at="normal", place=8, size=34):
    return el("sbar", el(f"thumb{state(at)}", tag="i", style=f"top:{place}%;height:{size}%"), tag="span")


def field(text="", hint="", at="normal", lead=None, tail=None, before="", after="", cls="", w=200, number=False, clear=False, picked=""):
    """A box to write in. `picked`: the part of the text that is selected."""
    shown = f'<span class="t{" num" if number else ""}">{esc(text)}{f"<mark>{esc(picked)}</mark>" if picked else ""}</span>' if text or picked else raw(hint, "hint")
    return el(f"field{state(at)} {cls}", ic(lead) if lead else "", raw(before, "affix") if before else "", shown,
              raw(after, "affix") if after else "", ic("close", cls="small") if clear else "", ic(tail) if tail else "", tag="div", w=w, **live(at))


def under(text, kind="danger"):
    """The message under a field."""
    return el("under", ic("error", True, "ink-danger") if kind == "danger" else "", t(text, "body-small", "danger" if kind == "danger" else "text-3"))


def select(text, at="normal", opened=False, w=200, **more):
    return field(text, at=at, tail="expand_more", cls="select" + (" is-open" if opened else ""), w=w, **more)


def row(text, at="normal", icon=None, end="", note="", cls="", on_right="", level=0, branch=None):
    label = el("two", raw(text), t(note, "body-small", "text-3", "soft"), tag="span") if note else raw(text)
    return el(f"row lay{state(at)}{' tall' if note else ''} {cls}", ic(branch) if branch else "", ic(icon, at == "selected") if icon else "", label,
              raw(end, "num end") if end else "", on_right, style=f"--level:{level}" if level else None, **live(at, "one"))


def notice(text, tone="info", action="", close=True):
    sign = {"info": "info", "success": "check_circle", "warning": "warning", "danger": "error"}[tone]
    ink = {"info": "accent-text"}.get(tone, tone)
    return el(f"notice edge-{ink}", ic(sign, True, f"ink-{ink}"), t(text, cls="grow wraps"), action, icon_button("close", says="Chiudi") if close else "")


def snack(text, tone="info", action="Annulla"):
    sign = {"info": "info", "success": "check_circle", "warning": "warning", "danger": "error"}[tone]
    return el("snack", ic(sign), raw(text, "grow"), el("act lay live", raw(action), tag="span", tabindex="0") if action else "")


def toast(title, text, tone="info", at="normal", icon=None):
    sign = icon or {"info": "notifications", "success": "check_circle", "warning": "warning", "danger": "error"}[tone]
    return el(f"toast{state(at)}", ic(sign, True), el("grow stack", t(title, "title-small", "alert-text", "wraps"), t(text, "body-medium", "alert-text", "wraps"),
                                                      el("life", tag="i") if at == "normal" else t("Fermo finché il puntatore è sopra", "body-small", "alert-text")),
              ic("close", cls="ink-alert-text"))


def tooltip(*lines, title=""):
    return el("tip", t(title, "label-large", cls="wraps") if title else "", *lines)


def tip_line(text, ink="text-1", sign=None):
    return el("inline top", ic(sign, True, f"ink-{ink}"), t(text, "body-medium", "text-1", "wraps"), tag="span") if sign else t(text, "body-medium", ink, "wraps")


def card(*kids, title="", icon=None, cls="", at=None, w=None):
    head = el("inline", ic(icon, cls="ink-accent-text") if icon else "", t(title, "title-medium")) if title else ""
    if at:
        cls += f" lay shrinks{state(at)}"
    return el(f"card {cls}", head, *kids, **({"w": w} if w else {}), **(live(at) if at else {}))


def dialog(title, text, *actions, extra="", w=None):
    return el("dialog", t(title, "title-large", cls="wraps"), t(text, "body-medium", "text-2", "wraps"), extra, el("inline endwards wrap", *actions),
              **({"w": w} if w else {}))


def bar(value, tone="accent", label="", figure=""):
    head = el("inline spread", t(label, "body-small", "text-2"), t(figure, "number-small", "text-1"), tag="span") if label else ""
    return el("stack gap-xs grow", head, el("bar", el(f"on-{tone}", tag="i", style=f"width:{value}%")))


def status_bar(value, tone, words="", w=200, secret=False):
    """The number has a ground of its own: no text lies on the colour of the bar."""
    return el("sline", el(f"status st-{tone}", el("", tag="i", style=f"width:{value}%"), raw(words, "on-bar") if words else ""),
              raw(words, "beside") if words and not secret else "", w=w)


def marked_bar(value, greatest, look, w=200):
    """A health with its marks, and under it what the smallest one is worth: as docs/look.md says for the bars, in the two sizes."""
    from look.bars import brief, scale, step   # it draws with this file
    rule, (sign, token) = look["healthMarks"], look["healthSigns"]["worth"]
    short, long = scale(rule, greatest)
    ticks = [el("notch" if amount % long == 0 else "notch little", tag="i", style=f"left:{100 * amount / greatest:.2f}%") for amount in range(short, greatest, short)]
    worth = [el(f"worth-of only-{size}", ic(sign), brief(step(rule, greatest, size)), tag="span", style=f"color:var(--c-{token})") for size in ("md", "sm")]
    drawn = f"--long:{rule['width']['long']};--short:{rule['width']['short']};--part:{rule['shortHeight']};--tick:var(--c-{rule['colour']})"
    return el("stack", el("sline", el("status st-health", el("", tag="i", style=f"width:{value}%"), *ticks, style=drawn)), *worth, w=w)


def effects(look, harm=(), helps=0, heals=(), lacks=""):
    """The two strips of a unit frame, as UI/Game/EffectStrips.lua fills them: kinds of `harms`, how many that help, the part of each heal's time that has passed."""
    over = "".join(el("effect", ic(look["harms"][kind][1], True), tag="span", style=f"background:var(--c-{look['harms'][kind][0]})") for kind in harm)
    under = [el("effect picture lacks", tag="span")] if lacks else []
    under += [el("effect picture", tag="span")] * helps + [el("fill-space", tag="i")]
    under += [el("effect picture", el("gone", tag="i", style=f"--gone:{passed}%"), tag="span") for passed in heals]
    return el("strip", over, tag="span"), el("strip", *under, tag="span")


def unit_frame(kind, name, tone="health-ally", value=72, role="", number="", white=0, more="", level=("60", "health-self"), coming=0, strips=None):
    """The frame of a unit, as UI/Game/UnitFrame.lua draws it: `tone` is the token of the health, `role` that of the sign, filled unless it is faded."""
    icon, token = {"role-tank": "shield", "role-healer": "medical_services", "role-damage": "swords"}.get(role, "pets"), role or "vital-back"
    disc = el("disc", ic(icon, not more), tag="span", style=f"background:var(--c-{token})") if role or kind == "pet" else ""
    shield = el("absorbed", tag="i", style=f"width:{white}%;left:{value - white}%") if white else ""
    shield += el("coming", tag="i", style=f"left:{value}%;width:{min(coming, 100 - value)}%;background:var(--c-{tone})") if coming else ""
    over, under = strips or ((el("strip", tag="i"),) * 2 if kind != "pet" else ("", ""))
    life = el("hp", el("", tag="i", style=f"width:{value}%;background:var(--c-{tone})"), shield, el("words", disc, raw(name, "grow name"), raw(number) if number else "", tag="span"))
    body = el("body", over, life, el("power", tag="i"), under)
    square = el("who-square", ic("person", True), raw(level[0], "level"), style=f"--of:var(--c-{tone});--number:var(--c-{level[1]})") if kind == "main" else ""
    width, height = {"member": (112, 72), "main": (275, 86), "pet": (112, 26)}[kind]   # USUAL in UnitFrame.lua
    return el(f"unit unit-{kind} {more}", square, body, style=f"--w:{width};--h:{height}")


def slot(icon, kind="item", at="normal", count="", sign=""):
    return el(f"slot slot-{kind} lay{state(at)}", ic(icon, True, "big"), raw(count, "count") if count else "", ic(sign, True, "sign") if sign else "", tag="span",
              **live(at))


def nav_row(text, icon, at="normal", new="", level=0):
    return el(f"nav lay{state(at)}", ic(icon, at == "selected"), raw(text, "grow name"), badge(new, "number") if new else "", style=f"--level:{level}" if level else None,
              **live(at, "one"))


def table(columns, rows_, widths, bar_=False, foot="", w=None):
    """columns: (word, arrow or "", number?). rows_: (state, cells, level or None, branch icon)."""
    head = el("tr thead", *(el(f"cell lay live{' right' if c[2] else ''}", raw(c[0]), ic(c[1]) if c[1] else "", tag="span", tabindex="0") for c in columns))
    body = []
    for at, cells, level, branch in rows_:
        kids = [el(f"cell{' num right' if columns[i][2] else ''}", (ic(branch) if branch else el("no-branch", tag="i")) if i == 0 and level is not None else "", c if c.startswith("<") else raw(c),
                   style=f"--level:{level}" if i == 0 and level else None, tag="span") for i, c in enumerate(cells)]
        body.append(el(f"tr lay{state(at)}", *kids, **live(at, "one")))
    return el("table", head, el("scroll" if bar_ else "", el("rows", *body), scrollbar() if bar_ else ""), foot, style=f"--cols:{widths}", **({"w": w} if w else {}))


def title_bar(title, compact=False, subtitle="", extra="", at=""):
    logo = ic("hub", True, "logo")
    words = t(title, "title-small" if compact else "display", "text-1", "name") + (t(subtitle, "number-small", "text-3", "sub") if subtitle else "")
    return el(f"tbar {at}", logo, words, el("fill-space", tag="i"), extra, icon_button("close", "close", says="Chiudi"))


def window(top, *body, compact=False, w=None, cls="", grip=True):
    return el(f"win {'win-compact z-sm' if compact else 'win-full z-md'} {cls}", top, el("wbody", *body), ic("south_east", cls="corner") if grip else "",
              **({"w": w} if w else {}))


def key(word):
    return el("key", raw(word), tag="span")


# --- the components ---------------------------------------------------------------------------------------------------------------------

def each(draw, variants, states=CLICK, shows=None):
    return [Case(draw(v, s), v, s, (shows or {}).get(s, ())) for v in variants for s in states]


def text_cases():
    roles = {"title": "display", "heading": "title-medium", "body": "body-medium", "caption": "body-small", "label": "label-large", "number": "number"}
    says = {"title": "Registro di gilda", "heading": "Richieste aperte", "body": "Ogni oggetto che puoi vedere nella banca.", "caption": "Aggiornato un minuto fa",
            "label": "Nome del personaggio", "number": "1.234,50"}
    ink = {"caption": "text-3", "label": "text-2"}
    out = [Case(t(says[v], r, ink.get(v, "text-1")), v) for v, r in roles.items()]
    cut = el("stack", t(LONG, cls="cut"), tooltip(tip_line(LONG)), w=240)
    return out + [Case(cut, "body", "hover", ("cut with a tooltip",), "troppo lungo: tagliato, e intero nel suggerimento", True),
                  Case(el("", t(LONG + ", e che va a capo dentro una scheda.", cls="wraps"), w=240), "body", long=True, note="lungo, a capo")]


def icon_cases():
    return [Case(el("inline icons", *(ic(n) for n in ("settings", "home", "group", "favorite", "check_circle"))), "outlined"),
            Case(el("inline icons", *(ic(n, True) for n in ("settings", "home", "group", "favorite", "check_circle"))), "filled", "on", (), "«è questa»"),
            Case(el("inline icons", ic("schedule"), t("Fra due ore")), "outlined", shows=("with a text beside it",), note="con un testo accanto")]


def layout_cases():
    def boxes(n):
        return "".join(el("lbox", raw(i + 1)) for i in range(n))
    return [Case(el("lrow", boxes(3)), "row"), Case(el("lcol", boxes(3)), "column"), Case(el("lflow", boxes(7), w=300), "flow"),
            Case(el("lflow", boxes(7), w=150), "flow", shows=("goes to a new line when narrow",), note="stretto: va a capo"), Case(el("lgrid", boxes(6), w=200), "grid")]


def button_cases():
    names = {"primary": "Invia", "secondary": "Esporta", "outline": "Annulla", "text": "Dettagli", "danger": "Elimina"}
    out = [Case(button(names[v], v, s), v, s) for v in names for s in (*CLICK, "loading")]
    out += [Case(button("Salva", "primary", s, "save"), "primary", s, note="con icona" + (", " + WORDS[s] if s != "normal" else "")) for s in ("normal", "loading")]
    out += [Case(button("Preferiti", "outline", "on", "star"), "outline", "on", ("chosen",)),
            Case(button("Elimina tutto", "outline", icon="delete_sweep", data_confirm="Premi ancora per eliminare"), "outline", shows=("click twice to confirm",),
                 note="chiede due clic: prova"),
            Case(button("Premi ancora per eliminare", "danger", icon="delete_sweep"), "danger", shows=("click twice to confirm",), note="dopo il primo clic"),
            Case(button("Ordina", "secondary", trail="expand_more"), "secondary", shows=("opens a menu",), note="apre un menu")]
    return out + [Case(button("Mostra tutte le richieste ancora aperte", v), v, long=True, note="lungo") for v in names]


def icon_button_cases():
    icons = {"plain": "refresh", "filled": "assignment", "close": "close"}
    return [Case(icon_button(icons[v], v, s), v, s) for v in icons for s in CLICK] + [Case(icon_button("star", "plain", "on"), "plain", "on", ("chosen",)),
                                                                                     Case(icon_button("star", "filled", "on"), "filled", "on", ("chosen",))]


def badge_cases():
    words = {"neutral": "Principale", "accent": "Nuovo", "success": "In linea", "warning": "In scadenza", "danger": "Respinta", "number": "3", "dot": "In linea ora"}
    return [Case(badge(w, v), v) for v, w in words.items()] + [Case(badge("99+", "number"), "number", note="oltre 99"),
                                                               Case(el("", badge(LONG, "warning"), w=160), "warning", long=True, note="lungo, tagliato")]


def chip_cases():
    states = (*CLICK, "on")
    out = [Case(chip("Solo in linea" if v == "filter" else "Prelievo", v, s), v, s, ("chosen",) if s == "on" else ()) for v in ("filter", "choice") for s in states]
    out += [Case(el("inline wrap", chip("Prelievo", "choice", "error"), chip("Solo in linea", "filter", "error")), "choice", "error", ("error",), "errore, detto dal gruppo"),
            Case(chip("Incantatori", "label"), "label"), Case(chip("Livello 40", "label", removable=True), "label", shows=("removable",), note="si può togliere"),
            Case(el("inline wrap", chip("Danno", icon="swords", on=True), chip("Cura", icon="medical_services"), chip("Protezione", icon="shield")), "choice", note="con icona"),
            Case(el("", chip(LONG, "choice"), w=220), "choice", long=True, note="lungo, tagliato")]
    return out


def card_cases():
    text = t("Tre richieste aspettano una risposta.", ink="text-2", cls="wraps")
    out = [Case(card(text, w=220), "plain"), Case(card(text, cls="outlined", w=220), "outlined"),
           Case(card(text, title="Richieste", icon="assignment", cls="outlined", w=220), "with title"),
           Case(card(t("Membri in linea", "label-medium", "text-3"), t("31", "display-large"), t("quattro più di ieri", "body-small", "text-2"), cls="outlined", w=160), "with a number")]
    out += [Case(card(text, title="Banca", icon="account_balance", cls="outlined", at=s, w=200), "with title", s, ("clickable",), "si può premere" if s == "normal" else "") for s in CLICK]
    return out + [Case(card(t(LONG + ".", ink="text-2", cls="wraps"), title=LONG, cls="outlined", w=220), "with title", long=True, note="lungo")]


def disclosure(text, opened=False, at="normal"):
    return el(f"disc{' is-open' if opened else ''}", el(f"dhead lay{state(at)}", ic("chevron_right", cls="arrow"), raw(text), tag="div", **live(at, "next")),
              el("dbody", t("Qui sta quello che di solito è nascosto.", ink="text-2", cls="wraps")))


def disclosure_cases():
    out = [Case(el("", disclosure("Altre opzioni", at=s), w=200), "one", s, ("closed",)) for s in CLICK]
    out += [Case(el("", disclosure("Altre opzioni", True), w=200), "one", shows=("open",), note="aperto"),
            Case(el("divided", disclosure("Come si entra", True), disclosure("Quanto costa"), disclosure("Chi decide"), w=240, data_accordion="1"), "accordion", shows=("open", "closed"),
                 note="uno aperto alla volta"),
            Case(el("", disclosure(LONG), w=200), "one", long=True, note="lungo, tagliato")]
    return out


def progress_cases():
    says = {"accent": ("Caricamento", 64), "success": ("Completato", 100), "warning": ("Quasi pieno", 88), "danger": ("Interrotto", 35)}
    return [Case(el("", bar(n, v, w, f"{n} %"), w=200), v, shows=("value",)) for v, (w, n) in says.items()] + \
           [Case(el("", bar(20, "accent", LONG, "20 %"), w=200), "accent", long=True, note="lungo")]


def checkbox_cases():
    out = [Case(checkbox("Mostra gli assenti", on, s), "with text", s, ("chosen",) if on else (), WORDS[s] + (", scelto" if on else "")) for on in (False, True) for s in CLICK]
    group = el("stack", checkbox("Tutti i ruoli", at="indeterminate"), el("inset stack", checkbox("Danno", True), checkbox("Cura", True), checkbox("Protezione")))
    return out + [Case(checkbox("Tutti i ruoli", at="indeterminate"), "with text", "indeterminate", ("half chosen",)), Case(group, "group", "indeterminate", ("half chosen",)),
                  Case(el("stack", checkbox("Accetto le regole della gilda", at="error"), under("Serve il tuo sì per continuare")), "with text", "error", ("error",)),
                  Case(el("", checkbox(LONG), w=240), "with text", long=True, note="lungo")]


def radio_cases():
    out = [Case(radio("Solo ufficiali", on, s), "with text", s, ("chosen",) if on else (), WORDS[s] + (", scelto" if on else "")) for on in (False, True) for s in CLICK]
    return out + [Case(el("stack", radio("Tutta la gilda", True), radio("Solo ufficiali"), radio("Nessuno")), "group", shows=("chosen",)),
                  Case(el("stack", radio("Sì", at="error"), radio("No", at="error"), under("Scegli una risposta")), "group", "error", ("error",)),
                  Case(el("", radio(LONG), w=240), "with text", long=True, note="lungo")]


def chip_group_cases():
    roles = ("Danno", "Cura", "Protezione")
    second = ("hover", "focus", "pressed")
    out = [Case(chip_group(roles, v, (0,), s, 1), v, s, ("chosen",), WORDS[s] + (" (il secondo)" if s in second else "")) for v in ("choice", "filter") for s in CLICK]
    return out + [Case(chip_group(roles, "filter", (0, 2), many=True), "filter", "on", ("chosen", "more than one"), "più di uno"),
                  Case(el("stack gap-xs", chip_group(("Sì", "No", "Forse"), at="error"), under("Scegli una risposta"), w=240), "choice", "error", ("error",)),
                  Case(chip_group(("Guerriero", "Paladino", "Cacciatore", "Ladro", "Sacerdote", "Mago"), chosen=(1,), counts={0: "3"}, w=240), "choice",
                       note="va su più righe; un numero quando la scelta lo ha"),
                  Case(chip_group((LONG, "Corto"), "filter", w=220), "filter", long=True, note="lungo, tagliato")]


def switch_cases():
    out = [Case(switch(on, s, "Acceso" if on else "Spento"), "with words", s, ("on" if on else "off",), ("acceso" if on else "spento") + ", " + WORDS[s]) for on in (False, True)
           for s in CLICK]
    return out + [Case(el("inline spread", t(LONG, cls="wraps"), switch(True), w=280), "with words", "on", ("on",), "in una riga di impostazioni", True)]


def segments_cases():
    words, icons = ("Giorno", "Settimana", "Mese"), ("list", "grid_view", "calendar_month")
    out = [Case(segments(words, 0, s, 1), "text", s, note=WORDS[s] + (" (il secondo)" if s in ("hover", "focus", "pressed") else "")) for s in CLICK]
    out += [Case(segments(("", "", ""), 0, s, 1, icons), "icon", s) for s in CLICK]
    two = el("stack", segments(("Tutti", "Guerriero", "Paladino"), 0), segments(("Cacciatore", "Ladro", "Sacerdote"), None), data_group="1")
    return out + [Case(segments(words, 1), "text", "on", ("chosen",), "scelto il secondo"), Case(two, "text", shows=("more rows",), note="su più righe"),
                  Case(segments(("Come nella finestra di gilda", "In una finestra sua"), 0), "text", long=True, note="lungo")]


def slider_cases():
    return [Case(el("", slider(40, s, shown="40 %"), w=220), "free", s, ("value shown",)) for s in (*CLICK, "dragged")] + \
           [Case(el("", slider(50, s, 4, "100 %"), w=220), "with steps", s, ("value shown",)) for s in ("normal", "disabled")] + \
           [Case(el("stack gap-xs", t(LONG, "label-medium", "text-2", "wraps"), slider(70, shown="70 %"), w=220), "free", long=True, note="con un'etichetta lunga")]


def tabs_cases():
    words, icons = ("Banca", "Mercato", "Obiettivi"), ("account_balance", "storefront", "flag")
    out = [Case(tabs(words, 0, s, 1), "text", s, ("chosen",), WORDS[s] + (" (la seconda)" if s != "normal" else "")) for s in CLICK]
    out += [Case(tabs(words, 1, icons=icons), "icon", "selected", ("chosen",)), Case(tabs(("", "", ""), 0, icons=icons), "icon", "selected", ("chosen",), "solo icone"),
            Case(tabs(("Richieste", "Entrate", "Registro"), 0, level="second"), "second level", "selected", ("chosen",)),
            Case(tabs(words, 0, new={1: "3", 2: ""}), "text", shows=("new",), note="novità: numero e punto"),
            Case(tabs(("Banca", "Mercato"), 0, more=True), "text", shows=("a menu for those that do not fit",), note="quelle che non entrano stanno in un menu"),
            Case(tabs(("Richieste ancora da approvare", "Registro completo dei movimenti"), 0), "text", long=True, note="lungo")]
    return out


def menu_cases():
    base = menu(*(menu_row(WORDS[s].capitalize(), s, "edit") for s in ("normal", "hover", "focus", "pressed")), menu_row("Non disponibile", "disabled", "delete", note="Serve il grado di ufficiale"), w=220)
    many = menu(*(menu_row(f"Livello {n}", chosen=n == 20) for n in (10, 20, 30, 40, 50)), w=160, bar=True)
    return [Case(el("stack gap-xs start", button("Azioni", trail="expand_more"), menu(menu_row("Modifica", icon="edit"), menu_row("Copia", icon="content_copy"),
                                                                                   menu_row("Elimina", icon="delete"))), "from a button"),
            Case(base, "from a right click", "disabled", ("disabled with its reason", "keys"), "ogni stato; il disattivato dice perché"),
            *(Case(menu(menu_row("Modifica", s, "edit"), w=160), "from a right click", s, ("keys",) if s == "focus" else ()) for s in CLICK),
            Case(menu(menu_row("Nome"), menu_row("Livello", chosen=True, mark="arrow_downward"), menu_row("Ultimo accesso"), w=180), "for sorting", "selected", ("chosen",)),
            Case(many, "from a button", shows=("scroll", "chosen"), note="lungo: scorre"), Case(menu(menu_row(LONG), menu_row("Corto"), w=200), "from a button", long=True, note="testo lungo, tagliato")]


def select_cases():
    out = [Case(select("Tutte le classi", s), "one", s) for s in CLICK]
    opened = menu(menu_row("Tutte le classi", chosen=True), menu_row("Guerriero", "hover"), menu_row("Mago"), menu_row("Sacerdote"))
    search = el("mtop", field("gu", lead="search", at="focus", w=184))
    ticks = menu(*(el(f"mrow lay live{' is-picked' if on else ''}", tick(on), raw(w), tabindex="0", data_toggle="tick") for w, on in (("Danno", True), ("Cura", True), ("Protezione", False))))
    return out + [Case(el("stack gap-xs", select("Tutte le classi", opened=True), opened), "one", "selected", ("open",), "aperto"),
                  Case(el("stack gap-xs", select("Scegli un grado", "error"), under("Manca il grado")), "one", "error", ("error",)),
                  Case(el("stack gap-xs", select("2 scelti", opened=True), ticks), "more than one", "selected", ("open",), "aperto"),
                  Case(el("stack gap-xs", select("Tutte le classi", opened=True), menu(menu_row("Guerriero", "hover"), menu_row("Guaritore"), top=search)), "with search", "selected", ("open",), "aperto"),
                  Case(select(LONG), "one", long=True, note="lungo, tagliato")]


def text_box_cases():
    out = [Case(field("Lingotto di torio", at=s), "text", s) for s in CLICK]
    out += [Case(field(hint="Scrivi un nome"), "text", note="vuoto, con il suggerimento"),
            Case(field("Lingotto ", at="focus", picked="di torio"), "text", "focus", note="con del testo selezionato"),
            Case(field("120", number=True, w=100), "number"), Case(field("torio", lead="search", clear=True), "search", shows=("clear",), note="con il tasto per vuotare"),
            Case(field(hint="Cerca", lead="search"), "search"), Case(field("25", before="+", after="monete", number=True), "with prefix or suffix"),
            Case(el("stack gap-xs", field("200", at="error", number=True), under("Il massimo è 100")), "number", "error", ("error",)),
            Case(field("Solo da copiare", at="readonly", tail="content_copy"), "text", "readonly", ("read only",)),
            Case(el("stack gap-xs", field("Cerco un gruppo per stasera"), el("inline spread", t("Lo vede tutta la gilda", "body-small", "text-3"), t("27/60", "number-small", "text-3")), w=200), "text",
                 shows=("counter",), note="con il conteggio"), Case(field(LONG), "text", long=True, note="lungo, tagliato")]
    return out


def area(text, at="normal", w=260, bar_=False, cls=""):
    return el(f"area field{state(at)} {cls}", raw(text, "wraps grow"), scrollbar(place=4, size=45) if bar_ else "", w=w, **live(at))


def text_area_cases():
    text = "Ci troviamo alle nove davanti alla banca. Portate le pozioni."
    out = [Case(area(text, s), "text", s) for s in CLICK]
    return out + [Case(area(text, "readonly"), "read only", "readonly", note="si legge e si copia"), Case(el("stack gap-xs", area("", "error"), under("Scrivi almeno una parola")), "text", "error", ("error",)),
                  Case(area((LONG + ". ") * 4, bar_=True), "text", shows=("scroll",), long=True, note="lungo: scorre")]


def scroll_area_cases():
    lines = "".join(t(f"Riga {n}", cls="line") for n in range(1, 9))
    out = [Case(el("scroll boxed", el("stack", lines), scrollbar(s), w=160), "with its bar", s) for s in ("normal", "hover", "dragged")]
    return out + [Case(el("scroll boxed", t((LONG + ". ") * 3, cls="wraps"), scrollbar(), w=200), "with its bar", long=True, note="lungo")]


def list_cases():
    states = (*CLICK, "selected")
    plain = el("list", *(row(WORDS[s].capitalize(), s) for s in states), w=220)
    icons = el("list", row("Lingotto di torio", "selected", "diamond", "44"), row("Stoffa di lino", icon="diamond", end="8"), row("Pelle leggera", icon="diamond", end="193"),
               row("Fiordipace", "dragged", "drag_indicator", "81"), w=240)
    many = el("list scroll", el("rows", *(row(f"Oggetto {n}", icon="inventory_2", end=str(n * 7)) for n in range(1, 7))), scrollbar(size=12), w=220)
    out = [Case(el("list", row("Lingotto di torio", s), w=180), "plain", s, ("chosen",) if s == "selected" else ("disabled",) if s == "disabled" else ()) for s in states]
    return out + [Case(plain, "plain", "selected", ("chosen", "disabled"), "ogni stato, uno sotto l'altro"), Case(icons, "with icons", "selected", ("chosen",), "una riga trascinata"),
                  Case(el("list", row("Valcor", icon="person", note="Guerriero, livello 60", end="60"), row("Mirella", icon="person", note=LONG, end="42"), w=260), "with icons", long=True,
                       note="su due righe"),
                  Case(el("stack gap-xs", many, t("da 1 a 6 di 4.200", "body-small", "text-3")), "with icons", shows=("thousands of rows",), note="migliaia di righe"),
                  Case(el("list", row(LONG, end="8"), row("Corto", end="12"), w=220), "plain", long=True, note="lungo, tagliato")]


def tooltip_cases():
    return [Case(tooltip(tip_line("Ricarica l'elenco")), "text"), Case(tooltip(tip_line("Vista dodici minuti fa"), tip_line("Banca, terza scheda", "text-2"), tip_line("In scadenza domani", "warning", "warning"),
                                                                              title="Lingotto di torio"), "title and lines"),
            Case(tooltip(tip_line(LONG + ". Va a capo da solo.")), "text", long=True, note="lungo: non più largo di così")]


def dialog_cases():
    def veiled(body):
        return el("veiled", body)
    no, yes = button("Annulla", "outline"), button("Invia", "primary")
    return [Case(veiled(dialog("Copia pronta", "Il testo è negli appunti.", button("Chiudi", "primary"))), "message"),
            Case(veiled(dialog("Sciogliere il gruppo?", "Gli altri quattro membri ricevono un avviso.", no, button("Sciogli", "danger"))), "confirmation"),
            Case(veiled(dialog("Nuova richiesta", "Che cosa ti serve dalla banca?", no, yes, extra=field(hint="Nome dell'oggetto", at="focus", cls="full"))), "question with a text", "focus"),
            Case(dialog("Resta aperta", "La finestra sotto si può ancora usare.", button("Fatto", "primary")), "without backdrop"),
            Case(veiled(dialog(LONG + "?", (LONG + ". ") * 2, button("Annulla e torna indietro", "outline"), button("Elimina tutto per sempre", "danger"))), "confirmation", long=True, note="lungo")]


def side_panel(title="Lingotto di torio", text="44 in banca, ultima vista un'ora fa."):
    return el("panel", el("inline spread", t(title, "title-large", cls="wraps"), icon_button("close", "close", says="Chiudi")), t(text, ink="text-2", cls="wraps"),
              field("20", number=True, cls="full"), button("Invia richiesta", "primary", cls="full"))


def side_panel_cases():
    page = el("behind", el("list", *(row(w) for w in ("Stoffa di lino", "Stoffa di lana", "Lingotto di torio", "Pelle leggera"))))
    return [Case(el("sided", page, side_panel()), "right", shows=("open",), note="aperto"), Case(el("sided from-left", side_panel(), page), "left", shows=("open",), note="aperto"),
            Case(el("sided shut", page), "right", shows=("closed",), note="chiuso"), Case(el("sided", page, side_panel(LONG, LONG + ".")), "right", shows=("open",), long=True, note="lungo")]


def message_cases():
    says = {"info": "Elenco aggiornato", "success": "Richiesta inviata", "warning": "Inviata, ma nessun ufficiale è in linea", "danger": "Non inviata: riprova"}
    return [Case(el("", snack(w, v, "Annulla" if v == "success" else "Riprova" if v == "danger" else ""), w=300), v, shows=("close",) if v == "success" else ()) for v, w in says.items()] + \
           [Case(el("", snack(LONG), w=300), "info", long=True, note="lungo, tagliato")]


def toast_cases():
    says = {"info": ("Nuova richiesta", "Mirella chiede 20 lingotti di torio."), "success": ("Asta venduta", "Hai guadagnato 12 monete d'oro."), "warning": ("Evento fra dieci minuti", "Ti sei segnato come presente."),
            "danger": ("Collegamento perso", "Le modifiche partono appena torna.")}
    return [Case(toast(*w, v), v, shows=("close",)) for v, w in says.items()] + [Case(toast(*says["info"], at="hover"), "info", "hover", ("pause under the pointer",)),
                                                                                Case(toast(LONG, (LONG + ". ") * 2), "info", long=True, note="lungo")]


def notice_cases():
    says = {"info": "La banca si aggiorna quando un ufficiale la apre.", "success": "Il profilo è salvato.", "warning": "Il tuo elenco ha più di tre giorni.", "danger": "Non è stato possibile leggere i dati."}
    return [Case(el("", notice(w, v, button("Riprova", "text") if v == "danger" else ""), w=360), v, shows=("close",)) for v, w in says.items()] + \
           [Case(el("", notice((LONG + ". ") * 2, "warning"), w=360), "warning", long=True, note="lungo")]


def empty(icon, title, text, action="", ink="text-3"):
    return el("empty", ic(icon, cls=f"huge ink-{ink}"), t(title, "title-medium", cls="wraps"), t(text, ink="text-2", cls="wraps"), action, w=280)


def empty_cases():
    return [Case(empty("inbox", "Nessuna richiesta", "Quando qualcuno chiede un oggetto, lo vedi qui.", button("Nuova richiesta", icon="add")), "empty", shows=("with an action",)),
            Case(empty("error", "Qualcosa è andato storto", "L'elenco non si è aperto.", button("Riprova", icon="refresh"), "danger"), "error", "error", ("with an action",)),
            Case(empty("power_settings_new", "Nessuno in linea", "I dati arrivano quando un altro membro è collegato."), "offline"),
            Case(empty("lock", "Solo per gli ufficiali", "Chiedi a chi guida la gilda."), "no permission"),
            Case(empty("search", LONG, (LONG + ". ") * 2), "empty", long=True, note="lungo")]


def title_bar_cases():
    more = icon_button("settings", says="Impostazioni")
    out = [Case(el("win win-full z-md only-bar", title_bar("Nome dell'addon", subtitle="31 in linea", extra=more), w=520), "full"),
           Case(el("win win-compact z-sm only-bar", title_bar("Nome dell'addon", True), w=260), "compact")]
    return out + [Case(el("win win-full z-md only-bar", title_bar(LONG, extra=more), w=520), "full", long=True, note="lungo, tagliato"),
                  Case(el("win win-compact z-sm only-bar", title_bar(LONG, True), w=260), "compact", long=True, note="lungo, tagliato")]


def window_cases():
    def small(text="Contenuto della finestra.", bar_="", extra="", **more):
        return window(title_bar("Finestra", extra=extra, at=bar_), t(text, ink="text-2", cls="wraps"), w=320, **more)
    return [Case(small(), "full"), Case(window(title_bar("Compatta", True), t("Contenuto della finestra.", ink="text-2", cls="wraps"), compact=True, w=220), "compact"),
            Case(small("Presa per la barra del titolo.", "is-dragged lay"), "full", "dragged", ("moved",), "mentre la sposti"),
            Case(small("Si tira dall'angolo in basso a destra.", cls="resizing"), "full", "hover", ("resized",), "mentre cambi misura"),
            Case(small("Non si sposta e non cambia misura.", extra=icon_button("lock", says="Bloccata"), grip=False), "full", shows=("locked",), note="bloccata"),
            Case(el("scaled", small("La stessa finestra all'80 %.")), "full", shows=("scaled",), note="scala 80 %"),
            Case(small((LONG + ". ") * 3), "full", long=True, note="lungo")]


def navigation(only_icons=False, chosen=1, w=200):
    rows_ = [nav_row("Inizio", "home"), nav_row("Banca", "account_balance", "selected"), nav_row("Richieste", "assignment", new="3", level=1), nav_row("Registro", "receipt_long", level=1),
             nav_row("Gruppi", "group_add")]
    if only_icons:
        rows_ = [nav_row("", "home"), nav_row("", "account_balance", "selected"), nav_row("", "assignment", new="3"), nav_row("", "group_add")]
        return el("navs only-icons", *rows_)
    return el("navs", t("Gilda", "label-small", "text-3", "nav-group"), *rows_, t("Personale", "label-small", "text-3", "nav-group"), nav_row("Profilo", "person"), w=w)


def navigation_cases():
    out = [Case(el("navs", nav_row("Banca", "account_balance", s), w=180), "side menu", s, ("chosen",) if s == "selected" else ()) for s in (*CLICK, "selected")]
    return out + [Case(navigation(), "side menu", "selected", ("chosen", "new", "groups"), "menu intero, con gruppi e novità"), Case(navigation(True), "icons only", "selected", ("chosen", "new")),
                  Case(el("navs", nav_row(LONG, "forum", new="12"), w=200), "side menu", long=True, note="lungo, tagliato")]


ITEMS = (("Pelle leggera", "193", "Materiali"), ("Seta di ragno", "82", "Tessuti"), ("Fiordipace", "81", "Materiali"), ("Lingotto di torio", "44", "Materiali"), ("Stoffa di lino", "8", "Consumabili"))


def item_table(states=("normal", "normal", "hover", "selected", "normal"), w=420, **more):
    return table((("Oggetto", "", False), ("Quanti", "arrow_downward", True), ("Dove", "filter_alt", False)), [(s, i, None, None) for s, i in zip(states, ITEMS)], "1.7fr 1.1fr 1.3fr", w=w, **more)


def table_cases():
    columns = (("Membro", "", False), ("Livello", "", True))
    tree = table(columns, [("normal", ("Valcor", "60"), 0, "expand_more"), ("normal", ("Valcora", "42"), 1, None), ("selected", ("Valcorino", "19"), 1, None), ("normal", ("Mirella", "60"), 0, "chevron_right")],
                 "2fr 1fr", w=280)
    picker = el("inline top", item_table(w=360), menu(*(el(f"mrow lay live{' is-picked' if on else ''}", tick(on), raw(w), tabindex="0", data_toggle="tick") for w, on in (("Quanti", True), ("Dove", True), ("Ultima vista", False))), w=150))
    out = [Case(table((("Oggetto", "", False), ("Quanti", "", True)), [(s, ITEMS[0][:2], None, None)], "2fr 1fr", w=220), "plain", s, ("chosen row",) if s == "selected" else ()) for s in (*CLICK, "selected")]
    return [Case(item_table(), "plain", "selected", ("sorted", "filtered", "chosen row"), "ordinata per «Quanti», filtrata per «Dove»"), Case(tree, "tree", "selected", ("chosen row",)),
            Case(item_table(bar_=True, foot=el("tfoot", t("5 di 1.000 righe", "body-small", "text-3"))), "plain", shows=("header always visible",), note="l'intestazione resta ferma, le righe scorrono"),
            Case(picker, "plain", shows=("columns shown or hidden",), note="colonne mostrate o nascoste"), *out,
            Case(table((("Un'intestazione molto lunga", "", False), ("Quanti", "", True)), [("normal", (LONG, "8"), None, None), ("normal", ("Corto", "120"), None, None)], "2fr 1fr", w=300), "plain", long=True,
                 note="lungo, tagliato")]


def sheet_cases():
    listed = el("stack gap-xs", *(el("inline top", ic("fiber_manual_record", True, "bullet ink-text-3"), t(w, cls="wraps")) for w in ("Porta le pozioni.", "Arriva dieci minuti prima.", LONG + ".")), w=280)
    pairs = el("pairs", *(t(a, "body-medium", "text-3") + t(b, cls="wraps") for a, b in (("Grado", "Ufficiale"), ("Nella gilda dal", "12 marzo"), ("Nota", LONG))), w=300)
    return [Case(el("stack", t("Come si chiede un oggetto", "title-small"), t("Apri la banca, scegli l'oggetto e premi Richiedi.", cls="wraps"), w=280), "text"),
            Case(listed, "list", shows=("long lines go to a new line",), long=True), Case(pairs, "name and value", shows=("long lines go to a new line",), long=True)]


def copy_cases():
    one = [Case(el("inline", field("AZK1-7F3C-22", at="readonly" if s == "normal" else s, w=200), icon_button("content_copy", "filled", says="Copia")), "one line", "readonly" if s == "normal" else s)
           for s in ("normal", "focus")]
    return one + [Case(el("inline", field(LONG, at="readonly", w=200), icon_button("content_copy", "filled", says="Copia")), "one line", "readonly", long=True, note="lungo"),
                  Case(el("stack", area((LONG + "\n") * 5, "readonly", 300, True), el("inline endwards", button("Copia tutto", icon="content_copy")), w=300), "text", "readonly", long=True, note="testo intero")]


def line_chart(lines=3, tip=True, w=520, name="Un nome di linea molto lungo"):
    """A sample of a chart. Each line has its name at its end."""
    values = ((20, 34, 30, 52, 60, 78), (50, 46, 55, 49, 58, 55), (70, 60, 44, 40, 30, 24), (10, 12, 22, 20, 34, 38), (34, 26, 20, 28, 18, 10), (84, 80, 86, 74, 88, 92))
    names = ("Tu", "Mirella", "Valcor", "Oreste", "Livia", name)
    x = [40 + i * 72 for i in range(6)]
    grid = "".join(f'<line class="g" x1="40" x2="400" y1="{y}" y2="{y}"/><text class="a" x="34" y="{y + 4}" text-anchor="end">{100 - (y - 20)}</text>' for y in (20, 70, 120))
    foot = "".join(f'<text class="a" x="{p}" y="142" text-anchor="middle">{d}</text>' for p, d in zip(x, ("lun", "mar", "mer", "gio", "ven", "sab")))
    drawn = "".join(f'<polyline class="s" style="stroke:var(--c-series-{i + 1})" points="{" ".join(f"{a},{120 - v}" for a, v in zip(x, values[i]))}"/>'
                    f'<text class="n" x="408" y="{124 - values[i][-1]}" style="fill:var(--c-series-{i + 1})">{names[i] if len(names[i]) < 13 else names[i][:12] + "…"}</text>' for i in range(lines))
    point = f'<line class="g strong" x1="{x[3]}" x2="{x[3]}" y1="20" y2="120"/><circle r="4" cx="{x[3]}" cy="{120 - values[0][3]}" style="fill:var(--c-series-1)"/>' if tip else ""
    legend = el("inline wrap", *(el("inline", el(f"key-line on-series-{i + 1}", tag="i"), t(names[i], "body-small", "text-2"), tag="span") for i in range(lines)))
    over = el("tip at-point", t("Giovedì", "label-large"), t("Tu: 52", "number-small")) if tip else ""
    return el("chart", f'<svg viewBox="0 0 500 150" role="img">{grid}{point}{drawn}{foot}</svg>', over, legend, w=w)


def area_chart():
    """Two lines with what is under them."""
    values = (((20, 34, 30, 52, 60, 78), 1), ((10, 16, 14, 22, 30, 36), 2))
    drawn = "".join(f'<line class="g" x1="40" x2="400" y1="{y}" y2="{y}"/>' for y in (20, 70, 120))
    for line, series in values:
        points = " ".join(f"{40 + i * 72},{120 - v}" for i, v in enumerate(line))
        drawn += (f'<polygon points="40,120 {points} 400,120" style="fill:var(--c-series-{series});opacity:.16"/>'
                  f'<polyline class="s" style="stroke:var(--c-series-{series})" points="{points}"/>')
    return el("chart", f'<svg viewBox="0 0 500 150" role="img">{drawn}</svg>', keys(("Tu", "Media del gruppo")), w=520)


def spark_chart():
    """The small line of a row: no axes, no words."""
    rows_ = (("Tu", (6, 9, 8, 14, 12, 18)), ("Mirella", (16, 12, 13, 9, 11, 7)))
    drawn = ""
    for i, (name, line) in enumerate(rows_):
        points = " ".join(f"{90 + k * 22},{24 + i * 28 - v}" for k, v in enumerate(line))
        drawn += said(10, 20 + i * 28, name, anchor="start") + f'<polyline class="s" style="stroke:var(--c-series-1)" points="{points}"/>' + said(230, 20 + i * 28, line[-1] * 40, anchor="start")
    return el("chart", f'<svg viewBox="0 0 280 60" role="img">{drawn}</svg>', w=280)


def chart_cases():
    return [Case(line_chart(1), "one or more lines", "hover", ("tooltip on a point",), "una linea, con il suggerimento sul punto"), Case(line_chart(3, False), "one or more lines", note="tre linee"),
            Case(line_chart(6, False), "one or more lines", long=True, note="sei linee, un nome lungo"), Case(area_chart(), "one or more lines", shows=("areas under the lines",), note="le aree sotto le linee"),
            Case(spark_chart(), "spark", note="la linea piccola di una riga")]


def scatter_chart(kind="points", tip=False, names=("Tu", "Media del gruppo"), wait=False, w=520):
    """A sample of points on two axes of numbers: `kind` is points, bubbles, coloured (bubbles in a colour by the value) or zones."""
    drawn = "".join(f'<line class="g" x1="40" x2="480" y1="{y}" y2="{y}"/>{said(34, y + 4, n, anchor="end")}' for y, n in ((20, 900), (70, 600), (120, 300)))
    drawn += '<line class="g strong" x1="40" x2="480" y1="140" y2="140"/>' + "".join(said(40 + i * 110, 154, i * 15) for i in range(5))
    drawn += said(260, 170, "Minuti")
    if kind == "zones":
        for x, y, wide, tall, veil, corner, anchor, ty in ((40, 10, 190, 60, .03, "Rapide e ricche", "start", 22), (230, 10, 250, 60, .09, "Lunghe e ricche", "end", 22),
                                                           (40, 70, 190, 70, .09, "Rapide e povere", "start", 134), (230, 70, 250, 70, .03, "Lunghe e povere", "end", 134)):
            drawn += f'<rect x="{x}" y="{y}" width="{wide}" height="{tall}" style="fill:var(--c-text-1);opacity:{veil}"/>'
            drawn += said(x + 6 if anchor == "start" else x + wide - 6, ty, corner, anchor=anchor)
    if wait:
        drawn += '<rect x="150" y="72" width="220" height="10" rx="5" style="fill:var(--c-surface-3)"/>'
        return el("chart", f'<svg viewBox="0 0 500 176" role="img">{drawn}</svg>', w=w)
    mine = ((110, 118, 9), (170, 96, 13), (215, 78, 18), (270, 62, 15), (320, 86, 11), (420, 40, 7))
    theirs = ((140, 88), (205, 58), (250, 66), (335, 34), (400, 26))
    if kind in ("bubbles", "coloured"):
        for x, y, r in sorted(mine, key=lambda one: -one[2]):
            colour = ("accent" if r >= 13 else "text-3") if kind == "coloured" else "series-1"
            drawn += f'<circle cx="{x}" cy="{y}" r="{r}" style="fill:var(--c-{colour});opacity:.8;stroke:var(--c-surface-1);stroke-width:var(--l-chosen)"/>'
    else:
        drawn += "".join(f'<circle cx="{x}" cy="{y}" r="4.5" style="fill:var(--c-series-1);stroke:var(--c-surface-1);stroke-width:var(--l-chosen)"/>' for x, y, _ in mine)
        if len(names) > 1:
            drawn += "".join(f'<path d="M{x},{y - 6} L{x + 6},{y + 4.5} L{x - 6},{y + 4.5} Z" style="fill:var(--c-series-2)"/>' for x, y in theirs)
    over = el("tip at-point", t("Abbazia", "label-large"), t("Minuti: 31", "number-small"), t("Esperienza: 650", "number-small")) if tip else ""
    # a series is told by the shape of its points, in the legend too
    shapes = ('<circle cx="5" cy="5" r="4.5" style="fill:var(--c-series-1)"/>', '<path d="M5,0 L10,9 L0,9 Z" style="fill:var(--c-series-2)"/>')
    legend = el("inline wrap", *(el("inline", f'<svg viewBox="0 0 10 10" style="width:var(--s-md);height:var(--s-md);flex:none">{shapes[i]}</svg>', t(n, "body-small", "text-2"), tag="span")
                                 for i, n in enumerate(names))) if kind == "points" else ""
    return el("chart", f'<svg viewBox="0 0 500 176" role="img">{drawn}</svg>', over, legend, w=w)


def scatter_cases():
    return [Case(scatter_chart(tip=True), "points", "hover", note="due serie, con forme diverse"), Case(scatter_chart("bubbles"), "bubbles", note="la grandezza è un terzo valore"),
            Case(scatter_chart("coloured"), "bubbles", shows=("a colour by value",), note="il colore secondo il valore"), Case(scatter_chart("zones"), "points", shows=("zones",), note="quattro zone con un nome"),
            Case(scatter_chart(names=("Un nome di serie molto lungo di un personaggio",)), "points", long=True, note="una serie, un nome lungo"),
            Case(scatter_chart(wait=True), "points", "loading", ("waiting",), "in attesa dei dati")]


def heat_chart(rows_=("lun", "mar", "mer", "gio", "ven"), hole=False, wait=False, tip=False, w=520):
    """A sample of a heatmap: days as rows, hours as columns, one colour from faint to full."""
    drawn = ""
    for r, name in enumerate(rows_):
        y = 8 + r * 22
        drawn += said(92, y + 14, name if len(name) < 14 else name[:12] + "\u2026", anchor="end")
        for c in range(12):
            x = 100 + c * 32
            if hole and r == 2 and c in (2, 3):
                drawn += f'<line x1="{x + 11}" x2="{x + 19}" y1="{y + 10}" y2="{y + 10}" style="stroke:var(--c-text-3);stroke-width:var(--l-chosen)"/>'
                continue
            drawn += f'<rect x="{x}" y="{y}" width="30" height="20" rx="3" style="fill:var(--c-surface-2)"/>'
            if not wait:
                strength = max(0, 7 - abs(c - 9) + (r * 3 + c) % 3) / 9
                drawn += f'<rect x="{x}" y="{y}" width="30" height="20" rx="3" style="fill:var(--c-series-1);opacity:{.12 + .83 * strength:.2f}"/>'
    foot = 8 + len(rows_) * 22
    drawn += "".join(said(115 + c * 64, foot + 12, f"{c * 4:02d}") for c in range(6))
    if not wait:
        drawn += said(372, foot + 34, "0", anchor="end") + said(482, foot + 34, "41", anchor="end")
        drawn += "".join(f'<rect x="{378 + i * 18}" y="{foot + 25}" width="16" height="10" style="fill:var(--c-series-1);opacity:{.12 + .83 * i / 4:.2f}"/>' for i in range(5))
    over = el("tip at-point", t("gio, ore 20", "label-large"), t("Online: 41", "number-small")) if tip else ""
    return el("chart", f'<svg viewBox="0 0 500 {foot + 44}" role="img">{drawn}</svg>', over, w=w)


def heatmap_cases():
    return [Case(heat_chart(tip=True), "grid", "hover", note="con il suggerimento sulla cella"), Case(heat_chart(hole=True), "grid", shows=("no value",), note="le celle senza valore hanno un trattino"),
            Case(heat_chart(("Un nome di riga molto lungo", "Guaritore", "Tank")), "grid", long=True, note="nomi lunghi"),
            Case(heat_chart(wait=True), "grid", "loading", ("waiting",), "in attesa dei dati")]


def on_circle(turn, far, x=100, y=80):
    """The place `far` from the centre at a part of a turn, from the top and clockwise."""
    return f"{x + math.sin(turn * math.tau) * far:.1f},{y - math.cos(turn * math.tau) * far:.1f}"


def slices(values, radius=70, hole=0, tokens=None, start=0.0, whole=1.0):
    """The parts of a whole, each from the end of the one before it, with the ground between them."""
    out, at, total = "", start, sum(values)
    for i, value in enumerate(values):
        end = at + whole * value / total
        far = int(end - at > .5)
        inner = f"L{on_circle(end, hole)} A{hole} {hole} 0 {far} 0 {on_circle(at, hole)}" if hole else "L100,80"
        token = tokens[i] if tokens else f"series-{i + 1}"
        out += (f'<path d="M{on_circle(at, radius)} A{radius} {radius} 0 {far} 1 {on_circle(end, radius)} {inner} Z" '
                f'style="fill:var(--c-{token});stroke:var(--c-surface-1);stroke-width:var(--l-chosen)"/>')
        at = end
    return out


def said(x, y, what, kind="a", anchor="middle"):
    return f'<text class="{kind}" x="{x}" y="{y}" text-anchor="{anchor}">{what}</text>'


def keys(names, mark="key-line"):
    return el("inline wrap", *(el("inline", el(f"{mark} on-series-{i + 1}", tag="i"), t(n, "body-small", "text-2"), tag="span") for i, n in enumerate(names)))


def round_chart(drawn, names=(), tip=None, w=300, box="0 0 200 160"):
    over = el("tip at-point", t(tip[0], "label-large"), t(tip[1], "number-small")) if tip else ""
    return el("chart", f'<svg viewBox="{box}" role="img">{drawn}</svg>', over, keys(names) if names else "", w=w)


def donut_cases():
    parts, names, roles = (520, 310, 260, 150), ("Missioni", "Creature", "Asta", "Raccolta"), ("Tank", "Guaritori", "Un nome di ruolo molto lungo")
    grounds = ("surface-3", "surface-3", "surface-3")
    empty = '<circle cx="100" cy="80" r="60" style="fill:none;stroke:var(--c-surface-3);stroke-width:20"/>'
    return [Case(round_chart(slices(parts, 70, 45) + said(100, 82, "1.240", "n") + said(100, 97, "oro"), names, ("Missioni", "520 \u00b7 42%")), "ring", "hover", ("a number in the middle",), "con il numero in mezzo"),
            Case(round_chart(slices((8, 12, 40)), roles), "pie", long=True, note="la torta, un nome lungo"),
            Case(round_chart(slices((45, 30, 25), 70, 50) + slices((25, 35, 40), 47, 30), roles[:2]), "rings", note="due anelli"),
            Case(round_chart(empty + said(100, 84, "Ancora niente")), "ring", shows=("no data",), note="senza dati"),
            Case(round_chart(slices((1, 1, 1), 70, 45, grounds)), "ring", "loading", ("waiting",), "in attesa dei dati")]


def web(values, series, radius=60):
    points = " ".join(on_circle(i / len(values), radius * v / 100) for i, v in enumerate(values))
    return (f'<polygon points="{points}" style="fill:var(--c-series-{series});opacity:.16"/>'
            f'<polygon class="s" points="{points}" style="stroke:var(--c-series-{series})"/>')


def radar_cases():
    names = ("Danni", "Cure", "Difesa", "Morti", "Presenza", "Aiuto")
    ground = "".join(f'<polygon class="g" style="fill:none" points="{" ".join(on_circle(i / 6, 60 * k / 4) for i in range(6))}"/>' for k in range(1, 5))
    for i, n in enumerate(names):
        x, y = on_circle(i / 6, 68).split(",")
        ground += said(x, float(y) + 4, n, anchor="middle" if i % 3 == 0 else "start" if i < 3 else "end")
    rings = "".join(f'<circle class="g" style="fill:none" cx="100" cy="80" r="{r}"/>' for r in (35, 70))
    values, drawn = (75, 40, 55, 90, 30), ""
    for i, v in enumerate(values):
        radius = v * .7
        drawn += (f'<path d="M100,80 L{on_circle(i / 5, radius)} A{radius} {radius} 0 0 1 {on_circle((i + 1) / 5, radius)} Z" '
                  f'style="fill:var(--c-series-{i + 1});stroke:var(--c-surface-1);stroke-width:var(--l-chosen)"/>')
    you, group = (85, 40, 60, 70, 90, 55), (60, 55, 65, 50, 70, 65)
    return [Case(round_chart(ground + web(you, 1) + web(group, 2), ("Tu", "Media del gruppo"), ("Danni", "Tu: 85")), "radar", "hover", ("more profiles",), "due profili"),
            Case(round_chart(ground + web(you, 1), ("Un nome molto lungo di un profilo",)), "radar", long=True, note="uno solo, un nome lungo"),
            Case(round_chart(rings + drawn, ("Fuoco", "Gelo", "Arcano", "Ombra", "Natura")), "polar", note="area polare"),
            Case(round_chart(ground), "radar", "loading", ("waiting",), "in attesa dei dati")]


def ring_cases():
    def half(value, token, name="reputazione"):
        return round_chart(slices((value, 100 - value), 70, 50, (token, "surface-3"), .75, .5) + said(100, 76, f"{value}%", "n") + said(100, 96, name), box="0 0 200 100", w=200)
    return [Case(half(72, "accent"), "accent", shows=("value",), note="verso un obiettivo"), Case(half(95, "success"), "success"), Case(half(40, "warning"), "warning"),
            Case(half(12, "danger", "un nome molto lungo\u2026"), "danger", long=True, note="un nome lungo")]


def bar_chart(kind="", lying=False, wait=False, name="Un nome molto lungo di una creatura", tip=False, w=520):
    """A sample of a chart of columns, or of bars that lie: `kind` is stacked, groups, range, line or nothing (two side by side)."""
    words = ("lun", "mar", "mer", "gio", "ven")
    values = ((62, 71, 68, 79, 84), (21, 26, 24, 31, 28), (12, 10, 18, 14, 20), (30, 26, 34, 28, 38))

    def box(x, y, wide, tall, series, faint=False):
        colour = "var(--c-surface-2)" if faint else f"var(--c-series-{series + 1})"
        return f'<rect x="{x}" y="{y}" width="{wide}" height="{tall}" rx="4" style="fill:{colour}"/>'

    if lying:
        rows_ = ((name, 91), ("Ladro", 79), ("Lupo", 48))
        drawn = "".join(box(150, 14 + i * 40, v * 2.8, 22, 0) + said(142, 30 + i * 40, n if len(n) < 20 else n[:18] + "\u2026", anchor="end") + said(156 + v * 2.8, 30 + i * 40, v * 10, anchor="start")
                        for i, (n, v) in enumerate(rows_))
        return el("chart", f'<svg viewBox="0 0 500 130" role="img">{drawn}</svg>', w=w)
    drawn = "".join(f'<line class="g" x1="40" x2="480" y1="{y}" y2="{y}"/>' for y in (20, 70, 120))
    for i, day in enumerate(words):
        x = 70 + i * 88
        drawn += said(x, 142, day)
        if wait:
            drawn += box(x - 12, 120 - 30 - i * 12, 24, 30 + i * 12, 0, True)
        elif kind == "stacked":
            a, b = values[0][i] // 2, values[1][i]
            drawn += box(x - 12, 120 - a, 24, a, 0) + box(x - 12, 118 - a - b, 24, b, 1)
        elif kind == "groups":
            for side, pair in enumerate(((0, 2), (1, 3))):
                a, b = values[pair[0]][i] // 2, values[pair[1]][i]
                drawn += box(x - 25 + side * 26, 120 - a, 24, a, side * 2) + box(x - 25 + side * 26, 118 - a - b, 24, b, side * 2 + 1)
        elif kind == "range":
            low, high = values[1][i], values[0][i]
            drawn += box(x - 12, 120 - high, 24, high - low, 0)
        elif kind == "line":
            drawn += box(x - 12, 120 - values[0][i], 24, values[0][i], 0)
        else:
            drawn += box(x - 25, 120 - values[0][i], 24, values[0][i], 0) + box(x + 1, 120 - values[1][i], 24, values[1][i], 1)
    if kind == "line":
        points = " ".join(f"{70 + i * 88},{120 - v}" for i, v in enumerate((60, 64, 69, 72, 76)))
        drawn += f'<polyline class="s" style="stroke:var(--c-series-2)" points="{points}"/>'
    over = el("tip at-point", t("Giovedì", "label-large"), t("Tu: 79", "number-small")) if tip else ""
    return el("chart", f'<svg viewBox="0 0 500 150" role="img">{drawn}</svg>', over, w=w)


def bar_cases():
    return [Case(bar_chart(tip=True), "columns", "hover", note="due serie, con il suggerimento"), Case(bar_chart("stacked"), "columns", shows=("stacked",), note="impilate"),
            Case(bar_chart("groups"), "columns", shows=("in groups",), note="impilate a gruppi"), Case(bar_chart("range"), "columns", shows=("from a value to another",), note="da un valore a un altro"),
            Case(bar_chart("line"), "columns", shows=("a line over them",), note="con una linea"), Case(bar_chart(lying=True), "bars", long=True, note="sdraiate, un nome lungo"),
            Case(bar_chart(wait=True), "columns", "loading", ("waiting",), "in attesa dei dati")]


def form_field(label, control, hint="", error="", required=False, w=240, beside=None):
    """`beside`: the width of the column of the label, when the label is at the left of the control."""
    said = (t(label, "label-medium", "text-2", "wraps"), t("obbligatorio", "label-small", "text-3") if required else "")
    below = under(error) if error else under(hint, "hint") if hint else ""
    if beside:
        return el("sided", el("sided-label", *said, w=beside), el("stack gap-xs grow", control, below), w=w)
    return el("stack gap-xs", el("inline", *said, tag="span"), control, below, w=w)


def form_field_cases():
    v, h = "plain", "horizontal"
    two = el("stack", form_field("Nome", field("Valcor", cls="full"), w=340, beside=110), form_field("Motivo", field(hint="Perché ti serve", cls="full"), required=True, w=340, beside=110), w=340)
    across = [Case(form_field("Quanti", field("20", number=True, cls="full"), "Ne restano 44", w=340, beside=110), h, shows=("hint",), note="l'etichetta a sinistra"),
              Case(form_field("Quanti", field("200", at="error", number=True, cls="full"), error="Il massimo è 44", w=340, beside=110), h, "error", ("error",)),
              Case(two, h, shows=("required",), note="in un Form le etichette hanno una colonna sola"),
              Case(form_field("Nome", field("Valcor", cls="full"), w=180), h, note="stretta: l'etichetta va sopra")]
    return across + [Case(form_field("Nome", field("Valcor", cls="full")), v, shows=("any control with label",)), Case(form_field("Quanti", field("20", number=True, cls="full"), "Ne restano 44"), v, shows=("hint",), note="con un aiuto"),
            Case(form_field("Motivo", field(hint="Perché ti serve", cls="full"), required=True), v, shows=("required",), note="obbligatorio"),
            Case(form_field("Quanti", field("200", at="error", number=True, cls="full"), error="Il massimo è 44"), v, "error", ("error",)),
            Case(form_field("Grado", el("wide", select("Ufficiale"))), v, note="con una scelta"),
            Case(form_field("Nome", field("Valcor", at="disabled", cls="full"), "Lo decide il gioco"), v, "disabled"),
            Case(form_field(LONG, field("Valcor", cls="full"), LONG + "."), v, long=True, note="lungo")]


def setting(label, control, says="", cls=""):
    return el(f"setting {cls}", el("two grow", t(label, cls="wraps"), t(says, "body-small", "text-3", "wraps") if says else "", tag="span"), control)


def form_cases():
    def notices(on):
        return el("stack gap-sm", setting("Avvisi sullo schermo", switch(on)), setting("Quanto restano", segments(("5 s", "10 s", "Sempre"), 1, "normal" if on else "disabled"), cls="inset"),
                  setting("Con un suono", switch(on, "normal" if on else "disabled"), cls="inset"), w=380)
    form = el("stack", form_field("Oggetto", field("Lingotto di torio", cls="full"), w=340), form_field("Motivo", field(hint="Perché ti serve", cls="full"), required=True, w=340),
              el("inline endwards", button("Annulla", "outline"), button("Invia", "primary")), w=340)
    return [Case(form), Case(notices(True), shows=("rows that depend on another one",), note="le righe rientrate dipendono dalla prima"),
            Case(notices(False), "", "disabled", ("rows that depend on another one",), "la prima è spenta: le altre non rispondono"),
            Case(el("stack gap-sm", setting(LONG, switch(True), LONG + "."), setting("Corto", switch()), w=380), long=True, note="lungo")]


def toolbar(*kids, w=None):
    return el("toolbar", *kids, **({"w": w} if w else {}))


def toolbar_cases():
    kids = field(hint="Cerca", lead="search", w=180), select("Tutte le classi", w=160), chip("Solo in linea", "filter", on=True), el("fill-space", tag="i"), icon_button("refresh", says="Ricarica"), button("Nuova", "primary", icon="add")
    return [Case(toolbar(*kids, w=700)), Case(toolbar(*kids, w=360), note="stretta: va a capo"),
            Case(toolbar(chip("Solo quelli collegati in questo momento", "filter"), button("Aggiungi una richiesta nuova", icon="add"), w=420), long=True, note="lungo")]


def appearance_form(look):
    """The page of settings of the look. Here it works for real: it changes this page."""
    themes = [th for th in look["themes"] if not th.get("extra")]
    names = {"standard": "Normali", "red-green": "Rosso-verde", "blue-yellow": "Blu-giallo"}
    ids = [th["id"] for th in themes]
    parts = (setting("Tema", segments([th["name"] for th in themes], 0, name=("theme", ids))),
             setting("Colori", segments([names.get(p, p) for p in look["palettes"]], 0, name=("palette", look["palettes"])), "Per chi distingue male alcuni colori"),
             setting("Contrasto alto", segments(("No", "Sì"), 0, name=("high", ("usual", "high"))), "Testi e bordi più forti"),
             setting("Animazioni", segments(("Sì", "No"), 0, name=("moves", ("yes", "no")))),
             setting("Bagliori", segments(("Sì", "No"), 0, name=("effects", ("yes", "no")))))
    rest = (setting("Misura del testo", segments([f"{n} %" for n in look["choices"]["textSize"]["values"]], 0)),
            setting("Carattere", segments(("Del kit", "Del gioco", "Più leggibile"), 0), "Il carattere si cambia solo nella galleria"),
            setting("Scala", slider(29, shown=f"{look['choices']['scale']['default']} %")))
    return parts, rest


def appearance_cases(look):
    parts, rest = appearance_form(look)
    shows = ("theme", "palette", "contrast", "size of the text", "animations", "font")
    return [Case(card(*parts, *rest, title="Aspetto", icon="palette", cls="outlined", w=560), shows=shows, note="tema, colori, contrasto, animazioni e bagliori cambiano davvero questa pagina"),
            Case(card(setting(LONG, segments(("Sì", "No"), 0)), cls="outlined", w=560), long=True, note="lungo")]


def status_cases(look):
    says = {"health": (72, "3.120"), "resource": (45, "45 %"), "experience": (30, "30 %"), "shield": (55, "820"), "plain": (60, "60 %")}
    return [Case(status_bar(n, v, w), v) for v, (n, w) in says.items()] + [
        Case(status_bar(66, "health", secret=True), "health", shows=("takes values the game keeps secret",), note="valore segreto: si riempie, senza numero"),
        Case(status_bar(80, "resource", "12.345.678 / 15.000.000"), "resource", long=True, note="numero lungo"),
        Case(marked_bar(72, 4300, look), "health", shows=("marks along the health",), note="tacche lungo la vita, e quanto vale la più piccola")]


def slot_cases():
    icons = {"item": ("diamond", ""), "ability": ("swords", ""), "buff": ("arrow_upward", ""), "debuff": ("arrow_downward", "")}
    out = [Case(slot(icons[v][0], v), v) for v in icons] + [Case(slot("diamond", "item", s), "item", s) for s in CLICK[1:]]
    return out + [Case(slot("diamond", "item", count="20"), "item", shows=("with a count",), note="con il numero"), Case(slot("arrow_downward", "debuff", count="3"), "debuff", shows=("with a count",), note="penalità, tre volte"),
                  Case(slot("diamond", "item", count="1.000"), "item", long=True, note="numero lungo")]


def cast_bar(name, look="", done=57, time="1.3", spell="school_fire"):
    """The bar of a cast, as UI/Game/CastBar.lua draws it: `look` is the token of the colour, with its sign; without it, the player's own."""
    sign = {"plate-cast": "front_hand", "plate-cast-cooling": "timer", "plate-cast-locked": "lock", "plate-cast-unknown": "help"}.get(look)
    lane = el("lane", el("", tag="i", style=f"width:{done}%"), raw(name, "name"), raw(time, "time"), tag="span")
    return el("castbar", el("spell", ic(spell), tag="span"), lane, el("sign", ic(sign), tag="span") if sign else "", style=f"--w:190;--h:18;--of:var(--c-{look or 'plate-cast'})")   # DEFAULT and HEIGHT in CastBar.lua


def cast_cases():
    both = ("cast and channel",)
    answers = ("whether it can be interrupted",)
    return [Case(cast_bar("Palla di fuoco"), note="il tuo: nessun segno"),
            Case(cast_bar("Palla di fuoco", "plate-cast"), shows=answers, note="si può interrompere"),
            Case(cast_bar("Palla di fuoco", "plate-cast-cooling"), shows=answers, note="si può, ma la tua interruzione non è pronta"),
            Case(cast_bar("Palla di fuoco", "plate-cast-locked"), shows=answers, note="non si può"),
            Case(cast_bar("Palla di fuoco", "plate-cast-unknown"), shows=answers, note="il gioco non lo dice"),
            Case(cast_bar("Raggi mentali", "plate-cast", 43), shows=both, note="una canalizzazione: cala"),
            Case(cast_bar(LONG, "plate-cast"), long=True, note="nome lungo: si taglia")]


def unit_cases(look):
    return [Case(unit_frame("member", "Quercia", role="role-healer"), "member"),
            Case(unit_frame("main", "Tu", "health-self", 80, number="3.120 / 3.900"), "main"),
            Case(unit_frame("pet", "Lupo", value=60), "pet"),
            Case(unit_frame("member", "Felce", role="role-tank", white=20), "member", note="con uno scudo: la fine della vita è bianca"),
            Case(unit_frame("member", "Betulla", "class-mage", 64, "role-damage"), "member", shows=("three ways to colour the health",), note="nel colore della classe"),
            Case(unit_frame("member", "Canna", "wound-serious", 38, "role-damage"), "member", shows=("three ways to colour the health",), note="secondo quanta vita resta"),
            Case(unit_frame("member", "Erica", "health-dead", 100, "health-dead", "Morto", more="is-dead"), "member", shows=("dead",), note="morto: grigio, sbiadito, segno solo col contorno"),
            Case(unit_frame("member", "Salice", value=90, role="role-damage", more="is-far"), "member", shows=("far",), note="lontano: sbiadito; oltre 100 iarde il segno è solo un contorno"),
            Case(unit_frame("member", "Ontano", value=55, role="role-tank", strips=effects(look, ("magic", "curse", "poison", "disease"), 2)), "member", shows=("its effects",),
                 note="i danni che si tolgono: magia, maledizione, veleno, malattia; sotto, quello che aiuta"),
            Case(unit_frame("member", "Tiglio", value=45, role="role-damage", white=10, coming=25, strips=effects(look, ("poison",), 1, (20, 70))), "member", shows=("its effects",),
                 note="a destra le tue cure col tempo passato; sulla vita uno scudo e le cure in arrivo"),
            Case(unit_frame("member", "Acero", role="role-healer", strips=effects(look, helps=1, lacks="icon")), "member", shows=("one that lacks",), note="manca un tuo effetto: solo l'icona"),
            Case(unit_frame("member", "Olmo", role="role-damage", more="lacks-edge", strips=effects(look, helps=1, lacks="edge")), "member", shows=("one that lacks",),
                 note="manca un tuo effetto: icona e bordo dorato"),
            Case(unit_frame("member", LONG, role="role-tank"), "member", long=True, note="nome lungo: si taglia")]


def keyboard_cases():
    return [Case(el("inline wrap", field("Lingotto di torio", w=150), button("Annulla", "outline"), button("Invia", "primary", "focus")), "", "focus", (), "l'anello dice dove sei; si vede solo con la tastiera"),
            Case(el("stack gap-xs", *(el("inline", key(k), t(w, ink="text-2")) for k, w in (("Tab", "al controllo dopo"), ("Invio", "preme"), ("Esc", "chiude una cosa sola, quella più in alto")))), note="i tasti")]


def components(look):
    """The 53 of the first version, in the order of the catalogue's families."""
    C = Component
    return [
        C("Text", "Base", "I testi, ognuno con il suo carattere e la sua misura.", SMALL, text_cases),
        C("Icon", "Base", "Un disegno, un significato. Vuoto a riposo, pieno quando dice «è questa».", SMALL, icon_cases),
        C("Divider", "Base", "Una linea sottile fra due cose.", (), lambda: [Case(el("stack", t("Sopra"), el("rule", tag="i"), t("Sotto"), w=160), "horizontal"),
                                                                       Case(el("inline", t("Prima"), el("rule-v", tag="i"), t("Dopo")), "vertical")]),
        C("Layout", "Base", "Mette le cose in fila, in colonna o in griglia, con gli spazi giusti.", (), layout_cases),
        C("Placeholder", "Base", "Il posto di quello che sta arrivando.", SMALL, lambda: [Case(el("stack", el("bone", tag="i"), el("bone short", tag="i"), w=200), "line"), Case(el("bone tallest", tag="i", w=120), "block")]),
        C("Spinner", "Base", "Sto lavorando, un momento.", SMALL, lambda: [Case(el("spin ink-control-active", spinner(), tag="span"), "ring", "loading")]),
        C("ScrollArea", "Base", "Un pezzo di pagina che scorre, con la barra che si trascina.", (), scroll_area_cases),
        C("Keyboard", "Base", "Non è un pezzo: è come tutti rispondono alla tastiera.", (), keyboard_cases),
        C("Button", "Actions", "Quello che si preme. Uno solo principale per ogni vista.", ALL, button_cases),
        C("IconButton", "Actions", "Un pulsante fatto solo di un'icona, sempre con il suo suggerimento.", SMALL, icon_button_cases),
        C("ButtonGroup", "Actions", "Una scelta fra poche, tutte in vista.", SMALL, segments_cases),
        C("Toolbar", "Actions", "Ricerca, filtri e azioni sopra un elenco.", (), toolbar_cases),
        C("Checkbox", "Choices", "Sì o no, anche più di uno.", SMALL, checkbox_cases),
        C("RadioGroup", "Choices", "Uno solo fra alcuni.", SMALL, radio_cases),
        C("ChipGroup", "Choices", "Chip in fila da scegliere, uno o più; va su più righe.", SMALL, chip_group_cases),
        C("Switch", "Choices", "Accende e spegne, subito.", SMALL, switch_cases),
        C("Select", "Choices", "Una scelta in un elenco che si apre.", SMALL, select_cases),
        C("Range", "Choices", "Un valore fra due estremi.", SMALL, slider_cases),
        C("TextBox", "Inputs", "Una riga da scrivere.", SMALL, text_box_cases),
        C("TextArea", "Inputs", "Più righe da scrivere.", MIDDLE, text_area_cases),
        C("CopyBox", "Inputs", "Un testo da copiare: il gioco non lascia scrivere negli appunti.", MIDDLE, copy_cases),
        C("Field", "Inputs", "Un controllo con la sua etichetta, l'aiuto e l'errore.", (), form_field_cases),
        C("Form", "Inputs", "Più campi insieme.", (), form_cases),
        C("AppearanceForm", "Inputs", "La pagina «Aspetto», uguale in ogni addon. Qui funziona davvero.", MIDDLE, lambda: appearance_cases(look)),
        C("Nav", "Navigation", "Le pagine di una finestra, a lato.", MIDDLE, navigation_cases),
        C("Menu", "Navigation", "Le azioni che si aprono con un clic.", SMALL, menu_cases),
        C("Tabs", "Navigation", "Le parti di una pagina.", SMALL, tabs_cases),
        C("Badge", "Feedback", "Una parola o un numero che dice com'è una cosa.", SMALL, badge_cases),
        C("Chip", "Feedback", "Un filtro, una scelta o un'etichetta.", SMALL, chip_cases),
        C("Message", "Feedback", "Una conferma breve, in basso nella finestra. Se ne va da sola.", (), message_cases),
        C("Toast", "Feedback", "Un avviso nell'angolo dello schermo, sopra il gioco.", (), toast_cases),
        C("Alert", "Feedback", "Un avviso dentro la pagina. Resta finché serve.", (), notice_cases),
        C("EmptyState", "Feedback", "Cosa si vede quando non c'è niente.", (), empty_cases),
        C("Progress", "Feedback", "A che punto siamo.", SMALL, progress_cases),
        C("ProgressRing", "Feedback", "Quanto manca a un obiettivo, a mezzo anello.", SMALL, ring_cases),
        C("Tooltip", "Feedback", "La spiegazione sotto il puntatore.", (), tooltip_cases),
        C("Window", "Windows", "La finestra: intera, o compatta sopra il gioco.", SMALL, window_cases),
        C("TitleBar", "Windows", "Nome, stato e tasto per chiudere.", SMALL, title_bar_cases),
        C("Dialog", "Windows", "Una domanda che ferma il resto.", SMALL, dialog_cases),
        C("Drawer", "Windows", "Il dettaglio di una cosa, accanto all'elenco.", (), side_panel_cases),
        C("Card", "Content", "Un gruppo di cose che stanno insieme.", (), card_cases),
        C("Accordion", "Content", "Un titolo che apre e chiude quello che ha sotto.", (), disclosure_cases),
        C("List", "Content", "Righe, una sotto l'altra.", SMALL, list_cases),
        C("Sheet", "Content", "Un testo da leggere: paragrafi, elenchi, nome e valore.", MIDDLE, sheet_cases),
        C("Table", "Data", "Righe e colonne, da ordinare e filtrare.", SMALL, table_cases),
        C("LineChart", "Charts", "Come un numero cambia nel tempo.", MIDDLE, chart_cases),
        C("BarChart", "Charts", "Quanto è grande ogni cosa, una accanto all'altra.", MIDDLE, bar_cases),
        C("DonutChart", "Charts", "Le parti di un tutto.", MIDDLE, donut_cases),
        C("RadarChart", "Charts", "Più misure della stessa cosa, attorno a un centro.", MIDDLE, radar_cases),
        C("ScatterPlot", "Charts", "Come stanno insieme due numeri, con un punto o una bolla per ogni cosa.", MIDDLE, scatter_cases),
        C("Heatmap", "Charts", "Quanto, in una griglia di righe e colonne.", MIDDLE, heatmap_cases),
        C("StatusBar", "Game", "Salute, risorsa, esperienza.", SMALL, lambda: status_cases(look)),
        C("IconSlot", "Game", "L'icona di un oggetto o di un'abilità. Qui i disegni sono segnaposto: in gioco sono quelli del gioco.", SMALL, slot_cases),
        C("UnitFrame", "Game", "Il riquadro di qualcuno: del gruppo, tu e il tuo bersaglio, un animale. Nelle strisce nere, i suoi effetti.", (), lambda: unit_cases(look)),
        C("CastBar", "Game", "Quello che qualcuno sta lanciando: il segno dice se si può interrompere.", (), cast_cases),
    ]
