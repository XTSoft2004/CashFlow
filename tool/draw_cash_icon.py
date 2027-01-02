"""Draws assets/icons/banknote.png: a stack of green notes with a gold coin.

The generated artwork for this icon read as an empty picture frame, so it is
drawn here instead. Run after build_mascot_assets.py, which would restore it.

Usage: python tool/draw_cash_icon.py [output.png]
"""

import math
import sys

from PIL import Image, ImageDraw

INK, GREEN, LEAF, CREAM, GOLD = "#1E2357", "#1F8A5B", "#7CC9A0", "#FFF1D6", "#F2A61B"
SCALE, SIZE = 8, 160
LINE = 5


def px(*values):
    return [round(v * SCALE) for v in values]


def note(angle, centre):
    """One bank note, 128 x 70, turned about its own centre."""
    layer = Image.new("RGBA", (SIZE * SCALE,) * 2)
    d = ImageDraw.Draw(layer)
    x0, y0, x1, y1 = 16, 45, 144, 115
    d.rounded_rectangle(px(x0, y0, x1, y1), px(7)[0], GREEN, INK, px(LINE)[0])
    d.rounded_rectangle(px(x0 + 11, y0 + 11, x1 - 11, y1 - 11), px(4)[0], None, CREAM, px(2.5)[0])
    d.ellipse(px(58, 58, 102, 102), CREAM, INK, px(3.5)[0])
    # Engraver's strokes, as on the other icons.
    for dx in (0, 7):
        d.line(px(34 + dx, 98, 42 + dx, 84), INK, px(2.5)[0])
        d.line(px(118 + dx, 76, 126 + dx, 62), INK, px(2.5)[0])
    return layer.rotate(
        angle, Image.Resampling.BICUBIC,
        translate=px(centre[0] - 80, centre[1] - 80),
    )


def coin(d, cx, cy, r):
    d.ellipse(px(cx - r, cy - r, cx + r, cy + r), GOLD, INK, px(LINE)[0])
    inner = r - 9
    d.arc(px(cx - inner, cy - inner, cx + inner, cy + inner), 110, 340, INK, px(2.5)[0])
    d.rectangle(px(cx - 6.5, cy - 6.5, cx + 6.5, cy + 6.5), CREAM, INK, px(3.5)[0])


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/icons/banknote.png"
    image = Image.new("RGBA", (SIZE * SCALE,) * 2)
    image.alpha_composite(note(9, (82, 68)))
    image.alpha_composite(note(-3, (76, 84)))
    coin(ImageDraw.Draw(image), 124, 104, 25)
    image.resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(out, optimize=True)


if __name__ == "__main__":
    main()
