"""Draws the shapes of Media/Shapes/: nothing comes from outside, everything is drawn here with Pillow.

Every shape is white with an alpha channel, so that the theme tints it; all files are 32-bit uncompressed TGA with sides that
are powers of two. For each radius R of RADII, a square of side_of(R) px, cut in nine with a margin of R:

  fill_R    a filled rounded rectangle
  ring_R    its edge, 1 point wide
  ring2_R   its edge, 2 points wide: an error, what is chosen, the ring of the focus

The radii of the rules (docs/look.md) are 4, 8, 12, 16 and 28. "Full" is half the height: 7, 9 (radio), 8, 10 (badge and
switch), 12, 16 and 20 (button and icon button of 24, 32 and 40). Besides them:

  circle    a filled circle of 64 px, for dots and handles
  shadow    a blurred rounded rectangle of 128 px for the shadow under windows, cut in nine with a margin of 48
  glow_s    the same, tighter, for a glow (ADD blend), margin 48
  glow_l    the same, wider, margin 56

The list and its margins are in UI/MediaData.lua too; Tests/test_media.py compares the two.
Adapted from tools/make_media.py of Azeroth Accord, same owner, GPL-3.0: the shadow, the two glows, the circle and the
rounded rectangles of 16 and 28 are byte for byte those of Accord.

Usage: python -X utf8 tools/make_shapes.py   (needs Pillow)
"""
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import media_sources as sources

SHAPES = os.path.join("Media", "Shapes")
SUPERSAMPLE = 4

RADII = (4, 7, 8, 9, 10, 12, 16, 20, 28)
# name -> (side, radius, inset, blur), and the margin of the nine pieces
BLURRED = {"shadow": (128, 18, 40, 9, 48), "glow_s": (128, 14, 46, 5, 48), "glow_l": (128, 20, 34, 12, 56)}
CIRCLE = 64


def side_of(radius):
    """The side of the squares of a radius: the smallest power of two that holds two corners and a middle."""
    return 32 if radius <= 12 else 64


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
    yield "circle", circle(CIRCLE)
    for name, (side, radius, inset, blur, _) in BLURRED.items():
        yield name, blurred(side, radius, inset, blur)


def files():
    """[(path from the root, bytes)]."""
    for name, mask in shapes():
        yield os.path.join(SHAPES, name + ".tga"), tga(mask)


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
