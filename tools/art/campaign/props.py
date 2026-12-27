"""Moving pieces of boards 110 to 115, made from painted iron, wood, gold and
stone. Each function writes one picture. Run with names, or without for all."""
from mason import *
from level_109 import turned, ramp


def down(c, a, w, h):
    """Shrink a premultiplied-safe supersampled piece to its real size."""
    q = lambda v: cv2.resize(v, (w, h), interpolation=cv2.INTER_AREA); al = q(a); return q(c * a[..., None]) / np.maximum(al, 1e-3)[..., None], al


def rim(c, a, k=1, dark=8.):
    """A thin dark outline, as every painted thing has."""
    big = np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((2 * k + 1, 2 * k + 1))), (0, 0), .5 * k), 0, 1); al = np.maximum(a, big * .9); return (c * a[..., None] + dark * (1 - a)[..., None]), al


def poly(pts, w, h, k, blur=.0):
    m = np.zeros((h * k, w * k), np.uint8); cv2.fillPoly(m, [np.round(np.array(pts, float) * k * 16).astype(np.int32)], 255, cv2.LINE_AA, 4); m = m / 255.; return cv2.GaussianBlur(m, (0, 0), blur * k) if blur else m


def tile(src, w, h, mirror_=True):
    s = src
    while s.shape[1] < w: s = np.hstack([s, s[:, ::-1]])
    while s.shape[0] < h: s = np.vstack([s, s[::-1]])
    return s[:h, :w]


def bar(w, h, gain=1., k=3):
    """Flat riveted iron bar of the crusher, any size."""
    s = iron(); s = tile(s, int(w * 37. / h) + 2, 37)[:, :max(int(w * 37. / h), 2)]; c = cv2.resize(s, (w * k, h * k), interpolation=cv2.INTER_CUBIC) * gain; y = np.linspace(0, 1, h * k)[:, None, None]; return np.clip(c * (1.18 - .42 * y) + 60 * np.exp(-(y / .10) ** 2), 0, 255)


def rod(w, h, k=3, gain=1.):
    """A round golden rod lying down, shaded as the painted pins."""
    g = ramp(); u = (np.arange(h * k) + .5) / (h * k); r = cv2.remap(g.astype(np.float32), np.mod(np.arange(w * k) / k * 1.3, g.shape[1] - 1)[None].repeat(h * k, 0).astype(np.float32), (u * (g.shape[0] - 1))[:, None].repeat(w * k, 1).astype(np.float32), cv2.INTER_LINEAR); return r.astype(float) * gain


def disc(r, k=3, bright=1.):
    """A golden boss seen from the front."""
    n = int(2 * r + 4); Y, X = np.mgrid[0:n * k, 0:n * k] / float(k) - n / 2.; R = np.hypot(X, Y); z = np.sqrt(np.clip(1 - (R / r) ** 2, 0, 1)); l = np.clip(.35 + .7 * (z * .55 - X / r * .32 - Y / r * .55), .1, 1.3); shine = np.exp(-(np.hypot(X / r + .34, Y / r + .42) / .26) ** 2); l = l * 1.12; c = l[..., None] * np.array([40, 140, 220.]) * bright + (shine * bright)[..., None] * np.array([110, 170, 120.]) + np.clip(l - .92, 0, 1)[..., None] * np.array([120, 220, 160.]); return down(c, np.clip((r - R) * k + .5, 0, 1), n, n)


def put(c, a, pc, pa, x, y):
    """Lay a small piece on a canvas at whole pixels."""
    h, w = pa.shape; y0, x0 = max(y, 0), max(x, 0); y1, x1 = min(y + h, a.shape[0]), min(x + w, a.shape[1]); s = (slice(y0, y1), slice(x0, x1)); q = (slice(y0 - y, y1 - y), slice(x0 - x, x1 - x)); m = pa[q]; c[s] = c[s] * (1 - m)[..., None] + pc[q] * m[..., None]; a[s] = 1 - (1 - a[s]) * (1 - m)


def key_beam():
    """The warm light around the key as something to add on a dark wall."""
    s = load('art/level_14/hall.png')[..., :3]; c = s[300 - 170:640 - 170, 530:742].copy(); d = np.clip(c - np.array([34, 30, 32.]), 0, 255); Y, X = np.mgrid[0:c.shape[0], 0:c.shape[1]].astype(float); m = np.clip(1 - (np.abs(X - 104 - (Y - 10) * .0) / (26 + Y * .36)) ** 3, 0, 1) * np.clip((Y - 14) / 10, 0, 1) * np.clip((330 - Y) / 120, 0, 1); save('art/shared/key_beam.png', cv2.GaussianBlur(d, (0, 0), .6) * m[..., None] * np.array([.8, .95, 1.05]))


def lift():
    """Half of the lift's floor: an iron frame around open bars. The other half is its mirror image."""
    w, h, k = 112, 44, 3; c = np.zeros((h * k, w * k, 3)); a = np.zeros((h * k, w * k)); top = poly([(16, 3), (111, 3), (111, 25), (3, 25)], w, h, k); X = np.mgrid[0:h * k, 0:w * k][1] / float(k); Y = np.mgrid[0:h * k, 0:w * k][0] / float(k)
    u = X + (Y - 3) * .59 * (1 - X / 111.); slat = np.clip(np.abs(np.mod(u, 11) - 5.5) - 2.3, 0, 1); edge = np.clip(1 - np.minimum(np.minimum(Y - 3, 25 - Y) / 3.4, np.minimum(u - 16, 111 - u) / 5.), 0, 1) > .02; m = np.maximum(slat, edge); s = cv2.resize(tile(iron()[1:8], 60, 7), (w * k, h * k), interpolation=cv2.INTER_CUBIC); c = mix(c, s * (1.35 - .5 * Y / 25)[..., None] + 18, top * m); a = top * (.35 + .65 * m); c = mix(c, c * 0 + 8, top * (1 - m))
    f = bar(108, 14, 1.15); y0 = 25 * k; c[y0:y0 + f.shape[0], 3 * k:3 * k + f.shape[1]] = f; a[y0:y0 + f.shape[0], 3 * k:3 * k + f.shape[1]] = 1; c[(39 * k):(41 * k), 3 * k:111 * k] = 6; a[39 * k:41 * k, 3 * k:111 * k] = .85
    # one golden boot print, its fellow comes with the mirror image
    plate = poly([(76, 6), (111, 6), (111, 22), (72, 22)], w, h, k); g = np.array([44, 140, 205.]) * (1.15 - .35 * Y / 22)[..., None]; c = mix(c, g, plate); a = np.maximum(a, plate); q = lambda x, y, rx, ry: np.clip((1 - np.hypot((X - x) / rx, (Y - y) / ry)) * 8, 0, 1); sole = np.maximum.reduce([q(97, 9.4, 6.4, 4.6), q(93.5, 13.2, 4.2, 3.4), q(91, 18.4, 5.2, 2.9)]) * (1 - np.clip((.7 - np.abs(Y - 14.9)) * 3, 0, 1)); c = mix(c, np.array([8, 18, 32.]) * np.ones(c.shape), sole)
    c, a = rim(c, a, 2); save('art/level_111/leaf.png', *down(c, a, w, h))


def collar():
    """The golden stop on the lift's chain, which the latch holds down."""
    w, h, k = 40, 34, 3; c, a, Y, X, k = turned([(0, 7), (5, 8), (6, 15), (12, 17), (22, 17), (28, 15), (29, 8), (34, 7)], w, h, seed=4); c, a = rim(c, a, 2); save('art/level_111/collar.png', *down(c, a, w, h))


def planks_strip(w):
    """The giant's bridge planks at any length: colour and alpha, 58 rows, boots at row 13."""
    q = load('art/level_15/planks.png'); c, a = q[..., :3], q[..., 3] / 255; k = w / 412.; return cv2.resize(c, (w, 58), interpolation=cv2.INTER_AREA), cv2.resize(a, (w, 58), interpolation=cv2.INTER_AREA)


def ring_bolt(c, a, x, y, r=5, bright=.8):
    dc, da = disc(r, 3, bright); put(c, a, dc, da, int(x - dc.shape[1] / 2), int(y - dc.shape[0] / 2))


def deck():
    """The troll's deck: planks on a riveted girder with a rail for the cart. 312 x 84, boots at row 13."""
    w, h = 312, 84; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); g = cv2.resize(bar(300, 20, 1.05), (300, 20), interpolation=cv2.INTER_AREA); put(c, a, g, np.ones(g.shape[:2]), 6, 50); pc, pa = planks_strip(312); put(c, a, pc * 1.08, pa, 0, 0); c[50:55] *= np.linspace(.35, 1, 5)[:, None, None]
    r = cv2.resize(bar(290, 5, 1.5), (286, 4), interpolation=cv2.INTER_AREA); put(c, a, r * .5, np.ones(r.shape[:2]) * .8, 13, 12); put(c, a, r, np.ones(r.shape[:2]), 13, 9)
    for x in (24, 156, 288): ring_bolt(c, a, x, 60, 6)
    c, a = rim(c, a); save('art/level_110/deck.png', c, a)


def plank():
    """The one plank both ways begin on, 132 x 58, boots at row 13."""
    q = load('art/level_15/planks.png')[:, 176:308]; c, a = q[..., :3].copy(), q[..., 3] / 255; m = poly([(8, 2), (124, 2), (131, 38), (131, 56), (1, 56), (1, 38)], 132, 58, 1); a = np.minimum(np.maximum(a, m), m); s = tile(iron(), 132, 37)[6:12]; c[44:50] = cv2.resize(s, (132, 6)) * 1.1; c, a = rim(c * 1.1, a); save('art/level_110/plank.png', c, a)


def tongue():
    """The tongue of the switch, hinged on its left: boards in an iron frame. The hinge is at (12, 20)."""
    w, h, k = 128, 44, 3; c, a = np.zeros((h * k, w * k, 3)), np.zeros((h * k, w * k)); g = cv2.resize(grain(w * 2, 32, 7, (60, 92, 138)), (w * k, 14 * k), interpolation=cv2.INTER_CUBIC); m = poly([(10, 8), (124, 8), (127, 20), (6, 20)], w, h, k); Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); gg = np.zeros(c.shape); gg[7 * k:21 * k] = g; seam = np.clip(1 - np.abs(np.mod(X + (Y - 8) * .2, 19) - 9.5) / .9, 0, 1); c = mix(c, gg * (1 - .7 * seam)[..., None] * 1.15, m); a = m.copy(); b = bar(122, 11, 1.2); y0 = 20 * k; c[y0:y0 + b.shape[0], 5 * k:5 * k + b.shape[1]] = b; a[y0:y0 + b.shape[0], 5 * k:5 * k + b.shape[1]] = 1; c, a = rim(c, a, 2); c, a = down(c, a, w, h); ring_bolt(c, a, 12, 22, 9, .95); ring_bolt(c, a, 116, 24, 6, .95); save('art/level_110/tongue.png', c, a)


def shield():
    """The steam shield: a riveted plate with a rolled golden top. 48 x 84."""
    w, h, k = 48, 132, 3; c, a = np.zeros((h * k, w * k, 3)), np.zeros((h * k, w * k)); s = np.rot90(tile(iron(), 118, 37), 1); p = cv2.resize(s, (36 * k, 118 * k), interpolation=cv2.INTER_CUBIC) * 1.2; x = np.linspace(-1, 1, 36 * k)[None, :, None]; p = p * (1.05 - .35 * x) ; c[12 * k:130 * k, 6 * k:42 * k] = p; a[12 * k:130 * k, 6 * k:42 * k] = 1
    for y in (38, 100): b = bar(40, 8, 1.35); c[y * k:y * k + b.shape[0], 4 * k:4 * k + b.shape[1]] = b; a[y * k:y * k + b.shape[0], 4 * k:4 * k + b.shape[1]] = 1; c[(y + 8) * k:(y + 10) * k, 6 * k:42 * k] *= .4
    r = rod(44, 11, k); c[3 * k:3 * k + r.shape[0], 2 * k:2 * k + r.shape[1]] = r; a[3 * k:3 * k + r.shape[0], 2 * k:2 * k + r.shape[1]] = 1; c[14 * k:17 * k, 6 * k:42 * k] *= .45; cut_ = np.r_[0:60 * k, 108 * k:h * k]; c, a = rim(c[cut_], a[cut_], 2); save('art/level_110/shield.png', *down(c, a, w, h - 48))  # short enough to hang below the pipe, not across it


def pipe():
    """Bronze water pipe from the tank to the nozzle above the hot lane, on the board's own spot."""
    g = ramp(); g = g[:, :230]; v = lum(g)[..., None]; s = (g * .40 + v * np.array([.50, .74, .90]) * .52) * .74; L = Layer(); path = [(372, 512), (372, 640), (372, 1032), (384, 1096), (420, 1106), (566, 1106), (592, 1116), (598, 1150)]; c, a, _ = ribbon(np.vstack([path[:3], curve([(372, 1036), (378, 1060), (400, 1074), (424, 1076)], 20), [(480, 1076), (530, 1076)], curve([(538, 1076), (560, 1082), (570, 1100), (570, 1120)], 16)]), s, 21); L.put(c * 0 + 8, np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((3, 3))), (0, 0), .8), 0, 1) * .9); L.put(c, a)
    def band(x, y, w, h, vert):
        q = down(rod(w, h, 3, .72), np.ones((h * 3, w * 3)), w, h)[0]; q = np.rot90(q, 1) if vert else q; P = np.zeros((H, W, 3)); A = np.zeros((H, W)); hh, ww = q.shape[:2]; P[y - hh // 2:y - hh // 2 + hh, x - ww // 2:x - ww // 2 + ww] = q; A[y - hh // 2:y - hh // 2 + hh, x - ww // 2:x - ww // 2 + ww] = 1; L.put(P * 0 + 6, cv2.GaussianBlur(cv2.dilate(A, np.ones((3, 3))), (0, 0), .7) * .9); L.put(P, A)
    for y in (524, 690, 870, 1028): band(372, y, 28, 9, False)
    for x in (430, 520): band(x, 1076, 28, 9, True)
    band(570, 1120, 32, 11, False); r = (slice(508, 1132), slice(352, 594)); save('art/level_110/pipe.png', L.rgb()[r], L.a[r])


def pads():
    """Padding for the cart: stuffed cloth rolls along its rim, seen from the front. 150 x 46."""
    w, h, k = 150, 46, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); c, a = np.zeros((h * k, w * k, 3)), np.zeros((h * k, w * k)); n = fbm(h * k, w * k, 4, 3, 3)
    for i, x in enumerate((22, 48, 75, 102, 128)):
        q = ((np.abs(X - x) / 16.5) ** 2.6 + (np.abs(Y - 23 - 1.5 * (i % 2)) / 18.) ** 2.6); m = np.clip((1 - q) * 9, 0, 1); z = np.sqrt(np.clip(1 - q, 0, 1)); l = .30 + .75 * z - .25 * (Y - 18) / 22 - .12 * (X - x) / 16 + .05 * n; tone = np.array([44, 50, 150.]) if i % 2 else np.array([62, 104, 158.]); p = tone * np.clip(l, .12, 1.3)[..., None]; st = np.clip(1 - np.abs(np.abs(X - x) - 9 * np.sqrt(np.clip(1 - ((Y - 23) / 19) ** 2, 0, 1))) / .8, 0, 1) * (np.mod(Y, 4) < 2.4); p = p * (1 - .45 * st)[..., None]; c = mix(c * (1 - .6 * np.clip(cv2.GaussianBlur(m, (0, 0), 4), 0, 1) * (1 - m))[..., None], p, m); a = np.maximum(a, m)
    c, a = rim(c, a, 3); save('art/shared/pads.png', *down(c, a, w, h))


def beam_():
    """The scale's beam, 520 x 76: gilded iron, thickest in the middle, with an eye at either end. The hub is at (260, 38)."""
    w, h, k = 520, 76, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); x = np.abs(X - 260); half = np.interp(x, [0, 40, 235, 250], [20, 17, 8, 7]); m = np.clip((half - np.abs(Y - 38)) * k + .5, 0, 1) * (x < 246); u = (Y - 38) / half; s = cv2.resize(tile(iron()[1:8], 560, 60), (w * k, h * k), interpolation=cv2.INTER_CUBIC); s = cv2.GaussianBlur(s, (0, 0), 1.2); c = s * (1.22 - .30 * u)[..., None]; g = ramp(); n = g.shape[0]; edge = np.clip((np.abs(u) - .62) / .12, 0, 1); gold = cv2.remap(g.astype(np.float32), np.mod(X * 1.1, g.shape[1] - 1).astype(np.float32), (np.clip(np.where(u < 0, (u + 1) / .36, (u - .64) / .36), 0, 1) * (n - 1)).astype(np.float32), cv2.INTER_LINEAR).astype(float); c = mix(c, gold * .92, edge); c = c * (1 - .5 * np.clip(1 - np.abs(np.abs(u) - .60) / .08, 0, 1))[..., None]
    c, a = rim(c, m, 3); c, a = down(c, a, w, h)
    for q in (90, 175, 345, 430): ring_bolt(c, a, q, 38, 5, .95)
    for q in (18, 502): ring_bolt(c, a, q, 38, 13, .95); ring_bolt(c, a, q, 38, 5, .35)
    save('art/level_112/beam.png', c, a)


def cogwheel(name, r, teeth, depth, holes=0, bright=1., seed=3):
    """A bronze ratchet wheel like the crusher's gears, any size and number of teeth."""
    s = load('art/level_14/gear.png'); n = int(2 * r + 6); k = 3; Y, X = np.mgrid[0:n * k, 0:n * k] / float(k) - n / 2.; R = np.hypot(X, Y); T = np.arctan2(Y, X); t = np.mod(T / (2 * np.pi) * teeth, 1); saw = np.interp(t, [0, .12, .88, 1], [1, 1, 0, 1]) if depth else 0 * t; lim = r - depth + depth * saw; m = np.clip((lim - R) * k + .5, 0, 1); tex = s[..., :3]; f = lambda v: v.astype(np.float32); q = cv2.remap(f(tex), f(128 + np.cos(T) * (74 + 16 * np.mod(R / 9, 1))), f(128 + np.sin(T) * (74 + 16 * np.mod(R / 9, 1))), cv2.INTER_LINEAR).astype(float); v = lum(cv2.GaussianBlur(q, (0, 0), 1)); noise = 1 + .10 * fbm(n * k, n * k, 7, seed, 3)
    lit = 1.0 - .55 * (Y / r) * .5 - .25 * (X / r) * .5; base = np.array([46, 104, 158.]) * (lit * noise * bright)[..., None]; e = np.clip(1 - (lim - R) / 3.2, 0, 1); base = base * (1 + .55 * e * np.sign(-Y - X * .4) * np.clip(np.hypot(X, Y) / r, 0, 1))[..., None]
    for ring, w_, d in ((r - depth - 4, 1.6, .55), (r * .52, 1.6, .5)): g = np.clip(1 - np.abs(R - ring) / w_, 0, 1); base = base * (1 - d * g)[..., None] + (np.clip(1 - np.abs(R - ring - 2.4) / 1.2, 0, 1) * 26 * (Y > 0))[..., None]
    for i in range(holes): a0 = i * 2 * np.pi / holes + .3; d = np.hypot(X - np.cos(a0) * r * .70, Y - np.sin(a0) * r * .70); o = np.clip((r * .13 - d) * k + .5, 0, 1); base = base * (1 - .82 * o)[..., None]
    c, a = rim(base, m, 3); c, a = down(c, a, n, n); ring_bolt(c, a, n / 2., n / 2., r * .24, .95); save(name, c, a)


def scale_wheel(): cogwheel('art/level_112/wheel.png', 66, 14, 10, 5)


def pulley(name='art/shared/pulley.png'):
    """A small golden wheel for chains and cables."""
    cogwheel(name, 21, 1, 0, 0, 1.15)


def pan():
    """A wide dish on a golden stem, 190 x 64. Boots stand at row 14, the stem ends at (95, 62)."""
    w, h, k = 190, 64, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); x = X - 95; e = (x / 92.) ** 2 + ((Y - 14) / 10.) ** 2; top = np.clip((1 - e) * 24, 0, 1); lowy = 14 + 27 * np.sqrt(np.clip(1 - (x / 92.) ** 2, 0, 1)); bowl = np.clip((lowy - Y) * k * .6, 0, 1) * np.clip((Y - 14) * k + .5, 0, 1) * (np.abs(x) < 92); g = ramp(); n = g.shape[0]; tone = cv2.remap(g.astype(np.float32), np.mod(X * .9, g.shape[1] - 1).astype(np.float32), (np.clip(.12 + (Y - 14) / 30 * .85, 0, 1) * (n - 1)).astype(np.float32), cv2.INTER_LINEAR).astype(float); tone = tone * (1.06 - .35 * np.abs(x / 92) ** 2 - .10 * x / 92)[..., None]
    st = np.interp(Y, [30, 40, 48, 52, 64], [20, 9, 7, 12, 12]); stem = np.clip((st - np.abs(x)) * k + .5, 0, 1) * (Y > 34); sg = cv2.remap(g.astype(np.float32), np.mod(Y * 2, g.shape[1] - 1).astype(np.float32), ((x / np.maximum(st, 1) * .5 + .5).clip(0, 1) * (n - 1)).astype(np.float32), cv2.INTER_LINEAR).astype(float); c = np.zeros((h * k, w * k, 3)); c = mix(c, sg * .9, stem); a = stem.copy(); c = c * (1 - .5 * np.clip(1 - np.abs(Y - lowy) / 7, 0, 1) * stem)[..., None]; c = mix(c, tone, bowl); a = np.maximum(a, bowl); inner = np.array([26, 66, 108.]) * (.62 + .5 * (Y - 5) / 18 + .22 * np.exp(-((x + 20) / 50) ** 2))[..., None] * (1 + .05 * fbm(h * k, w * k, 8, 4))[..., None]; c = mix(c, inner, top); lip = np.clip(1 - np.abs(e - .93) / .07, 0, 1) * (e < 1.02); c = mix(c, np.array([70, 178, 236.]) * (1 - .25 * np.clip(-(Y - 14) / 10, 0, 1))[..., None], lip * .9); a = np.maximum(a, top); c, a = rim(c, a, 3); save('art/level_112/pan.png', *down(c, a, w, h))


def dial():
    """The gauge behind the pointer: half a disc of dark iron with a golden rim and three marks. The green one is where the gantry fits. 296 x 156, the hub is at (148, 150)."""
    w, h, k = 296, 156, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); x, y = X - 148, Y - 150; R = np.hypot(x, y); T = np.degrees(np.arctan2(x, -y)); m = np.clip((143 - R) * k, 0, 1) * np.clip((5 - y) * k, 0, 1); s = cv2.GaussianBlur(cv2.resize(tile(iron()[1:8], 120, 60), (w * k, h * k), interpolation=cv2.INTER_CUBIC), (0, 0), 1.5); c = s * (.70 + .22 * R / 143 - .10 * y / 143)[..., None] * (1 + .05 * fbm(h * k, w * k, 16, 5, 3))[..., None]; a = m.copy(); g = ramp(); n = g.shape[0]
    z = np.clip((6 - np.abs(R - 137)) * k, 0, 1) * m; c = c * (1 - .5 * np.clip(1 - np.abs(R - 128) / 5, 0, 1))[..., None]; c = mix(c, cv2.remap(g.astype(np.float32), np.mod(T * 5 + 900, g.shape[1] - 1).astype(np.float32), (((143 - R) / 12.).clip(0, 1) * (n - 1)).astype(np.float32), cv2.INTER_LINEAR).astype(float), z)
    for t in (-69, -52, -34, 34, 52, 69, -8.6, 8.6): d = np.hypot(R * np.sin(np.radians(T - t)), (R - 118) * .4); c = mix(c, np.array([44, 120, 176.]) * np.ones(c.shape), np.clip((2.6 - d) * k, 0, 1))
    for t, col in ((-17.2, (110, 214, 84)), (0, (60, 170, 232)), (17.2, (60, 170, 232))):
        u, v = X - 148 - 112 * np.sin(np.radians(t)), Y - 150 + 112 * np.cos(np.radians(t)); d = np.hypot(u, v); c = c * (1 - .7 * np.clip(15 - d, 0, 1) * np.clip(d - 11, 0, 1))[..., None]; q = np.clip((12 - d) * k, 0, 1); c = mix(c, np.array(col, float) * np.clip(1.10 - d / 12 * .35 - u / 12 * .2 - v / 12 * .25, .4, 1.5)[..., None] + 255 * np.exp(-(np.hypot(u + 3.8, v + 4.4) / 2.8) ** 2)[..., None] * .7, q)
    c, a = rim(c, a, 3); save('art/level_112/dial.png', *down(c, a, w, h))


def needle():
    """The golden pointer, standing up. 28 x 112, its foot at (14, 108)."""
    w, h = 28, 112; c, a, Y, X, k = turned([(0, .4), (4, 1.4), (24, 9), (28, 9.5), (42, 4), (50, 4), (56, 7), (62, 7), (68, 4.5), (100, 7), (112, 9)], w, h, seed=8); c, a = rim(c * 1.05, a, 2); save('art/level_112/needle.png', *down(c, a, w, h))


def pawl():
    """The loose catch of the scale's wheel: a heavy iron tooth with a golden pivot. 74 x 60, pivot at (58, 18)."""
    w, h, k = 74, 60, 3; m = poly([(4, 40), (2, 30), (20, 24), (44, 8), (60, 3), (71, 10), (72, 24), (64, 33), (46, 34), (26, 48), (14, 50)], w, h, k, .8); s = cv2.GaussianBlur(cv2.resize(tile(iron(), 100, 37), (w * k, h * k), interpolation=cv2.INTER_CUBIC), (0, 0), 1); d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / k; gy = cv2.Sobel(cv2.GaussianBlur(np.minimum(d, 5), (0, 0), 1.5), cv2.CV_64F, 0, 1); c = s * (1.25 + .5 * np.clip(gy * 1.2, -1, 1))[..., None] + 12; c, a = rim(c, m, 3); c, a = down(c, a, w, h); ring_bolt(c, a, 58, 18, 10, 1.); save('art/level_112/pawl.png', c, a)


def flap():
    """The gantry's drawbridge: an iron plate with a golden lip, hinged on its left at (8, 12). 74 x 30."""
    w, h = 78, 30; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); m = poly([(10, 2), (70, 2), (75, 14), (6, 14)], w, h, 1); t = cv2.GaussianBlur(tile(iron()[1:8], w, h), (0, 0), .8) * 1.4; c = mix(c, t, m); a = m.copy(); b = cv2.resize(bar(70, 11, 1.25), (70, 11), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 5, 14); c, a = rim(c, a); ring_bolt(c, a, 9, 18, 7, 1.); r = down(rod(9, 13, 3), np.ones((39, 27)), 9, 13)[0]; put(c, a, r, np.ones(r.shape[:2]), 68, 12); save('art/level_112/flap.png', c, a)


def sandbag():
    """A stuffed sack with a rope round its neck, 132 x 128."""
    w, h, k = 132, 128, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); x = X - 66; n = fbm(h * k, w * k, 7, 6, 4); half = np.interp(Y, [2, 10, 20, 27, 34, 50, 78, 104, 118, 125], [27, 24, 13, 10, 18, 44, 58, 57, 44, 10]); half = cv2.GaussianBlur(half, (0, 0), 4) + 1.6 * np.sin(Y / 9.) * np.sin(Y / 23. + (x > 0) * 2); m = np.clip((half - np.abs(x)) * k * .8 + .5, 0, 1) * (Y > 2.5) * (Y < 125); u = x / np.maximum(half, 1); z = np.sqrt(np.clip(1 - u ** 2, 0, 1)); weave = 1 + .06 * np.sin(X * 4.2) * np.sin(Y * 4.2); l = .22 + .74 * z - .22 * u - .0042 * (Y - 60) + .035 * n; fold = np.zeros(X.shape)
    for q, s_ in ((-.62, 1.4), (-.28, 1.0), (.10, 1.1), (.44, .9), (.72, 1.3)): fold += np.exp(-((u - q * np.clip(.5 + (Y - 28) / 60, .5, 1.1)) / .05) ** 2) * np.clip(1 - (Y - 28) / (36 * s_), 0, 1) * (Y > 26) + np.exp(-((u - q) / .09) ** 2) * (Y < 24) * .8
    c = np.array([74, 116, 164.]) * (np.clip(l, .1, 1.3) * weave * (1 - .42 * np.clip(fold, 0, 1)))[..., None]
    for y in (25, 30): d = Y - y - 2.4 * np.sqrt(np.clip(1 - (x / 14.) ** 2, 0, 1)); r = np.clip((2.8 - np.abs(d)) * k, 0, 1) * (np.abs(x) < 14); c = mix(c, np.array([70, 128, 170.]) * (1.1 - np.abs(d) / 4 + .18 * np.sin(X * 2.4 + Y * 2))[..., None], r); m = np.maximum(m, r)
    seam = np.clip(1 - np.abs(x - 6 - 5 * np.sin(Y / 30)) / .8, 0, 1) * (Y > 44) * (Y < 112) * (np.mod(Y, 6) < 3.6); c = c * (1 - .5 * seam)[..., None]; c, a = rim(c, m, 3); save('art/level_112/sandbag.png', *down(c, a, w, h))


def drum():
    """The great bronze wheel of the fuse clock. Its three golden teeth are separate, so they can break off."""
    cogwheel('art/level_113/drum.png', 92, 1, 0, 5, 1.12)


def tooth():
    """One golden tooth, pointing up, 52 x 50. It sits on the wheel with its foot at (26, 46)."""
    w, h, k = 52, 50, 3; m = poly([(17, 3), (35, 3), (47, 47), (26, 49), (5, 47)], w, h, k, .8); X = np.mgrid[0:h * k, 0:w * k][1] / float(k); Y = np.mgrid[0:h * k, 0:w * k][0] / float(k); half = np.interp(Y, [3, 47], [9, 21]); u = np.clip((X - 26) / half, -1, 1); g = ramp(); n = g.shape[0]; c = cv2.remap(g.astype(np.float32), np.mod(Y * 2.1, g.shape[1] - 1).astype(np.float32), ((u * .5 + .5) * (n - 1)).astype(np.float32), cv2.INTER_LINEAR).astype(float); face = np.clip(1 - np.abs(u) / .42, 0, 1) ** .5; c = c * (.86 + .45 * face)[..., None]; c = c + (np.clip(1 - np.abs(Y - 7) / 4, 0, 1) * 70)[..., None] * np.array([.5, .9, 1.]); c, a = rim(c, m, 3); save('art/level_113/tooth.png', *down(c, a, w, h))


def anvil():
    """The iron stop on which the teeth break, bolted to the wall. 58 x 60, its edge on the left."""
    w, h, k = 58, 60, 3; m = poly([(2, 26), (26, 8), (54, 5), (55, 55), (26, 52), (2, 36)], w, h, k, .8); s = cv2.GaussianBlur(cv2.resize(tile(iron(), 100, 37), (w * k, h * k), interpolation=cv2.INTER_CUBIC), (0, 0), 1); d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / k; gy = cv2.Sobel(cv2.GaussianBlur(np.minimum(d, 5), (0, 0), 1.5), cv2.CV_64F, 0, 1); c = s * (1.3 + .5 * np.clip(gy * 1.2, -1, 1))[..., None] + 12; c, a = rim(c, m, 3); c, a = down(c, a, w, h); ring_bolt(c, a, 44, 17, 6, 1.); ring_bolt(c, a, 44, 43, 6, 1.); save('art/level_113/anvil.png', c, a)


def barrel():
    """A powder keg: staves of the painted planks, iron hoops, a scorched red band. 92 x 108."""
    w, h, k = 92, 108, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); x = X - 46; v = (Y - 54) / 50.; half = 42 - 8 * np.abs(v) ** 2.2; m = np.clip((half - np.abs(x)) * k + .5, 0, 1) * np.clip((Y - 5) * k, 0, 1) * np.clip((103 + 3 * np.sqrt(np.clip(1 - (x / 36) ** 2, 0, 1)) - Y) * k, 0, 1); u = np.clip(x / half, -1, 1); t = np.arcsin(u) / (np.pi / 2)
    g = np.rot90(grain(108 * 2, 64, 12, (54, 92, 146)), 1); g = cv2.resize(g, (128, h * k), interpolation=cv2.INTER_CUBIC); c = cv2.remap(g.astype(np.float32), ((t * .5 + .5) * 126).astype(np.float32), (Y * k).astype(np.float32), cv2.INTER_LINEAR).astype(float); seam = np.clip(1 - np.abs(np.mod(t * 4.5 + 9.25, 1) - .5) / .06, 0, 1); lit = .34 + .80 * np.sqrt(np.clip(1 - (u + .22) ** 2 / 1.5, 0, 1)) - .30 * np.clip(u, 0, 1) ** 2; c = c * (lit * (1 - .55 * seam))[..., None] * 1.15
    bulge = 5 * np.sqrt(np.clip(1 - u ** 2, 0, 1)); red = np.clip((13 - np.abs(Y - 51 - bulge)) * 1.2, 0, 1); lu = lum(c)[..., None] / 100; c = mix(c, np.array([34, 40, 176.]) * np.clip(lu * 1.25, .15, 1.4), red * .92)
    s = cv2.resize(iron()[1:8, 40:180], (w * k, h * k), interpolation=cv2.INTER_CUBIC)
    for y in (14, 33, 70, 91): q = np.clip((4.6 - np.abs(Y - y - bulge * (1 if y > 50 else .8))) * k * .6, 0, 1); e = (Y - y - bulge) / 4.6; c = c * (1 - .35 * np.clip(1 - np.abs(e - 1.3) / .8, 0, 1))[..., None]; c = mix(c, s * (lit * (1.75 - .6 * np.clip(e, -1, 1)))[..., None] + 14 * lit[..., None], q)
    top = np.clip((1 - (x / 34.) ** 2 - ((Y - 9) / 5.) ** 2) * 12, 0, 1); c = mix(c, np.array([24, 42, 66.]) * np.ones(c.shape), top); m = np.maximum(m, top); c, a = rim(c, m, 3); c, a = down(c, a, w, h); save('art/level_113/barrel.png', c, a)


def canopy():
    """The spark guard: a riveted plate with a rolled golden edge, hinged on its right at (206, 16). 222 x 36."""
    w, h = 222, 36; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); b = cv2.resize(bar(198, 20, 1.4), (198, 20), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 8, 8); r = down(rod(200, 8, 3), np.ones((24, 600)), 200, 8)[0]; put(c, a, r, np.ones(r.shape[:2]), 6, 3); c[11:13, 8:206] *= .5; c[27:30, 10:206] = c[27:30, 10:206] * .3 + 6; a[27:30, 10:206] = 1
    e = down(rod(14, 27, 3), np.ones((81, 42)), 14, 27)[0]; put(c, a, e, np.ones(e.shape[:2]), 2, 3); c, a = rim(c, a); ring_bolt(c, a, 206, 17, 12, 1.); ring_bolt(c, a, 206, 17, 4, .35); save('art/level_113/canopy.png', c, a)


def bed():
    """The flat trolley that carries the chest, 172 x 44, its boards at row 6."""
    w, h = 172, 44; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); g = cv2.resize(grain(320, 40, 9, (60, 94, 142)), (164, 15), interpolation=cv2.INTER_AREA) * 1.15; g[:, ::23] *= .4; put(c, a, g, np.ones(g.shape[:2]), 4, 3); b = cv2.resize(bar(168, 15, 1.35), (168, 15), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 2, 17); c[17:19, 2:170] *= .5
    for x in (40, 128): m = poly([(x - 17, 32), (x + 17, 32), (x + 9, 42), (x - 9, 42)], w, h, 1); c = mix(c, np.array([30, 34, 40.]) * np.ones(c.shape), m); a = np.maximum(a, m)
    c, a = rim(c, a)
    for x in (12, 84, 160): ring_bolt(c, a, x, 25, 5, .95)
    save('art/level_113/bed.png', c, a)


def vent():
    """The exhaust: a red iron pipe that ends in a wide mouth, scorched on the inside. 96 x 260."""
    w, h, k = 96, 260, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); x = X - 48; half = np.interp(Y, [0, 186, 206, 246, 250, 258], [19, 19, 22, 40, 43, 43]); m = np.clip((half - np.abs(x)) * k + .5, 0, 1) * (Y < 256 + 2 * (1 - (x / 43) ** 2)); u = x / half; g = ramp(); n = g.shape[0]; v = lum(cv2.remap(g.astype(np.float32), np.mod(Y * 1.4, g.shape[1] - 1).astype(np.float32), ((u * .5 + .5).clip(0, 1) * (n - 1)).astype(np.float32), cv2.INTER_LINEAR).astype(float)) / 140.
    c = np.array([30, 36, 178.]) * (v * (1 + .10 * fbm(h * k, w * k, 9, 7, 3)))[..., None] + np.array([60, 90, 120.]) * (np.clip(v - .9, 0, 1) * .8)[..., None]; soot = np.clip((Y - 196) / 60, 0, 1) * (.75 + .25 * fbm(h * k, w * k, 12, 9, 3)); c = c * (1 - .78 * soot)[..., None]
    for y in (10, 96, 182):
        q = np.clip((7 - np.abs(Y - y)) * k, 0, 1) * np.clip((24 - np.abs(x)) * k, 0, 1); b = cv2.remap(g.astype(np.float32), np.mod(X, g.shape[1] - 1).astype(np.float32), (np.clip(x / 48 + .5, 0, 1) * (n - 1)).astype(np.float32), cv2.INTER_LINEAR).astype(float); c = c * (1 - .5 * np.clip(1 - np.abs(Y - y - 10) / 5, 0, 1))[..., None]; c = mix(c, b * (1.15 - .06 * (Y - y))[..., None] * .8, q); m = np.maximum(m, q)
    lip = np.clip((5 - np.abs(Y - 252)) * k, 0, 1) * np.clip((44 - np.abs(x)) * k, 0, 1); c = mix(c, np.array([26, 30, 96.]) * (1.2 - .5 * np.abs(x) / 44)[..., None], lip); m = np.maximum(m, lip); c, a = rim(c, m, 3); save('art/level_113/vent.png', *down(c, a, w, h))


def rails():
    """Two rails on short sleepers, seen a little from above. 430 x 26."""
    w, h = 430, 26; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); g = cv2.resize(grain(200, 30, 5, (40, 62, 92)), (30, 18), interpolation=cv2.INTER_AREA)
    for x in range(12, w - 30, 52): m = poly([(x + 5, 3), (x + 25, 3), (x + 30, 23), (x, 23)], w, h, 1); q = np.zeros((h, w, 3)); q[4:22, x:x + 30] = g; c = mix(c, q, m * .9); a = np.maximum(a, m * .9)
    for y, t, l in ((5, 4, 1.25), (17, 6, 1.6)): b = cv2.resize(bar(w - 4, t, l), (w - 4, t), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 2, y); c[y + t:y + t + 2, 2:w - 2] *= .4
    save('art/level_113/rails.png', *rim(c, a))


def bucket():
    """The hanging tub: painted staves, iron hoops and a golden rim with two ears. 128 x 112, the middle of the rim at (64, 16)."""
    w, h, k = 128, 112, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); x = X - 64; half = np.interp(Y, [14, 108], [54, 42]); u = np.clip(x / half, -1, 1); low = 98 + 8 * np.sqrt(np.clip(1 - u ** 2, 0, 1)); m = np.clip((half - np.abs(x)) * k + .5, 0, 1) * np.clip((low - Y) * k, 0, 1) * (Y > 14); t = np.arcsin(u) / (np.pi / 2); g = np.rot90(grain(240, 64, 21, (56, 96, 150)), 1); g = cv2.resize(g, (128, h * k), interpolation=cv2.INTER_CUBIC)
    c = cv2.remap(g.astype(np.float32), ((t * .5 + .5) * 126).astype(np.float32), (Y * k).astype(np.float32), cv2.INTER_LINEAR).astype(float); seam = np.clip(1 - np.abs(np.mod(t * 5 + 10.25, 1) - .5) / .06, 0, 1); lit = .34 + .80 * np.sqrt(np.clip(1 - (u + .22) ** 2 / 1.5, 0, 1)) - .30 * np.clip(u, 0, 1) ** 2; c = c * (lit * (1 - .55 * seam))[..., None] * 1.2; bow = 8 * np.sqrt(np.clip(1 - u ** 2, 0, 1)); s = cv2.resize(iron()[1:8, 40:180], (w * k, h * k), interpolation=cv2.INTER_CUBIC)
    for y in (38, 82): q = np.clip((6 - np.abs(Y - y - bow)) * k * .6, 0, 1); e = (Y - y - bow) / 6.; c = c * (1 - .35 * np.clip(1 - np.abs(e - 1.3) / .8, 0, 1))[..., None]; c = mix(c, s * (lit * (1.75 - .6 * np.clip(e, -1, 1)))[..., None] + 14 * lit[..., None], q * m)
    e = (x / 54.) ** 2 + ((Y - 16) / 11.) ** 2; top = np.clip((1 - e) * 16, 0, 1); c = mix(c, np.array([20, 38, 60.]) * (.45 + .9 * np.clip((Y - 8) / 16, 0, 1))[..., None], top); g = ramp(); n = g.shape[0]; lip = np.clip((1.04 - e) * 14, 0, 1) * np.clip((e - .80) * 14, 0, 1); a = np.maximum(m, np.clip((1.04 - e) * 14, 0, 1)); gold = cv2.remap(g.astype(np.float32), np.mod(X * .9, g.shape[1] - 1).astype(np.float32), (np.clip(.25 + (Y - 5) / 26, 0, 1) * (n - 1)).astype(np.float32), cv2.INTER_LINEAR).astype(float); c = mix(c, gold, lip)
    c, a = rim(c, a, 3); c, a = down(c, a, w, h); ring_bolt(c, a, 9, 18, 7, 1.); ring_bolt(c, a, 119, 18, 7, 1.); save('art/level_114/bucket.png', c, a)
    w, h = 104, 24; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); e = ((X - 52) / 48.) ** 2 + ((Y - 12) / 9.) ** 2; a = np.clip((1 - e) * 14, 0, 1); c = np.array([214, 150, 40.]) * (.85 + .07 * np.sin(X * .22 + Y * .9) + .5 * np.clip(1 - np.abs(e - .8) / .2, 0, 1))[..., None] + 40; save('art/level_114/bucket_water.png', *down(np.clip(c, 0, 255), a, w, h))


def spout():
    """The bronze funnel under the tank, 72 x 92."""
    w, h = 72, 92; c, a, Y, X, k = turned([(0, 30), (8, 31), (12, 27), (34, 15), (40, 18), (46, 18), (50, 14), (76, 14), (79, 19), (90, 19), (92, 17)], w, h, seed=12); v = lum(c)[..., None]; c = (c * .40 + v * np.array([.50, .74, .90]) * .56) * .84; c = c * (1 - .85 * np.clip((Y - 87) / 4, 0, 1) * np.clip(15 - np.abs(X), 0, 1))[..., None]; c, a = rim(c, a, 2); save('art/level_114/spout.png', *down(c, a, w, h))


def tap():
    """The small tap in the side of the tank, its mouth down at (34, 56). 56 x 60."""
    g = ramp()[:, :230]; v = lum(g)[..., None]; q = (g * .40 + v * np.array([.50, .74, .90]) * .52) * .84; L = Layer(); c, a, _ = ribbon(np.vstack([[(100., 112.), (118, 112)], curve([(120, 112), (130, 114), (135, 122), (136, 130)], 12), [(136, 146.)]]), q, 18); L.put(c * 0 + 8, np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((3, 3))), (0, 0), .8), 0, 1) * .9); L.put(c, a); C, A = L.rgb()[92:152, 102:158].copy(), L.a[92:152, 102:158].copy()
    b = down(rod(9, 28, 3, .8), np.ones((84, 27)), 9, 28)[0]; put(C, A, b, np.ones(b.shape[:2]), 2, 6); b = down(rod(26, 8, 3, .8), np.ones((24, 78)), 26, 8)[0]; put(C, A, b, np.ones(b.shape[:2]), 21, 49); save('art/level_114/tap.png', C, A)


def track():
    """The iron rail the bucket runs along, 640 x 26, with a golden stop at the far end."""
    w, h = 640, 26; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); b = cv2.resize(bar(634, 13, 1.3), (634, 13), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 3, 7); r = cv2.resize(bar(634, 4, 1.9), (634, 4), interpolation=cv2.INTER_AREA); put(c, a, r, np.ones(r.shape[:2]), 3, 4); c, a = rim(c, a)
    for x in (12, 628): ring_bolt(c, a, x, 13, 9, 1.)
    save('art/level_114/track.png', c, a)


def yoke():
    """The carriage between the two rollers and the ropes of the tub: a trapezoid of riveted iron, 136 x 78, its axles at row 10, the ropes at row 66."""
    w, h, k = 136, 78, 3; m = poly([(14, 8), (122, 8), (132, 58), (132, 74), (4, 74), (4, 58)], w, h, k, .8); hole = poly([(46, 24), (90, 24), (97, 52), (39, 52)], w, h, k, .8); s = cv2.GaussianBlur(cv2.resize(tile(iron()[1:8], 136, 78), (w * k, h * k), interpolation=cv2.INTER_CUBIC), (0, 0), 1); Y = np.mgrid[0:h * k, 0:w * k][0] / float(k); f = m * (1 - hole); d = cv2.distanceTransform((f > .5).astype(np.uint8), cv2.DIST_L2, 5) / k; gy = cv2.Sobel(cv2.GaussianBlur(np.minimum(d, 5), (0, 0), 1.5), cv2.CV_64F, 0, 1); c = s * (1.45 - .5 * Y / h + .5 * np.clip(gy * 1.2, -1, 1))[..., None] + 10; c = mix(c, c * 0 + np.array([16, 13, 13.]), hole); c, a = rim(c, m, 3); c, a = down(c, a, w, h)
    f = turned([(0, 27), (5, 28), (9, 24), (26, 13), (32, 15), (44, 15)], 60, 44, seed=13); fc, fa = down(f[0], f[1], 60, 44); put(c, a, fc * .9, fa, 38, 18)  # the funnel that leads the water through
    b = cv2.resize(bar(128, 13, 1.5), (128, 13), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 4, 60)
    for x in (13, 123): ring_bolt(c, a, x, 66, 6, 1.)
    save('art/level_114/yoke.png', c, a)


def treadle():
    """The plate he has to stand on, seen a little from above: boards in a golden frame with one boot print. 124 x 36, boots at row 12."""
    w, h, k = 124, 36, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); m = poly([(14, 3), (110, 3), (122, 21), (2, 21)], w, h, k); g = cv2.resize(grain(260, 40, 15, (62, 98, 146)), (w * k, h * k), interpolation=cv2.INTER_CUBIC) * 1.2; seam = np.clip(1 - np.abs(np.mod((X - 62) / (48 + (Y - 3) * .67) * 3.5 + 10, 1) - .5) / .05, 0, 1); c = g * (1 - .6 * seam)[..., None]; q = lambda x, y, rx, ry: np.clip((1 - np.hypot((X - x) / rx, (Y - y) / ry)) * 8, 0, 1); sole = np.maximum.reduce([q(52, 15, 7, 4), q(53, 8.5, 5.5, 2.6), q(74, 15, 7, 4), q(73, 8.5, 5.5, 2.6)]); c = mix(c, np.array([60, 170, 230.]) * np.ones(c.shape), sole * .9); a = m.copy(); r = rod(120, 11, k); c[21 * k:21 * k + r.shape[0], 2 * k:2 * k + r.shape[1]] = r; a[21 * k:32 * k, 2 * k:122 * k] = 1; c, a = rim(c, a, 2); save('art/level_114/treadle.png', *down(c, a, w, h))


def button():
    """The floor button of board 114, cut out of the paintings: the cap is the stone
    of level 5 with a golden rod from the pins along its edges, worn boot marks in
    the top, and the ring of a pin at its side for the rope. button_plain is the
    same for a thing instead of a person: no boots, no ring."""
    k = 4; rgba = lambda p: cv2.imread(os.path.join(ROOT, p), -1).astype(float)
    pin, slab, twine = rgba('art/shared/pin_long.png'), rgba('art/level_14/stone.png'), rgba('art/shared/rope.png')
    big = lambda v, w, h: cv2.resize(v, (w, h), interpolation=cv2.INTER_CUBIC)
    def canvas(w, h):
        Y, X = np.mgrid[0:h * k, 0:w * k] / float(k)
        return X, Y, np.zeros((h * k, w * k, 3)), np.zeros((h * k, w * k))
    def gold(length, thick):
        """A piece of the painted rod, lying."""
        g = pin[56:80, 60:470, :3]; return np.clip(big(tile(g, max(int(length * 24 / thick), 4), 24), int(length * k), int(thick * k)), 0, 255)
    def stone_(w, h, flip=False):
        g = slab[84:160, 14:182, :3]; g = g[:, ::-1] if flip else g; return np.clip(big(tile(g, max(int(w * 1.25), 4), min(int(h * 1.25) + 1, 76)), int(w * k), int(h * k)), 0, 255)
    def ring(size, neck, turn=0):
        """The painted ring of a pin with the rope tied to its top. neck turns it before that."""
        r = neck(pin[4:130, 548:676]); n = int(size * k); r = np.clip(cv2.resize(r, (n, n), interpolation=cv2.INTER_AREA), 0, 255); c, a = r[..., :3].copy(), r[..., 3] / 255.
        Y, X = (np.mgrid[0:n, 0:n] + .5) / n; w = big(twine[20:44, :, :3], int(n * .30), int(n * .36)); y0, x0 = 0, int(n * .35); m = np.zeros((n, n)); m[y0:y0 + w.shape[0], x0:x0 + w.shape[1]] = 1; f = c.copy(); f[y0:y0 + w.shape[0], x0:x0 + w.shape[1]] = w * 1.06
        c = mix(c, f, m); a = np.maximum(a, m); return (np.rot90(c, turn).copy(), np.rot90(a, turn).copy())
    # The frame. Its corner lies at (252, 1304) on the board.
    w, h = 156, 40; X, Y, c, a = canvas(w, h)
    top = poly([(20, 2), (136, 2), (154, 26), (2, 26)], w, h, k); hole = poly([(28, 6), (128, 6), (142, 23), (14, 23)], w, h, k)
    s = big(tile(iron()[1:8], 60, 7), w * k, h * k); c = mix(c, s * .95 + 14, top); c = mix(c, c * 0 + np.array([8, 7, 7.]), hole); a = top.copy()
    c, a = rim(c, a, 3); save('art/level_114/button_frame.png', *down(c, a, w, h))
    # The iron bar in front, at (252, 1329).
    w, h = 156, 16; X, Y, c, a = canvas(w, h); f = big(bar(152, 12, 1.05), 152 * k, 12 * k); c[2 * k:14 * k, 2 * k:154 * k] = f; a[2 * k:14 * k, 2 * k:154 * k] = 1
    c, a = rim(c, a, 3); save('art/level_114/button_bar.png', *down(c, a, w, h))
    # The cap, at (240, 1279) while nobody stands on it.
    w, h = 170, 60; X, Y, c, a = canvas(w, h); L, R = 28, 152
    top = poly([(L + 13, 4), (R - 13, 4), (R, 22), (L, 22)], w, h, k); face = poly([(L, 22), (R, 22), (R, 59), (L, 59)], w, h, k); inner = poly([(L + 18, 6.6), (R - 18, 6.6), (R - 9, 19), (L + 9, 19)], w, h, k)
    g = np.array([40, 142, 222.]) * (1.10 - .34 * (Y - 4) / 18 + .30 * np.exp(-((X - 66) / 26) ** 2))[..., None]; c = mix(c, g, top)
    src = np.float32([[0, 0], [124 * k, 0], [124 * k, 40 * k], [0, 40 * k]]); dst = np.float32([[L + 13, 4], [R - 13, 4], [R, 22], [L, 22]]) * k
    lying = cv2.warpPerspective(stone_(124, 40), cv2.getPerspectiveTransform(src, dst), (w * k, h * k), flags=cv2.INTER_LINEAR); c = mix(c, lying * np.array([1.0, 1.22, 1.42]) * 1.30 + 10, inner)
    lip = np.clip(cv2.GaussianBlur(inner, (0, 0), k * .5) - cv2.erode(inner, np.ones((2 * k + 1, 2 * k + 1))), 0, 1); c = mix(c, c * .35, lip * .8)
    wall = np.zeros_like(c); wall[22 * k:59 * k, L * k:R * k] = stone_(R - L, 37, True); c = mix(c, wall * (1.18 - .45 * np.clip((Y - 22) / 30, 0, 1))[..., None] * np.array([.95, 1.04, 1.12]), face)
    # Golden straps at both corners, so that it never sinks into the floor for the eye.
    for x in (L, R - 9): c[22 * k:59 * k, x * k:(x + 9) * k] = np.rot90(gold(37, 9)) * (1.05 - .40 * np.linspace(0, 1, 37 * k))[:, None, None]
    c[20 * k:28 * k, (L - 1) * k:(R + 1) * k] = gold(R - L + 2, 8) * 1.08; a = np.maximum(top, face); a[20 * k:28 * k, (L - 1) * k:(R + 1) * k] = 1
    # Boot marks, worn into the stone: two soles on their way to the right, one a
    # step ahead. Broad front, narrow waist, a heel behind a gap.
    plain = c.copy(); q = lambda x, y, rx, ry: np.clip((1 - np.hypot((X - x) / rx, (Y - y) / ry)) * 9, 0, 1)
    def sole(x, y):
        waist = np.clip((3.0 - np.abs(X - x - 1) / 2.6) * 3, 0, 1) * np.clip((2.0 - np.abs(Y - y)) * 3, 0, 1)
        return np.maximum.reduce([q(x + 10, y, 12, 3.5), waist, q(x - 13, y, 6.0, 3.0)]) * (1 - np.clip((.8 - np.abs(X - x + 7.6)) * 3, 0, 1))
    soles = lambda dy: np.maximum(sole(80, 9.0 + dy), sole(98, 16.6 + dy))
    c = mix(c, np.array([70, 170, 240.]) * np.ones(c.shape), soles(.9) * .8); c = mix(c, np.array([12, 17, 26.]) * np.ones(c.shape), soles(0) * .95)
    pc, pa = rim(plain, a.copy(), 3); save('art/shared/button_plain.png', *down(pc, pa, w, h))
    c, a = rim(c, a, 3)
    rc, ra = ring(28, np.fliplr); put(c, a, rc, ra, 2 * k, 8 * k); save('art/level_114/button.png', *down(c, a, w, h))
    # The ring at the other end, on the carriage of the tub. The rope comes from the right.
    w, h = 27, 27; rc, ra = ring(27, lambda r: np.rot90(r), 3); save('art/level_114/button_knot.png', *down(rc, ra, w, h))


def hand():
    """The golden hand of the lesson, a casting like the knobs of the room. The tip
    of its finger is at (30, 18)."""
    w, h, k = 150, 182, 4; wear = np.clip(cv2.GaussianBlur(np.random.default_rng(5).normal(0, 1, (h * k, w * k)), (0, 0), 5) * 1.5, -.16, .16)[..., None] + 1; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); out = np.zeros((h * k, w * k, 3)); al = np.zeros((h * k, w * k))
    def seg(x0, y0, x1, y1, r0, r1):
        dx, dy = x1 - x0, y1 - y0; t = np.clip(((X - x0) * dx + (Y - y0) * dy) / (dx * dx + dy * dy), 0, 1); return r0 + (r1 - r0) * t - np.hypot(X - x0 - dx * t, Y - y0 - dy * t)
    def lay(d, reach, tone=1.):
        """One part from its signed distance: a round golden body with light from the upper left."""
        nonlocal out, al
        m = np.clip(d * k + .5, 0, 1); z = np.sqrt(np.clip(1 - np.clip(1 - d / reach, 0, 1) ** 2, 0, 1)); gy, gx = np.gradient(cv2.GaussianBlur(z * reach, (0, 0), k * .9), 1. / k); n = np.sqrt(gx ** 2 + gy ** 2 + 1); l = np.clip((-.18 * gx + .86 * gy + .58) / n, 0, 1.2)
        c = np.array([26, 122, 214.]) * (.22 + 1.12 * l)[..., None] * tone * wear + np.array([130, 200, 190.]) * (np.clip(l - .86, 0, 1) * 3.2)[..., None] * tone
        line = np.clip((2.0 - d) * 1.4, 0, 1) * np.clip(d * k + 1.5, 0, 1); c = c * (1 - .80 * line)[..., None]; out = mix(out, c, m); al = np.maximum(al, m)
    lay(np.maximum(seg(98, 132, 110, 152, 25, 25), -999), 13, .62)                         # cuff
    lay(seg(94, 126, 98, 134, 29, 29), 7, 1.02)                                            # its ring
    lay(seg(80, 92, 92, 116, 27, 26), 17)                                                  # back of the hand
    lay(seg(30 + 6, 18 + 10, 74, 86, 10.2, 13.0), 11)                                      # pointing finger
    for x0, y0, x1, y1, r in ((92, 66, 84, 88, 12.0), (108, 76, 98, 98, 11.4), (119, 90, 109, 110, 10.4)): lay(seg(x0, y0, x1, y1, r, r), 11)   # folded fingers
    lay(seg(50, 96, 78, 112, 9.4, 13), 10)                                                 # thumb
    c, a = rim(out, al, 4); save('art/glimpse/hand.png', *down(c, a, w, h))


def links():
    """The painted chain of the shared folder, lying, for links that run along points."""
    c = cv2.imread(os.path.join(ROOT, 'art/shared/chain.png'), -1); cv2.imwrite(os.path.join(ROOT, 'art/shared/chain_along.png'), np.rot90(c, 1))


def beads():
    """The marks of the look ahead: golden beads like the knobs of the room, a
    golden tip, and the same two in water."""
    for name, tone, light in (('bead', (52, 168, 250.), (170, 225, 255.)), ('drop', (235, 180, 60.), (255, 245, 200.))):
        n, k = 20, 6; Y, X = (np.mgrid[0:n * k, 0:n * k] + .5) / k - n / 2.; r = 7.; R = np.hypot(X, Y); z = np.sqrt(np.clip(1 - (R / r) ** 2, 0, 1)); l = np.clip(.42 + .75 * (z * .55 - X / r * .30 - Y / r * .5), .16, 1.25); c = l[..., None] * np.array(tone) * 1.12; c = c + np.exp(-(np.hypot(X / r + .32, Y / r + .40) / .27) ** 2)[..., None] * (np.array(light) - c) * .9
        c, a = rim(c, np.clip((r - R) * k + .5, 0, 1), 8); save(f'art/glimpse/{name}.png', *down(c, a, n, n))
        w, h, k = 48, 52, 5; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); up = poly([(4, 6), (24, 13), (24, 47)], w, h, k); lo = poly([(24, 13), (44, 6), (24, 47)], w, h, k); t = (Y - 6) / 41.
        c = mix(np.zeros(X.shape + (3,)), np.array(tone) * (1.32 - .30 * t)[..., None] + 14, up); c = mix(c, np.array(tone) * (.74 - .20 * t)[..., None], lo); a = np.maximum(up, lo); edge = np.clip(a - cv2.erode(a, np.ones((9, 9))), 0, 1); c = mix(c, np.array(light) * np.ones(c.shape), edge * np.clip(1.1 - X / 40, 0, .8))
        c, a = rim(c, a, 9); save(f'art/glimpse/{name}_tip.png', *down(c, a, w, h))


def road():
    """The short wooden stretch of the road, 96 x 58, boots at row 13. The script takes it apart plank by plank."""
    q = load('art/level_15/planks.png')[:, 158:254]; c, a = q[..., :3] * 1.1, q[..., 3] / 255; save('art/level_115/road.png', *rim(c, a))


def cord():
    """Fuse cord lying down, to repeat along a line. 96 x 8."""
    w, h, k = 96, 8, 4; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); y = (Y - 4) / 3.4; m = np.clip((1 - np.abs(y)) * 6, 0, 1); l = 1.1 - .45 * y - .5 * y ** 2 - .34 * (np.mod(X + Y * 1.2, 6) < 1.6); save('art/level_113/cord.png', *down(np.array([96, 158, 206.]) * np.clip(l, .15, 1.4)[..., None], m, w, h))


def lantern_(): lantern()


def cleat():
    """The golden bollard a ferry is moored to, 30 x 34. It stands at (15, 33)."""
    w, h = 30, 34; c, a, Y, X, k = turned([(0, 3), (2, 9), (6, 12), (9, 11), (12, 7), (20, 6), (25, 8), (28, 13), (34, 14)], w, h, seed=5); c, a = rim(c, a, 2); save('art/level_117/cleat.png', *down(c, a, w, h))


def lockbox():
    """The golden box on the perch that a key opens, 62 x 58, its keyhole at (31, 26)."""
    w, h, k = 62, 58, 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); c, a = np.zeros((h * k, w * k, 3)), np.zeros((h * k, w * k)); s = cv2.GaussianBlur(cv2.resize(tile(iron(), 100, 37), (w * k, h * k), interpolation=cv2.INTER_CUBIC), (0, 0), 1); m = poly([(5, 8), (57, 8), (59, 56), (3, 56)], w, h, k); c = mix(c, s * (1.5 - .5 * Y / h)[..., None] + 10, m); a = m.copy()
    for y, t in ((3, 10), (48, 9)): r = rod(56, t, k, 1.05); c[y * k:y * k + r.shape[0], 3 * k:59 * k] = r; a[y * k:y * k + r.shape[0], 3 * k:59 * k] = 1
    d = np.hypot(X - 31, Y - 29); g = np.array([60, 150, 214.]) * np.clip(1.15 - (Y - 29) / 40 - (X - 31) / 60, .4, 1.5)[..., None]; c = mix(c, g, np.clip((14 - d) * k, 0, 1)); c = mix(c, np.array([150, 96, 20.]) * np.ones(c.shape), np.clip((10 - d) * k, 0, 1)); hole = np.maximum(np.clip((3.6 - np.hypot(X - 31, Y - 26)) * k, 0, 1), np.clip((2 + (Y - 26) * .18 - np.abs(X - 31)) * k, 0, 1) * (Y > 26) * (Y < 35)); c = mix(c, c * 0 + 8, hole); c, a = rim(c, a, 3); save('art/level_118/lockbox.png', *down(c, a, w, h))


def seal():
    """The iron lid of the flood gate with its golden clasp, 74 x 32, hinged at (5, 9)."""
    w, h = 74, 32; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); b = cv2.resize(bar(70, 15, 1.5), (70, 15), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 2, 3); r = down(rod(70, 6, 3), np.ones((18, 210)), 70, 6)[0]; put(c, a, r, np.ones(r.shape[:2]), 2, 15); c, a = rim(c, a); ring_bolt(c, a, 37, 17, 10, 1.); ring_bolt(c, a, 37, 17, 4, .3); ring_bolt(c, a, 7, 10, 5, .95); save('art/level_119/seal.png', c, a)


def seat():
    """The winch's car: an iron bed with two golden plates to stand on, 176 x 44, its top at row 7."""
    w, h = 176, 44; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); b = cv2.resize(bar(172, 22, 1.4), (172, 22), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 2, 12)
    for x in (10, 98): r = down(rod(68, 10, 3, 1.1), np.ones((30, 204)), 68, 10)[0]; put(c, a, r, np.ones(r.shape[:2]), x, 4); c[14:17, x:x + 68] *= .5
    c, a = rim(c, a)
    for x in (10, 88, 166): ring_bolt(c, a, x, 25, 6, .95)
    for x in (44, 132): m = np.clip(12 - np.hypot(XX[:h, :w] - x, YY[:h, :w] - 33), 0, 1); c = mix(c, np.array([26, 30, 36.]) * np.ones(c.shape), m * (YY[:h, :w] > 33)); a = np.maximum(a, m * (YY[:h, :w] > 33) * .95)
    save('art/level_120/car.png', c, a)


def chute():
    """The key's golden chute, 84 x 74: a funnel on an arm that hangs from the right wall. The arm turns at (80, 12)."""
    w, h = 84, 66; c, a, Y, X, k = turned([(0, 27), (5, 28), (8, 25), (30, 12), (34, 10), (52, 10), (56, 13), (62, 13), (66, 13)], 60, h, seed=6); c, a = rim(c, a, 2); c, a = down(c, a, 60, h); C, A = np.zeros((h, w, 3)), np.zeros((h, w)); b = cv2.resize(bar(38, 11, 1.4), (38, 11), interpolation=cv2.INTER_AREA); put(C, A, b, np.ones(b.shape[:2]), 44, 6); C, A = rim(C, A); put(C, A, c, a, 0, 2); ring_bolt(C, A, 77, 12, 6, 1.); save('art/level_120/chute.png', C, A)


def sheet(files, out, z=2, bg=(60, 50, 48), wide=1900):
    """Several pictures side by side on the colour of the wall, for a look."""
    rows, row, x = [], [], 0
    for f in files:
        i = load('art/' + f); i = i[..., :3] * i[..., 3:] / 255 + np.array(bg, float) * (1 - i[..., 3:] / 255) if i.shape[2] == 4 else i + np.array(bg, float); i = cv2.resize(np.clip(i, 0, 255).astype(np.uint8), None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC)
        if x + i.shape[1] > wide: rows.append(row); row, x = [], 0
        row.append(i); x += i.shape[1] + 10
    rows.append(row); out_ = []
    for r in rows: h = max(i.shape[0] for i in r); q = np.hstack([np.pad(i, ((0, h - i.shape[0] + 8), (0, 10), (0, 0))) for i in r]); out_.append(np.pad(q, ((0, 0), (0, max(0, wide + 60 - q.shape[1])), (0, 0))))
    m = max(o.shape[1] for o in out_); cv2.imwrite(out, np.vstack([np.pad(o, ((0, 0), (0, m - o.shape[1]), (0, 0))) for o in out_]))


ALL = {f.__name__: f for f in (key_beam, lift, collar, lantern_, deck, plank, tongue, shield, pipe, pads, beam_, scale_wheel, pulley, pan, dial, needle, pawl, flap, sandbag, drum, tooth, anvil, barrel, canopy, bed, vent, rails, cord, bucket, spout, tap, track, yoke, treadle, button, hand, links, beads, road, cleat, lockbox, seal, seat, chute)}
if __name__ == '__main__':
    for n in sys.argv[1:] or ALL: ALL[n]()

