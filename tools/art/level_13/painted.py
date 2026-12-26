"""Art of the collapse in room 13, from the three pictures the owner painted for it
(references/level_13) and from the walls of the room itself.

cave.png          the cave behind the building, continued above and below for tall phones
masonry_ruin.png  the walls with broken edges where the room comes apart
hall.png          the back wall as a ruin, with whole bricks along its edge
slab.png          the crocodile's floor with a broken end and a second row of stones
miner_*.png, crocodile_*.png   the poses, off the magenta, in the light of the room
scripts/disasters/pose_map.gd  where feet, crown and fist are in every pose

python3 tools/art/level_13/painted.py [cave] [walls] [poses]"""
import os, sys
import cv2, numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, gaussian_filter1d
from pymatting import estimate_foreground_ml

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = f"{ROOT}/art/cave_13"
ABOVE, BELOW = 230, 270
os.makedirs(OUT, exist_ok=True)


def read(path):
    return cv2.imread(f"{ROOT}/{path}", cv2.IMREAD_UNCHANGED).astype(np.float64)


def save(name, c, a=None):
    o = np.clip(c, 0, 255) if a is None else np.dstack([np.clip(c, 0, 255), np.clip(a, 0, 1) * 255])
    cv2.imwrite(f"{OUT}/{name}.png", np.round(o).astype(np.uint8))
    print(name, o.shape[1], o.shape[0])


# --- The cave ------------------------------------------------------------------

def bounce(strip, rows):
    n = len(strip); y = np.arange(rows) % (2 * n)
    return strip[np.where(y < n, y, 2 * n - 1 - y)]


def cave():
    im = read("references/level_13/cave.jpg")[..., :3]
    # The rock goes on into the dark above, water and stones below.
    k = np.linspace(0.28, 1, ABOVE)[:, None, None] ** 1.3
    top = bounce(im[:70], ABOVE)[::-1]
    soft = cv2.GaussianBlur(top, (0, 0), 46, sigmaY=20)
    # Mirrored rock shows its axis, so it loses its shape within a hand's width.
    fade = np.clip(np.linspace(ABOVE / 75.0, 0, ABOVE), 0, 1)[:, None, None]
    top = (soft * fade + top * (1 - fade)) * k
    low = bounce(im[1236:][::-1], BELOW)
    soft = cv2.GaussianBlur(low, (0, 0), 24, sigmaY=16)
    fade = np.clip(np.linspace(0, BELOW / 70.0, BELOW), 0, 1)[:, None, None]
    low = (low * (1 - fade) + soft * fade) * np.clip(np.linspace(1, 1 - BELOW / 170.0, BELOW), .26, 1)[:, None, None]
    # Open water, marked in the alpha channel for the shader, half everywhere else.
    water = np.zeros((1344, 756), np.uint8)
    cv2.fillPoly(water, [np.array([(372, 945), (440, 930), (516, 942), (600, 962), (630, 1005), (756, 1012), (756, 1090), (640, 1150), (545, 1200), (530, 1290), (470, 1344), (250, 1344), (190, 1240), (90, 1160), (0, 1150), (0, 1020), (150, 1010), (240, 975)])], 255)
    for x, y, rx, ry in ((265, 1040, 62, 30), (148, 1110, 66, 42), (232, 1134, 44, 22), (532, 1092, 128, 62), (570, 992, 38, 14), (218, 1232, 44, 16), (510, 1231, 26, 12)):
        cv2.ellipse(water, (x, y), (rx, ry), 0, 0, 360, 0, -1)
    water = cv2.GaussianBlur(water / 255.0, (0, 0), 7)
    save("cave", np.vstack([top, im, low]), .5 + .5 * np.vstack([np.zeros((ABOVE, 756)), water, np.zeros((BELOW, 756))]))


# --- Broken walls ---------------------------------------------------------------

rng = np.random.default_rng(13)


def jag(points, step=6.0, amp=3.2):
    """A break along a polyline: small steps to both sides, as stone breaks."""
    out = []
    for (x0, y0), (x1, y1) in zip(points[:-1], points[1:]):
        long = np.hypot(x1 - x0, y1 - y0); n = max(int(long / step), 1)
        off = rng.normal(size=n + 1); off = gaussian_filter1d(off, 0.7) * amp * 1.5; off[0] = 0
        t = np.clip(np.linspace(0, 1, n + 1) + np.r_[0, rng.uniform(-.3, .3, n)] / n, 0, 1)
        for a, o in zip(t[:-1], off[:-1]):
            out.append((x0 + (x1 - x0) * a - (y1 - y0) / long * o, y0 + (y1 - y0) * a + (x1 - x0) / long * o))
    return out + [points[-1]]


def mask(points, shape):
    m = np.zeros(shape, np.uint8)
    cv2.fillPoly(m, [np.round(np.array(points) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
    return m / 255.0


GRAIN = None


def broken(c, a, keep, tone=(112, 100, 98), deep=9.0):
    """Cut a picture down to keep and give the new edge the face of broken stone."""
    global GRAIN
    if GRAIN is None or GRAIN.shape != a.shape:
        g = rng.normal(size=a.shape); GRAIN = gaussian_filter(g, 3.0) * 6.0 + gaussian_filter(g, 7.0) * 14.0
    new = a * keep
    gone = (a > .5) & (keep < .5)
    away = distance_transform_edt(~gone)
    gy, gx = np.gradient(gaussian_filter(keep, 2.5))
    size = np.maximum(np.hypot(gx, gy), 1e-4)
    # Light from the hole in the roof, up and to the right.
    lit = np.clip((-gy * -.85 + gx * -.5) / size, -1, 1)
    width = deep * (1.0 + .30 * np.clip(GRAIN, -1.5, 1.5))
    face = np.clip((width - away) / 3.0, 0, 1) * (new > 0)
    stone = np.array(tone) * (0.72 + .42 * lit + .10 * GRAIN)[..., None] * .55 + c * (.62 + .45 * lit)[..., None] * .55
    c = c * (1 - face[..., None] * .88) + stone * face[..., None] * .88
    seam = np.exp(-((away - width) / 1.5) ** 2) * (new > 0) * (away < 30)
    edge = np.clip(1.9 - away, 0, 1)
    return c * (1 - .30 * seam - .7 * edge)[..., None], new


def walls():
    wall = read("art/level_13/masonry_open.png"); TOP = 170
    h, w = wall.shape[:2]; a = wall[..., 3] / 255.0; c = wall[..., :3]
    at = lambda pts: [(x, y - TOP) for x, y in pts]
    keep = np.ones((h, w))
    # The funnel's feet used to fade into the dark. Now they end where they broke.
    for x0, x1, y in ((318, 372, 1046), (556, 612, 1022)):
        line = jag([(x0, y), ((x0 + x1) / 2, y + 16), (x1, y - 6)], 6, 4)
        keep *= 1 - mask(at(line + [(x1, 1150), (x0, 1150)]), (h, w))
    # The left ledge parts along its joints. The end with the lit corner stays.
    cut = [(96, 1140), (95, 1176), (94, 1207), (84, 1214), (83, 1276), (128, 1290), (133, 1340), (128, 1376), (150, 1396), (147, 1450)]
    line = jag(cut, 13, 4.0)
    gap = np.zeros((h, w), np.uint8)
    cv2.polylines(gap, [np.round(np.array(at(line)) * 16).astype(np.int32)], False, 255, 6, cv2.LINE_AA, 4)
    keep *= 1 - gap / 255.0
    c, a = broken(c, a, keep, (92, 84, 84), 7.0)
    a[:1140 - TOP] = np.where(keep[:1140 - TOP] < 1, a[:1140 - TOP], wall[:1140 - TOP, :, 3] / 255.0)
    save("masonry_ruin", c, a)

    # The back wall, lit, with a stair of bricks for an edge.
    back = read("art/level_13/chamber_wall.png")[862 - 270:1184 - 270, 50:885]
    h, w = back.shape[:2]; c = np.clip(back[..., :3] * 2.7 + np.array([16, 10, 8]), 0, 255); a = np.ones((h, w))
    c = np.where((back[..., 3] > 200)[..., None], c, cv2.inpaint(np.clip(c, 0, 255).astype(np.uint8), (back[..., 3] <= 200).astype(np.uint8), 5, cv2.INPAINT_TELEA))
    # Its joints are hardly there. Draw them after its own pattern, one row is 29 units.
    row, brick = 29, 62
    yy, xx = np.mgrid[0:h, 0:w]
    n = yy // row; shift = (n % 2) * brick // 2 + (n * 17) % 13
    dx = np.minimum((xx + shift) % brick, brick - (xx + shift) % brick); dy = np.minimum(yy % row, row - yy % row)
    ident = n * 97 + (xx + shift) // brick
    tones = np.random.default_rng(3).uniform(.80, 1.20, int(ident.max()) + 1)[ident]
    g = np.random.default_rng(5).normal(size=(h, w)); g = gaussian_filter(g, 1.2) * 2.4 + gaussian_filter(g, 5) * 7
    wob = gaussian_filter(np.random.default_rng(6).normal(size=(h, w)), 4) * 9
    near = np.minimum(dx, dy) + wob
    c = c * .35 + np.array([92, 78, 72]) * .65
    c = c * (tones * (1 + .13 * g))[..., None]
    c *= (.52 + .48 * np.clip((near - .6) / 2.4, 0, 1))[..., None]
    top_light = np.clip(1 - np.abs((yy % row) - 4) / 3.0, 0, 1) * (near > 2)
    c *= (1 + .22 * top_light)[..., None]
    # Old damp, soot from the lava in the middle, light that falls in from the right.
    damp = gaussian_filter(np.random.default_rng(9).normal(size=(h, w)), (34, 16)); damp /= damp.std()
    c *= (.86 + .13 * np.clip(damp, -1.6, 1.6) + .20 * (xx / w - .5) - .26 * (yy / h) ** 1.6)[..., None]
    green = np.clip(damp - .9, 0, 1) * np.clip(yy / h * 1.6 - .5, 0, 1)
    c = c * (1 - .45 * green[..., None]) + np.array([40, 78, 66]) * .45 * green[..., None]
    c *= (1 - .38 * np.exp(-((xx - 410) / 120.0) ** 2 - ((yy - 150) / 120.0) ** 2))[..., None]
    # Which bricks are left: whole rows below, steps above and to the right.
    r = np.random.default_rng(8); keep = np.zeros((h, w))
    for i in range(h // row + 1):
        s = (i % 2) * brick // 2 + (i * 17) % 13
        for j in range(-1, w // brick + 2):
            x0, x1 = j * brick - s, (j + 1) * brick - s; mid = (x0 + x1) / 2
            miss = i == 0 and r.random() < .62 or i == 1 and r.random() < .22 and i > 0 and mid > 200 or mid > w - 40 - [46, 80, 30, 60, 10, 40, 0, 0, 0, 0, 0, 0][min(i, 11)]
            if not miss: keep[i * row:(i + 1) * row, max(x0, 0):max(x1, 0)] = 1
    for i in (0,):       # no brick floats on air
        for x in range(w):
            if keep[row + 2:2 * row - 2, x].mean() < .5: keep[:row, x] = 0
    keep = np.clip((gaussian_filter(keep, 2.2) + wob * .018 - .5) * 3.2 + .5, 0, 1)
    c, a = broken(c, a, keep, (104, 92, 86), 6.0)
    save("hall", c, a)

    # The floor of the den, one row of stones deeper and broken off at the end.
    floor = read("art/level_13/trench_floor.png"); h, w = floor.shape[:2]
    c = np.vstack([floor[..., :3], floor[36:82, ::-1, :3] * .72]); a = np.vstack([floor[..., 3], floor[36:82, ::-1, 3]]) / 255.0
    c[80:86] = c[80:86] * .5
    H = c.shape[0]; a[80:86] = 1
    line = jag([(376, -4), (366, 14), (392, 34), (384, 60), (352, 84), (344, 106), (356, H + 4)], 7, 3.4)
    keep = mask([(-5, -5)] + line + [(-5, H + 5)], (H, w))
    c, a = broken(c, a, keep, (104, 100, 104), 9.0)
    save("slab", c, a)


# --- Poses ----------------------------------------------------------------------

MINER = ["whistle", "blown", "shock", "proud", "blank", "nervous"]
CROC = ["cross_eyed", "breathe", "sneeze", "startled", "smug", "laugh"]


def keyed(path, key_red):
    im = read(path)[..., :3]
    key = np.median(np.vstack([im[:14].reshape(-1, 3), im[-14:].reshape(-1, 3)]), 0)
    # How much of a pixel is background: along the way from the key colour to anything.
    # The outlines are dark, so the red channel falls quickly there.
    far = np.sqrt(((im - key) ** 2).sum(2))
    b, g, r = [im[..., i] for i in range(3)]
    if key_red:
        pink = np.clip((r - np.maximum(g, 0)) / (key[2] - key[1]), 0, 1) * np.clip((b - g) / (key[0] - key[1]), 0, 1) ** .5
    else:
        pink = np.clip((np.minimum(r, b) - g) / (min(key[0], key[2]) - key[1]), 0, 1)
    a = 1 - pink
    a = np.where(far < 46, 0, a)
    solid = cv2.erode((a > .80).astype(np.uint8), np.ones((3, 3), np.uint8), iterations=1)
    inside = distance_transform_edt(solid) > 1.0
    # Inside the outline everything is opaque, red scarf and pink tongue too.
    body = cv2.morphologyEx((a > .5).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    outer = cv2.erode(body, np.ones((3, 3), np.uint8), iterations=2) > 0
    a = np.where(outer | inside, 1, np.clip((a - .18) / .70, 0, 1))
    f = estimate_foreground_ml(im[..., ::-1] / 255.0, a)[..., ::-1] * 255
    # Whatever is still pinker than an outline can be, near the edge, goes to its grey.
    rim = distance_transform_edt(a > .5) < 3.5
    v = f.min(2); spill = (np.minimum(f[..., 2], f[..., 0]) - f[..., 1]).clip(0)
    f = np.where((rim & (spill > 6))[..., None], np.minimum(f, (f[..., 1] + 8)[..., None]), f)
    dark = np.where((a < .97)[..., None], np.minimum(f, 60), f)
    return dark, a


def poses():
    lines = ["class_name PoseMap", "extends RefCounted", "## Points of the painted poses in pixels of their pictures: feet on the ground, crown under a", "## helmet with its turn, fist. Written by tools/art/level_13/painted.py.", "", "const FEET := {"]
    feet = {}
    for sheet, names, grid, key_red, size in (("miner-sheet", MINER, (3, 2), True, 1.5), ("crocodile-sheet", CROC, (2, 3), False, 1.6)):
        c, a = keyed(f"references/level_13/{sheet}.jpg", key_red)
        who = sheet.split("-")[0]; H, W = a.shape; cw, ch = W / grid[0], H / grid[1]
        n, lab, st, mid = cv2.connectedComponentsWithStats((a > .4).astype(np.uint8))
        for i, name in enumerate(names):
            cx, cy = i % grid[0], i // grid[0]
            js = [j for j in range(1, n) if st[j][4] > 60 and int(mid[j][0] // cw) == cx and int(mid[j][1] // ch) == cy]
            k = cv2.dilate(np.isin(lab, js).astype(np.uint8), np.ones((5, 5), np.uint8)); ys, xs = np.where(k)
            x0, x1, y0, y1 = xs.min() - 2, xs.max() + 3, ys.min() - 2, ys.max() + 3
            x0, y0 = max(x0, 0), max(y0, 0)
            p = np.dstack([c * a[..., None], a])[y0:y1, x0:x1] * k[y0:y1, x0:x1, None]
            p = cv2.resize(p, None, fx=size, fy=size, interpolation=cv2.INTER_CUBIC)
            al = np.clip(p[..., 3], 0, 1); col = p[..., :3] / np.maximum(al, .02)[..., None]
            soft = cv2.GaussianBlur(col, (0, 0), 1.6); col = col + (col - soft) * .55
            col = grade(col, al, who)
            save(f"{who}_{name}", col, al)
            low = np.where(al[-int(.12 * al.shape[0]):].max(0) > .5)[0]
            feet[f"{who}_{name}"] = ((low.min() + low.max()) / 2, al.shape[0] - 6 * size / 1.5, x0, y0, size)
    for key, v in feet.items(): lines.append('\t"%s": Vector2(%.1f, %.1f),' % (key, v[0], v[1]))
    lines.append("}")
    with open(f"{ROOT}/scripts/disasters/pose_map.gd", "w") as f: f.write("\n".join(lines) + "\n")
    for key, v in feet.items(): print(key, [round(float(x), 1) for x in v])


def grade(c, a, who):
    """The even light of the sheet becomes the light of this cave: deeper shadows, a soft
    fall of light from above, less paint-box green."""
    h, w = a.shape; v = c @ np.array([.114, .587, .299]); y = np.linspace(0, 1, h)[:, None]
    c = v[..., None] + (c - v[..., None]) * (.90 if who == "miner" else .86)
    k = (np.clip(c, 0, 255) / 255.0) ** 1.22 * 255 * 1.03
    # Rounder: darker towards the lower left of every figure's outline.
    d = gaussian_filter(np.pad(a, 60), 26)[60:-60, 60:-60]
    gy, gx = np.gradient(gaussian_filter(np.pad(a, 60), 12)[60:-60, 60:-60])
    shade = np.clip((gx * .55 - gy * -.8) * 26, -1, 1)
    k *= (1 - .20 * np.clip(shade, 0, 1) - .10 * y)[..., None]
    k *= (0.86 + .14 * np.clip(d * 1.15, 0, 1))[..., None]
    return np.clip(k * np.array([1.02, .98, .97]), 0, 255)


for part in sys.argv[1:] or ["cave", "walls", "poses"]:
    {"cave": cave, "walls": walls, "poses": poses}[part]()
