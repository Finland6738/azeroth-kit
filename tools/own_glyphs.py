"""The owner's own drawings, for what Material Symbols does not have: the icons marked "own drawing" in docs/look.md and the twelve
call signs. Read by tools/make_icons.py. GPL-3.0.

Every drawing is a shape on a square of its own units, mapped on the 24-unit grid of the symbols: `draw(name, filled, side)` gives
a grey picture `side` pixels wide, the alpha of a white glyph. The icons keep the margin of 2 units of Material Symbols.

Where they come from (same owner, GPL-3.0; history of the files checked, no other author but the models that helped):
  * the threat, near, school, predict, stale, pull, coach and dashed drawings: tools/make_media.py of Azeroth Threatwarden,
    on a grid of 16 units, mapped to the 20 units inside the margin (a stroke of 1.6 there is 2 units here, the stroke of the symbols);
  * the call signs: the same file, on a grid of 32 units;
  * the dragon: tools/make_icons.py of Azeroth Accord, on the grid of 24, outlined with a stroke inside its edge, and filled;
  * `near_ghost` and `state_unknown` (the ring of dashes, without the question mark Threatwarden has) are drawn or chosen for the kit.
"""
import math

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
    """A square grey picture, drawn in the units of a grid of `units` that lies inside a margin of 2 units of 24."""

    def __init__(self, side, units):
        self.scale = side / GRID * (GRID - 4) / units
        self.offset = side / GRID * 2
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


ICONS = (state_safe, state_warning, state_danger, state_unknown, near_far, near_careful, near_may, near_ghost, near_unknown,
         predict, stale, pull, coach, school_holy, school_fire, school_nature, school_frost, school_shadow, school_arcane,
         school_mixed)
CALL_SIGNS = (flame, wave, leaf, bolt, bell, key, feather, hammer, tower, horn, rose, snow)

# name in the atlas -> (the units of its grid, the function)
DRAWINGS = {f.__name__: (16, f) for f in ICONS}
DRAWINGS.update({"call-" + f.__name__: (32, f) for f in CALL_SIGNS})


def draw(name, filled, side):
    """The drawing `name`, `side` pixels wide, grey. `filled` matters for the dragon only: the others have one form."""
    if name == "dragon":
        return dragon(filled, side)
    units, function = DRAWINGS[name]
    canvas = Canvas(side, units)
    function(canvas)
    return canvas.image


NAMES = tuple(DRAWINGS) + ("dragon",)
