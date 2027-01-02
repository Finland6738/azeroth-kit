"""Writes the page on which the owner approves the bars of who is on the screen (K2.8): build/bars.html, one file that opens without a network.

Colours, measures, marks and names of the signs come from UI/ThemeData.lua, the drawings from the sheets of Media/Icons (the ones the game loads),
the fonts from Media/Fonts, the colours that were corrected from ADR 0004. Three drawings are of this page only: what was not chosen, to compare.

  bars_page.py          the drawings, the sections, the file
  look/bars.py          one bar, with everything it can carry
  look/bars.css         where its parts are; the rest is that of the page of the look

Usage: python -X utf8 tools/bars_page.py [--out <file>]
It needs the packages lupa and Pillow. The words are for the owner, in Italian.
"""
import argparse
import base64
import io
import os
import re
import sys
from dataclasses import replace

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(ROOT, "tools"), os.path.join(ROOT, "Tests")]

import look_page   # noqa: E402
import make_icons   # noqa: E402
import own_glyphs   # noqa: E402
import test_look as measures   # noqa: E402
from look.bars import OWN, Artist, Bar, Loss, scale, sign   # noqa: E402
from look.draw import badge, button, el, esc, ic, segments, setting, t   # noqa: E402
from look.samples import follow, say, section   # noqa: E402

MANA, RAGE, ENERGY = "vital-mana", "vital-rage", "vital-energy"
LOSS_WORDS = {"stunned": "Stordito", "afraid": "Impaurito", "charmed": "Ammaliato", "asleep": "Addormentato", "changed": "Trasformato", "disoriented": "Disorientato",
              "unknown": "Sotto controllo, non si sa quale", "silenced": "Silenziato", "locked": "Scuola di magia bloccata", "disarmed": "Disarmato", "taunted": "Provocato",
              "rooted": "Radicato", "slowed": "Rallentato", "immune": "Immune ai controlli", "rising": "Sta tornando in vita"}
LOSS_GROUPS = {"loss-control": "Non controlla il personaggio", "loss-action": "Non può usare qualcosa", "loss-move": "Non si muove bene", "loss-none": "Buono per lui"}
ADVICE = ("Interrompi", "block", "Calcio", "state-warning")     # what an addon says over a bar
CALL = ("medical_services", "call-leaf")
PALETTES = {"standard": "colori normali", "red-green": "per rosso-verde", "blue-yellow": "per blu-giallo"}

# Not chosen, drawn here to compare: two arrows that go up.
def arrows_up(c):
    c.disc(12, 4.6, 2.7)
    for y in (14.8, 20.8):
        c.stroke([(4.6, y), (12, y - 5), (19.4, y)], 2.7)


# --- the drawings ------------------------------------------------------------------------------------------------------------------------

def image(mask):
    from PIL import Image
    out, white = io.BytesIO(), Image.new("LA", mask.size, (255, 0))
    white.putalpha(mask)
    white.save(out, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(out.getvalue()).decode()


class Drawings:
    """The cells of the atlas as images: {class of the sign: (the small sheet, what is seen when the page makes it larger)}."""

    def __init__(self):
        from PIL import Image
        self.places = {(name, "" if form == "places" else form): i for i, (name, form) in enumerate(make_icons.cells())}
        self.sheets = [(Image.open(os.path.join(ROOT, "Media", "Icons", file + ".tga")).getchannel("A"), cell) for file, cell, _, _, _ in make_icons.SHEETS]

    def cell(self, place, large):
        sheet, cell = self.sheets[large]
        x, y = place % make_icons.COLUMNS * make_icons.pitch(cell), place // make_icons.COLUMNS * make_icons.pitch(cell)
        return sheet.crop((x, y, x + cell, y + cell))

    def other(self, name, side):
        """A drawing that is not in the atlas."""
        canvas = own_glyphs.Canvas(side, own_glyphs.GRID, 0)
        {"arrows_up": arrows_up}[name](canvas)
        return canvas.image

    def pair(self, name, form):
        if name == "arrows_up":
            return tuple(self.other(name, cell) for _, cell in self.sheets)
        place = self.places.get((name, form), self.places.get((name, "")))
        return self.cell(place, 0), self.cell(place, 1)

    def css(self, body):
        """A rule for each sign the page uses."""
        out = []
        for used in sorted(set(re.findall(r'class="sign s-([a-z_-]+)"', body))):
            name, _, form = used.partition("-")
            small, large = self.pair(name, form)
            out += [f".s-{used}{{--m:url({image(small)})}}", f":is(.zoom-2,.zoom-3) .scene:not(.real) .s-{used},.large .s-{used}{{--m:url({image(large)})}}"]
        return "\n".join(out)

    def sprite(self, body):
        """The icons of the page itself."""
        out = []
        for name, form in sorted(set(re.findall(r'href="#i-([a-z0-9_]+)(-f)?"', body))):
            data = image(self.cell(self.places.get((name, "filled" if form else ""), self.places[name, ""]), 1))
            out.append(f'<symbol id="i-{name}{form}" viewBox="0 0 48 48"><mask id="m-{name}{form}"><image href="{data}" width="48" height="48"/></mask>'
                       f'<rect width="48" height="48" fill="currentColor" mask="url(#m-{name}{form})"/></symbol>')
        return "".join(out)


def number(value):
    return f"{value:,}".replace(",", ".")


# --- who is on the screen --------------------------------------------------------------------------------------------------------------------

YOU = Bar("self", "60", "player", .9, 3400, (MANA, .7))
FRIEND = Bar("ally", "58", "player", .75, 4200, (MANA, .6))
ENEMY = Bar("hostile", "61", "player", .65, 3900, (RAGE, .4))
NEUTRAL = Bar("neutral", "60", "", 1, 3000)
BEAST = Bar("hostile", "62", "", .7, 2600)
BOSS = {"tone": "boss", "level": "??", "who": "boss"}


def who_there_is():
    return (("Tu", YOU, "giallo in ogni tema e con ogni gruppo di colori"), ("Un amico", FRIEND, "blu"), ("Un giocatore nemico", ENEMY, "rosso"),
            ("Neutrale", NEUTRAL, "arancione; avorio con i colori per rosso-verde"), ("Lo stesso, mentre lotta con te", replace(NEUTRAL, tone="hostile", health=.8), "diventa rosso tutto insieme"),
            ("Già di altri", Bar("tapped", "60", "", .85, 3000), "grigio, anche mentre lotta con te"), ("Non si sa chi è", Bar("unknown", "??", "", 1, 0, known=False), "senza segno"),
            ("Nemico normale", BEAST, "nessun segno"), ("Raro", replace(BEAST, who="rare"), "diamante, anche se è élite"), ("Élite", replace(BEAST, who="elite", greatest=7400), "stella"),
            ("Boss", replace(BEAST, tone="boss", level="??", who="boss", greatest=45000), "viola se si può combattere, con il teschio, anche in un raid"),
            ("Un boss amico", replace(FRIEND, level="??", who="boss", greatest=45000), "resta blu: con lui non si combatte"),
            ("Un boss già di altri", replace(BEAST, tone="tapped", level="??", who="boss", greatest=45000), "resta grigio"),
            ("Tu, in PvP", replace(YOU, who="pvp"), "una bandiera al posto dell'omino"),
            ("Un amico in PvP", replace(FRIEND, who="pvp"), "nel colore della barra"),
            ("Un nemico in PvP", replace(ENEMY, who="pvp"), "lo stesso per tutti e tre"))


def levels():
    """An enemy on both sides of each limit, then others at the same level, the two cases without a number, and a boss."""
    def beside(over, note, bar=BEAST):
        words = "Al tuo livello" if not over else f"{abs(over)} {'livello' if abs(over) == 1 else 'livelli'} {'sopra' if over > 0 else 'sotto'} di te"
        return words, replace(bar, level=str(OWN + over)), note
    return (beside(-7, "grigio, e così più in basso"), beside(-6, "verde"), beside(-3, "verde"), beside(-2, "giallo"), beside(0, "giallo"), beside(2, "giallo"), beside(3, "arancione"), beside(4, "arancione"),
            beside(5, "rosso"), beside(6, "rosso"), beside(7, "viola, e così più in alto"),
            ("Il gioco non dice il livello", replace(BEAST, level="??"), "viola: è il caso di un boss del mondo"), ("Il livello non si può leggere", replace(BEAST, level="??", known=False), "nessun colore dei sei"),
            beside(-7, "viola: un boss lo è sempre, qualunque livello abbia", replace(BEAST, who="boss", tone="boss", greatest=45000)),
            beside(3, "la stessa regola per un amico", FRIEND), beside(-7, "e per un giocatore nemico", ENEMY), beside(5, "e per chi è neutrale", NEUTRAL), ("Tu", YOU, "sempre giallo"),
            beside(5, "con uno scudo magico cambia solo l'interno", replace(FRIEND, shape="magic")), beside(-7, "lo stesso per un invulnerabile", replace(ENEMY, shape="full")))


def healths():
    def of(words, greatest, **more):
        return words, replace(BEAST, greatest=greatest, health=.86, **more)
    return (of("61 di vita", 61), of("99", 99), of("156: nessuna tacca", 156), of("200: ancora nessuna", 200), of("450", 450), of("999", 999), of("4.200", 4200), of("9.096", 9096), of("10.000", 10000, who="elite"),
            of("10.001", 10001, who="elite"), of("45.000", 45000, **BOSS), of("450.000", 450000, **BOSS), of("4 milioni", 4000000, **BOSS))


def specials():
    return (("Scudo magico", replace(FRIEND, shape="magic"), "la magia non lo tocca"), ("Invulnerabile, tu", replace(YOU, shape="full"), "niente ti tocca; la barra resta del suo colore"),
            ("Invulnerabile, un amico", replace(FRIEND, shape="full"), "resta blu: d'oro sono il bordo e il quadrato"), ("Invulnerabile, un nemico", replace(ENEMY, shape="full"), "resta rosso"),
            ("Non può morire", replace(FRIEND, above="undying"), "scudo d'oro con un cuore"), ("Può risorgere", replace(YOU, above="returns"), "due ali"),
            ("Più armatura", replace(FRIEND, marks=(("armour", "more"),)), "forma piena, a destra"), ("Meno armatura", replace(BEAST, who="rare", marks=(("armour", "less"),)), "forma tagliata, a sinistra"),
            ("Più resistenza magica", replace(FRIEND, marks=(("magic", "more"),)), "disco"), ("Meno resistenza magica", replace(BEAST, who="elite", marks=(("magic", "less"),)), "disco tagliato"),
            ("Più tutte e due", replace(YOU, marks=(("both", "more"),)), "scudo con un disco"), ("Meno tutte e due", replace(BEAST, tone="boss", level="??", who="boss", marks=(("both", "less"),)), "lo stesso, tagliato"),
            ("Un meno e un più", replace(BEAST, who="elite", marks=(("magic", "less"), ("armour", "more"))), "il segno sul bordo ha il suo posto in mezzo"),
            ("Tutto insieme", replace(BEAST, tone="boss", level="??", who="boss", greatest=45000, above="returns", marks=(("armour", "less"), ("magic", "more")), resource=(MANA, .6), loss=Loss("slowed", .6)), "il caso più pieno"))


def shields():
    """The cases of the drawing the owner chose from: the shield is what it takes yet, in parts of a whole health."""
    return (("Tu", replace(YOU, health=1, absorb=.2), "l'ultima parte della vita è bianca"), ("Un amico", replace(FRIEND, health=.6, absorb=.2), "finisce dove finisce la vita di ora"),
            ("Un nemico", replace(BEAST, health=.65, absorb=.25), ""), ("Neutrale", replace(NEUTRAL, absorb=.3), "una riga scura lo divide dalla vita"),
            ("Un boss", replace(BEAST, **BOSS, health=.8, greatest=45000, absorb=.15, resource=(MANA, .7)), ""),
            ("Più grande della vita", replace(YOU, health=.35, absorb=.6), "tutta la vita rimasta è bianca, e niente sulla parte vuota"),
            ("Insieme a uno scudo magico", replace(FRIEND, health=.9, absorb=.25, shape="magic"), "chi protegge da magia o colpi tiene quadrato e bordo di prima"))


# --- the parts of the page ---------------------------------------------------------------------------------------------------------------------

class Parts:
    def __init__(self, look):
        self.look, self.art = look, Artist(look)

    def scene(self, *bars, size="md", cls="", over=None):
        return el(f"scene {cls}", el("pack", *(self.art.bar(b, size, over) for b in bars)))

    def both_sizes(self, *bars, cls="", over=None):
        return el(f"scene {cls}", el("pack column", *(el("pack", *(self.art.bar(b, size, over) for b in bars)) for size in ("md", "sm"))))

    def lone_loss(self, kind, side, left=.7):
        return self.art.loss(Loss(kind, left), "md", side / 2, side / 2, side).replace('class="loss"', 'class="loss sign-alone"').replace("left:0px;top:0px;", "")

    def lone_ruler(self, side):
        """What stands before the worth of a long mark, alone."""
        name, token = self.look["healthSigns"]["worth"]
        return el("ruler", sign(name, "vital-back", side, side / 2, side / 2, "under"), sign(name, token, side, side / 2, side / 2), style=f"width:{side}px;height:{side}px")

    # the choices: my pick is always the first
    def choice(self, number, title, question, why, *options):
        letters = "ABC"[:len(options)]
        sides = [el("side" + (" best" if i == 0 else ""), el("inline wrap", t(letters[i], "display-small", "accent-text"), t(words, "title-small", cls="wraps"), badge("consigliata", "accent") if i == 0 else ""), drawing)
                 for i, (words, drawing) in enumerate(options)]
        answers = [(x, x) for x in letters] + [("Ne parliamo", "da discutere")]
        answer = el("inline wrap", t("La tua scelta:", "label-large", "text-2"),
                    el("segs", *(el("seg lay live" + (" is-on" if v == "A" else ""), ic("check", cls="when-on"), f'<span class="t">{esc(w)}</span>', tag="span", tabindex="0", data_toggle="one",
                                    data_answer=str(number), data_value=v) for w, v in answers)))
        return el("decision card outlined", t(f"{number}. {title}", "title-large", cls="wraps"), say(question), el("three", *sides), say(f"<b>Perché A.</b> {why}"), answer,
                  tag="article", id=f"d{number}", data_decision=str(number))

    def approval(self, number, title, question, kid):
        """A choice with one proposal: yes, or something to change."""
        answers = (("Va bene", "A, va bene"), ("Da cambiare", "da cambiare"))
        answer = el("segs", *(el("seg lay live" + (" is-on" if i == 0 else ""), ic("check", cls="when-on"), f'<span class="t">{esc(w)}</span>', tag="span", tabindex="0", data_toggle="one",
                                 data_answer=str(number), data_value=v) for i, (w, v) in enumerate(answers)))
        return el("decision card outlined", t(f"{number}. {title}", "title-large", cls="wraps"), say(question), kid, el("inline wrap", t("La tua scelta:", "label-large", "text-2"), answer),
                  tag="article", id=f"d{number}", data_decision=str(number))

    def in_palette(self, palette, kid):
        """A part always in one group of colours, whatever the page has."""
        look = look_page.look_class(self.look["themes"][0]["id"], palette, False)
        return el(f"look {look} stack start", kid, data_theme=self.look["themes"][0]["id"], data_palette=palette)

    def choices(self):
        def kinds(told):
            cases = (("raro", "rare", 2600, ""), ("raro élite", "rare", 8800, "crown"), ("élite", "elite", 7400, ""), ("boss", "boss", 45000, ""), ("boss di raid", "boss", 4000000, "dragon"))
            bars = [(words, replace(BEAST, who=who, greatest=n, tone="boss" if who == "boss" else "hostile", level="??" if who == "boss" else BEAST.level, signs=((SIGN[who], other),) if told and other else ())) for words, who, n, other in cases]
            return el("stack start", *(el("inline wrap", self.scene(bar), t(words, "body-small", "text-3")) for words, bar in bars),
                      el("inline wrap", t("a grandezza vera:", "body-small", "text-3"), self.both_sizes(*(bar for _, bar in bars[:2] + bars[4:]), cls="real")))
        SIGN = self.look["healthSigns"]["who"]

        def neutral(inside):
            return el("stack", *(self.in_palette(p, el("stack gap-xs", self.scene(replace(NEUTRAL, number="plate-neutral", inside=look_inside if inside else "plate-neutral-back")), t(PALETTES[p], "body-small", "text-3")))
                                 for p, look_inside in (("standard", "plate-other-back"), ("red-green", "plate-other-back"))))

        def shielded(token):
            return el("stack", *(self.in_palette(p, el("stack gap-xs", self.scene(replace(FRIEND, shape="magic", guard=token, loss=Loss("stunned", .7))), t(PALETTES[p], "body-small", "text-3")))
                                 for p in ("standard", "red-green")))

        def rising(name):
            loss = self.lone_loss("rising", 40).replace("s-loss_rising", "s-" + name)
            on_bar = replace(FRIEND, health=.02, loss=Loss("rising", .5))
            return el("stack start", el("inline wrap", el("scene large", loss), t("sta tornando in vita", "body-small", "text-3")),
                      el("scene", self.art.bar(on_bar).replace("s-loss_rising", "s-" + name)),
                      el("inline wrap", self.scene(replace(FRIEND, above="returns")), t("può risorgere", "body-small", "text-3")))
        full = Bar("boss", "??", "boss", .8, 45000, (MANA, .6), marks=(("armour", "less"),), numbers=("36.0K / 45.0K", "4.0K"), name="Capo dei predoni", advice=ADVICE)
        steps = {"numbers": "la riga dei numeri", "advice": "il consiglio di un addon", "name": "il nome", "worth": "la misura delle tacche", "shortMarks": "le tacche corte", "mark": "armatura e resistenza", "resource": "la risorsa"}

        def going(order):
            out = [self.scene(full, cls="with-worth", over=16)]
            for i in range(len(order)):
                out.append(el("stack gap-xs", self.scene(replace(full, without=tuple(order[:i + 1])), cls="with-worth", over=0 if "mark" in order[:i + 1] else 16), t(f"{i + 1}. va via: {steps[order[i]]}", "body-small", "text-3")))
            return el("stack start", *out)
        order = self.look["healthCrowded"]
        swap = {"mark": "resource", "resource": "mark"}
        other = [swap.get(step, step) for step in order]
        later = [step for step in order if step != "numbers"]
        later.insert(later.index("worth") + 1, "numbers")
        you = replace(YOU, numbers=("3.1K / 3.4K", "2.8K"))
        boss = replace(BEAST, tone="boss", level="??", who="boss", greatest=4000000, percent=True, health=.6, resource=(MANA, .6), numbers=("2.4M / 4.0M", "88.0K"), loss=Loss("slowed", .6))
        nine = replace(BEAST, who="elite", greatest=9096, health=.65, resource=(RAGE, .5), numbers=("5.9K / 9.1K", "50"))
        return "".join((
            self.choice(1, "L'interno del quadrato di un neutrale", "I colori di tu, amico e nemico li hai già approvati. Per il neutrale manca l'interno del quadrato. (Dal 29 dicembre numero e interno dicono il livello, più sotto: qui sono com'erano, e il colore scelto resta sotto il segno di chi è.)", "È fatto come gli altri tre: lo stesso colore della barra, molto scuro.",
                        ("Scuro nel suo colore", neutral("")), ("Grigio scuro, come chi è già di altri", neutral("other"))),
            self.choice(2, "Quattro segni per dire chi è", "Hai detto che per te raro élite e boss di raid non fanno differenza. Confermi? Si perde una cosa: un raro élite è più duro di un raro normale, e il segno non lo dice più.",
                        "Meno segni si imparano prima, e il drago nella misura piccola era una macchia. Un boss di raid si vede già dalla misura delle tacche.",
                        ("Raro e boss, un segno ciascuno", kinds(False)), ("Anche corona e drago", kinds(True))),
            self.choice(3, "Il colore dello scudo magico", "Il lilla che avevi visto era troppo vicino al viola dello stordito, con i colori per rosso-verde. L'ho reso più viola solo lì.", "Resta il lilla che hai approvato, e si distingue da tutto il resto.",
                        ("Lilla", shielded("")), ("Bianco, come gli altri stati buoni", shielded("guard-return"))),
            self.choice(4, "«Sta tornando in vita» e «può risorgere»", "I due segni non si devono confondere: prima avevano tutti e due qualcosa che sale.", "Una persona con le braccia alzate non si scambia con due ali.",
                        ("Una persona che si alza", rising("loss_rising")), ("Due frecce in su", rising("arrows_up"))),
            self.choice(5, "Quando non c'è posto", "Con tutti i segni una barra è alta più del doppio di oggi. Se due nemici sono vicini, qualcosa sparisce. Che cosa per prima?",
                        "Sapere che un nemico ha meno armatura serve di rado; la risorsa dice se può ancora lanciare qualcosa. Barra, livello, chi è, controlli, protezioni e chiamate restano sempre. Il consiglio e il nome sono nuovi nella lista: il loro posto è una mia proposta.",
                        ("Armatura e resistenza prima della risorsa", going(order)), ("La risorsa prima di armatura e resistenza", going(other))),
            self.approval(6, "Il righello", "Dice che il numero accanto è quanto vale la tacca più piccola, scritto corto: 200, 2k, 2m. La forma è più piena di quella delle icone, così si legge anche piccolo.",
                          el("inline wrap", el("scene large", self.lone_ruler(96)), self.scene(replace(BEAST, tone="boss", level="??", who="boss", greatest=45000)),
                             self.both_sizes(replace(BEAST, tone="boss", level="??", who="boss", greatest=45000), cls="real"))),
            self.approval(7, "Le regole piccole", "Le ho scritte io, e si vedono nella pagina:",
                          el("stack gap-xs", *(t("• " + w, "body-medium", cls="wraps") for w in (
                              "Le tacche corte ci sono fino a 10.000 di vita nella misura grande, e fino a 1.000 in quella piccola.",
                              "Un neutrale torna arancione quando la lotta con lui finisce. Il grigio di chi è già di altri vince sul rosso.",
                              "Il numero del livello piccolo passa da 9,5 a 10 punti, e la misura delle tacche da 11 e 9,5 a 12 e 10: sono i testi più piccoli delle nostre regole.",
                              "La percentuale comincia 18 punti dopo la barra, 14 nella misura piccola, anche senza un segno.",
                              "Se un nemico ha più controlli insieme, si vede quello che il gioco mette per primo.")))),
            self.choice(8, "PvP tutti contro tutti", "La bandiera al posto dell'omino l'hai scelta per chi ha il PvP attivo. In un'arena o dove tutti possono colpire tutti, il gioco lo dice a parte. Che segno?",
                        "Vuol dire la stessa cosa per chi guarda: quel giocatore si può attaccare e può attaccare.",
                        ("La stessa bandiera", self.scene(replace(ENEMY, who="pvp"))), ("L'omino, come senza PvP", self.scene(ENEMY))),
            self.approval(9, "La riga dei numeri", "Sotto la tua barra e quella del bersaglio: a sinistra la vita di ora e quella in tutto, a destra la risorsa, nel suo colore schiarito. Il righello si sposta a sinistra quanto serve per non toccarla: questo è una mia proposta. Un boss come bersaglio, con i numeri più lunghi:",
                          el("stack start", el("inline wrap", self.scene(you, cls="with-worth"), self.scene(nine, cls="with-worth"), self.scene(boss, cls="with-worth")),
                             el("inline wrap", t("a grandezza vera:", "body-small", "text-3"), self.both_sizes(you, nine, boss, cls="real with-worth")))),
            self.choice(10, "Le tacche corte, fino a quale vita", "Con 9.096 di vita le corte stanno a 3 punti una dall'altra. Prima avevo messo un minimo di 4 punti, che le toglie oltre 7.400.",
                        "Hai chiesto le tacche corte ogni 200 fino a 10.000: a 3 punti si vedono ancora separate. Se in gioco sono un pettine illeggibile, si cambia un numero solo.",
                        ("Fino a 10.000, a 3 punti", self.both_sizes(nine, cls="with-worth")), ("Solo finché sono a 4 punti", self.both_sizes(replace(nine, nearest=4), cls="with-worth"))),
            self.choice(11, "La riga dei numeri quando manca il posto", "Se due barre si coprono, la riga dei numeri dove si mette nella lista delle cose che vanno via?",
                        "I numeri ripetono quello che la barra e la percentuale dicono già; la misura delle tacche serve a leggere la barra.",
                        ("Va via per prima", going(order)), ("Va via dopo la misura delle tacche", going(later))),
            el("card outlined decision", t("Le tue risposte", "title-large"), say("Scegli qui sopra, poi copia queste righe e mandamele. Se qualcosa non ti piace, scrivilo sotto."),
               el("area field is-readonly full answers", '<span class="t wraps grow" id="answers"></span>'), button("Copia le risposte", "primary", icon="content_copy", id="copy-answers"), tag="article")))

    def all_named(self, cases, size="md", over=None):
        return el("wall", *(self.art.named(words, bar, size, over, note) for words, bar, note in cases))

    def loss_table(self):
        out = []
        for token, words in LOSS_GROUPS.items():
            kinds = [k for k in LOSS_WORDS if self.look["healthSigns"]["loss"][k][1] == token]
            out.append(el("stack", t(words, "title-medium"), el("signs-table", *(el("one-sign", el("scene real", el("large", self.lone_loss(k, 56)), self.lone_loss(k, 28), self.lone_loss(k, 20)), t(LOSS_WORDS[k], "label-medium", cls="wraps"))
                                                                                 for k in kinds))))
        return "".join(out)

    def loss_on_bars(self):
        cases = [("Tu, stordito", replace(YOU, loss=Loss("stunned", .65))), ("Un amico, silenziato", replace(FRIEND, loss=Loss("silenced", .4))), ("Un amico, radicato", replace(FRIEND, health=1, loss=Loss("rooted", .8))),
                 ("Un nemico, disarmato", replace(ENEMY, loss=Loss("disarmed", .5))), ("Trasformato in pecora", replace(BEAST, percent=True, health=.72, loss=Loss("changed", .9))),
                 ("Rallentato", replace(BEAST, percent=True, health=.86, loss=Loss("slowed", .35))), ("Immune ai controlli", replace(BEAST, tone="boss", level="??", who="boss", greatest=45000, percent=True, health=1, loss=Loss("immune", 1))),
                 ("Senza controlli", replace(BEAST, percent=True, health=.3))]
        return self.all_named([(w, b, "") for w, b in cases])

    def almost_full(self):
        """How a bar that is almost full is read under the sign."""
        cases = [(f"{round(v * 100)} %", replace(BEAST, percent=True, health=v, loss=Loss("stunned", .7)), "") for v in (1, .96, .92, .85)]
        return self.all_named(cases)

    def real(self):
        rows = ((NEUTRAL, YOU, ENEMY, FRIEND, replace(FRIEND, shape="magic"), replace(YOU, shape="full")),
                (replace(FRIEND, above="undying"), replace(YOU, above="returns"), replace(BEAST, tone="boss", level="??", who="boss", marks=(("both", "less"),)), replace(BEAST, who="rare"),
                 replace(BEAST, who="elite", marks=(("magic", "less"), ("armour", "more"))), replace(ENEMY, loss=Loss("stunned", .6))),
                (replace(BEAST, tone="boss", level="??", who="boss", greatest=4000000), replace(BEAST, who="elite", greatest=30000, loss=Loss("changed", .8)), replace(YOU, loss=Loss("rooted", .5)), Bar("tapped", "60", "", .85, 3000),
                 replace(FRIEND, health=.03, loss=Loss("rising", .5)), replace(BEAST, who="elite", greatest=7400)))
        out = []
        for ground, words in (("dark", "Su un fondo scuro"), ("light", "Su un prato al sole"), ("snow", "Sulla neve")):
            packs = [el("pack", *(self.art.bar(b, size, 18 if any(x.marks or x.above for x in row) else 5) for b in row)) for size in ("md", "sm") for row in rows]
            out.append(el("stack gap-xs", t(words, "label-large", "text-2"), el(f"scene real on-{ground}", el("pack column", *packs))))
        return "".join(out)

    def near(self):
        """Three enemies one above the other, with less and less room."""
        order = self.look["healthCrowded"]
        three = (replace(BEAST, tone="boss", level="??", who="boss", greatest=45000, name="Capo dei predoni", threat="danger", percent=True, resource=(MANA, .6), marks=(("armour", "less"),), loss=Loss("slowed", .6)),
                 replace(BEAST, who="elite", greatest=14000, health=.95, name="Predone scelto", threat="warning", percent=True, resource=(RAGE, .4), marks=(("magic", "less"),)),
                 replace(BEAST, health=.4, name="Lupo dei predoni", threat="safe", percent=True, loss=Loss("changed", .8)))
        out = []
        for words, gap, without in (("Con tutto il posto", 66, ()), ("Vicini: spariscono il consiglio, la misura e le tacche corte", 50, order[:order.index("shortMarks") + 1]),
                                    ("Vicinissimi: resta l'essenziale", 34, order)):
            bars = [self.art.bar(replace(b, without=tuple(without)), "md", 18) for b in three]
            placed = "".join(bar.replace('style="', f'style="top:{gap * i}px;', 1) for i, bar in enumerate(bars))
            out.append(el("stack gap-xs", el("scene with-pill", el("crowd", placed, style=f"width:240px;height:{gap * 2 + 66}px")), t(words, "label-medium", cls="wraps")))
        return el("wall", *out)

    def over_the_bar(self):
        """What lies over a bar, centred on it."""
        boss = replace(BEAST, tone="boss", level="??", who="boss", greatest=45000, percent=True, marks=(("armour", "more"), ("magic", "less")))
        cases = (("Nome, consiglio e chiamata", replace(boss, name="Capo dei predoni", advice=ADVICE, call=CALL)),
                 ("La sola chiamata: scende al posto del consiglio", replace(FRIEND, name="Fratello Tam", call=CALL)),
                 ("Un nome e cognome troppo lungo: si taglia", replace(boss, name="Nomeinventato Cognomelunghissimo", shape="magic")))
        return el("stack", self.all_named([(w, b, "") for w, b in cases]),
                  self.both_sizes(*(b for _, b in cases), cls="real"))

    def monitor(self, real=False):
        rows = (("stunned", "Difensore", "health-ally", 1, .5), (None, "Tu", "health-self", .84, 1), ("silenced", "Guaritore", "health-ally", .38, .4), (None, "Mago", "health-ally", .22, 1), ("unknown", "Ladro", "health-ally", .6, 1))
        lines = [el("mon-row z-sm", self.art.loss(Loss(k, left), "sm") if k else el("", tag="span"), t(n, "body-medium"), el("part", el("", tag="i", style=f"width:{v * 100:g}%;background:var(--c-{token})")), el("", f"{round(v * 100)} %", tag="span"))
                 for k, n, token, v, left in rows]
        return el("mon z-sm" + (" real" if real else ""), el("", "Vita del gruppo", tag="header"), *lines)

    def raid(self):
        people = (("Tu", "self", 88, "afraid", .6), ("Difensore", "ally", 74, None, 1), ("Guaritore", "ally", 95, "silenced", .4), ("Mago", "ally", 61, None, 1), ("Ladro", "ally", 100, "rooted", .8),
                  ("Paladino", "ally", 83, None, 1), ("Druido", "ally", 47, "asleep", .7), ("Stregone", "ally", 90, None, 1), ("Cacciatore", "ally", 100, "slowed", .5), ("Sciamano", "ally", 4, "rising", .9))
        cells = [el("unit z-sm", el("lifebar", tag="i", style=f"width:{v}%;background:var(--c-health-{tone})"), t(n, "label-medium"), self.art.loss(Loss(k, left), "sm") if k else "") for n, tone, v, k, left in people]
        return el("raid", *cells)

    def together(self):
        return el("stack", *(el("wall", self.monitor(real), el("scene real" if real else "scene", self.raid())) for real in (False, True)))

    def hidden(self):
        cases = (("Il gioco accetta il segno nascosto", replace(BEAST, loss=Loss("changed", .6), percent=True), "si vede il segno giusto, senza che nessuno lo legga: è quello che speriamo"),
                 ("Il gioco non dice quale controllo è", replace(BEAST, loss=Loss("unknown", .6), percent=True), "la catena, con il tempo che resta"),
                 ("Non dice nemmeno quanto dura", replace(BEAST, loss=Loss("unknown", 1), percent=True), "la catena con l'anello pieno"),
                 ("Nasconde quanta vita ha in tutto", replace(BEAST, who="elite", greatest=9096, percent=True), "le tacche e quanto valgono le mette il gioco, senza che nessuno legga la vita: da provare"),
                 ("Non dice il livello", replace(BEAST, level="??"), "«??», come nel gioco, con il viola di chi è molto più in alto"),
                 ("Nasconde il livello", replace(BEAST, level="??", known=False), "«??» senza un colore del livello: non si indovina"),
                 ("Non dice armatura e resistenza", replace(BEAST, who="elite"), "nessun segno sopra il quadrato"),
                 ("Non dice chi è", Bar("unknown", "??", "", .7, 0, known=False), "grigio-azzurro, senza segno"))
        return self.all_named(cases)

    def corrected(self, decision):
        """The colours changed after the measures, from the table of ADR 0004: what the owner saw, and what is in the data."""
        rows = [r for r in measures.rows(decision, "### The bars of who is on the screen")[1:] if len(r) == 4]
        words = {"loss-move, red-green": "Non si muove bene, per rosso-verde", "loss-action, blue-yellow": "Non può usare qualcosa, per blu-giallo", "guard-magic, red-green": "Scudo magico, per rosso-verde", "mark-less": "Meno armatura o resistenza"}
        out = []
        for name, was, now, _ in rows:
            pair = "".join(el("sw", tag="i", style=f"background:{c.strip('`')}") for c in (was, now))
            out.append(el("inline", el("pair", pair, tag="span"), t(words[name.replace("`", "")], "body-medium", cls="wraps")))
        return el("signs-table", *out)

    def everywhere(self):
        def panel(theme, palette):
            pack = (YOU, FRIEND, ENEMY, NEUTRAL, Bar("tapped", "60", "", .85, 3000), replace(FRIEND, shape="magic", loss=Loss("stunned", .7)), replace(YOU, shape="full", loss=Loss("silenced", .5)),
                    replace(BEAST, who="elite", marks=(("both", "less"),), loss=Loss("rooted", .7)),
                    replace(BEAST, **BOSS, greatest=45000, health=.8, absorb=.25))
            return el("stack gap-xs", t(f"{theme['name']}, {PALETTES.get(palette, palette)}", "label-large", "text-2", "wraps"), el("scene real", el("pack", *(self.art.bar(b, "md", 14) for b in pack))), self.monitor(True))
        page = type("P", (), {"look": self.look, "look_class": staticmethod(look_page.look_class)})
        return el("three narrow", *(follow(page, th["id"], panel(th, p), palette=p) for th in self.look["themes"] for p in self.look["palettes"]))

    def controls(self):
        look, sight = self.look, {"none": "Normale", "protan": "Senza rosso", "deutan": "Senza verde", "tritan": "Senza blu"}
        return el("controls", setting("Tema", segments([th["name"] for th in look["themes"]], 0, name=("theme", [th["id"] for th in look["themes"]]))),
                  setting("Colori", segments(("Normali", "Rosso-verde", "Blu-giallo"), 0, name=("palette", look["palettes"]))),
                  setting("Contrasto alto", segments(("No", "Sì"), 0, name=("high", ("usual", "high")))),
                  setting("Grandezza", segments(("Vera", "Doppia", "Tripla"), 1, name=("zoom", ("1", "2", "3")))),
                  setting("Sfondo", segments(("Bosco", "Prato", "Neve"), 0, name=("scene", ("dark", "light", "snow")))),
                  setting("Chi guarda", segments([sight[k] for k in ("none", *measures.MATRICES)], 0, name=("eyes", ("none", *measures.MATRICES)))))

    def body(self, decision):
        limit, little = self.look["healthMarks"]["upTo"], self.look["healthMarks"]["little"]
        short, long = scale(self.look["healthMarks"], limit)
        parts = (("scelte", "Cosa decidere", "Undici scelte. La prima è sempre quella che ti consiglio, ed è già segnata. Le prime sette le hai già approvate: le altre sono nuove.", self.choices()),
                 ("chi", "Chi è", "Il colore della barra dice solo questo: anche il viola di un boss dice chi è. Il segno sotto il quadrato dice che tipo di nemico è, nello stesso colore. Il numero nel quadrato dice un'altra cosa: il livello rispetto al tuo.", el("seen", self.all_named(who_there_is()))),
                 ("livelli", "Il livello rispetto al tuo", f"Il numero e l'interno del quadrato dicono quanti livelli ci sono fra te e lui, per tutti allo stesso modo. Qui tu sei al {OWN}. Il tuo numero è sempre giallo. La barra e il segno sotto il quadrato restano del colore di chi è.", el("seen", self.all_named(levels()))),
                 ("vita", "Le tacche della vita", f"Fino a {little['upTo']} di vita una tacca ogni {little['short']}. Oltre, una corta ogni {short} e una lunga ogni {number(long)} fino a {number(limit)}; poi dieci volte tanto, a ogni dieci volte. Sotto il quadrato c'è quanto vale la tacca più piccola. Fra {little['upTo'] + 1} e {short} di vita non ce n'è nessuna.",
                  el("seen", self.all_named([(w, b, "") for w, b in healths()]))),
                 ("stati", "Stati e segni", "Una protezione cambia il quadrato e il bordo. Il resto sta sopra.", el("seen", self.all_named(specials(), over=18))),
                 ("scudi", "Lo scudo che assorbe", "La fine della vita diventa bianca, per quanto danno lo scudo può ancora prendere. I numeri sotto la barra non cambiano.", el("seen", self.all_named(shields()))),
                 ("controlli", "I quindici segni di controllo", "Il colore dice il gruppo, la forma dice quale. L'anello si svuota con il tempo che resta. Grandi, e nella misura vera delle due barre.", el("seen", self.loss_table())),
                 ("sulle-barre", "Sulle barre", "Il segno sta sulla fine della barra, metà dentro e metà fuori. La percentuale è sempre allo stesso posto.", el("seen", self.loss_on_bars(),
                  t("Una barra quasi piena sotto il segno: gli ultimi 14 punti sono coperti, e la percentuale accanto dice il resto.", "body-large", "text-2", "wraps"), self.almost_full())),
                 ("sopra", "Sopra la barra", "Nome, consiglio di un addon e chiamata sono centrati sulla barra, non sul quadrato. Il nome si vede nel gioco; consiglio e chiamata sono esempi, perché li scrive l'addon. Misure mie, da approvare.", el("seen", self.over_the_bar())),
                 ("vera", "A grandezza vera", "Come nel gioco, grande e piccola. Qui la grandezza non cambia con i comandi.", el("seen", self.real())),
                 ("vicini", "Nemici vicini", "Il segno della minaccia resta a sinistra. Quando manca il posto sparisce prima quello che serve meno.", el("seen", self.near())),
                 ("insieme", "Nel monitor e nel raid", "Nel monitor il segno ha la sua colonna, a sinistra del nome. Nel raid sta dentro il riquadro, a destra: fuori coprirebbe quello accanto.", el("seen", self.together())),
                 ("nascosto", "Quando il gioco nasconde qualcosa", "Quello che non si sa non si indovina. Quali di questi casi succedono davvero lo dicono le righe da provare in gioco.", el("seen", self.hidden())),
                 ("colori", "Quattro colori corretti", "Li avevi visti a sinistra; a destra come sono ora. Erano troppo vicini ad altri, per chi distingue male i colori.", self.corrected(decision)),
                 ("temi", "Tutti i temi e tutti i colori", "Le barre sono le stesse in ogni tema; cambia la finestra del monitor.", el("seen", self.everywhere())))
        side = el("side-links", *(f'<a class="ty-label-large" href="#{i}">{esc(w)}</a>' for i, w, _, _ in parts), tag="nav")
        top = el("page-top", '<details class="panel-of-controls" open><summary class="ty-label-large lay live">Tema, colori e grandezza</summary>', self.controls(), "</details>", tag="header")
        intro = el("section", t("Le barre e i loro segni", "display-large", cls="wraps"), say("Come si vedranno la tua vita, quella degli amici e quella dei nemici, in ogni addon. Cambia tema, colori, grandezza e sfondo con i comandi in alto."),
                   say("Niente è ancora stato visto nel gioco. Lo sfondo, i nomi e i numeri sono inventati."), tag="section")
        return top + el("frame", side, el("main", intro, *(section(i, w, s, kid) for i, w, s, kid in parts),
                                          el("section", say("Segni disegnati per il kit (GPL-3.0); persona, stella, corona e teschio: Material Symbols Rounded di Google (Apache 2.0). Carattere: Outfit (SIL Open Font License 1.1).", "credits"), tag="footer"), tag="main"))


def fonts(look):
    found = {}
    for font in look["fonts"].values():
        with open(os.path.join(ROOT, "Media", "Fonts", font["file"] + ".ttf"), "rb") as f:
            found[font["file"]] = f.read()
    return found


def build(source):
    """The whole page from the text of UI/ThemeData.lua."""
    look = measures.plain(measures.run_lua(source)[0]["Kit"]["ThemeData"])
    body = Parts(look).body(look_page.read("docs", "adr", "0004-the-rules-of-the-look.md"))
    drawings = Drawings()
    css = [look_page.css_fonts(look, fonts(look)), look_page.css_constants(look), look_page.css_looks(look, look["themes"]), look_page.css_sizes(look), look_page.css_state_colours(look),
           *(look_page.read("tools", "look", name) for name in ("kit.css", "page.css", "bars.css")), drawings.css(body)]
    first = look_page.look_class(look["themes"][0]["id"], look["palettes"][0], False)
    return ('<!DOCTYPE html>\n<html lang="it"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f"<title>Le barre del kit</title><style>\n{chr(10).join(css)}\n</style></head>\n"
            f'<body class="look z-md effects moves zoom-2 scene-dark {first}">'
            f'<svg width="0" height="0" class="hidden"><defs>{look_page.eye_filters()}</defs>{drawings.sprite(body)}</svg>\n{body}\n'
            f"<script>\n{look_page.read('tools', 'look', 'page.js')}\n</script></body></html>\n")


def main():
    parser = argparse.ArgumentParser(description="Writes the page on which the owner approves the bars.")
    parser.add_argument("--out", default=os.path.join(ROOT, "build", "bars.html"))
    options = parser.parse_args()
    page = build(look_page.read("UI", "ThemeData.lua"))
    os.makedirs(os.path.dirname(os.path.abspath(options.out)), exist_ok=True)
    with open(options.out, "w", encoding="utf-8", newline="\n") as f:
        f.write(page)
    print(f"{os.path.abspath(options.out)}  {len(page) // 1024} KB")


if __name__ == "__main__":
    main()
