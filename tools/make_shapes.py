"""Draws the shapes of Media/Shapes/: nothing comes from outside, everything is drawn here with Pillow.

Every shape is white with an alpha channel, so that the theme tints it; all files are 32-bit uncompressed TGA with sides that
are powers of two. The client draws a texture cut in nine as it is, one pixel of the file for a point, only while the texture is as
large as its file: on a smaller one it makes the whole picture smaller, corners and lines too, by the smaller of width and height over
the side of the file (docs/client-facts.md, G13). So each file is as small as its corners let it be, and what is round has files of its own.

For each radius R of RADII, a square of side_of(R) px, the smallest with two corners, cut in nine at margin_of(R):

  fill_R    a filled rounded rectangle
  ring_R    its edge, 1 point wide
  ring2_R   its edge, 2 points wide: an error, what is chosen, the ring of the focus

"Full" is half the height, whatever that is. A disc cut in nine near its middle, on a thing lower than its
file, is made smaller as a whole, and its ends stay half a disc:

  disc_S    a disc of S px, for the things up to S points high; that of 64 is `circle`
  round_H   the edge of a disc for a thing H points high: its line is 1 point wide once it is made as small as that
  round2_H  the same, 2 points wide

Besides them:

  circle    a filled circle of 64 px, for dots and handles too
  mark_N    the shapes of the points of a chart besides the circle and the square, 32 px: a diamond, a triangle and a star
  fade      a square of 32 px, whole at its upper edge and nothing at its lower one, in even steps: an area of a chart that fades
  slice_N   a quarter of a ring for the round charts, 128 px: its centre is 6 px from the left and from the lower edge, its radius 106 px and
            its hole N in a hundred of that. The side along the bottom is cut softly at the centre; the one at the left goes on to the
            edge of the picture. UI/Slices.lua turns it and moves its corners
  shadow    a blurred rounded rectangle of 128 px for the shadow under windows, cut in nine with a margin of 48
  glow_s    the same, tighter, for a glow (ADD blend), margin 48
  glow_l    the same, wider, margin 56

The list and its margins are in UI/MediaData.lua too; Tests/test_media.py compares the two. The two shapes of before are for a step of the
gallery only: the fill and the ring of radius 16 as they were until 2026-12-29, in a file too large for a button.
Adapted from tools/make_media.py of Azeroth Accord, same owner, GPL-3.0: the shadow, the two glows, the circle and the
rounded rectangle of 28 are byte for byte those of Accord.

Usage: python -X utf8 tools/make_shapes.py   (needs Pillow)
"""
import io
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import media_sources as sources

SHAPES = os.path.join("Media", "Shapes")
SUPERSAMPLE = 4

RADII = (4, 8, 12, 16, 28)
DISCS = (16, 32, 64)
# The heights of what has a round edge: the sizes of UI/ThemeData.lua, and each with the ring of the focus around it, 8 more.
HEIGHTS = (14, 16, 18, 20, 22, 24, 26, 28, 32, 40, 48)
BEFORE = os.path.join("Gallery", "AzerothKitGallery")
# name -> (side, radius, inset, blur), and the margin of the nine pieces
BLURRED = {"shadow": (128, 18, 40, 9, 48), "glow_s": (128, 14, 46, 5, 48), "glow_l": (128, 20, 34, 12, 56)}
CIRCLE = 64
MARK = 32
FADE = 32
# The quarters of a ring: the side of the picture, how far the centre is from its lower left corner, the radius, and the holes in hundredths of it.
SLICE = {"side": 128, "centre": 6, "radius": 106, "holes": (0, 45, 65, 72, 80)}


def side_of(radius):
    """The side of the squares of a radius: the smallest power of two that holds two corners, and not under 16."""
    side = 16
    while side < 2 * radius:
        side *= 2
    return side


def margin_of(radius):
    """Where the square of a radius is cut: at the end of the corner, and always with two pixels between two cuts."""
    return min(radius, side_of(radius) // 2 - 1)


def disc_for(height):
    """The side of the disc for a thing `height` points high: a quarter larger, because a point is often more than a pixel."""
    return next((side for side in DISCS if side >= height * 1.25), DISCS[-1])


def rounded(side, radius, inset=0.0, ring=0.0):
    """A grey picture of a rounded square, or of its edge of `ring` px."""
    from PIL import Image, ImageChops, ImageDraw

    big = Image.new("L", (side * SUPERSAMPLE, side * SUPERSAMPLE), 0)
    box = [inset * SUPERSAMPLE, inset * SUPERSAMPLE, (side - inset) * SUPERSAMPLE - 1, (side - inset) * SUPERSAMPLE - 1]
    ImageDraw.Draw(big).rounded_rectangle(box, radius=radius * SUPERSAMPLE, fill=255)
    if ring:
        inner = Image.new("L", big.size, 0)
        k = ring * SUPERSAMPLE
        ImageDraw.Draw(inner).rounded_rectangle([box[0] + k, box[1] + k, box[2] - k, box[3] - k],
                                                radius=max(0, radius - ring) * SUPERSAMPLE, fill=255)
        big = ImageChops.subtract(big, inner)
    return big.resize((side, side), Image.LANCZOS)


def circle(side):
    from PIL import Image, ImageDraw

    big = Image.new("L", (side * SUPERSAMPLE, side * SUPERSAMPLE), 0)
    ImageDraw.Draw(big).ellipse([0, 0, side * SUPERSAMPLE - 1, side * SUPERSAMPLE - 1], fill=255)
    return big.resize((side, side), Image.LANCZOS)


def marks():
    """The points of each shape of a mark, in parts of its side: the picture is filled, edge to edge."""
    star = []
    for i in range(10):
        angle = -math.pi / 2 + i * math.pi / 5
        far = .5 if i % 2 == 0 else .22
        star.append((.5 + math.cos(angle) * far, .53 + math.sin(angle) * far))
    return {"mark_diamond": [(.5, 0), (1, .5), (.5, 1), (0, .5)], "mark_triangle": [(.5, .04), (1, .94), (0, .94)], "mark_star": star}


def polygon(points, side):
    from PIL import Image, ImageDraw

    big = Image.new("L", (side * SUPERSAMPLE, side * SUPERSAMPLE), 0)
    ImageDraw.Draw(big).polygon([(x * side * SUPERSAMPLE, y * side * SUPERSAMPLE) for x, y in points], fill=255)
    return big.resize((side, side), Image.LANCZOS)


def fade(side):
    """From whole at the upper edge to nothing at the lower one: each row has the value of its middle."""
    from PIL import Image

    rows = bytearray()
    for row in range(side):
        rows += bytes([round(255 * (1 - (row + .5) / side))]) * side
    return Image.frombytes("L", (side, side), bytes(rows))


def quarter(side, centre, radius, hole):
    """A quarter of a ring from its lower left corner: each edge goes from nothing to whole in one pixel, by how far the pixel is from it."""
    from PIL import Image

    def within(far):
        return min(max(far + .5, 0), 1)

    values = bytearray()
    for row in range(side):
        y = side - centre - row - .5
        for column in range(side):
            far = math.hypot(column + .5 - centre, y)
            part = within(radius - far) * within(y) * (within(far - radius * hole / 100) if hole else 1)
            values.append(round(255 * part))
    return Image.frombytes("L", (side, side), bytes(values))


def blurred(side, radius, inset, blur):
    from PIL import ImageFilter

    return rounded(side, radius, inset).filter(ImageFilter.GaussianBlur(blur))


def tga(mask):
    from PIL import Image

    picture = Image.new("RGBA", mask.size, (255, 255, 255, 0))
    picture.putalpha(mask)
    out = io.BytesIO()
    picture.save(out, "TGA", compression=None)   # uncompressed 32-bit
    return out.getvalue()


def shapes():
    """[(name, grey picture)]."""
    for radius in RADII:
        side = side_of(radius)
        yield f"fill_{radius}", rounded(side, radius)
        yield f"ring_{radius}", rounded(side, radius, ring=1.0)
        yield f"ring2_{radius}", rounded(side, radius, ring=2.0)
    for side in DISCS:
        if side != CIRCLE:
            yield f"disc_{side}", circle(side)
    for height in HEIGHTS:
        side = disc_for(height)
        for kind, points in (("round", 1), ("round2", 2)):
            yield f"{kind}_{height}", rounded(side, side / 2, ring=points * side / height)
    yield "circle", circle(CIRCLE)
    for name, points in marks().items():
        yield name, polygon(points, MARK)
    yield "fade", fade(FADE)
    for hole in SLICE["holes"]:
        yield f"slice_{hole}", quarter(SLICE["side"], SLICE["centre"], SLICE["radius"], hole)
    for name, (side, radius, inset, blur, _) in BLURRED.items():
        yield name, blurred(side, radius, inset, blur)


def files():
    """[(path from the root, bytes)]."""
    for name, mask in shapes():
        yield os.path.join(SHAPES, name + ".tga"), tga(mask)
    yield os.path.join(BEFORE, "before_fill.tga"), tga(rounded(64, 16))
    yield os.path.join(BEFORE, "before_ring.tga"), tga(rounded(64, 16, ring=1.0))


def main(argv=None):
    args = sources.arguments(__doc__.splitlines()[0], argv)
    if args.names:
        raise SystemExit("the shapes are made all together: no names")
    count = total = 0
    for name, data in files():
        sources.write(os.path.join(args.out, name), data)
        count, total = count + 1, total + len(data)
    print(f"{SHAPES.replace(os.sep, '/')}: {count} files, {total} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
