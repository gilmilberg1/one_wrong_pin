"""Cuts the masonry of board 13 into the stones it falls apart into.

Writes scripts/disasters/ruin_map.gd: outlines in board units, over masonry_open.png.
python3 tools/art/clown/ruin.py"""
import os
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")
TOP = 170
alpha = np.array(Image.open(os.path.join(ROOT, "art/level_13/masonry_open.png")).convert("RGBA"))[..., 3]
rng = np.random.default_rng(5)


def lattice(xs, ys, shake=17.0):
    """Quads between lines, inner corners pushed about, so no two stones look alike."""
    node = {}
    for i, x in enumerate(xs):
        for j, y in enumerate(ys):
            free = [0 < i < len(xs) - 1, 0 < j < len(ys) - 1]
            node[i, j] = (x + free[0] * rng.uniform(-shake, shake), y + free[1] * rng.uniform(-shake, shake))
    for j in range(len(ys) - 1):
        for i in range(len(xs) - 1):
            yield [node[i, j], node[i + 1, j], node[i + 1, j + 1], node[i, j + 1]]


def cover(points):
    m = Image.new("L", (alpha.shape[1], alpha.shape[0]))
    ImageDraw.Draw(m).polygon([(x, y - TOP) for x, y in points], fill=1)
    m = np.array(m).astype(bool)
    return (alpha[m] > 90).mean() if m.any() else 0.0


KEYSTONE = [(424, 172), (522, 172), (504, 292), (440, 292)]
stones = []
solid = []
left = list(lattice([88, 180, 264, 345, 432], [172, 262, 350, 440, 530, 612, 690, 775, 858]))
right = list(lattice([514, 600, 680, 765, 846], [172, 262, 350, 440, 530, 612, 690, 775, 858]))
ledge = list(lattice([0, 88], [775, 858])) + list(lattice([846, 941], [775, 858]))
legs = list(lattice([262, 372], [858, 965, 1135], 0)) + list(lattice([552, 640], [858, 965, 1135], 0))
base = list(lattice([0, 86], [1160, 1258, 1350, 1446])) + list(lattice([240, 322], [1160, 1258, 1350, 1446])) + list(lattice([622, 725, 830, 941], [1160, 1258, 1350, 1446]))
for quad in left + right + ledge + legs + base:
    c = cover(quad)
    if c > 0.16:
        # Only whole blocks may lie in the heap. Slivers of an edge would look like sticks.
        if c > 0.86:
            solid.append(len(stones))
        stones.append(quad)
WHOLE = {
    "KEYSTONE": KEYSTONE,
    "PILLAR_LEFT": [(4, 858), (104, 858), (104, 1166), (4, 1166)],
    "PILLAR_RIGHT": [(816, 858), (930, 858), (930, 1166), (816, 1166)],
    # What stays under his boots.
    "STUMP": [(86, 1158), (240, 1158), (238, 1236), (229, 1262), (236, 1330), (214, 1352), (222, 1446), (92, 1446), (99, 1366), (84, 1340), (94, 1262), (82, 1240)],
}


def gd(points):
    return "[%s]" % ", ".join("%d, %d" % (round(x), round(y)) for x, y in points)


with open(os.path.join(ROOT, "scripts/disasters/ruin_map.gd"), "w") as f:
    f.write("class_name RuinMap\nextends RefCounted\n## Outlines of the stones of board 13, x and y in turn. Written by tools/art/clown/ruin.py.\n\n")
    for name, points in WHOLE.items():
        f.write("const %s := %s\n" % (name, gd(points)))
    f.write("const STONES := [\n%s]\n" % "".join("\t%s,\n" % gd(q) for q in stones))
    f.write("## The ones that are whole blocks.\nconst SOLID := %s\n" % solid)
print(len(stones), "stones,", len(solid), "whole")
