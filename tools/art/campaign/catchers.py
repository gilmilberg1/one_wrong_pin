"""Small brass, cloth, wicker and stone pieces that the expeditions hang on the
boards: what catches the amber, what the fox travels in, and the homes of both.
Run with names, or without for all. Writes to art/extras/."""
from keepsakes import *
from fox import strokes, patch
from mason import *

OUTX = 'art/extras/'
BRASS = ((10, 40, 88), (36, 146, 226), (176, 238, 255))
IRON = ((16, 14, 14), (84, 82, 84), (196, 196, 204))
CLOTH = ((26, 40, 66), (92, 138, 186), (200, 228, 246))


def ship(name, c, a, w, h, line=3): c, a = rim(c, a, line, 8.); save(OUTX + name + '.png', *down(c, a, w, h))


def bent(pts, width, w, h, k=4):
    """A bent metal strip: alpha and light. width is one number or one per point."""
    p = np.array(pts, float); wd = np.full(len(p), float(width)) if np.isscalar(width) else np.array(width, float); X, Y, _ = field(w, h, k); best = np.full(X.shape, 1e9); side = np.zeros(X.shape)
    for i in range(len(p) - 1):
        d = p[i + 1] - p[i]; n = max(d @ d, 1e-6); t = np.clip(((X - p[i][0]) * d[0] + (Y - p[i][1]) * d[1]) / n, 0, 1); qx, qy = X - p[i][0] - t * d[0], Y - p[i][1] - t * d[1]; r = np.hypot(qx, qy) / (wd[i] + (wd[i + 1] - wd[i]) * t); s = r < best; best = np.where(s, r, best); side = np.where(s, (qx * .5 + qy * .85) / wd[i], side)
    return np.clip((1 - best) * wd.mean() * k, 0, 1), np.clip(.62 - .55 * side + .30 * np.exp(-((side + .45) / .22) ** 2), .05, 1.1)


def arc_pts(cx, cy, rx, ry, a0, a1, n=24): t = np.radians(np.linspace(a0, a1, n)); return [(cx + rx * np.cos(q), cy + ry * np.sin(q)) for q in t]


def lay(c, a, pc, pa): return mix(c * (1 - .4 * np.clip(cv2.GaussianBlur(pa, (0, 0), 6), 0, 1) * (1 - pa))[..., None], pc, pa), np.maximum(a, pa)


def canvas(w, h, k=4): return np.zeros((h * k, w * k, 3)), np.zeros((h * k, w * k))


def claw():
    """Wall bracket with a small dish for the amber, 56 x 46. The stone stands at (28, 14)."""
    w, h = 56, 46; c, a = canvas(w, h); X, Y, k = field(w, h); m, l = bent([(28, 42), (28, 30), (28, 20)], 3.4, w, h); c, a = lay(c, a, tint(l, *BRASS), m)
    m, l = bent(arc_pts(28, 10, 20, 11, 12, 168), [2.4] * 24, w, h); dish = np.clip((1 - ((X - 28) / 20) ** 2 - ((Y - 10) / 11) ** 2) * 10, 0, 1) * (Y > 10); c, a = lay(c, a, tint(.30 + .5 * (1 - (Y - 10) / 12) - .1 * (X - 28) / 20, *BRASS), dish); c, a = lay(c, a, tint(l, *BRASS), m); m, l = bent([(9, 10), (47, 10)], 2.2, w, h); c, a = lay(c, a, tint(l + .1, *BRASS), m)
    r = np.hypot(X - 28, Y - 38); m = np.clip((7 - r) * k, 0, 1); c, a = lay(c, a, tint(.75 - .05 * (Y - 38) - .03 * (X - 28), *BRASS), m); ship('claw', c, a, w, h)


def bag():
    """An open leather bag on a brass hoop, 88 x 92, the hoop's ears at row 12."""
    w, h = 88, 92; X, Y, k = field(w, h); c, a = canvas(w, h); n = fbm(h * k, w * k, 7 * k // 4 * 2, 5, 3); half = np.interp(Y, [12, 24, 48, 72, 84, 88], [30, 30, 36, 34, 22, 6]) + 1.2 * np.sin(Y / 6.); x = X - 44; m = np.clip((half - np.abs(x)) * k, 0, 1) * np.clip((Y - 12) * k, 0, 1) * (Y < 88); u = x / np.maximum(half, 1); z = np.sqrt(np.clip(1 - u ** 2, 0, 1)); fold = sum(np.exp(-((u - q - .1 * np.sin(Y / 11 + q * 9)) / .06) ** 2) for q in (-.55, -.12, .30, .66)) * np.clip(1 - (Y - 14) / 58, 0, 1)
    l = .22 + .52 * z - .16 * u - .0022 * (Y - 40) + .03 * n - .16 * fold; c, a = lay(c, a, tint(l, (16, 26, 54), (52, 88, 152), (128, 176, 226)), m); seam = np.clip(1 - np.abs(np.abs(u) - .80) / .04, 0, 1) * (np.mod(Y, 5) < 3) * m; c = c * (1 - .45 * seam)[..., None]
    inside = np.clip((1 - (x / 30.) ** 2 - ((Y - 13) / 8.) ** 2) * 12, 0, 1); c = mix(c, tint(.10 + .2 * (Y - 5) / 16, (8, 12, 24), (40, 66, 112), (90, 130, 180)), inside); a = np.maximum(a, inside)
    m, l = bent(arc_pts(44, 13, 31, 9, 0, 360, 48), 2.6, w, h); c, a = lay(c, a, tint(l, *BRASS), m)
    for q in (11, 77): r = np.hypot(X - q, Y - 12); m = np.clip((2. - np.abs(r - 5)) * k, 0, 1); c, a = lay(c, a, tint(.7 - .06 * (Y - 12), *BRASS), m)
    ship('bag', c, a, w, h)


def hook():
    """An iron hook on a short arm, 40 x 56, bolted at (8, 48)."""
    w, h = 40, 56; c, a = canvas(w, h); X, Y, k = field(w, h); m, l = bent([(8, 48), (12, 30)] + arc_pts(24, 18, 11, 12, 200, 370, 20), 3.2, w, h); c, a = lay(c, a, tint(l, *IRON), m); m = np.clip((6.4 - np.hypot(X - 8, Y - 48)) * k, 0, 1); c, a = lay(c, a, tint(.75 - .05 * (Y - 48) - .04 * (X - 8), *BRASS), m); ship('hook', c, a, w, h)


def trough():
    """A short brass chute seen from the side, 132 x 40, hinged at (12, 16)."""
    w, h = 132, 40; c, a = canvas(w, h); X, Y, k = field(w, h); m = poly([(6, 10), (126, 10), (120, 28), (14, 28)], w, h, k, .5); g = tint(.62 - .035 * (Y - 14) + .12 * np.exp(-((Y - 13) / 1.6) ** 2) + .04 * fbm(h * k, w * k, 9, 4, 3), *BRASS); c, a = lay(c, a, g * .86, m); top = poly([(6, 6), (128, 6), (126, 13), (8, 13)], w, h, k, .4); c, a = lay(c, a, tint(.8 - .06 * (Y - 6), *BRASS), top); inner = poly([(12, 8), (122, 8), (121, 11), (13, 11)], w, h, k, .3); c = mix(c, np.array([20, 40, 60.]) * np.ones(c.shape), inner * .8)
    for x in (36, 70, 104): m = np.clip((2.2 - np.hypot(X - x, Y - 21)) * k, 0, 1); c = mix(c, tint(.95 - .1 * (Y - 21), *BRASS), m)
    m = np.clip((8 - np.hypot(X - 12, Y - 18)) * k, 0, 1); c, a = lay(c, a, tint(.72 - .05 * (Y - 18) - .04 * (X - 12), *BRASS), m); ship('trough', c, a, w, h)


def wheel():
    """A small water wheel with eight wooden paddles, 112 x 112."""
    w = h = 112; c, a = canvas(w, h); X, Y, k = field(w, h); x, y = X - 56, Y - 56; R, T = np.hypot(x, y), np.arctan2(y, x); g = cv2.resize(grain(300, 60, 8, (56, 92, 140)), (w * k, h * k), interpolation=cv2.INTER_CUBIC)
    for i in range(9): t = i * 2 * np.pi / 9 + .2; u, v = x * np.cos(t) + y * np.sin(t), -x * np.sin(t) + y * np.cos(t); m = np.clip((4.2 - np.abs(v)) * k, 0, 1) * (u > 34) * (u < 53); c, a = lay(c, a, g * (1.1 - .10 * v)[..., None], m); m = np.clip((2.2 - np.abs(v)) * k, 0, 1) * (u > 8) * (u < 38); c, a = lay(c, a, tint(.5 - .1 * v, *IRON), m)
    ring = np.clip((4.4 - np.abs(R - 37)) * k, 0, 1); c, a = lay(c, a, tint(.60 - .07 * (R - 37) - y / 170 - x / 300, *BRASS), ring); hub = np.clip((11 - R) * k, 0, 1); c, a = lay(c, a, tint(.78 - y / 26 - x / 40, *BRASS), hub); c = mix(c, c * .25, np.clip((3.4 - R) * k, 0, 1)); ship('wheel', c, a, w, h)


def sling():
    """An open cloth sling, 128 x 74. Ropes tie on at (10, 8) and (118, 8), a passenger sits at row 40."""
    w, h = 128, 74; c, a = canvas(w, h); X, Y, k = field(w, h); x = X - 64; low = 12 + 48 * np.sqrt(np.clip(1 - (x / 56.) ** 2, 0, 1)); up = 9 + 24 * np.clip(1 - (x / 54.) ** 2, 0, 1); m = np.clip((low - Y) * k * .7, 0, 1) * np.clip((Y - up) * k * .7, 0, 1) * (np.abs(x) < 56); s = strokes(h * k, w * k, .1, 5); l = .72 - .012 * (Y - 30) + .05 * s - .20 * np.exp(-((Y - low) / 7) ** 2) - x / 420 + .10 * np.sin((x + .4 * Y) / 6.5) * np.clip(np.abs(x) / 50, 0, 1); c, a = lay(c, a, tint(l, (40, 34, 80), (74, 74, 178), (150, 170, 238)), m)
    hem = np.clip((2.6 - np.abs(Y - up - 2)) * k, 0, 1) * (np.abs(x) < 56); c, a = lay(c, a, tint(.8 - .1 * (Y - up - 2), *CLOTH), hem); m2, l2 = bent([(64 + q, 9 + 24 * max(0, 1 - (q / 54.) ** 2) + 27 * max(0, 1 - (q / 54.) ** 2) ** .5) for q in range(-52, 53, 4)], 1.2, w, h); c = mix(c, tint(l2 * .9, *CLOTH), m2 * (np.mod(X, 7) < 4.4) * m)
    for q in (10, 118): m = np.clip((2.6 - np.abs(np.hypot(X - q, Y - 9) - 6)) * k, 0, 1); c, a = lay(c, a, tint(.72 - .06 * (Y - 9), *BRASS), m)
    ship('sling', c, a, w, h)


def basket():
    """A wicker basket, 96 x 74. Ropes tie on at (12, 14) and (84, 14), the front rim is at row 22."""
    w, h = 96, 74; c, a = canvas(w, h); X, Y, k = field(w, h); x = X - 48; half = np.interp(Y, [18, 44, 68], [38, 36, 28]); u = np.clip(x / half, -1, 1); m = np.clip((half - np.abs(x)) * k, 0, 1) * np.clip((Y - 18) * k, 0, 1) * np.clip((68 + 3 * np.sqrt(1 - u ** 2) - Y) * k, 0, 1); t = np.arcsin(u) / np.pi * 2; row = np.floor((Y - 18) / 5.2); over = np.sin(t * 13 * np.pi / 2 + row * np.pi); e = np.mod(Y - 18, 5.2) / 5.2; l = .50 + .20 * over - .34 * np.abs(e - .45) - .22 * u + .14 * np.sqrt(1 - u ** 2) - (Y - 30) / 260; c, a = lay(c, a, tint(l, (20, 38, 66), (64, 118, 176), (156, 208, 240)), m)
    back = np.clip((1 - (x / 39.) ** 2 - ((Y - 17) / 8.) ** 2) * 14, 0, 1); c = mix(c, tint(.12 + (Y - 9) / 70, (10, 18, 32), (40, 74, 112), (90, 140, 180)), back * (Y < 22)); a = np.maximum(a, back * (Y < 22))
    m, l = bent(arc_pts(48, 18, 40, 8, 0, 360, 48), 3., w, h); tw = .10 * np.sin(np.arctan2((Y - 18) * 5, x) * 22); c, a = lay(c, a, tint(l + tw, (24, 46, 78), (70, 130, 188), (170, 218, 246)), m)
    for q in (12, 84): m = np.clip((2. - np.abs(np.hypot(X - q, Y - 13) - 5)) * k, 0, 1); c, a = lay(c, a, tint(.72 - .06 * (Y - 13), *BRASS), m)
    ship('basket', c, a, w, h)


def parcel():
    """A small parcel of provisions tied with cord, 58 x 52."""
    w, h = 58, 52; c, a = canvas(w, h); X, Y, k = field(w, h); x = X - 29; half = np.interp(Y, [4, 9, 14, 20, 34, 46, 50], [11, 9, 5, 15, 24, 21, 6]); half = cv2.GaussianBlur(half, (0, 0), 5); m = np.clip((half - np.abs(x)) * k, 0, 1) * (Y > 4) * (Y < 50); u = x / np.maximum(half, 1); l = .26 + .50 * np.sqrt(np.clip(1 - u ** 2, 0, 1)) - .16 * u - (Y - 26) / 190 + .03 * strokes(h * k, w * k, 1.2, 7); c, a = lay(c, a, tint(l, *CLOTH), m); m, l = bent(arc_pts(29, 14, 7, 2.4, 0, 180, 14), 2., w, h); c, a = lay(c, a, tint(l, (20, 30, 90), (50, 60, 190), (120, 140, 240)), m); ship('parcel', c, a, w, h)


def awning():
    """A soft landing of striped cloth between two brass arms, 156 x 60. Its back edge is on the right, paws stand at row 22."""
    w, h = 156, 60; c, a = canvas(w, h); X, Y, k = field(w, h); sag = 9 * np.sin(np.clip((X - 8) / 140, 0, 1) * np.pi); top = 12 + sag; low = 30 + sag * 1.2 + 3.5 * np.abs(np.sin((X - 8) / 140 * np.pi * 7)); m = np.clip((X - 8) * k, 0, 1) * np.clip((148 - X) * k, 0, 1) * np.clip((Y - top) * k, 0, 1) * np.clip((low - Y) * k, 0, 1); band = np.mod((X - 8) / 20, 2) < 1; l = .70 - (Y - top) / 60 + .04 * strokes(h * k, w * k, 1.4, 9) - .22 * np.exp(-((Y - low) / 3) ** 2); q = np.where(band[..., None], tint(l, (40, 34, 80), (74, 74, 178), (150, 170, 238)), tint(l, *CLOTH)); c, a = lay(c, a, q, m); lip = np.clip((2. - np.abs(Y - top - 17 + 0 * X)) * k, 0, 1) * m; c = c * (1 - .28 * lip)[..., None]
    m, l = bent([(8 + q, 12 + 9 * np.sin(q / 140 * np.pi)) for q in range(0, 141, 7)], 2.6, w, h); c, a = lay(c, a, tint(l, *BRASS), m); m, l = bent([(148, 4), (148, 52)], 3.4, w, h); c, a = lay(c, a, tint(l, *IRON), m); m, l = bent([(148, 50), (96, 24)], 2.4, w, h); c, a = lay(c, a, tint(l, *BRASS), m * (Y > 38)); m = np.clip((5 - np.hypot(X - 8, Y - 12)) * k, 0, 1); c, a = lay(c, a, tint(.8 - .07 * (Y - 12), *BRASS), m); ship('awning', c, a, w, h)


def straw():
    """A handful of dry straw, 96 x 26."""
    w, h = 96, 26; c, a = canvas(w, h); r = np.random.default_rng(3)
    for i in range(70): x, y, t, n = r.uniform(12, 84), r.uniform(12, 23), r.uniform(-.5, .5), r.uniform(9, 22); m, l = bent([(x - n / 2 * np.cos(t), y - n / 2 * np.sin(t)), (x + n / 2 * np.cos(t), y + n / 2 * np.sin(t))], .85, w, h); c, a = lay(c, a, tint(l * r.uniform(.6, 1.05), (20, 50, 84), (70, 150, 200), (160, 224, 248)), m)
    ship('straw', c, a, w, h, 2)


def burrow(name='burrow', light=((8, 18, 40), (50, 120, 220), (170, 226, 255)), w=110, h=104, seed=6):
    """A den in the wall: rough stones around an opening with light inside. Its floor is the lowest row."""
    k = 4; c, a = canvas(w, h, k); X, Y, _ = field(w, h, k); cx = w / 2.; ry = h - 22.; rx = cx - 20; r = np.random.default_rng(seed); stone = cv2.resize(ref(17)[1123:1198, 54:136] * 1.0, (w * k, h * k), interpolation=cv2.INTER_CUBIC)
    n = 9
    for i in range(n):
        t0, t1 = np.pi + np.pi * i / n + .03, np.pi + np.pi * (i + 1) / n - .03; o = 1 + r.uniform(0, .10); pts = [(cx + rx * np.cos(t), h - 2 + ry * np.sin(t)) for t in (t0, t1)] + [(cx + (rx + 17 * o) * np.cos(t), h - 2 + (ry + 17 * o) * np.sin(t)) for t in (t1, t0)]; m = poly(pts, w, h, k, .8); d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / k; gy = cv2.Sobel(cv2.GaussianBlur(np.minimum(d, 5), (0, 0), 5), cv2.CV_64F, 0, 1); q = np.roll(stone, i * 37, 1); q = q * (.75 + .25 * smooth(d / 4) + np.clip(gy, -1, 1) * 1.1)[..., None] * r.uniform(.85, 1.15) * 1.25; c, a = lay(c, a, q, m)
    hole = np.clip((1 - np.hypot((X - cx) / rx, (Y - h + 2) / ry)) * 30, 0, 1); g = .95 * np.exp(-(((X - cx) / (rx * .62)) ** 2 + ((Y - h + 10) / (ry * .62)) ** 2)) + .06; c = mix(c, tint(g, *light), hole); a = np.maximum(a, hole); c, a = rim(c, a, 3, 8.); save(OUTX + name + '.png', *down(c, a, w, h))


def burrow_blue(): burrow('burrow_blue', ((40, 18, 6), (210, 130, 40), (255, 244, 200)), 150, 118, 8)


def shelf():
    """A narrow stone ledge on the wall, 150 x 40, feet at row 12."""
    w, h = 150, 40; f = keep('floor', floor_clean); t = cv2.resize(f[1319:1339, 300:480], (w, 20), interpolation=cv2.INTER_CUBIC); b = cv2.resize(f[1339:1386, 300:480], (w, 24), interpolation=cv2.INTER_AREA); q = np.vstack([t, b])[:h]; a = poly([(10, 1), (140, 1), (149, 17), (147, 26), (132, 38), (18, 38), (3, 26), (1, 17)], w, h, 1, .5); c = q * np.linspace(1.08, .72, h)[:, None, None]; c, a = rim(c, a); save(OUTX + 'shelf.png', c, a)


def rosette():
    """A cracked stone rose with three blue tiles, 116 x 116. Behind it lies the hidden wheel."""
    w = h = 116; k = 4; X, Y, _ = field(w, h); x, y = X - 58, Y - 58; R, T = np.hypot(x, y), np.arctan2(y, x); m = np.clip((55 - R) * k, 0, 1); st = cv2.resize(ref(17)[1123:1198, 54:136], (w * k, h * k), interpolation=cv2.INTER_CUBIC); petal = np.abs(np.sin(T * 3.5)); lim = 24 + 22 * petal ** .6; groove = np.exp(-((R - lim) / 1.5) ** 2) + np.exp(-((R - 50) / 1.4) ** 2); lit = 1.05 - y / 130 - x / 260; c = st * (lit * (1 - .55 * np.clip(groove, 0, 1)) * (1 + .22 * np.exp(-((R - lim + 3) / 1.8) ** 2)))[..., None] * 1.3
    crack, _ = bent([(20, 22), (38, 36), (44, 50), (62, 58), (66, 74), (84, 84), (92, 98)], [1.6, 1.3, 1.1, 1.2, 1., .9, 1.3], w, h); c = c * (1 - .85 * crack)[..., None]
    for i in range(3): t = -np.pi / 2 + i * 2 * np.pi / 3; u, v = x - 13 * np.cos(t), y - 13 * np.sin(t); d = np.hypot(u, v); q = np.clip((7.6 - d) * k, 0, 1); c = mix(c, tint(.55 - v / 22 - u / 40 + .5 * np.exp(-(((u + 2) / 2.4) ** 2 + ((v + 3) / 1.8) ** 2)), (70, 30, 8), (232, 160, 50), (255, 246, 196)), q); c = c * (1 - .7 * np.clip(1 - np.abs(d - 8.4) / 1., 0, 1))[..., None]
    ship('rosette', c, m, w, h)


def bridge():
    """The narrow bridge of the hidden wheel, 356 x 40, boots at row 9."""
    w, h = 356, 40; pc, pa = planks_strip(w); pc, pa = pc[2:48], pa[2:48]; pc = cv2.resize(pc, (w, 28), interpolation=cv2.INTER_AREA); pa = cv2.resize(pa, (w, 28), interpolation=cv2.INTER_AREA); c, a = np.zeros((h, w, 3)), np.zeros((h, w)); g = cv2.resize(bar(w - 12, 11, 1.1), (w - 12, 11), interpolation=cv2.INTER_AREA); put(c, a, g, np.ones(g.shape[:2]), 6, 24); put(c, a, pc * 1.05, pa, 0, 1)
    for x in (14, 120, 236, 342): ring_bolt(c, a, x, 30, 5, 1.)
    c, a = rim(c, a); save(OUTX + 'bridge.png', c, a)


def tile_blue():
    """One blue tile, the sign of the family, 24 x 24."""
    w = h = 24; X, Y, k = field(w, h); d = np.hypot(X - 12, Y - 12); m = np.clip((9 - d) * k, 0, 1); ship('tile_blue', tint(.55 - (Y - 12) / 22 + .5 * np.exp(-(((X - 9) / 2.4) ** 2 + ((Y - 8) / 1.8) ** 2)), (70, 30, 8), (232, 160, 50), (255, 246, 196)), m, w, h, 2)


ROPE = ((24, 44, 72), (84, 142, 192), (186, 226, 248))
WOOD = ((14, 26, 46), (46, 84, 136), (112, 162, 212))


def net():
    """A small net between two brass rings, 132 x 72. Tied on at (10, 12) and (122, 12), its lowest point at row 62.
    The meshes are scales, so no two threads ever cross."""
    w, h = 132, 72; c, a = canvas(w, h); X, Y, k = field(w, h); x = X - 66; low = lambda q: 14 + 46 * np.sqrt(np.clip(1 - (q / 56.) ** 2, 0, 1)); inside = np.clip((low(x) - Y) * k * .5, 0, 1) * (Y > 14); c, a = lay(c, a, tint(np.full(X.shape, .22), *ROPE), inside * .16)
    for r in range(5):
        y0 = 15 + r * 10.; half = 56 * np.sqrt(max(0, 1 - ((y0 - 14) / 46.) ** 2))
        for i in range(-6, 7):
            q = (i + (r % 2) * .5) * 13
            if abs(q) > half - 2: continue
            m, l = bent([(66 + q - 6.5 + 13 * t, min(y0 + 11 * np.sqrt(max(0, 1 - (2 * t - 1) ** 2)), low(q - 6.5 + 13 * t))) for t in np.linspace(0, 1, 11)], 1.15, w, h); c, a = lay(c, a, tint(l, *ROPE), m)
    m, l = bent([(66 + q, low(q)) for q in np.linspace(-56, 56, 48)], 2.4, w, h); c, a = lay(c, a, tint(l + .08 * np.sin(X * .9), *ROPE), m); m, l = bent([(66 + q, 13 + 5 * (1 - (q / 56.) ** 2)) for q in np.linspace(-56, 56, 24)], 2.6, w, h); c, a = lay(c, a, tint(l, *BRASS), m)
    for q in (10, 122): m = np.clip((2.6 - np.abs(np.hypot(X - q, Y - 12) - 6)) * k, 0, 1); c, a = lay(c, a, tint(.72 - .06 * (Y - 12), *BRASS), m)
    ship('net', c, a, w, h)


def pan():
    """An iron pan on a long arm, 172 x 48. Hinged at (162, 14), the bowl's middle at (48, 16)."""
    w, h = 172, 48; c, a = canvas(w, h); X, Y, k = field(w, h); m, l = bent([(162, 14), (120, 12), (88, 14)], [4.2, 3.4, 4.4], w, h); c, a = lay(c, a, tint(l, *IRON), m); x = X - 48; bowl = np.clip((1 - (x / 42.) ** 2 - ((Y - 13) / 27.) ** 2) * 14, 0, 1) * (Y > 13); c, a = lay(c, a, tint(.62 - (Y - 13) / 52 - x / 130 + .22 * np.exp(-((x + 16) / 9) ** 2 - ((Y - 22) / 7) ** 2), *IRON), bowl)
    mouth = np.clip((1 - (x / 42.) ** 2 - ((Y - 13) / 8.) ** 2) * 14, 0, 1); c, a = lay(c, a, tint(.12 + (Y - 6) / 60, *IRON), mouth); m, l = bent(arc_pts(48, 13, 42, 8, 0, 360, 48), 2.4, w, h); c, a = lay(c, a, tint(l, *BRASS), m); m = np.clip((8 - np.hypot(X - 162, Y - 14)) * k, 0, 1); c, a = lay(c, a, tint(.74 - .05 * (Y - 14) - .04 * (X - 162), *BRASS), m); ship('pan', c, a, w, h)


def tray():
    """A shallow brass tray, 122 x 32, hinged at (10, 14). Its bottom is at row 18."""
    w, h = 122, 32; c, a = canvas(w, h); X, Y, k = field(w, h); m = poly([(6, 8), (116, 8), (106, 24), (16, 24)], w, h, k, .8); c, a = lay(c, a, tint(.60 - .04 * (Y - 14) + .16 * np.exp(-((Y - 11) / 1.5) ** 2) + .03 * fbm(h * k, w * k, 9, 4, 3), *BRASS), m); top = poly([(5, 4), (117, 4), (114, 11), (8, 11)], w, h, k, .5); c, a = lay(c, a, tint(.84 - .06 * (Y - 5), *BRASS), top); inner = poly([(14, 6), (110, 6), (107, 9), (17, 9)], w, h, k, .3); c = mix(c, np.array([18, 38, 60.]) * np.ones(c.shape), inner * .85)
    m = np.clip((7.5 - np.hypot(X - 10, Y - 15)) * k, 0, 1); c, a = lay(c, a, tint(.72 - .05 * (Y - 15) - .04 * (X - 10), *BRASS), m); ship('tray', c, a, w, h)


def locker():
    """An iron-bound timber box with a brass eye on its lid, 92 x 84. It stands on row 80, the eye is at (46, 8)."""
    w, h = 92, 84; c, a = canvas(w, h); X, Y, k = field(w, h); g = cv2.resize(grain(320, 200, 12, (44, 80, 128)), (w * k, h * k), interpolation=cv2.INTER_CUBIC); body = poly([(8, 24), (84, 24), (82, 80), (10, 80)], w, h, k, 1.); c, a = lay(c, a, g * (1.12 - (Y - 24) / 120 - (X - 46) / 260 - .45 * np.exp(-((np.mod(Y - 24, 18.6)) / 1.2) ** 2))[..., None], body); lid = poly([(10, 14), (82, 14), (87, 28), (5, 28)], w, h, k, 1.); c, a = lay(c, a, g[::-1] * (1.45 - (Y - 14) / 30)[..., None], lid)
    for q in (20, 72): m = np.clip((4.4 - np.abs(X - q)) * k, 0, 1) * (Y > 13) * (Y < 80); c, a = lay(c, a, tint(.60 - .05 * (X - q) - (Y - 40) / 260, *IRON), m)
    m, l = bent([(5, 28), (87, 28)], 2.6, w, h); c, a = lay(c, a, tint(l, *BRASS), m); lock = np.clip((9 - np.maximum(np.abs(X - 46), np.abs(Y - 40) * .9)) * k * .6, 0, 1); c, a = lay(c, a, tint(.74 - .045 * (Y - 40) - .02 * (X - 46), *BRASS), lock); hole = np.clip((2.6 - np.hypot(X - 46, Y - 38)) * k, 0, 1) + np.clip((1.3 - np.abs(X - 46)) * k, 0, 1) * (Y > 38) * (Y < 45); c = c * (1 - .9 * np.clip(hole, 0, 1))[..., None]
    m = np.clip((2.4 - np.abs(np.hypot(X - 46, Y - 9) - 6)) * k, 0, 1); c, a = lay(c, a, tint(.72 - .06 * (Y - 9), *BRASS), m); ship('locker', c, a, w, h)


def gutter():
    """An open timber gutter, 212 x 46. Water runs in at the left, out at the right, along row 12."""
    w, h = 212, 46; c, a = canvas(w, h); X, Y, k = field(w, h); g = cv2.resize(grain(820, 160, 14, (48, 86, 136)), (w * k, h * k), interpolation=cv2.INTER_CUBIC); back = poly([(8, 6), (206, 6), (204, 14), (10, 14)], w, h, k, .5); c, a = lay(c, a, g[::-1] * .55, back); m = poly([(4, 11), (208, 11), (202, 34), (12, 34)], w, h, k, .8); c, a = lay(c, a, g * (1.18 - (Y - 12) / 40 - .4 * np.exp(-((Y - 23) / 1.) ** 2) + .3 * np.exp(-((Y - 12.5) / 1.2) ** 2))[..., None], m)
    for q in (28, 106, 184): m = np.clip((4. - np.abs(X - q)) * k, 0, 1) * (Y > 9) * (Y < 37); c, a = lay(c, a, tint(.62 - .06 * (X - q) - (Y - 22) / 90, *IRON), m); m = np.clip((2. - np.hypot(X - q, Y - 28)) * k, 0, 1); c = mix(c, tint(.9 - .1 * (Y - 28), *BRASS), m)
    ship('gutter', c, a, w, h)


def carved(name, strokes_):
    """A round stone with a sign cut into it, 60 x 60. The cuts hold a little blue light."""
    w = h = 60; k = 4; X, Y, _ = field(w, h); x, y = X - 30, Y - 30; R = np.hypot(x, y); m = np.clip((27 - R) * k, 0, 1); st = cv2.resize(ref(17)[1123:1198, 54:136], (w * k, h * k), interpolation=cv2.INTER_CUBIC); groove = np.exp(-((R - 23.5) / 1.1) ** 2); c = st * ((1.05 - y / 80 - x / 150) * (1 - .5 * groove) * (1 + .3 * np.exp(-((R - 25.6) / 1.) ** 2)))[..., None] * 1.25; cut = np.zeros(X.shape)
    for pts in strokes_: cut = np.maximum(cut, bent(pts, 2.4, w, h)[0])
    lip = np.clip(cv2.GaussianBlur(np.roll(cut, (5, 3), (0, 1)), (0, 0), 3) - cut, 0, 1); c = c * (1 + .7 * lip)[..., None]; c = mix(c, tint(.42 + .3 * np.clip(-y / 20, -.6, .6), (44, 24, 10), (176, 112, 40), (250, 226, 160)), cut); ship(name, c, m, w, h)


def sign_fork(): carved('sign_fork', [[(22, 15), (22, 28)] + arc_pts(30, 28, 8, 8, 180, 0, 14) + [(38, 15)], [(30, 37), (30, 46)]])
def sign_bell(): carved('sign_bell', [[(19, 38), (22, 32), (23, 24)] + arc_pts(30, 23, 7, 8, 180, 360, 14) + [(38, 32), (41, 38)], [(18, 39), (42, 39)], [(29, 45), (31, 45)]])
def sign_cable(): carved('sign_cable', [[(30 + (2 + 14 * t) * np.cos(t * 11.5), 30 + (2 + 14 * t) * np.sin(t * 11.5)) for t in np.linspace(0, 1, 60)]])


ALL = {f.__name__: f for f in (claw, bag, hook, trough, wheel, sling, basket, parcel, awning, straw, burrow, burrow_blue, shelf, rosette, bridge, tile_blue, net, pan, tray, locker, gutter, sign_fork, sign_bell, sign_cable)}
if __name__ == '__main__':
    for n in sys.argv[1:] or ALL: ALL[n]()
