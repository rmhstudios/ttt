#!/usr/bin/env python3
"""Draw the shop icon of the Heimlich Maneuver (weapon_ttt_heimlich).

The icon matches the "TTT Simplified Shop Icons" set the RMH shop uses: a 64 x 64 blue tile with a soft edge and a
vertical gradient, and a flat symbol in the middle with a light drop shadow. It is drawn at 4x and scaled down, so
the edges are smooth.

Writes two copies:
  materials/vgui/ttt/icon_rmh_heimlich.png
      SWEP.Icon (the plain shop and the icon shown when simplified icons are off)
  materials/vgui/ttt/shop-icon-replacements/simplified buy menu icons/weapon_ttt_heimlich.png
      picked up by the RMH shop's "simplified icons" option, which looks icons up by weapon class

Run from the repository root:  python3 tools/make_heimlich_icon.py [--preview out.png]
Needs Pillow (pip install pillow).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

SIZE = 64
SS = 4                      # supersampling factor
W = SIZE * SS

# colours sampled from the simplified icon set (weapon_vadim_defib.png)
TILE_TOP = (78, 129, 186)
TILE_BOTTOM = (48, 82, 120)
TILE_EDGE = (150, 180, 214)
RESCUER = (240, 244, 248)   # the player doing the maneuver: white, like the set's symbols
VICTIM = (228, 74, 66)      # the choking player: red
ACCENT = (255, 214, 64)     # thrust marks and the dislodged object


def s(v):
    """Icon pixels -> supersampled pixels."""
    return int(round(v * SS))


def tile():
    """Blue rounded tile with a soft rim, as in the reference icons (inset 3 px, rim fades out)."""
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    grad = Image.new("RGBA", (W, W))
    gd = ImageDraw.Draw(grad)
    for y in range(W):
        t = y / (W - 1)
        c = tuple(int(TILE_TOP[i] + (TILE_BOTTOM[i] - TILE_TOP[i]) * t) for i in range(3))
        gd.line([(0, y), (W, y)], fill=c + (255,))

    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).rounded_rectangle([s(3), s(3), s(61) - 1, s(61) - 1], radius=s(2), fill=255)
    img.paste(grad, (0, 0), mask)

    # light inner rim, then a soft outer glow like the set's 1-2 px translucent edge
    rim = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(rim).rounded_rectangle([s(3), s(3), s(61) - 1, s(61) - 1], radius=s(2),
                                          outline=TILE_EDGE + (150,), width=s(1))
    img = Image.alpha_composite(img, rim)
    glow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(glow).rounded_rectangle([s(2), s(2), s(62) - 1, s(62) - 1], radius=s(3),
                                           outline=(200, 215, 232, 40), width=s(1))
    return Image.alpha_composite(glow, img)


def limb(d, a, b, width, fill):
    """Thick line with round ends."""
    d.line([a, b], fill=fill, width=width)
    r = width / 2
    for (x, y) in (a, b):
        d.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def figures():
    """Two side-on figures facing right: the rescuer behind, arms around the victim's stomach."""
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    P = lambda x, y: (s(x), s(y))  # noqa: E731

    # rescuer (behind, left): head, torso leaning in, legs braced
    limb(d, P(24, 25), P(22, 41), s(9), RESCUER)            # torso
    limb(d, P(22, 41), P(17, 53), s(6), RESCUER)            # back leg
    limb(d, P(22, 41), P(27, 53), s(6), RESCUER)            # front leg
    d.ellipse([s(19.5), s(11.5), s(29.5), s(21.5)], fill=RESCUER)   # head

    # victim (front, right): bent forward at the waist
    limb(d, P(38, 40), P(44, 26), s(9), VICTIM)             # torso, leaning forward
    limb(d, P(38, 40), P(34, 53), s(6), VICTIM)             # back leg
    limb(d, P(38, 40), P(43, 53), s(6), VICTIM)             # front leg
    limb(d, P(44, 27), P(50, 34), s(4.5), VICTIM)           # arm hanging forward
    d.ellipse([s(43), s(14), s(53), s(24)], fill=VICTIM)     # head, tipped forward

    # rescuer's arms wrap the victim's stomach; fist just under the ribs (drawn over the victim)
    limb(d, P(25, 28), P(33, 33), s(4.5), RESCUER)          # upper arm
    limb(d, P(33, 33), P(41, 33), s(4.5), RESCUER)          # forearm round the waist
    d.ellipse([s(39), s(30), s(45), s(36)], fill=RESCUER)   # fist

    # thrust marks (inward and upward) and the object coming out
    for i, (x, y) in enumerate(((46, 37), (48.5, 39.5))):
        d.arc([s(x - 3), s(y - 3), s(x + 3), s(y + 3)], start=200, end=320, fill=ACCENT, width=s(1.2))
    d.ellipse([s(54), s(14.5), s(58), s(18.5)], fill=ACCENT)
    limb(d, P(52.5, 19.5), P(54.2, 18.2), s(0.9), ACCENT + (200,))
    return layer


def shadow(layer):
    """Soft drop shadow under the symbol, like the reference set."""
    alpha = layer.split()[3].point(lambda a: int(a * 0.45))
    sh = Image.new("RGBA", layer.size, (10, 25, 45, 0))
    sh.putalpha(alpha)
    sh = sh.filter(ImageFilter.GaussianBlur(s(1.2)))
    out = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    out.paste(sh, (s(0.8), s(1.2)), sh)
    return out


def render():
    base = tile()
    fig = figures()
    # keep the symbol inside the tile
    clip = Image.new("L", (W, W), 0)
    ImageDraw.Draw(clip).rounded_rectangle([s(4), s(4), s(60) - 1, s(60) - 1], radius=s(2), fill=255)
    sym = Image.alpha_composite(shadow(fig), fig)
    sym.putalpha(Image.composite(sym.split()[3], Image.new("L", (W, W), 0), clip))
    big = Image.alpha_composite(base, sym)
    return big.resize((SIZE, SIZE), Image.LANCZOS)


def main(argv):
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    icon = render()
    targets = [
        os.path.join(root, "materials", "vgui", "ttt", "icon_rmh_heimlich.png"),
        os.path.join(root, "materials", "vgui", "ttt", "shop-icon-replacements", "simplified buy menu icons",
                     "weapon_ttt_heimlich.png"),
    ]
    for t in targets:
        icon.save(t, optimize=True)
        print("wrote", os.path.relpath(t, root))
    if len(argv) > 2 and argv[1] == "--preview":
        icon.resize((SIZE * 4, SIZE * 4), Image.NEAREST).save(argv[2])
        print("preview", argv[2])


if __name__ == "__main__":
    main(sys.argv)
