#!/usr/bin/env python3
# Mana Bar Shape: Rounded (3.0.9.22, the owner 12-06: "add a real rounded shape for the mana bar, so it has nice
# rounded corners"). Masks laid one on each corner of the bar's parts (ShamanPowerManaBar.lua MB.Shape), their
# edges carried on past them by the game (CLAMP wrap), so a corner keeps its size at any bar width:
#   Mask_BarCorner_<TL|TR|BL|BR>.tga  opaque, but for the outside of a quarter circle in that corner's quarter:
#       laid 2r x 2r on a corner it rounds that corner (radius r) and leaves the rest of the bar as it is
#   Mask_BarHole_<TL|TR|BL|BR>.tga    opaque, but for a quarter disk centered on the opposite corner (radius:
#       the whole picture): laid on a border's corner it cuts the bar's inside out of it, leaving a quarter ring
#   Mask_BarEnd_<L|R>.tga             opaque, but for the outside of both corners on that side, radius Q of the
#       picture: laid as a square on one end of the bar's inside (as wide as it is high) it rounds both corners
#       there. The game takes only three masks on a picture (measured 12-06: the fourth corner stayed square), so
#       the bar's inside takes two of these, one per end; the border's edges and corners take two corner masks each.
# 64 x 64, white, the shape in the alpha (as Mask_Rounded / Mask_Circle).
# Run from the repo root: python3 tools/make_bar_corners.py
import os

import numpy as np
from PIL import Image

OUT = os.path.join("Media", "Textures")
SIZE, SS = 64, 8              # final size, supersampling
Q = 0.35                      # the end masks' corner radius, a part of the bar's inside height (MB.CORNER_Q)


def grid():
    c = (np.arange(SIZE * SS) + 0.5) / (SIZE * SS)   # pixel centers, 0..1
    return np.meshgrid(c, c)                           # x to the right, y down (row 0 is the top)


def corner():
    x, y = grid()
    out = (x < 0.5) & (y < 0.5) & (np.hypot(x - 0.5, y - 0.5) > 0.5)
    return np.where(out, 0.0, 1.0)


def hole():
    x, y = grid()
    return np.where(np.hypot(x - 1.0, y - 1.0) < 1.0, 0.0, 1.0)


def end_left():
    x, y = grid()
    top = (x < Q) & (y < Q) & (np.hypot(x - Q, y - Q) > Q)
    bottom = (x < Q) & (y > 1 - Q) & (np.hypot(x - Q, y - (1 - Q)) > Q)
    return np.where(top | bottom, 0.0, 1.0)


def save(alpha, name):
    n = SIZE * SS
    img = np.zeros((n, n, 4), dtype=np.uint8)
    img[..., 0:3] = 255
    img[..., 3] = np.round(np.clip(alpha, 0, 1) * 255).astype(np.uint8)
    im = Image.fromarray(img, "RGBA").resize((SIZE, SIZE), Image.BOX)   # (the box average: smooth edges, no ringing)
    path = os.path.join(OUT, name + ".tga")
    im.save(path)
    return path


# drawn for the top left corner; the others are its mirror images
FLIP = {"TL": (False, False), "TR": (True, False), "BL": (False, True), "BR": (True, True)}

if __name__ == "__main__":
    for kind, make in (("Corner", corner), ("Hole", hole)):
        a = make()
        for c, (fx, fy) in FLIP.items():
            b = a[:, ::-1] if fx else a
            b = b[::-1, :] if fy else b
            print(save(b, "Mask_Bar%s_%s" % (kind, c)))
    a = end_left()
    print(save(a, "Mask_BarEnd_L"))
    print(save(a[:, ::-1], "Mask_BarEnd_R"))
