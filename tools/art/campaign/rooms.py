"""Parts for rooms 13 and 15: a cracked bridge, a heap of straw, rope ends."""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, sys


def heap(w=150, h=74, seed=4):
    """A heap of straw for a cart, 150 x 74. Its flat side is the lowest row."""
    s = Image.open('art/extras/straw.png').convert('RGBA'); r = np.random.default_rng(seed); k = 2
    c = Image.new('RGBA', (w * k, h * k)); d = ImageDraw.Draw(c)
    d.polygon([(10 * k, h * k), (24 * k, 38 * k), (52 * k, 22 * k), (92 * k, 20 * k), (126 * k, 36 * k), (140 * k, h * k)], fill=(74, 46, 14, 255))
    n = 95
    for i in range(n):
        t = i / (n - 1); y = 18 + 46 * t; half = 26 + 40 * min(1, (y - 12) / 34) ** .6; x = w / 2 + r.uniform(-half, half) * .95; y += 10 * ((x - w / 2) / 62) ** 2
        q = s.resize((int(66 * k), int(19 * k)), 3).rotate(r.uniform(-34, 34), expand=True, resample=3); g = r.uniform(.80, 1.12) * (1.18 - .35 * t); a = np.asarray(q).astype(float); a[..., :3] = np.clip(a[..., :3] * g, 0, 255); q = Image.fromarray(a.astype(np.uint8)); c.alpha_composite(q, (max(0, min(c.width - q.width, int(x * k - q.width / 2))), max(0, min(c.height - q.height, int(y * k - q.height / 2)))))
    c.resize((w, h), 1).save('art/level_115/straw_heap.png')


def cracked():
    """The planks of the bridge with splits, a broken edge and light between them, 96 x 58."""
    q = Image.open('art/level_115/road.png').convert('RGBA'); k = 6; m = Image.new('L', (96 * k, 58 * k)); d = ImageDraw.Draw(m); hi = m.copy(); e = ImageDraw.Draw(hi)
    lines = [([(14, 0), (18, 9), (12, 17), (19, 26), (15, 36), (20, 57)], 2.6), ([(18, 9), (27, 14), (31, 12)], 1.5), ([(19, 26), (8, 32), (3, 41)], 1.6), ([(52, 0), (47, 8), (53, 16), (45, 27), (51, 38), (46, 57)], 3.2), ([(53, 16), (62, 21)], 1.6), ([(45, 27), (36, 33), (34, 43)], 1.6), ([(80, 0), (84, 11), (76, 20), (83, 31), (78, 57)], 2.6), ([(84, 11), (93, 15)], 1.4), ([(76, 20), (68, 28)], 1.4)]
    for p, w in lines:
        n = len(p) - 1
        for i in range(n):
            u = int(k * w * (1 - .3 * i / n)); d.line([(p[i][0] * k, p[i][1] * k), (p[i + 1][0] * k, p[i + 1][1] * k)], fill=255, width=u); e.line([(p[i][0] * k + u * .8, p[i][1] * k), (p[i + 1][0] * k + u * .8, p[i + 1][1] * k)], fill=150, width=int(k * .8))
    for x, w, y in ((24, 10, 50), (56, 14, 47), (86, 9, 51)): d.polygon([((x - w / 2) * k, 58 * k), (x * k, y * k), ((x + w / 2) * k, 58 * k)], fill=255)
    m = np.asarray(m.resize((96, 58), 1)) / 255.; hi = np.asarray(hi.resize((96, 58), 1)) / 255.; a = np.asarray(q).astype(float); a[..., :3] = a[..., :3] * (1 + .9 * hi * (1 - m))[..., None]; a[..., :3] *= (1 - .96 * m)[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save('art/level_115/road_cracked.png')


if __name__ == '__main__': heap(); cracked()
