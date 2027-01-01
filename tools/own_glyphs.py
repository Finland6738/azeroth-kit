"""The owner's own drawings, for what Material Symbols does not have: the icons marked "own drawing" in docs/look.md and the twelve
call signs. Read by tools/make_icons.py. GPL-3.0.

Every drawing is a shape on a square of its own units, mapped on the 24-unit grid of the symbols: `draw(name, filled, side)` gives
a grey picture `side` pixels wide, the alpha of a white glyph. The icons keep the margin of 2 units of Material Symbols.

Where they come from (same owner, GPL-3.0; history of the files checked, no other author but the models that helped):
  * the threat, near, school, predict, stale, pull, coach and dashed drawings: tools/make_media.py of Azeroth Threatwarden,
    on a grid of 16 units, mapped to the 20 units inside the margin (a stroke of 1.6 there is 2 units here, the stroke of the symbols);
  * `state_ward`, the magnet: its `state-ward` there (history of the drawing checked for K3.32: one commit, of the owner, with a model);
  * the call signs: the same file, on a grid of 32 units;
  * the dragon: tools/make_icons.py of Azeroth Accord, on the grid of 24, outlined with a stroke inside its edge, and filled;
  * `near_ghost` and `state_unknown` (the ring of dashes, without the question mark Threatwarden has) are drawn or chosen for the kit;
  * the signs of a health bar (K2.8), on the whole grid of 24, are drawn for the kit. Their idea comes from the conventions of another game,
    and no drawing of that game was used.
"""
import math
import re

from PIL import Image, ImageChops, ImageDraw

GRID = 24

# --- the dragon, from Azeroth Accord --------------------------------------------------------------------------------------

DRAGON_SHAPE = [(3.0, 21.5), (4.6, 16.2), (3.2, 13.8), (5.6, 13.2), (4.4, 10.2), (7.0, 10.0), (2.4, 3.2), (8.2, 6.2),
                (9.0, 2.0), (11.6, 6.4), (14.4, 6.6), (17.2, 8.6), (21.6, 10.0), (22.2, 12.2), (20.2, 13.2),
                (19.0, 12.4), (18.0, 13.8), (16.8, 12.6), (14.2, 13.2), (16.6, 15.6), (20.6, 15.2), (19.0, 17.8),
                (14.6, 18.2), (11.8, 17.4), (11.0, 21.5)]
DRAGON_HOLES = [[(11.2, 9.0), (14.4, 9.4), (12.4, 10.8)]]
DRAGON_OUTLINE = 1.6   # the stroke of the outlined dragon, in units of 24


def dragon(filled, side):
    scale = side / GRID

    def scaled(polygon):
        return [(x * scale, y * scale) for x, y in polygon]

    shape, holes = scaled(DRAGON_SHAPE), [scaled(h) for h in DRAGON_HOLES]
    mask = Image.new("L", (side, side), 0)
    ImageDraw.Draw(mask).polygon(shape, fill=255)
    if not filled:
        # twice the stroke centred on the edge, with round joints, and of it only what lies inside the shape
        stroke = Image.new("L", (side, side), 0)
        pen = ImageDraw.Draw(stroke)
        r = DRAGON_OUTLINE * scale
        pen.line(shape + shape[:1], fill=255, width=round(2 * r))
        for x, y in shape:
            pen.ellipse((x - r, y - r, x + r, y + r), fill=255)
        mask = ImageChops.multiply(mask, stroke)
    for hole in holes:
        ImageDraw.Draw(mask).polygon(hole, fill=0 if filled else 255)
    return mask


# --- a canvas in the units of a drawing ------------------------------------------------------------------------------------

class Canvas:
    """A square grey picture, drawn in the units of a grid of `units` that lies inside a margin of 2 units of 24, or another one."""

    def __init__(self, side, units, margin=2):
        self.scale = side / GRID * (GRID - 2 * margin) / units
        self.offset = side / GRID * margin
        self.image = Image.new("L", (side, side), 0)
        self.d = ImageDraw.Draw(self.image)

    def pt(self, x, y):
        return (self.offset + x * self.scale, self.offset + y * self.scale)

    def size(self, value):
        return max(1, int(round(value * self.scale)))

    def box(self, x0, y0, x1, y1):
        return [self.pt(x0, y0), self.pt(x1, y1)]

    def shape(self, points, fill=255):
        self.d.polygon([self.pt(x, y) for x, y in points], fill=fill)

    def disc(self, x, y, r, fill=255):
        self.d.ellipse(self.box(x - r, y - r, x + r, y + r), fill=fill)

    def ring(self, x0, y0, x1, y1, width, fill=255):
        self.d.ellipse(self.box(x0, y0, x1, y1), outline=fill, width=self.size(width))

    def line(self, points, width, fill=255):
        self.d.line([self.pt(x, y) for x, y in points], fill=fill, width=self.size(width), joint="curve")

    def stroke(self, points, width, fill=255):
        """A line with round joints and ends."""
        self.line(points, width, fill)
        for x, y in (points[0], points[-1]):
            self.disc(x, y, width / 2, fill)

    def arc(self, x0, y0, x1, y1, start, end, width, fill=255):
        self.d.arc(self.box(x0, y0, x1, y1), start=start, end=end, fill=fill, width=self.size(width))


def bezier(*points, steps=24):
    """The points of a Bezier curve of any degree (de Casteljau), the two ends included."""
    out = []
    for i in range(steps + 1):
        t = i / steps
        level = list(points)
        while len(level) > 1:
            level = [((1 - t) * a[0] + t * b[0], (1 - t) * a[1] + t * b[1]) for a, b in zip(level, level[1:])]
        out.append(level[0])
    return out


# --- the icons of the threat and of the near, on 16 units ------------------------------------------------------------------

def dashes(c, r=6.0, width=1.6):
    for k in range(8):
        c.arc(8 - r, 8 - r, 8 + r, 8 + r, k * 45, k * 45 + 24, width)


def state_safe(c):       # a shield with a tick
    c.shape([(8, 0.8), (14.6, 3.2), (14, 9.4), (8, 15.4), (2, 9.4), (1.4, 3.2)])
    c.line([(4.8, 7.8), (7.1, 10.2), (11.4, 5.4)], 1.9, fill=0)


def state_warning(c):    # a triangle with one exclamation mark
    c.shape([(8, 0.8), (15.6, 14.6), (0.4, 14.6)])
    c.line([(8, 5.4), (8, 9.8)], 2.0, fill=0)
    c.disc(8, 12.2, 1.1, fill=0)


def state_danger(c):     # an octagon with two exclamation marks
    c.shape([(4.9, 0.6), (11.1, 0.6), (15.4, 4.9), (15.4, 11.1), (11.1, 15.4), (4.9, 15.4), (0.6, 11.1), (0.6, 4.9)])
    for x in (5.6, 10.4):
        c.line([(x, 3.6), (x, 9.2)], 2.0, fill=0)
        c.disc(x, 11.7, 1.1, fill=0)


def state_unknown(c):    # a dashed circle
    dashes(c)


def state_ward(c):       # a horseshoe magnet: the mob is held to the tank
    c.d.pieslice(c.box(1.6, 1.0, 14.4, 13.8), start=180, end=360, fill=255)
    c.d.rectangle(c.box(1.6, 7.4, 14.4, 15.2), fill=255)
    c.disc(8, 7.4, 2.2, fill=0)
    c.d.rectangle(c.box(5.8, 7.4, 10.2, 16), fill=0)
    c.d.rectangle(c.box(0, 10.8, 16, 12.2), fill=0)


def near_far(c):         # a ring with a small dot
    c.ring(2, 2, 14, 14, 1.7)
    c.disc(8, 8, 1.8)


def near_careful(c):     # a ring half full
    c.ring(2, 2, 14, 14, 1.9)
    c.d.pieslice(c.box(2, 2, 14, 14), start=0, end=180, fill=255)


def near_may(c):         # a full disc with a chevron cut out
    c.disc(8, 8, 7)
    c.shape([(4.1, 6.3), (4.1, 9.2), (8, 12.8), (11.9, 9.2), (11.9, 6.3), (8, 9.9)], fill=0)


def near_ghost(c):       # a ghost: a round head, a straight body, a foot of three waves, two eyes
    body = [(3.2 + 4.8 * (1 - math.cos(a)), 6.8 - 5.4 * math.sin(a)) for a in (math.pi * i / 32 for i in range(33))]
    body += [(12.8, 14.4)]
    body += bezier((12.8, 14.4), (11.6, 12.2), (10.4, 12.2), (9.6, 14.4)) + bezier((9.6, 14.4), (8.8, 12.2), (7.2, 12.2), (6.4, 14.4))
    body += bezier((6.4, 14.4), (5.6, 12.2), (4.4, 12.2), (3.2, 14.4))
    c.shape(body)
    for x in (6.2, 9.8):
        c.disc(x, 7, 1.2, fill=0)


def near_unknown(c):     # a dashed ring with a question mark
    for k in range(8):
        c.arc(1.2, 1.2, 14.8, 14.8, k * 45 + 4, k * 45 + 33, 1.4)
    c.arc(5.6, 4.2, 10.4, 8.8, 180, 60, 1.6)
    c.line([(9.2, 8.2), (8, 9.1), (8, 10)], 1.6)
    c.disc(8, 11.7, 0.9)


def predict(c):          # two dots, then a head: where it is going
    c.disc(2.4, 8, 1.2)
    c.disc(6.4, 8, 1.2)
    c.shape([(9.2, 3.6), (15, 8), (9.2, 12.4)])


def stale(c):            # a clock with a broken rim
    for k in range(6):
        c.arc(1.6, 1.6, 14.4, 14.4, k * 60 + 8, k * 60 + 44, 1.6)
    c.line([(8, 4.5), (8, 8), (10.8, 9.6)], 1.6)


def pull(c):             # three mob heads side by side
    for x, y, r in ((3.6, 9.6, 2.9), (8, 6.4, 3.4), (12.4, 9.6, 2.9)):
        c.disc(x, y, r)
        for dx in (-1.0, 1.0):
            c.d.ellipse(c.box(x + dx - 0.6, y - 0.9, x + dx + 0.6, y + 0.3), fill=0)


def coach(c):            # a speech bubble with a dot
    c.d.rounded_rectangle(c.box(1.6, 2.2, 14.4, 11.6), radius=c.size(2.6), outline=255, width=c.size(1.6))
    c.shape([(4.2, 11), (8.2, 11), (3.4, 15)])
    c.disc(8, 6.9, 1.6)


def school_holy(c):      # a sun: a disc and eight rays
    c.disc(8, 8, 3)
    for k in range(8):
        a = k * math.pi / 4
        c.line([(8 + 4.8 * math.cos(a), 8 + 4.8 * math.sin(a)), (8 + 7.2 * math.cos(a), 8 + 7.2 * math.sin(a))], 1.5)


def school_fire(c):      # a flame with a tongue to one side and a smaller one cut out of it
    outer = bezier((8.6, 1), (8.4, 5), (13.6, 6.5), (13.2, 10.6)) + bezier((13.2, 10.6), (12.8, 16.4), (3.4, 16.4), (2.8, 10.6))
    outer += bezier((2.8, 10.6), (2.4, 7.6), (4.2, 5.6), (5.4, 4.6)) + bezier((5.4, 4.6), (5.4, 6.6), (6, 7.6), (7, 8))
    outer += bezier((7, 8), (6.4, 5.4), (6.8, 3), (8.6, 1))
    c.shape(outer)
    inner = bezier((8.4, 8.6), (9.8, 10.4), (11, 11), (10.4, 12.8)) + bezier((10.4, 12.8), (9.4, 15), (5.6, 14.6), (5.8, 12.2))
    inner += bezier((5.8, 12.2), (6, 10.8), (8.2, 10.8), (8.4, 8.6))
    c.shape(inner, fill=0)


def school_nature(c):    # a leaf, its point up to the right, with the midrib cut out and a stalk
    c.shape(bezier((14.2, 1.8), (14.6, 9), (11, 13.6), (4, 12)) + bezier((4, 12), (2.4, 5), (7, 1.4), (14.2, 1.8)))
    c.line([(12, 4), (5.4, 10.6)], 1.0, fill=0)
    c.line([(4.6, 11.4), (2, 14.2)], 1.6)


def school_frost(c):     # a snowflake: three axes, each arm with a small fork
    for k in range(6):
        a = -math.pi / 2 + k * math.pi / 3
        c.line([(8, 8), (8 + 7 * math.cos(a), 8 + 7 * math.sin(a))], 1.3)
        fork = (8 + 4.2 * math.cos(a), 8 + 4.2 * math.sin(a))
        for side in (-1, 1):
            b = a + side * math.radians(48)
            c.line([fork, (fork[0] + 2.4 * math.cos(b), fork[1] + 2.4 * math.sin(b))], 1.1)


def school_shadow(c):    # a crescent: a disc with another cut out of it
    c.disc(8, 8, 6.2)
    c.d.ellipse(c.box(6.2, -0.4, 17.0, 10.4), fill=0)


def school_arcane(c):    # a four-point spark and a small one beside it
    for cx, cy, r, waist in ((6.8, 8.8, 6.8, 1.9), (12.6, 3.4, 3.2, 0.9)):
        points = []
        for k in range(8):
            radius = r if k % 2 == 0 else waist
            a = -math.pi / 2 + k * math.pi / 4
            points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
        c.shape(points)


def school_mixed(c):     # a circle cut into three wedges
    for k in range(3):
        c.d.pieslice(c.box(1.6, 1.6, 14.4, 14.4), start=k * 120 - 90 + 9, end=k * 120 - 90 + 111, fill=255)
    c.disc(8, 8, 1.6, fill=0)


# --- the call signs, on 32 units --------------------------------------------------------------------------------------------

def flame(c):      # a flame leaning right, with a small second tongue and a drop-shaped hollow
    c.shape(bezier((18, 1.5), (19, 9), (28, 12), (27, 20.5)) + bezier((27, 20.5), (26, 27), (21.5, 30.5), (16, 30.5))
            + bezier((16, 30.5), (10, 30.5), (5, 27), (5, 20.5)) + bezier((5, 20.5), (5, 15), (8, 12.5), (7.5, 7.5))
            + bezier((7.5, 7.5), (11.5, 9.5), (12.5, 13), (12.5, 15.5)) + bezier((12.5, 15.5), (17, 12), (15, 6), (18, 1.5)))
    c.shape(bezier((16.5, 17.5), (18, 21), (21, 22), (20.5, 25)) + bezier((20.5, 25), (20, 29), (12, 29), (11.5, 25))
            + bezier((11.5, 25), (11.5, 22), (15.5, 21), (16.5, 17.5)), fill=0)


def wave(c):       # two thick waves, one over the other
    for top in (9.5, 22.0):
        c.stroke(bezier((3.5, top + 2), (8, top - 6), (12, top - 6), (16, top))
                 + bezier((16, top), (20, top + 6), (24, top + 6), (28.5, top - 2)), 5.4)


def leaf(c):       # a broad leaf, its point up to the left: a slit midrib, two veins and a curved stalk
    c.shape(bezier((2.5, 2.5), (22, 1), (32, 12), (24, 24)) + bezier((24, 24), (12, 32), (1, 22), (2.5, 2.5)))
    c.stroke([(8, 8), (23, 23)], 2.2, fill=0)
    c.stroke([(15, 15), (15.5, 7.5)], 2.2, fill=0)
    c.stroke([(15, 15), (7.5, 15.5)], 2.2, fill=0)
    c.stroke(bezier((22.5, 22.5), (25, 25), (26.5, 27), (29, 29)), 3.2)


def bolt(c):       # a lightning bolt
    c.shape([(17.5, 1.5), (29, 1.5), (20.5, 12), (27.5, 12), (7, 30.5), (13, 17.5), (5, 17.5)])


def bell(c):       # a hanging bell with its loop on top and its clapper under it
    c.arc(12, 1, 20, 9, 0, 360, 2.8)
    c.shape(bezier((16, 6.5), (27, 7), (22.5, 18), (30, 22.5)) + [(30, 25), (2, 25), (2, 22.5)]
            + bezier((2, 22.5), (9.5, 18), (5, 7), (16, 6.5)))
    c.disc(16, 27.8, 3.3)


def key(c):        # a ring at the top left, the shaft down to the right and two teeth
    c.disc(9.5, 9.5, 8)
    c.disc(9.5, 9.5, 3.4, fill=0)
    c.stroke([(14, 14), (27.5, 27.5)], 4.6)
    c.stroke([(20.5, 20.5), (16, 25)], 4.2)
    c.stroke([(26.5, 26.5), (22.5, 29.5)], 4.2)


def feather(c):    # a long plume up to the right, two notches in its vane and the bare quill below
    c.shape(bezier((30.5, 1.5), (18, 1), (5, 11), (7.5, 22)) + bezier((7.5, 22), (9, 24), (10, 24.5), (11, 25))
            + bezier((11, 25), (23, 27), (31, 14), (30.5, 1.5)))
    c.shape([(5.5, 11.5), (17.5, 15.5), (6.5, 17.5)], fill=0)
    c.shape([(30, 17.5), (19, 15), (27, 24)], fill=0)
    c.stroke([(25, 7), (10, 22)], 1.8, fill=0)
    c.stroke([(11, 21), (3, 29.5)], 3.0)


def hammer(c):     # a heavy head across the top right, the handle down to the left
    c.shape([(13.5, 7.5), (20.5, 0.8), (31.2, 11.5), (24.5, 18.5)])
    c.stroke([(19, 13), (4.5, 27.5)], 5.0)


def tower(c):      # a narrow turret: three square merlons, a wider top and a door
    for x in (6, 13.5, 21):
        c.d.rectangle(c.box(x, 1.5, x + 5, 8), fill=255)
    c.d.rectangle(c.box(6, 7, 26, 12), fill=255)
    c.shape([(9, 12), (23, 12), (24.5, 30.5), (7.5, 30.5)])
    c.d.rounded_rectangle(c.box(13, 20, 19, 34), radius=c.size(3), fill=0)


def horn(c):       # a curved horn: a thin mouthpiece on the left and a wide open mouth up to the right
    def mouth(across, deep, fill=255):   # an ellipse tilted by 45 degrees, centred on the end of the tube
        h = math.sqrt(0.5)
        c.shape([(23.5 + h * (across * math.cos(t) + deep * math.sin(t)), 12 + h * (across * math.cos(t) - deep * math.sin(t)))
                 for t in (i * math.pi / 24 for i in range(48))], fill=fill)

    c.shape(bezier((2, 8), (0, 26), (18, 37), (30, 18.5)) + bezier((17, 5.5), (16, 17), (8, 18), (7, 7.5)))
    c.stroke([(2.5, 7), (7, 6.5)], 3.6)
    c.stroke(bezier((6, 22), (9, 20), (11, 18), (12.5, 14)), 2.0, fill=0)
    mouth(11.2, 6.2, fill=0)
    mouth(9.6, 4.6)
    mouth(6.4, 1.9, fill=0)


def rose(c):       # a heraldic rose: five round petals about a heart
    for a in range(-90, 270, 72):
        c.disc(16 + 8.2 * math.cos(math.radians(a)), 16.8 + 8.2 * math.sin(math.radians(a)), 6.8)
    for a in range(-54, 306, 72):
        c.stroke([(16 + 5 * math.cos(math.radians(a)), 16.8 + 5 * math.sin(math.radians(a))),
                  (16 + 15 * math.cos(math.radians(a)), 16.8 + 15 * math.sin(math.radians(a)))], 1.8, fill=0)
    c.disc(16, 16.8, 5.6, fill=0)
    c.disc(16, 16.8, 2.9)


def snow(c):       # a flake of six arms, each with two barbs
    for k in range(6):
        a = math.radians(-90 + 60 * k)
        c.stroke([(16, 16), (16 + 13.8 * math.cos(a), 16 + 13.8 * math.sin(a))], 2.8)
        x, y = 16 + 8 * math.cos(a), 16 + 8 * math.sin(a)
        for side in (-1, 1):
            b = a + side * math.radians(50)
            c.stroke([(x, y), (x + 4.6 * math.cos(b), y + 4.6 * math.sin(b))], 2.4)


# --- the signs of a health bar, on 24 units, edge to edge ---------------------------------------------------------------------

def outline(d, turn=0):
    """The lines of an SVG path (M L H V A C Q Z, absolute), each a list of points, turned by `turn` degrees about the middle."""
    words = re.findall(r"[MLHVACQZ]|-?\d*\.?\d+", d)
    lines, at, i, command = [], (0, 0), 0, ""

    def take(n):
        nonlocal i
        i += n
        return [float(w) for w in words[i - n:i]]

    while i < len(words):
        if words[i].isalpha():
            command = words[i]
            i += 1
        if command == "Z":
            at = lines[-1][0]
            lines[-1].append(at)
            continue
        if command in "ML":
            new = [tuple(take(2))]
        elif command in "HV":
            v = take(1)[0]
            new = [(v, at[1]) if command == "H" else (at[0], v)]
        elif command == "A":
            r, _, _, large, sweep, x, y = take(7)
            new = round_arc(at, (x, y), r, large, sweep)
        else:
            n = 3 if command == "C" else 2
            v = take(2 * n)
            new = bezier(at, *zip(v[::2], v[1::2]))[1:]
        if command == "M":
            lines.append(new)
            command = "L"
        else:
            lines[-1] += new
        at = new[-1]
    a = math.radians(turn)
    return [[(12 + (x - 12) * math.cos(a) - (y - 12) * math.sin(a), 12 + (x - 12) * math.sin(a) + (y - 12) * math.cos(a)) for x, y in line]
            for line in lines]


def round_arc(a, b, r, large, sweep, steps=24):
    """The points of an arc of a circle from a to b, a left out."""
    dx, dy = (b[0] - a[0]) / 2, (b[1] - a[1]) / 2
    half = math.hypot(dx, dy)
    r = max(r, half)
    away = math.sqrt(r * r - half * half) / half * (1 if bool(large) != bool(sweep) else -1)
    cx, cy = a[0] + dx - away * dy, a[1] + dy + away * dx
    one, two = math.atan2(a[1] - cy, a[0] - cx), math.atan2(b[1] - cy, b[0] - cx)
    if sweep and two < one:
        two += 2 * math.pi
    if not sweep and two > one:
        two -= 2 * math.pi
    return [(cx + r * math.cos(one + (two - one) * k / steps), cy + r * math.sin(one + (two - one) * k / steps)) for k in range(1, steps + 1)]


def full(c, d, turn=0, fill=255):
    for line in outline(d, turn):
        c.shape(line, fill)


def pen(c, d, width, turn=0, fill=255):
    """A line with round joints and ends along a path."""
    for line in outline(d, turn):
        c.line(line, width, fill)
        for x, y in line:
            c.disc(x, y, width / 2, fill)


def oval(c, x, y, rx, ry, turn=0, fill=255):
    a = math.radians(turn)
    c.shape([(x + rx * math.cos(k) * math.cos(a) - ry * math.sin(k) * math.sin(a), y + rx * math.cos(k) * math.sin(a) + ry * math.sin(k) * math.cos(a))
             for k in (math.pi * i / 32 for i in range(64))], fill)


def loss_stunned(c):     # a spiral
    c.stroke([(12 + (0.6 + 8.6 * i / 200) * math.cos(4.5 * math.pi * i / 200 + 0.6), 12 + (0.6 + 8.6 * i / 200) * math.sin(4.5 * math.pi * i / 200 + 0.6))
              for i in range(201)], 2.7)


def loss_afraid(c):      # a ghost with an open mouth
    full(c, "M12 2.5A7.6 7.6 0 0 0 4.4 10.1V20.2C4.4 21.4 5.7 21.9 6.6 21.1L8.2 19.6L10 21.2Q12 22.6 14 21.2L15.8 19.6L17.4 21.1C18.3 21.9 19.6 21.4 "
            "19.6 20.2V10.1A7.6 7.6 0 0 0 12 2.5Z")
    for x in (9.1, 14.9):
        c.disc(x, 10, 1.65, fill=0)
    oval(c, 12, 14.9, 1.7, 2.1, fill=0)


def loss_charmed(c):     # a heart
    full(c, "M12 21C5.4 15.6 2.4 12.6 2.4 8.7A5.1 5.1 0 0 1 12 6.4A5.1 5.1 0 0 1 21.6 8.7C21.6 12.6 18.6 15.6 12 21Z")


def loss_asleep(c):      # two Z
    pen(c, "M3.4 10.2H11.6L3.4 20.4H11.6", 2.8)
    pen(c, "M15 3.6H20.6L15 10.4H20.6", 2.4)


def loss_changed(c):     # a sheep: three curls, two ears, a face
    for x, y, r in ((7.4, 7.6, 3.7), (12, 5.7, 3.9), (16.6, 7.6, 3.7)):
        c.disc(x, y, r)
    oval(c, 3.9, 12.2, 2.7, 1.5, 20)
    oval(c, 20.1, 12.2, 2.7, 1.5, -20)
    face = "M7.4 11H16.6V15.4C16.6 19 14.6 21.6 12 21.6C9.4 21.6 7.4 19 7.4 15.4Z"
    pen(c, face, 1.6, fill=0)
    full(c, face)
    for x in (10, 14):
        c.disc(x, 14.4, 1.15, fill=0)


def loss_disoriented(c):  # an arrow that makes a loop
    pen(c, "M2.6 18.8C9.4 20.6 15.6 16.6 15 9.6C14.6 4.2 7 4 7 9C7 13.4 13.4 15.2 18 12.2", 2.5)
    head = "M22.4 9.2L18.9 16.6L14.6 9.8Z"
    full(c, head)
    pen(c, head, 1.2)


LINK = "M3.6 8H9A4 4 0 0 1 9 16H3.6A4 4 0 0 1 3.6 8Z"
OTHER_LINK = "M15 8H20.4A4 4 0 0 1 20.4 16H15A4 4 0 0 1 15 8Z"


def loss_unknown(c):     # two links of a chain
    pen(c, LINK, 2.6, -45)
    pen(c, OTHER_LINK, 5, -45, fill=0)
    pen(c, OTHER_LINK, 2.6, -45)


def loss_silenced(c):    # a speech bubble with a slash
    full(c, "M5 4H19A2.4 2.4 0 0 1 21.4 6.4V14.2A2.4 2.4 0 0 1 19 16.6H11.4L6.6 20.8V16.6H5A2.4 2.4 0 0 1 2.6 14.2V6.4A2.4 2.4 0 0 1 5 4Z")
    pen(c, "M4 1.6L22 20.6", 5.4, fill=0)
    pen(c, "M4 2.4L21 20.6", 2.3)


def loss_locked(c):      # a padlock with a spark
    pen(c, "M7.6 11V7.6A4.4 4.4 0 0 1 16.4 7.6V11", 2.5)
    full(c, "M6.4 10.2H17.6A2 2 0 0 1 19.6 12.2V19.6A2 2 0 0 1 17.6 21.6H6.4A2 2 0 0 1 4.4 19.6V12.2A2 2 0 0 1 6.4 10.2Z")
    full(c, "M12 11.8L13.1 14.8L16.1 15.9L13.1 17L12 20L10.9 17L7.9 15.9L10.9 14.8Z", fill=0)


def loss_disarmed(c):    # a sword broken in two
    def moved(points):
        return [(0.6 + 0.92 * x, 1.2 + 0.92 * y) for x, y in points]
    for d in ("M16.4 -3.6L19.4 -.2V6.2L16.4 9L13.4 6V-.2Z", "M9 9.2L12 12.2L15 9.6V15.4H9Z"):
        c.shape(moved(outline(d, 45)[0]))
    for d, width in (("M5.8 16.8H18.2", 2.8), ("M12 17V23.4", 3.4)):
        c.stroke(moved(outline(d, 45)[0]), 0.92 * width)


def loss_taunted(c):     # two angry eyes
    full(c, "M1.9 6.2L11 11.2C10.9 15.6 8.9 18 6.2 17.4C3.6 16.8 2 12.6 1.9 6.2ZM22.1 6.2L13 11.2C13.1 15.6 15.1 18 17.8 17.4C20.4 16.8 22 12.6 22.1 6.2Z")
    for x in (7.1, 16.9):
        c.disc(x, 13.2, 1.5, fill=0)


def loss_rooted(c):      # an anchor
    c.disc(12, 4.9, 3.3)
    c.disc(12, 4.9, 1.1, fill=0)
    pen(c, "M12 7.4V20.6M8 10.8H16", 2.5)
    pen(c, "M3.6 13.6C4.2 18 7.4 20.8 12 20.8C16.6 20.8 19.8 18 20.4 13.6", 2.5)
    for d in ("M1.8 15.6L3.7 11.4L7 14.6Z", "M22.2 15.6L20.3 11.4L17 14.6Z"):
        full(c, d)
        pen(c, d, 0.8)


def loss_slowed(c):      # a snail
    pen(c, "M4.7 11.4V15.6C4.7 18 6 19.6 8.6 19.6H21", 3)
    pen(c, "M4.6 10.6L2.8 6.6M4.9 10.6L7 6.8", 1.7)
    c.disc(14.4, 11.2, 7, fill=0)
    c.disc(14.4, 11.2, 6)
    c.disc(14.4, 11.2, 3.4, fill=0)
    c.disc(14.4, 11.2, 1.8)


def loss_immune(c):      # a broken chain
    pen(c, "M6.6 8H3.4A4 4 0 0 0 3.4 16H6.6M17.4 8H20.6A4 4 0 0 1 20.6 16H17.4", 2.6, -45)
    pen(c, "M8.6 4.4L7.6 2M4.4 8.6L2 7.6M15.4 19.6L16.4 22M19.6 15.4L22 16.4", 1.9)


def loss_rising(c):      # a person with the arms up, over the ground: no wings, which are `guard_return`
    c.disc(12, 4.6, 3)
    pen(c, "M4.4 6.6L12 12.4L19.6 6.6", 2.8)
    pen(c, "M12 12.4V15.6", 4.2)
    pen(c, "M4 20.8H20", 2.6)


BADGE = [(-7.9, -8.6), (7.9, -8.6), (7.9, 1), (5.8, 5.1), (0, 9.3), (-5.8, 5.1), (-7.9, 1)]   # a shield, from the middle


def badge(c, size=1.0):
    c.shape([(12 + x * size, 12 + y * size) for x, y in BADGE])


def cut(c):              # less: a cut from side to side
    c.line([(0, 22.3), (24, 1.7)], 3.6, fill=0)


def mark_armour_more(c):   # a shield
    badge(c)


def mark_armour_less(c):
    badge(c)
    cut(c)


def mark_magic_more(c):    # a disc
    c.disc(12, 12, 8.3)


def mark_magic_less(c):
    c.disc(12, 12, 8.3)
    cut(c)


def mark_both_more(c):     # a shield with a disc
    badge(c)
    c.disc(12, 10.8, 5, fill=0)
    c.disc(12, 10.8, 2.8)


def mark_both_less(c):
    mark_both_more(c)
    cut(c)


def guard_undying(c):    # a shield with a heart
    badge(c, 1.12)
    c.shape([(12, 17.1), (7.4, 12.3), (7.4, 9.4), (9.6, 7.7), (12, 9.6), (14.4, 7.7), (16.6, 9.4), (16.6, 12.3)], fill=0)


def guard_return(c):     # two wings
    wing = [(1.2, 6.2), (1.2, -1.7), (4.1, -4.5), (12, -7.5), (10.6, -3.3), (8.9, -2.6), (8.6, 0.3), (6.5, 1), (5.8, 3.8), (3.8, 4.1)]
    for side in (1, -1):
        c.shape([(12 + side * x, 12 + y) for x, y in wing])


def rare(c):             # a full diamond
    c.shape([(6.4, 3.2), (17.6, 3.2), (22, 9.6), (12, 21.6), (2, 9.6)])


def pvp(c):              # a flag with a cut end, on its pole: a player flagged for PvP
    c.shape([(3, 1.5), (6, 1.5), (6, 23), (3, 23)])
    c.shape([(7.2, 2.5), (22, 2.5), (17.2, 8.8), (22, 15), (7.2, 15)])


def ruler(c):            # a full ruler with three cuts from its top
    c.d.rounded_rectangle(c.box(1, 5.5, 23, 18.5), radius=c.size(2), fill=255)
    for x, deep in ((6.5, 5.5), (12, 8), (17.5, 5.5)):
        c.shape([(x - 1.1, 5), (x + 1.1, 5), (x + 1.1, 5.5 + deep), (x - 1.1, 5.5 + deep)], fill=0)


# The square of the level when somebody is protected: its side is 19.2 of the 24 units. At rest the edge, filled the ground under it.
SQUARE = 9.6


def square(c, corners, filled, width=1.75):
    c.shape(corners)
    if not filled:
        x0, y0 = 12, 12 - 0.2
        inner = [(x0 + (x - x0) * (1 - width / SQUARE), y0 + (y - y0) * (1 - width / SQUARE)) for x, y in corners]
        c.shape(inner, fill=0)


def guard_magic(c, filled=False):   # the square without its corners, with a line at each of them
    r, k = SQUARE, SQUARE * 0.6
    square(c, [(12 + x, 12 + y) for x, y in ((-k, -r), (k, -r), (r, -k), (r, k), (k, r), (-k, r), (-r, k), (-r, -k))], filled)
    if not filled:
        for sx, sy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            c.stroke([(12 + sx * 7, 12 + sy * 11.4), (12 + sx * 11.4, 12 + sy * 7)], 0.95)


def guard_full(c, filled=False):    # the square as a shield
    r = SQUARE
    square(c, [(12 - r - 0.6, 12 - r), (12 + r + 0.6, 12 - r), (12 + r + 0.6, 12 + r * 0.5), (12, 12 + r + 2), (12 - r - 0.6, 12 + r * 0.5)], filled)


def grown(mask, by):
    """The shape larger by `by` pixels on every side: the dark line under a sign that has no ground of its own."""
    out = mask
    for k in range(48):
        a = math.pi * k / 24
        out = ImageChops.lighter(out, ImageChops.offset(mask, round(by * math.cos(a)), round(by * math.sin(a))))
    return out



ICONS = (state_safe, state_warning, state_danger, state_unknown, near_far, near_careful, near_may, near_ghost, near_unknown,
         predict, stale, pull, coach, school_holy, school_fire, school_nature, school_frost, school_shadow, school_arcane,
         school_mixed, state_ward)
CALL_SIGNS = (flame, wave, leaf, bolt, bell, key, feather, hammer, tower, horn, rose, snow)

# name in the atlas -> (the units of its grid, the function)
DRAWINGS = {f.__name__: (16, f) for f in ICONS}
DRAWINGS.update({"call-" + f.__name__: (32, f) for f in CALL_SIGNS})
DRAWINGS["ruler"] = (24, ruler)   # inside the margin: the dark line under it needs the room
# name -> the function, on 24 units and without a margin
BAR_SIGNS = {f.__name__: f for f in (
    loss_stunned, loss_afraid, loss_charmed, loss_asleep, loss_changed, loss_disoriented, loss_unknown, loss_silenced, loss_locked, loss_disarmed,
    loss_taunted, loss_rooted, loss_slowed, loss_immune, loss_rising, mark_armour_more, mark_armour_less, mark_magic_more, mark_magic_less,
    mark_both_more, mark_both_less, guard_undying, guard_return, guard_magic, guard_full, rare, pvp)}
TWO_FORMS = ("guard_magic", "guard_full")
UNDER = 1.8   # how much larger the shape under a sign is, in units of 24: about 1 point at the size of a mark


def draw(name, filled, side):
    """The drawing `name`, `side` pixels wide, grey. `filled` matters for the dragon and TWO_FORMS: the others have one form."""
    if name == "dragon":
        return dragon(filled, side)
    if name in BAR_SIGNS:
        canvas = Canvas(side, GRID, 0)
        BAR_SIGNS[name](canvas, *([filled] if name in TWO_FORMS else []))
        return canvas.image
    units, function = DRAWINGS[name]
    canvas = Canvas(side, units)
    function(canvas)
    return canvas.image


def draw_under(name, side):
    """The shape under the drawing `name`."""
    return grown(draw(name, False, side), UNDER * side / GRID)


NAMES = tuple(DRAWINGS) + tuple(BAR_SIGNS) + ("dragon",)
