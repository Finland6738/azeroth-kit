"""The bars of who is on the screen, drawn for the page the owner approves (K2.8). Used by tools/bars_page.py.

`Bar` is what there is to say of somebody; `Artist.bar` draws it with the measures, the colours, the marks and the names of the signs of
UI/ThemeData.lua. A colour is a CSS variable, a length is in points of the interface: the page makes them larger with `zoom`.
"""
import math
from dataclasses import dataclass, field, replace
from typing import NamedTuple

from look.draw import el, esc, t

TONES = {   # whose bar it is: the fill with the sign under the square, and the disc under that sign
    "self": ("health-self", "health-self-back"), "ally": ("health-ally", "health-ally-back"), "hostile": ("plate-hostile", "plate-hostile-back"),
    "boss": ("plate-boss", "plate-boss-back"), "neutral": ("plate-neutral", "plate-neutral-back"), "tapped": ("plate-tapped", "plate-other-back"), "unknown": ("plate-unknown", "plate-other-back"),
}
THREAT = {"safe": "CALMA", "warning": "OCCHIO", "danger": "PERICOLO"}
OWN = 60            # the level of the player the examples are beside
EDGE = 1            # of the square and of the bars, and the dark line between health and resource
STRONG_EDGE = 2     # of the bars of who is protected


class Loss(NamedTuple):
    kind: str              # a key of healthSigns.loss
    left: float = 1        # the part of its time that is left


@dataclass(frozen=True)
class Bar:
    tone: str
    level: str = "60"
    who: str = ""                 # a key of healthSigns.who
    health: float = .8
    greatest: int = 3400          # 0: the game does not say it
    resource: tuple = ()          # (token, part)
    above: str = ""
    shape: str = ""
    marks: tuple = ()             # (kind, "more" or "less")
    loss: Loss = None
    name: str = ""
    advice: tuple = ()          # (words, the icon of the spell, its name, a token of a state): from an addon
    call: tuple = ()            # (icon, a token): from an addon
    threat: str = ""
    percent: bool = False
    without: tuple = field(default=())   # what of healthCrowded is not drawn
    known: bool = True            # the level can be read: "??" is then one the game does not tell
    inside: str = ""              # another colour inside the square, for a choice
    number: str = ""              # another colour of the level, for a choice
    signs: tuple = ()             # ((name, name of another drawing), ...), for a choice
    guard: str = ""               # another colour for the protection, for a choice
    numbers: tuple = ()           # (health, resource or None): the line under your bar and your target's
    nearest: float = 0            # short marks nearer than this, in points, are not drawn, for a choice
    absorb: float = 0             # the part of a whole health a shield takes yet: white at the end of the health


def difference(bar):
    """How many levels `bar` is over the player of the examples, as UI/Game/LevelScale.lua says it. None: nobody can say."""
    if not bar.known:
        return None
    return math.inf if bar.level == "??" else int(bar.level) - OWN


def level_tokens(rule, over, player=False, boss=False):
    """(the number of the level, the ground under it) for a difference, from the data. The `player`'s own is always yellow and a `boss` has the
    last step whatever its level, by the owner's rules."""
    if player:
        return tuple(rule["own"])
    if boss:
        return tuple(rule["steps"][-1])
    if over is None:
        return tuple(rule["hidden"])
    return tuple(rule["steps"][next((i for i, limit in enumerate(rule["upTo"]) if over <= limit), len(rule["upTo"]))])


def scale(rule, greatest):
    """(a short mark, a long one) in health, as docs/look.md says."""
    if greatest <= rule["little"]["upTo"]:
        return rule["little"]["short"], rule["little"]["short"] * rule["longEvery"]
    short, limit = rule["short"], rule["upTo"]
    while greatest > limit:
        short, limit = short * rule["times"], limit * rule["times"]
    return short, short * rule["longEvery"]


def brief(number):
    """What is written under the square: 20, 200, 2k, 200k, 2m. In the game these are texts of the translations."""
    if number >= 10 ** 6:
        return f"{number // 10 ** 6}m"
    return f"{number // 1000}k" if number >= 1000 else str(number)


def step(rule, greatest, size):
    """What lies between one mark and the next in the size `size`: also what is written under the square."""
    short, long = scale(rule, greatest)
    limit = rule["shortUpTo"].get(size)
    return long if limit and greatest > limit else short


def rect(x, y, w, h, token):
    return f'<rect x="{x:g}" y="{y:g}" width="{max(w, 0):g}" height="{h:g}" style="fill:var(--c-{token})"/>' if w > 0 else ""


def sign(name, token, size, x, y, form=""):
    """An icon of the atlas, `size` points wide, with its middle at x, y."""
    return (f'<i class="sign s-{name}{"-" + form if form else ""}" '
            f'style="left:{x - size / 2:g}px;top:{y - size / 2:g}px;width:{size:g}px;height:{size:g}px;background:var(--c-{token})"></i>')


def disc(x, y, r, token):
    return f'<i class="patch" style="left:{x - r:g}px;top:{y - r:g}px;width:{2 * r:g}px;height:{2 * r:g}px;background:var(--c-{token})"></i>'


class Artist:
    def __init__(self, look):
        self.look, self.signs, self.rule = look, look["healthSigns"], look["healthMarks"]

    def loss(self, loss, size, x=0, y=0, big=0):
        """The sign of a control: a disc, the ring of the time, the drawing. `big`: as large as this, and not as the bar wants."""
        m = self.look["sizes"]["healthBar"][size]
        by = big / m["loss"] if big else 1
        d, name, token = m["loss"] * by, *self.signs["loss"][loss.kind]
        ring, r = m["ring"] * by, (m["loss"] - m["ring"]) * by / 2
        turn = 2 * 3.14159265 * r
        circle = '<circle cx="{0:g}" cy="{0:g}" r="{1:g}" fill="none" stroke-width="{2:g}" style="stroke:var(--c-{3})"{4}/>'
        drawn = (circle.format(d / 2, r, ring, token, ' opacity=".25"')
                 + circle.format(d / 2, r, ring, token, f' stroke-dasharray="{turn * loss.left:.2f} {turn:.2f}" transform="rotate(-90 {d / 2:g} {d / 2:g})"'))
        return el("loss", f'<svg width="{d:g}" height="{d:g}">{drawn}</svg>', sign(name, token, m["lossIcon"] * by, d / 2, d / 2), tag="span", data_loss=loss.kind,
                  style=f"left:{x - d / 2:g}px;top:{y - d / 2:g}px;width:{d:g}px;height:{d:g}px;background:var(--c-loss-disc)")

    def step(self, bar, size, length):
        """What lies between two marks of `bar`; 0 when the greatest health is not known."""
        rule = self.rule
        if not bar.greatest:
            return 0
        long = scale(rule, bar.greatest)[1]
        found = step(rule, bar.greatest, size)
        if "shortMarks" in bar.without or length * found / bar.greatest < bar.nearest:
            found = long
        return found

    def marks(self, bar, size, x, y, length):
        """The marks along the health, from the data. None when the greatest health is not known."""
        m, rule = self.look["sizes"]["healthBar"][size], self.rule
        every = self.step(bar, size, length)
        if not every:
            return ""
        long = scale(rule, bar.greatest)[1]
        out = []
        for amount in range(every, bar.greatest, every):
            is_long = amount % long == 0
            width = rule["width"]["long" if is_long and size != "sm" else "short"]
            out.append(rect(x + length * amount / bar.greatest - width / 2, y, width, m["height"] * (1 if is_long else rule["shortHeight"]), rule["colour"]))
        return "".join(out)

    def shield(self, bar, x, y, length, height):
        """What a shield covers of the health, no more than all of it, and the dark line that parts it from the rest."""
        part = min(bar.absorb, bar.health)
        start = x + length * (bar.health - part)
        line = rect(start - EDGE, y, EDGE, height, "vital-back") if 0 < part < bar.health else ""
        return line + rect(start, y, length * part, height, "health-absorb")

    def bar(self, bar, size="md", over=None):
        """`over`: points kept free above the square, so that bars in a row stand at the same height."""
        m, bar = self.look["sizes"]["healthBar"][size], replace(bar, resource=() if "resource" in bar.without else bar.resource)
        tone, inside = TONES[bar.tone]
        number, ground = level_tokens(self.look["levelScale"], difference(bar), bar.tone == "self", "boss" in (bar.who, bar.tone))
        number, ground, other = bar.number or number, bar.inside or ground, dict(bar.signs)
        side, width = m["square"], m["width"]
        above = over if over is not None else m["mark"] * 1.2 if bar.marks and "mark" not in bar.without else m["above"] / 2 if bar.above else 4
        middle, cx, top = above + side / 2, side / 2, above
        bars = m["height"] + (EDGE + m["resource"] if bar.resource else 0)
        # the rows over the bar, from the bar upwards: one with nothing takes no room
        rows = [r for r in self.look["healthRows"] if getattr(bar, r["id"]) and r["id"] not in bar.without]
        above = max(above, sum(r["gap"] + r["height"] for r in rows) - (side - bars) / 2)
        middle, top = above + side / 2, above
        x, y, length = side - EDGE, middle - bars / 2, width - 2 * EDGE
        edge, strong = "health-edge", EDGE
        guard = ""
        if bar.shape:
            name, token = self.signs["shape"][bar.shape]
            edge, strong = bar.guard or token, STRONG_EDGE
            guard = sign(name, ground, m["guard"], cx, middle, "filled") + sign(name, edge, m["guard"], cx, middle)
        drawn = rect(x + EDGE - strong, y - strong, length + 2 * strong, bars + 2 * strong, edge) + rect(x + EDGE, y, length, bars, "vital-back")
        drawn += rect(x + EDGE, y, length * bar.health, m["height"], tone) + self.shield(bar, x + EDGE, y, length, m["height"]) + self.marks(bar, size, x + EDGE, y, length)
        if bar.resource:
            drawn += rect(x + EDGE, y + m["height"] + EDGE, length * bar.resource[1], m["resource"], bar.resource[0])
        if not guard:
            drawn += rect(0, top, side, side, "health-edge") + rect(EDGE, top + EDGE, side - 2 * EDGE, side - 2 * EDGE, ground)
        out = [f'<svg width="{side + width:g}" height="{top + side + 4:g}" shape-rendering="crispEdges">{drawn}</svg>', guard,
               el("level", esc(bar.level), tag="span", style=f"top:{top:g}px;width:{side}px;height:{side}px;color:var(--c-{number})")]
        low = top + side
        if bar.who:
            name = self.signs["who"][bar.who]
            out += [disc(cx, low, m["who"] * .57, inside), sign(other.get(name, name), tone, m["who"], cx, low, "filled")]
            low += m["who"] / 2
        if bar.above:
            name, token = self.signs["above"][bar.above]
            out += [disc(cx, top, m["above"] * .53, inside), sign(other.get(name, name), token, m["above"], cx, top)]
        if "mark" not in bar.without:
            for kind, way in bar.marks:
                name, token = self.signs["mark"][kind][way]
                at = (m["mark"], cx + (.76 if way == "more" else -.76) * m["mark"], top - m["mark"] * .68)
                out += [sign(name, "vital-back", *at, "under"), sign(name, token, *at)]
        end = low + 2
        numbers = bar.numbers if "numbers" not in bar.without else ()
        line = max(y + bars + 2, middle + m["loss"] / 2)
        every = self.step(bar, size, length)
        if 0 < every < bar.greatest and "worth" not in bar.without:
            name, token = self.signs["worth"]
            # with the line beside it, the worth ends before the inner edge of the bar
            beside = f";transform:translateX(min(-50%, calc(-100% + {side / 2 - 2:g}px)))" if numbers else ""
            out.append(el("worth", el("ruler", sign(name, "vital-back", m["ruler"], m["ruler"] / 2, m["ruler"] / 2, "under"), sign(name, token, m["ruler"], m["ruler"] / 2, m["ruler"] / 2),
                                      tag="span", style=f"width:{m['ruler']}px;height:{m['ruler']}px"), esc(brief(every)), tag="span", style=f"left:{cx}px;top:{low + 1:g}px{beside}"))
            end = low + m["ruler"] + 3
        if numbers:
            left = numbers[1] if len(numbers) > 1 else None
            out.append(el("numbers", esc(numbers[0]), tag="span", style=f"left:{x + EDGE:g}px;top:{line:g}px"))
            if left and bar.resource:
                out.append(el("numbers at-end", esc(left), tag="span", style=f"left:{x + EDGE + length:g}px;top:{line:g}px;color:var(--c-{bar.resource[0]}-text)"))
            end = max(end, line + self.look["type"]["bar-number"]["size" if size != "sm" else "sm"] + 2)
        right = x + width
        if bar.loss:
            out.append(self.loss(bar.loss, size, right, middle))
        if bar.percent:
            out.append(el("percent", f"{round(bar.health * 100)} %", tag="span", style=f"left:{right + m['percent']:g}px;top:{middle:g}px"))
        out += self.rows(bar, rows, x + EDGE + length / 2, y, length)
        if bar.threat:
            out.append(el("pill", sign("state_" + bar.threat, "on-state", 11, 5.5, 5.5), esc(THREAT[bar.threat]), tag="span",
                          style=f"right:calc(100% + 6px);top:{middle:g}px;background:var(--c-state-{bar.threat})"))
        wide = right + (m["percent"] + 34 if bar.percent else m["loss"] / 2 + 2 if bar.loss else 4)
        return el(f"hb z-{size}", *out, style=f"width:{wide:g}px;height:{end:g}px", data_tone=bar.tone)

    def rows(self, bar, rows, centre, bottom, length):
        """What lies over the bar, each row centred on it."""
        out = []
        for row in rows:
            bottom -= row["gap"]
            wide, high, at = length - 2 * row["clear"], row["height"], f"left:{centre:g}px;top:{bottom:g}px"
            if row["id"] == "name":
                out.append(el("over-row who-name", esc(bar.name), tag="span", style=f"{at};width:{wide:g}px;line-height:{high}px"))
            elif row["id"] == "advice":
                words, icon, spell, state = bar.advice
                out.append(el("over-row advice", sign("coach", state, row["mark"], 0, 0), el("", esc(words), tag="b", style=f"color:var(--c-{state})"),
                              sign(icon, "health-worth", row["tool"], 0, 0), el("", esc(spell), tag="em"), tag="span", style=f"{at};width:{wide:g}px;height:{high}px;column-gap:{row['space']}px"))
            else:
                icon, token = bar.call
                out += [disc(centre, bottom - high / 2, high / 2 + 1, "vital-back"), sign(icon, token, high - 2, centre, bottom - high / 2)]
            bottom -= high
        return out

    def named(self, words, bar, size="md", over=None, note=""):
        """A bar with what it is, written under it for the owner and not a part of it."""
        return el("said", el("scene", self.bar(bar, size, over)), t(words, "label-medium", "text-1", "wraps"), t(note, "body-small", "text-3", "wraps") if note else "")
