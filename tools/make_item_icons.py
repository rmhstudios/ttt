#!/usr/bin/env python3
"""Draw the shop icons of the Jihad Bomb (weapon_ttt_jihad_bomb) and the Grappling Hook (weapon_ttt_grapplehook).

Same look as tools/make_heimlich_icon.py (the "TTT Simplified Shop Icons" set the RMH shop uses): the blue
64 x 64 tile from that script, with a flat symbol and a light drop shadow, drawn at 4x and scaled down.

Writes, for each item:
  materials/vgui/ttt/icon_rmh_<name>.png                                             SWEP.Icon
  materials/vgui/ttt/shop-icon-replacements/simplified buy menu icons/<class>.png    simplified icons option

Run from the repository root:  python3 tools/make_item_icons.py [--preview out_dir]
Needs Pillow (pip install pillow).
"""
import math
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_heimlich_icon import SIZE, W, s, shadow, tile  # noqa: E402

WHITE = (240, 244, 248)
RED = (228, 74, 66)
DARK_RED = (170, 48, 42)
YELLOW = (255, 214, 64)
DARK = (40, 48, 60)


def jihad_symbol():
    """Three sticks of dynamite taped together, a timer on the tape and a fuse wire."""
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    # sticks
    for i, x in enumerate((17, 26, 35)):
        top = 22 if i != 1 else 19
        d.rounded_rectangle([s(x), s(top), s(x + 9), s(50)], radius=s(2.5), fill=RED)
        d.rectangle([s(x + 6.2), s(top + 1.5), s(x + 7.6), s(49)], fill=DARK_RED)  # shading
        d.ellipse([s(x + 0.5), s(top - 1.5), s(x + 8.5), s(top + 2.5)], fill=(240, 120, 110))
    # tape band
    d.rectangle([s(15), s(33), s(46), s(39)], fill=DARK)
    # timer box on the band
    d.rounded_rectangle([s(22), s(29), s(39), s(43)], radius=s(2), fill=WHITE)
    d.rounded_rectangle([s(24), s(31.5), s(37), s(38)], radius=s(1), fill=DARK)
    for i, x in enumerate((25.5, 29.5, 33.5)):
        d.rectangle([s(x), s(33), s(x + 2.5), s(36.5)], fill=(255, 90, 80) if i < 2 else YELLOW)
    # fuse wire with a spark
    d.line([s(30.5), s(19), s(34), s(13), s(40), s(11), s(45), s(14)], fill=WHITE, width=s(1.6), joint="curve")
    cx, cy = s(46.5), s(13)
    for a in range(0, 360, 45):
        r0, r1 = s(1.2), s(4.2 if a % 90 == 0 else 3)
        d.line([cx + r0 * math.cos(math.radians(a)), cy + r0 * math.sin(math.radians(a)),
                cx + r1 * math.cos(math.radians(a)), cy + r1 * math.sin(math.radians(a))], fill=YELLOW, width=s(1.1))
    return layer


def grapple_symbol():
    """A three-pronged grappling hook with its rope curling away."""
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    # rope: from the ring, curving down-left
    pts = []
    for i in range(0, 31):
        t = i / 30
        x = 36 - 26 * t + 5 * math.sin(t * math.pi * 1.6)
        y = 19 + 34 * t + 3 * math.sin(t * math.pi * 2.4)
        pts.append((s(x), s(y)))
    d.line(pts, fill=(214, 184, 130), width=s(2.6), joint="curve")
    # shank
    d.line([s(38), s(18), s(38), s(44)], fill=WHITE, width=s(3.4))
    # ring at the top
    d.ellipse([s(34.5), s(11), s(41.5), s(18)], outline=WHITE, width=s(2.2))
    # prongs: two arcs from the bottom of the shank curving up and out, each with a point
    for direction in (-1, 1):
        arc = []
        for i in range(0, 21):
            t = i / 20
            x = 38 + direction * 11 * math.sin(math.pi * 0.55 * t)
            y = 44 - 11 * (1 - math.cos(math.pi * 0.55 * t))
            arc.append((s(x), s(y)))
        d.line(arc, fill=WHITE, width=s(3.2), joint="curve")
        tip = arc[-1]
        d.polygon([(tip[0] + s(direction * 2.2), tip[1] + s(1)), (tip[0] - s(direction * 2.4), tip[1] + s(1.2)),
                   (tip[0] + s(direction * 0.6), tip[1] - s(4.2))], fill=WHITE)
    # middle prong pointing at the viewer: a small rounded stub
    d.ellipse([s(35.2), s(42), s(40.8), s(47.6)], fill=WHITE)
    return layer


def render(symbol):
    base = tile()
    sym = symbol()
    sym = Image.alpha_composite(shadow(sym), sym)
    return Image.alpha_composite(base, sym).resize((SIZE, SIZE), Image.LANCZOS)


ITEMS = [
    ("jihad_bomb", "weapon_ttt_jihad_bomb", jihad_symbol),
    ("grapplehook", "weapon_ttt_grapplehook", grapple_symbol),
]


def main(argv):
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    preview = argv[2] if len(argv) > 2 and argv[1] == "--preview" else None
    for name, cls, fn in ITEMS:
        icon = render(fn)
        for t in (
            os.path.join(root, "materials", "vgui", "ttt", "icon_rmh_" + name + ".png"),
            os.path.join(root, "materials", "vgui", "ttt", "shop-icon-replacements", "simplified buy menu icons", cls + ".png"),
        ):
            icon.save(t, optimize=True)
            print("wrote", os.path.relpath(t, root))
        if preview:
            os.makedirs(preview, exist_ok=True)
            icon.resize((SIZE * 4, SIZE * 4), Image.NEAREST).save(os.path.join(preview, name + ".png"))


if __name__ == "__main__":
    main(sys.argv)
