"""Draw the brass-bound crate and its inspection seal. Requires Pillow 13."""
from pathlib import Path

from PIL import Image, ImageDraw

# Design units; supersample the diagonals before baking straight-alpha BGRA.
scale = 8
art = Image.new("RGBA", (128 * scale, 128 * scale))
pen = ImageDraw.Draw(art)
ink = "#201328"


def pixels(points):
    return [(round(x * scale), round(y * scale)) for x, y in points]


def line(color, width, *points):
    pen.line(pixels(points), color, round(width * scale), joint="curve")


def panel(color, *points):
    pen.polygon(pixels(points), color)


def disc(x, y, r, color):
    pen.ellipse(pixels([(x-r, y-r), (x+r, y+r)]), color)


# Lid: gaps between the planks, a raised brass strap and two bands of light.
back, left, front, right = (63, 6), (8, 29), (64, 54), (118, 31)
a, b, c = (8, 93), (64, 119), (118, 95)
outline = (back, left, a, b, c, right, back)
panel(ink, *outline)
line(ink, 8, *outline, left)
panel("#f19a41", back, left, front, right)
panel("#ffcc6c", left, back, (81, 14), (27, 37))
for x, y in [(25, 37), (44, 45)]:
    line("#753a26", 2.5, (x, y), (x+55, y-23))
    line("#ffe791", 1.5, (x+2, y+1), (x+57, y-22))
line("#612f27", 14, (36, 19), (91, 43))
line("#ffcf58", 10, (36, 19), (91, 43))
line("#fff7bc", 3, (40, 17), (95, 41))
line("#fff0a5", 4, left, back, right)

# Each side is a local square projected onto a different face of the crate.
for sign, wood, beam, metal, light in [
    (-1, "#a64722", "#e58836", "#ffb940", "#fff1a2"),
    (1, "#612133", "#a44629", "#ca6c22", "#ffd568"),
]:
    def point(x, y):
        return 64 + sign * x, 54 - .44 * x + y

    def bar(color, width, x, y, u, v):
        line(color, width, point(x, y), point(u, v))

    panel(wood, point(0, 0), point(54, 0), point(54, 64), point(0, 64))
    for x in (17, 34):
        bar("#4e1e22", 3, x, 6, x, 60)
        bar(beam, 2, x+2, 6, x+2, 60)
    for y in (9, 55):
        bar("#502024", 14, 6, y, 48, 64-y)
        bar(beam, 9, 6, y, 48, 64-y)
        bar(metal, 1.5, 6, y-4, 48, 60-y)
    for x in (4, 50):
        bar(ink, 12, x, 0, x, 64)
        bar(metal, 8, x, 0, x, 64)
        bar(light, 2, x+2, 0, x+2, 64)
    for y in (5, 59):
        bar(ink, 14, 0, y, 54, y)
        bar(metal, 9, 0, y, 54, y)
        bar(light, 2.5, 0, y-3, 54, y-3)
        for x in (5, 49):
            cx, cy = point(x, y)
            disc(cx, cy, 2.3, "#8e381c")
            disc(cx-.6, cy-.6, 1.4, "#fff6bc")

line(ink, 2, front, b)
line(ink, 3, left, front, right)
line(ink, 5, *outline, left)

# Face the enamel seal toward the viewer so the check reads even at 31 px.
disc(93, 89, 32, ink)
disc(93, 88, 28, "#c46c24")
disc(93, 86, 27, "#ffdc6a")
disc(92, 85, 25, "#fffaac")
disc(93, 88, 24, "#102033")
disc(93, 88, 21, "#084053")
disc(93, 86, 19, "#018884")
disc(91, 82, 14, "#10afa4")
check = [(76, 87), (82, 81), (89, 88), (105, 72), (111, 78), (89, 102)]
panel("#063342", *((x, y+3) for x, y in check))
panel("#fffadd", *check)

target = Path(__file__).resolve().parents[1] / "CrateExpectations" / "Badge.tga"
art.resize((256, 256), Image.Resampling.LANCZOS).save(target, compression=None)
