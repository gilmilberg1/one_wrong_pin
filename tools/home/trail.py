"""Joins the owner's four paintings of the mine into the one tall picture of the trail.

    python3 tools/home/trail.py            art/trail/part_1.png (lowest) to part_4.png
    godot --headless --path . --import     afterwards

The paintings are references/trail/1-cistern.jpg, 3-works.jpg and 4-lift.jpg and the cave
of level 13 for the Blue Trail. The owner looked them over himself and wants them exactly as
he painted them, wheels, gears and lanterns included: nothing is painted out here. Only the
edges where two of them meet are changed.

Between two places lies rock. The ceiling of the lower one grows into the ground of the
upper one along a broken edge, both sinking into the dark, so no cut shows. The picture is
cut into four parts in the middle of these seams, where it is darkest. The numbers it prints
stand in scripts/trail_map.gd, whose places are pixels of the single paintings.
"""
import os
import sys
import cv2
import numpy as np
from scipy.ndimage import gaussian_filter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "trail")
W, H = 756, 1344
# Rows that the rock goes on above and below a painting, and rows in which two places meet.
MORE = 110
MEET = 170
# Rock above the highest painting, so that its sky can stand below the heading.
ROOF = 250
# Rows of two neighbouring parts that are the same, so that no gap can open between them.
LAP = 2
PAINTINGS = ["trail/1-cistern.jpg", "level_13/cave.jpg", "trail/3-works.jpg", "trail/4-lift.jpg"]


def painting(i):
    im = cv2.imread(os.path.join(ROOT, "references", PAINTINGS[i])).astype(float)
    assert im.shape[:2] == (H, W), PAINTINGS[i]
    return im


def bounce(strip, rows):
    y = np.arange(rows) % (2 * len(strip))
    return strip[np.where(y < len(strip), y, 2 * len(strip) - 1 - y)]


def grown(im, up, down):
    """The rock goes on: mirrored, and soft within a hand's width, or the axis would show."""
    parts = [im]
    if up:
        more = bounce(im[:70], up)
        soft = cv2.GaussianBlur(more, (0, 0), 24, sigmaY=14)
        t = np.clip(np.arange(up) / 80.0, 0, 1)[:, None, None]
        parts.insert(0, (more * (1 - t) + soft * t)[::-1])
    if down:
        more = bounce(im[H - 70:][::-1], down)
        soft = cv2.GaussianBlur(more, (0, 0), 24, sigmaY=14)
        t = np.clip(np.arange(down) / 80.0, 0, 1)[:, None, None]
        parts.append(more * (1 - t) + soft * t)
    return np.vstack(parts)


def crags(rows, seed):
    """Noise from -1 to 1 with flat faces and sharp steps, like broken stone."""
    rng = np.random.default_rng(seed)
    points = rng.uniform([0, 0], [rows, W], (46, 2))
    y, x = np.mgrid[0:rows, 0:W]
    bend = [gaussian_filter(rng.normal(size=(rows, W)), 9) * 160 for _ in range(2)]
    away = np.stack([((y + bend[0] - p[0]) * 1.5) ** 2 + (x + bend[1] - p[1]) ** 2 for p in points])
    level = rng.uniform(-1, 1, len(points))[away.argmin(0)]
    return gaussian_filter(level, 2.2) * 0.75 + gaussian_filter(rng.normal(size=(rows, W)), 5) * 3.0


def main():
    os.makedirs(OUT, exist_ok=True)
    ims = [grown(painting(i), MORE if i < 3 else ROOF, MORE if i > 0 else 0) for i in range(4)]
    # From the top down. tops is the row of the first pixel of every painting itself.
    whole = ims[3]
    tops = {3: ROOF}
    cuts = []
    for i in (2, 1, 0):
        t = np.linspace(0, 1, MEET)[:, None]
        edge = np.clip((t - 0.5 + 0.20 * crags(MEET, 7 + i)) / 0.16 + 0.5, 0, 1)
        edge = (edge * edge * (3 - 2 * edge))[..., None]
        start = len(whole) - MEET
        both = whole[start:] * (1 - edge) + ims[i][:MEET] * edge
        tops[i] = start + MORE
        cuts.append(start + MEET // 2)
        whole = np.vstack([whole[:start], both, ims[i][MEET:]])
    # Deep rock is dark. The light of both places ends before it.
    rows = np.arange(len(whole))[:, None, None]
    for cut in cuts:
        near = np.exp(-(((rows - cut) / 92.0) ** 2))
        grey = whole.mean(2, keepdims=True)
        whole = whole * (1 - near) + (whole * 0.45 + grey * 0.15) * near * 0.82
    # Up there it only has to be dark behind the heading.
    whole[:ROOF] *= np.linspace(0.25, 1.0, ROOF)[:, None, None] ** 1.2
    edges = [0] + cuts + [len(whole)]
    print("const TALL := %d.0" % len(whole))
    print("const TOPS := [%s]" % ", ".join("%d.0" % tops[i] for i in range(4)))
    print("const CUTS := [%s]" % ", ".join("%d.0" % c for c in edges[::-1]))
    for k in range(4):
        part = whole[max(edges[k] - LAP, 0):min(edges[k + 1] + LAP, len(whole))]
        cv2.imwrite(os.path.join(OUT, "part_%d.png" % (4 - k)), part.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    if len(sys.argv) > 1:
        cv2.imwrite(sys.argv[1], whole.clip(0, 255).astype(np.uint8))


main()
