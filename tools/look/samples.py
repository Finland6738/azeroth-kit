"""The parts of the page around the components: the switches, the decisions, the sample windows, the comparisons. Used by tools/look_page.py."""
import itertools
from typing import NamedTuple

from look.draw import (WORDS, appearance_form, badge, button, card, checkbox, chip, components, dialog, el, esc, field, ic, icon_button,
                       item_table, line_chart, menu, menu_row, navigation, notice, radio, segments, select, setting, slider, switch, t,
                       tabs, title_bar, toast, toolbar, window, bar, status_bar)

MISSING = "<!--missing-->"   # look_page.py writes here what it did not find

FAMILIES = {"Base": "Le basi", "Actions": "Azioni", "Choices": "Scelte", "Inputs": "Campi", "Navigation": "Muoversi", "Feedback": "Risposte", "Windows": "Finestre", "Content": "Contenuto", "Data": "Dati",
            "Charts": "Grafici", "Game": "Pezzi del gioco"}
GROUPS = {
    "surface": "i fondi, dal più basso al più alto", "line": "linee e bordi", "text": "testi", "accent": "il pulsante principale e i collegamenti", "glow": "ornamento: bagliore e sfumatura",
    "container": "riga e scheda scelte, messaggio breve", "control": "tutto quello che è acceso", "outcome": "com'è andata", "outcome-ink": "il testo sul pulsante che elimina",
    "level": "quanto è difficile: da «niente per te» a «troppo»", "alert": "gli avvisi sopra il gioco", "graph": "i punti di un grafo", "graph-canvas": "il fondo di un grafo", "series": "le linee di un grafico",
    "voice": "le voci che parlano al giocatore", "near": "nemici vicini", "state": "la minaccia, uguale in ogni tema", "plate": "le barre sopra i nemici", "call": "i segni per chiamare un bersaglio",
    "over-the-game": "fondi sopra il gioco", "role": "difesa, cura, danno", "family": "le famiglie di distintivi", "celebration": "la festa quando si vince qualcosa",
}


class Page(NamedTuple):
    look: dict
    older: dict            # the theme Comet starts from
    before: dict           # Aurora before its corrections
    corrections: dict      # what changed: {palette or "": {token: (was, is)}}
    today: dict            # the look with the least texts and the disabled opacity of today
    measures: object       # Tests/test_look.py: distances and eyes
    look_class: object


def follow(page, theme, *kids, palette=None, cls=""):
    """A part in a theme of its own. Without `palette` it follows the one chosen for the page; the contrast is always followed."""
    own = {"data_theme": theme} | ({"data_palette": palette} if palette else {})
    return el(f"look ground {page.look_class(theme, palette or page.look['palettes'][0], False)} {cls}", *kids, **own)


def say(text, cls=""):
    return f'<p class="ty-body-large ink-text-2 {cls}">{text}</p>'


# --- the windows ----------------------------------------------------------------------------------------------------------------------------

def full_window(w=960):
    top = title_bar("Nome dell'addon", subtitle="31 in linea, aggiornato un minuto fa", extra=button("Cerca ovunque", "outline", icon="search") + icon_button("settings", says="Impostazioni"))
    main = el("stack grow", el("inline spread", t("Banca di gilda", "title-large"), button("Esporta", icon="file_export")), tabs(("Oggetti", "Richieste", "Registro"), 0, new={1: "3"}),
              toolbar(field(hint="Cerca", lead="search", w=140), select("Ogni scheda", w=130), chip("Solo utili", "filter", on=True)),
              item_table(w=430), el("inline spread", t("5 di 214 oggetti", "body-small", "text-3"), el("", bar(64, "accent", "Spazio usato", "64 %"), w=180)))
    side = el("panel in-page", el("inline spread", t("Nuova richiesta", "title-medium"), icon_button("close", "close", says="Chiudi")), segments(("Prelievo", "Deposito"), 0),
              el("stack gap-xs", t("Oggetto", "label-medium", "text-2"), field("Lingotto di torio", cls="full")), el("stack gap-xs", t("Quanti", "label-medium", "text-2"), field("20", number=True, cls="full")),
              setting("Urgente", switch(True)), notice("Decide un ufficiale.", "info", close=False), button("Invia richiesta", "primary", cls="full glow"))
    return window(top, el("wcols", navigation(w=195), main, side), w=w)


def compact_window():
    rows = (("Tu", 92, "danger", "104 %"), ("Mirella", 74, "warning", "86 %"), ("Oreste", 41, "safe", "48 %"), ("Livia", 18, "safe", "21 %"), ("Famiglio", 9, "unknown", "?"))
    lines = [el(f"threat lay live{' is-selected' if i == 0 else ''}", ic(f"state_{s}", cls=f"ink-state-{s}"), t(n, "body-medium", "text-1", "name"),
                el("status flat", el(f"on-state-{s}", tag="i", style=f"width:{v}%")), t(p, "number", "text-1", "num"), tag="div", tabindex="0") for i, (n, v, s, p) in enumerate(rows)]
    return window(title_bar("Minaccia", True, extra=icon_button("lock", says="Bloccata") + icon_button("tune", says="Opzioni")), tabs(("Gruppo", "Tutti", "Riepilogo"), 0),
                  el("rows", *lines), el("inline spread", badge("In combattimento", "warn"), t("02:41", "number", "text-2")), compact=True, w=280)


def windows(page):
    return "".join((el("shot", full_window()), el("shot", el("inline top wrap wide-gap", compact_window(),
                    toast("Nuova richiesta", "Mirella chiede 20 lingotti di torio."), dialog("Sciogliere il gruppo?", "Gli altri quattro membri ricevono un avviso.", button("Annulla", "outline"),
                                                                                             button("Sciogli", "danger"))))))


# --- the decisions -----------------------------------------------------------------------------------------------------------------------------

def choice(number, title, question, a, b, best, why, taken=False):
    """a, b: (words, drawing). `taken`: the owner has chosen the recommended one already."""
    def side(letter, words, drawing):
        return el("side" + (" best" if letter == best else ""), el("inline wrap", t(letter, "display-small", "accent-text"), t(words, "title-small", cls="wraps"),
                                                                   badge("scelta" if taken else "consigliata", "accent") if letter == best else ""), drawing)
    answer = el("inline wrap", t("La tua scelta:", "label-large", "text-2"), el("segs", *(el(f"seg lay live{' is-on' if taken and letter == best else ''}", ic("check", cls="when-on"), f'<span class="t">{w}</span>', tag="span",
                                                                                              tabindex="0", data_toggle="one", data_answer=f"{number}", data_value=letter)
                                                                                           for w, letter in (("A", "A"), ("B", "B"), ("Ne parliamo", "da discutere")))))
    return el("decision card outlined", t(f"{number}. {title}", "title-large", cls="wraps"), say(question), el("sides", side("A", *a), side("B", *b)), say(f"<b>Perché {best}.</b> {why}"), answer,
              tag="article", id=f"d{number}", data_decision=str(number))


def shapes_sample():
    return el("stack start", el("inline wrap", field("Lingotto di torio", w=150), select("Tutte le classi", w=150)), menu(menu_row("Tutte le classi", chosen=True), menu_row("Guerriero"), w=150),
              el("inline wrap", chip("Prelievo", on=True), chip("Deposito"), checkbox("Urgente", True)), el("inline wrap", button("Annulla", "outline"), button("Invia", "primary")))


def on_sample():
    return el("stack start", el("inline wrap", switch(True, words="Acceso"), checkbox("Urgente", True), radio("Tutti", True)), segments(("Giorno", "Settimana", "Mese"), 1), el("", slider(60, shown="60 %"), w=220),
              el("inline wrap", chip("Danno", on=True), button("Invia", "primary")))


def small_text_sample():
    def part(size, title):
        return el(f"z-{size} stack start", t(title, "label-large", "text-2"), el("inline wrap", badge("In linea", "ok"), badge("3", "number"), t("Aggiornato un minuto fa", "body-small", "text-3")),
                  el("inline wrap", button("Annulla", "outline", "disabled"), field("Valcor", at="disabled", w=110)))
    return el("stack", part("md", "In una finestra"), part("sm", "In una finestra compatta"))


def screens(back):
    """Three screens one after the other, with the window in them: (width, height of the screen, of the window)."""
    steps = (("Schermo grande: la finestra ha la misura che hai scelto", 150, 92, 104, 66), ("Schermo piccolo: la finestra si stringe per starci", 90, 58, 82, 48),
             ("Di nuovo grande: " + ("torna la tua misura" if back else "resta piccola"), 150, 92, *((104, 66) if back else (82, 48))))
    return el("inline top wrap wide-gap", *(el("stack gap-xs step", el("screen", el("mini", el("mini-bar", tag="i"), style=f"--w:{ww};--h:{wh}"), style=f"--w:{sw};--h:{sh}"), t(words, "body-small", "text-2", "wraps"))
                                            for words, sw, sh, ww, wh in steps))


def close_pairs(page):
    """The pairs of Aurora that were under their least distance, before and after the corrections."""
    look, m = page.look, page.measures
    aurora = next(th for th in look["themes"] if th["id"] == "aurora")
    names = {"standard": "colori normali", "red-green": "colori per rosso-verde", "blue-yellow": "colori per blu-giallo"}
    says = {"control": "«Acceso» e «riuscito»", "graph": "Due punti di un grafo", "series": "Due linee di un grafico"}
    out = []
    for rule in look["distance"]:
        for palette in look["palettes"]:
            near_, a, b, eyes = m.closest(look, page.before, palette, rule)
            # a palette that changes none of the two says the same thing again
            if near_ >= rule["least"] or (palette != look["palettes"][0] and eyes is None):
                continue
            kind = a.split("-")[0]
            seen = "come lo vede chi ha quel difetto" if eyes else "come lo vedono tutti"

            def side(theme):
                one, two = (m.colour_of(look, theme, palette, x) for x in (a, b))
                near = m.distance(one, two, eyes)
                sample = (el("inline wrap", switch(True, words="Acceso"), badge("Riuscito", "ok")) if kind == "control"
                          else el("inline wrap", *(el("inline", el(f"dot big on-{x}", tag="i"), t(w, "body-small"), tag="span") for x, w in ((a, "Mirella"), (b, "Valcor")))) if kind == "graph"
                          else line_chart(6, False, 300, "Sofia"))
                flat = "".join(el("sw", tag="i", style="background:rgb({} {} {})".format(*(round(c * 255) for c in m.seen_by(m.rgb(x), eyes)))) for x in (one, two))
                return follow(page, theme["id"], sample, el("inline wrap", el("pair", flat, tag="span"), t(f"distanza {near:.1f}".replace(".", ","), "number"), t(seen, "body-small", "text-3")), palette=palette, cls="stack")
            out.append((f"{says.get(kind, a)}, {names.get(palette, palette)}", f"{a} e {b}: ne servono {rule['least']}", side(page.before), side(aurora)))
    return out


def bars_sample(page, theirs):
    """The bars of a player, in every theme and palette. `theirs`: the colours of the theme, as the page drew them; else the proposed ones."""
    names = {"standard": "colori normali", "red-green": "per rosso-verde", "blue-yellow": "per blu-giallo"}
    rows_ = (("health", "Salute", 72, "3.120"), ("mana", "Mana", 45, "1.840"), ("rage", "Rabbia", 30, "30"), ("energy", "Energia", 80, "80"),
             ("experience", "Esperienza", 58, "58 %"), ("shield", "Scudo", 25, "820"))
    borrowed = {"health": "ok", "mana": "series-1", "rage": "err", "energy": "warn", "experience": "accent", "shield": "series-2"}

    def line(key, words, value, figure):
        fill = borrowed[key] if theirs else f"vital-{key}"
        return el("vline", t(words, "body-small", "text-2"), el("status flat" + ("" if theirs else " vital"), el(f"on-{fill}", tag="i", style=f"width:{value}%")), t(figure, "number", "text-1", "num"))

    def panel(theme, palette):
        return follow(page, theme["id"], el("stack gap-xs", t(f"{theme['name']}, {names.get(palette, palette)}", "label-large", "text-2", "wraps"),
                                            el("card outlined gap-xs", *(line(*r) for r in rows_))), palette=palette)
    return el("thirds bars", *(panel(th, p) for th in page.look["themes"] for p in page.look["palettes"]))


def decisions(page):
    pairs = close_pairs(page)
    today = page.today
    changed = len(page.corrections[""])
    old = el("stack", *(el("stack gap-xs", t(w, "label-large", cls="wraps"), t(n, "body-small", "text-3", "wraps"), one) for w, n, one, _ in pairs))
    new = el("stack", *(el("stack gap-xs", t(w, "label-large", cls="wraps"), t(n, "body-small", "text-3", "wraps"), two) for w, n, _, two in pairs))
    least = page.look["leastText"]
    off, off_today = (round(x["states"]["disabled"]["textOpacity"] * 100) for x in (page.look, today))
    new_one = choice(6, "I colori delle barre del giocatore",
                     "Salute, mana, rabbia, energia, esperienza e scudo non avevano un colore loro: la pagina ne prendeva in prestito. Quali vuoi? Sotto ci sono tutti i temi e i tre gruppi di colori.",
                     ("I colori del gioco, uguali in ogni tema, su fondo scuro", bars_sample(page, False)), ("I colori del tema, sul fondo delle altre barre", bars_sample(page, True)), "A",
                     "Si riconoscono subito, come nel gioco, e non cambiano da un tema all'altro. Per avere il giallo dell'energia e lo scudo chiaro il fondo della barra resta scuro anche in Aurora. Con B la salute cambia colore con il tema.")
    return "".join((
        new_one,
        choice(1, "La forma: quadrato o tondo", "I campi, gli elenchi che si aprono, i menu e le scelte hanno gli angoli vivi oppure smussati? I pulsanti restano tondi in tutti e due i casi.",
               ("Quadrato quello che riempi o scegli, tondo quello che premi", shapes_sample()), ("Anche campi e menu con gli angoli smussati", el("alt-round", shapes_sample())), "A",
               "Si capisce dalla forma che cosa si preme e che cosa si scrive. È già così in uno dei tuoi addon; negli altri i campi cambiano.", taken=True),
        choice(2, "Il colore di quello che è acceso", "Interruttori, caselle, scelte e cursori accesi: verde acqua in ogni tema, oppure il colore del tema?",
               ("Sempre verde acqua", on_sample()), ("Il colore principale del tema", el("alt alt-accent", on_sample())), "A",
               "Con B quello che è acceso sembra un pulsante da premere: guarda «Danno» accanto a «Invia». Con A la differenza si vede, ed è uguale in ogni addon.", taken=True),
        choice(3, "Il testo più piccolo e quello disattivato", f"Il testo più piccolo misura {least['md']} punti, {least['sm']} nelle finestre compatte, e quello disattivato si vede al {off} %. "
               f"Oggi in alcuni addon è {today['leastText']['md']} e {today['leastText']['sm']}, al {off_today} %.",
               (f"{least['md']} e {least['sm']} punti; disattivato al {off} %", small_text_sample()), (f"{today['leastText']['md']} e {today['leastText']['sm']} punti; disattivato al {off_today} %", el("alt-today", small_text_sample())), "A",
               "Con B in Aurora il testo disattivato quasi non si legge: provalo con il tema chiaro. A occupa un po' più di spazio.", taken=True),
        choice(4, "La finestra su uno schermo più piccolo", "Se lo schermo o la scala non bastano, la finestra si stringe. Quando torna il posto, che cosa succede?",
               ("Torna alla misura che avevi scelto", screens(True)), ("Resta piccola, e la rifai a mano", screens(False)), "A", "Giocare una volta su un altro schermo non deve cambiare quello che avevi sistemato.", taken=True),
        choice(5, "Aurora: i colori troppo vicini", "Nel tema chiaro alcune coppie di colori si somigliavano troppo. Hai scelto di correggerle, e ora è fatto: a sinistra com'erano, a destra come sono. "
               "I riquadri qui sotto sono sempre in Aurora. La distanza dice quanto due colori si distinguono: 10 vuol dire «chiaramente diversi».", ("Com'erano", old), ("Come sono ora", new), "B",
               f"Sono {changed} ritocchi che quasi nessuno nota, e uno che si vede solo con i colori per blu-giallo: lì «riuscito» è più scuro, perché per chi vede male il blu era uguale a «acceso». "
               "Ora tutte le distanze sono nella regola, senza eccezioni.", taken=True),
        el("card outlined decision", t("Le tue risposte", "title-large"), say("Scegli qui sopra, poi copia queste righe e mandamele."), el("area field is-readonly full answers", '<span class="t wraps grow" id="answers"></span>'),
           button("Copia le risposte", "primary", icon="content_copy", id="copy-answers"), tag="article")))


# --- the comparisons -----------------------------------------------------------------------------------------------------------------------------

def small_sample(title, colours=""):
    """The same few pieces for every theme beside another."""
    return el("stack", el("inline spread", t(title, "display-small", "text-1"), t(colours, "body-small", "text-3") if colours else badge("Nuovo", "accent")),
              card(el("inline wrap", badge("Riuscito", "ok"), badge("Attenzione", "warn"), badge("Errore", "err")),
                   el("list", el("row lay live", ic("diamond"), '<span class="t">Stoffa di lino</span><span class="t num end">8</span>', tabindex="0"),
                      el("row is-selected", ic("diamond", True), '<span class="t">Lingotto di torio</span><span class="t num end">44</span>')),
                   el("card inner", t("Una scheda dentro la scheda", "body-medium", "text-2", "wraps"), el("inline", switch(True, words="Acceso"), t("Collegamento", "label-large", "accent-text"))),
                   el("inline wrap", button("Annulla", "outline"), button("Invia", "primary", cls="glow")), title="Banca", icon="account_balance", cls="outlined"))


def all_together(page):
    names = {"standard": "colori normali", "red-green": "per rosso-verde", "blue-yellow": "per blu-giallo"}
    return el("thirds", *(follow(page, th["id"], small_sample(th["name"], names.get(p, p)), palette=p) for th in page.look["themes"] for p in page.look["palettes"]))


def before_and_after(page):
    comet = next(th for th in page.look["themes"] if th["id"] == "comet")

    def part(theme):
        steps = el("steps", *(el(f"step-{i} on-{s}", t(s, "body-small", "text-2")) for i, s in enumerate(("bg", "surface-1", "surface-2", "surface-3", "raised"))))
        links = el("inline wrap", *(t(w, "label-large", k) for w, k in (("Collegamento", "accent-text"), ("Attenzione", "warn"), ("Errore", "err"), ("Riuscito", "ok"), ("Acceso", "control-active"))))
        return follow(page, theme["id"], small_sample(theme["name"]), steps, links, item_table(w=400), cls="stack")
    return el("halves", part(page.older), part(comet))


def swatches(page):
    return el("groups", *(el("stack gap-xs", t(GROUPS.get(g["id"], g["id"]), "label-large", "text-2", "wraps"),
                             el("swatches", *(el("swatch", el(f"sw on-{k}", ic(page.look["signs"][k], cls="ink-bg") if k in page.look["signs"] else "", tag="i"), t(k, "body-small", "text-3")) for k in g["tokens"])))
                          for g in page.look["groups"]))


# --- the page --------------------------------------------------------------------------------------------------------------------------------------

def shown_case(case, named=False):
    """`named`: the variant is written beside the row, and not under the drawing."""
    variant = WORDS[case.variant] if case.variant and not named else ""
    text = ": ".join(w for w in (variant, case.note) if w) if case.note else ", ".join(dict.fromkeys(w for w in (variant, WORDS[case.state] if case.state != "normal" or not variant else "") if w))
    return (f'<figure class="case{" wide" if case.long else ""}" data-variant="{esc(case.variant)}" data-state="{case.state}" data-shows="{esc("|".join(case.shows))}"{" data-long" if case.long else ""}>'
            f'<div class="stage">{case.body}</div><figcaption class="ty-body-small ink-text-3">{esc(text)}</figcaption></figure>')


def shown_cases(cases):
    """A variant with many states in a row has a row of its own, with its name; the others follow one another."""
    runs = [(v, list(run)) for v, run in itertools.groupby(cases, key=lambda k: k.variant)]
    out, loose = [], []
    for variant, run in runs:
        if variant and len(run) >= 4 and len(runs) > 1:
            out += [el("run", "".join(loose))] if loose else []
            out.append(el("named", t(WORDS[variant], "label-medium", "accent-text", "run-name"), el("run", *(shown_case(k, True) for k in run))))
            loose = []
        else:
            loose += [shown_case(k) for k in run]
    return "".join(out) + (el("run", "".join(loose)) if loose else "")


def shown_component(c):
    sizes = " · ".join(c.sizes) if c.sizes else "una misura sola"
    return el("component", el("inline wrap", t(c.name, "title-medium"), t(sizes, "number-small", "text-3")), say(c.says),
              el("cases z-md", shown_cases(c.cases())), tag="article", id=f"c-{c.name}", data_component=c.name, data_family=c.family, data_sizes=" ".join(c.sizes))


def controls(page):
    look = page.look
    parts = appearance_form(look)[0]
    eyes = {"none": "Normale", "protan": "Senza rosso", "deutan": "Senza verde", "tritan": "Senza blu"}
    size = setting("Misura", segments(("Compatta", "Normale", "Grande"), 1, name=("size", look["sizeOrder"])))
    seen = setting("Chi guarda", segments([eyes[k] for k in ("none", *page.measures.MATRICES)], 0, name=("eyes", ("none", *page.measures.MATRICES))))
    return el("controls", *parts[:3], size, *parts[3:], seen)


def section(ident, title, text, *kids):
    return el("section", t(title, "display", cls="wraps"), say(text) if text else "", *kids, tag="section", id=ident)


def missing_note(fonts, icons):
    """What the page lacks, for the owner."""
    lines = []
    if fonts:
        lines.append("Mancano questi caratteri, e il testo è in quello del browser: " + ", ".join(fonts) + ".")
    if icons:
        lines.append(f"Mancano {len(icons)} disegni delle icone: al loro posto c'è un quadratino.")
    return el("missing", *(notice(line, "warn", close=False) for line in lines)) if lines else ""


def body(page):
    parts = components(page.look)
    order = [f for f in FAMILIES if any(c.family == f for c in parts)]
    links = [("decisioni", "Cosa decidere"), ("finestre", "Due finestre intere"), ("temi", "Tutti i temi"), ("comet", "Comet, prima e dopo"), ("colori", "Tutti i colori")]
    side = el("side-links", *(f'<a class="ty-label-large" href="#{i}">{esc(w)}</a>' for i, w in links),
              *(f'<a class="ty-label-large" href="#f-{f}">{esc(FAMILIES[f])}</a>' + "".join(f'<a class="ty-body-small sub" href="#c-{c.name}">{c.name}</a>' for c in parts if c.family == f) for f in order), tag="nav")
    top = el("page-top", '<details class="panel-of-controls" open><summary class="ty-label-large lay live">Tema, colori e misura</summary>', controls(page), "</details>", tag="header")
    intro = el("section", t("L'aspetto del kit", "display-large", cls="wraps"), say("Questa è la prova di come saranno le finestre dei tuoi addon. Cambia tema, colori e misura con i comandi in alto: cambia tutta la pagina. "
               "I pezzi rispondono al mouse e alla tastiera."), say("Quello che qui non si vede: il <b>carattere del gioco</b>, che è di Blizzard e si vede solo nella galleria in gioco, e com'è davvero la pagina sullo schermo del gioco. "
               "I nomi e i numeri sono inventati."), MISSING, tag="section")
    main = el("main", intro,
              section("decisioni", "Cosa decidere", "Una scelta nuova, la 6, in cima. Le altre cinque le hai già fatte il 27 dicembre. In ognuna A e B sono gli stessi pezzi, disegnati nei due modi.", decisions(page)),
              section("finestre", "Due finestre intere", "Una finestra normale, e una compatta che sta sopra il gioco, con un avviso e una domanda.", el("seen", windows(page))),
              section("temi", "Tutti i temi", "Gli stessi pezzi nei tre temi, ognuno con i tre gruppi di colori.", el("seen", all_together(page))),
              section("comet", "Comet, prima e dopo", f"A sinistra {esc(page.older['name'])}, il tema da cui parte; a destra Comet. I fondi sono più verdi e si staccano meglio uno dall'altro.", el("seen", before_and_after(page))),
              section("colori", "Tutti i colori", "Ogni colore del tema, con il suo nome nel kit.", el("seen", swatches(page))),
              *(section(f"f-{f}", FAMILIES[f], "", el("seen", *(shown_component(c) for c in parts if c.family == f))) for f in order),
              el("section", say("Caratteri: Outfit, JetBrains Mono e Orbitron (SIL Open Font License 1.1). Icone: Material Symbols Rounded di Google (Apache 2.0). Pagina fatta dai dati del kit, GPL-3.0.", "credits"), tag="footer"), tag="main")
    return top + el("frame", side, main)
