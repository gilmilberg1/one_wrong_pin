"""Board 109, Dinner Bell. No painting shows it. The giant's hall gets a barred
recess on the right, a shorter pit under a plank hatch, and a bell in the arch.
Bell, bars and fish have no painting to come from and are drawn here."""
from kit import *
import level_15
from level_15 import clean, OUTER
D = 'art/level_109/'
UP = 66
FLOOR = 1165               # 1099 in the painting
PIT = (215, 450)
CAGE = (612, 1.04, 778)    # centre, scale and top of the frame


def columns(c, top):
    """Shorter ledge and pit on the left, a long floor on the right."""
    X = XX[0]; src = np.where(X < PIT[0], X + 262 - PIT[0], np.interp(X, [PIT[0], PIT[1]], [262, 655])); src = np.where(X < 60, X, np.where(X < PIT[0], np.interp(X, [60, 150, PIT[0]], [60, 197, 262]), src))
    right = np.interp(X, [450, 552, 640, 728, 941], [655, 757, 694, 757, 941]); src = np.where(X >= PIT[1], right, src)
    o = c[:, np.clip(np.round(src), 0, W - 1).astype(int)]; return mix(c, o, box(-9, top, W + 9, H + 9))


def hall():
    c = np.roll(clean(), UP, 0); a = np.roll(np.clip(cv2.GaussianBlur(cv2.dilate(shape(OUTER, 0), np.ones((13, 13))), (0, 0), 4), 0, 1), UP, 0)
    o = columns(c, FLOOR - 3)
    # wall behind the old ledge tops, floor strip on the new part
    top = c[FLOOR - 3:FLOOR + 7, 700:760]; strip = np.hstack([top, top[:, ::-1]] * 4)[:, :431]; o[FLOOR - 3:FLOOR + 7, 450:858] = strip[:, :408]
    base = o
    level_15.LEDGE = FLOOR - 2; level_15.ALCOVE = (CAGE[0], CAGE[2], CAGE[1]); g, ga, h = level_15.alcove(); return base, a, g, ga, h


def den(h):
    """What lies behind the bars: old bricks in a little warm light, and its floor."""
    from gallery import back_wall
    w = back_wall(21) * np.clip(.62 + 1.0 * np.exp(-(((XX - CAGE[0]) / 150) ** 2 + ((YY - 1120) / 170) ** 2)), 0, 2)[..., None] * np.array([1.0, .95, 1.0]); f = ref(15)[1106 - 7:1106 + 3, 700:760] * .8; f = np.hstack([f, f[:, ::-1]] * 4); x0, x1, y0 = CAGE[0] - 146, CAGE[0] + 146, 790
    w[FLOOR - 14:FLOOR - 4, x0:x1] = f[:, :x1 - x0] * .62; w[FLOOR - 4:FLOOR + 4] *= .3; w = w * np.clip(.35 + (YY - 790) / 160, .3, 1)[..., None]; save(D + 'den.png', w[y0:FLOOR + 2, x0:x1])


def ramp():
    """Colours across a round golden bar, from the painted pins: top edge to bottom edge."""
    p = load('art/shared/pin_long.png'); q = p[:, 120:360]; a = q[..., 3].mean(1); r = np.where(a > 200)[0]; return q[r[0]:r[-1] + 1, :, :3]


def turned(profile, w, h, squash=.13, seed=3):
    """A body of revolution in painted gold. profile gives the radius at every row."""
    k = 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); X = X - w / 2.; r = np.interp(Y, *zip(*profile)); r = np.maximum(r, .01); u = np.clip(X / r, -1, 1); g = ramp(); n = g.shape[0]; row = (.5 + .5 * np.sin(np.arcsin(u) * .96)) * (n - 1); col = np.mod(Y * 1.7 + 30 * fbm(h * k, w * k, 60, seed, 2), g.shape[1] - 1)
    c = cv2.remap(g.astype(np.float32), col.astype(np.float32), row.astype(np.float32), cv2.INTER_LINEAR).astype(float); sl = np.gradient(cv2.GaussianBlur(r, (0, 0), 1.5), axis=0) * k; c = c * np.clip(.96 - .30 * np.clip(sl, -1.2, 1.6), .35, 1.45)[..., None] * (1 + .05 * fbm(h * k, w * k, 5, seed + 1, 2))[..., None]; a = np.clip((r - np.abs(X)) * k + .5, 0, 1); return c, a, Y, X, k


def bell():
    w, h = 150, 168; prof = [(0, 9), (13, 9), (14, 17), (20, 19), (23, 24), (30, 33), (42, 41), (70, 47), (100, 53), (122, 61), (136, 70), (143, 73), (150, 73), (152, 71), (168, 71)]; c, a, Y, X, k = turned(prof, w, h); a = a * (Y < 151 + 5 * (1 - (X / 73) ** 2).clip(0))
    for y in (48, 56, 116, 124): band = np.exp(-((Y - y - 3.2 * np.sqrt(np.clip(1 - (X / 62) ** 2, 0, 1))) / 1.1) ** 2); c = c * (1 - .55 * band)[..., None] + np.roll(band, 3 * k // 2, 0)[..., None] * 36
    # the dark opening below the lip and the clapper in it
    e = (X / 66) ** 2 + ((Y - 153) / 7.) ** 2; m = np.clip((1 - e) * 14, 0, 1); c = mix(c, np.array([10, 22, 38.]) * np.ones(c.shape), m); a = np.maximum(a, m); q = np.hypot(X, Y - 158); ball = np.clip((9 - q) * k, 0, 1); c = mix(c, np.array([30, 96, 160.]) * np.clip(1.1 - (Y - 154) / 14 - X / 26, .25, 1.6)[..., None], ball); a = np.maximum(a, ball)
    # hanging eye
    d = np.hypot(X, Y - 7); eye = np.clip((3 - np.abs(d - 6)) * k, 0, 1) * (Y < 14); a = np.where(Y < 13, eye, a); s = lambda v: cv2.resize(v, (w, h), interpolation=cv2.INTER_AREA); al = s(a); o = s(c * a[..., None]) / np.maximum(al, 1e-3)[..., None]; save(D + 'bell.png', o, al)


def bars():
    """The cage door: upright iron bars with spear points. Its beam stays behind the arch."""
    w, h = 284, 372; k = 3; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); c = np.zeros((h * k, w * k, 3)); a = np.zeros((h * k, w * k)); n = fbm(h * k, w * k, 7, 5, 3)
    for i in range(5):
        x = 26 + i * 58; r = np.interp(Y, [0, 300, 301, 304, 311, 314, 316, 334, 338, 370], [6, 6, 6, 9.5, 9.5, 6, 6, 11, 11, .2]); u = np.clip((X - x) / r, -1, 1); m = np.clip((r - np.abs(X - x)) * k + .5, 0, 1) * (Y < 370); z = np.sqrt(np.clip(1 - u ** 2, 0, 1)); l = .20 + .55 * z - .30 * u + .55 * np.exp(-((u + .42) / .20) ** 2) + .07 * n; spear = Y > 316; l = np.where(spear, .42 - .22 * np.sign(u) + .06 * n + .3 * np.exp(-(u / .10) ** 2), l)
        rust = np.clip(n - .7, 0, 1)[..., None] * .6; metal = np.array([142, 134, 130.]) * (1 - rust) + np.array([70, 104, 158.]) * rust; b = metal * np.clip(l, .08, 1.5)[..., None]; sh = np.clip((r + 2 - np.abs(X - x)) * k / 2, 0, 1) * .8 * (Y < 366); c = c * (1 - sh * (1 - m))[..., None]; a = np.maximum(a, sh); c = mix(c, b, m); a = np.maximum(a, m)
    s = lambda v: cv2.resize(v, (w, h), interpolation=cv2.INTER_AREA); al = s(a); save(D + 'bars.png', s(c * a[..., None]) / np.maximum(al, 1e-3)[..., None], al)


def fish():
    """A fat blue river fish, lying on its side with its mouth to the right."""
    w, h = 150, 84; k = 5; Y, X = np.mgrid[0:h * k, 0:w * k] / float(k); top = np.interp(X, [30, 40, 60, 85, 108, 126, 138, 144], [35, 31, 20, 14, 17, 27, 37, 44]); low = np.interp(X, [30, 40, 60, 85, 108, 126, 138, 144], [47, 50, 60, 67, 65, 58, 50, 45]); f = lambda v: cv2.GaussianBlur(v, (0, 0), 4 * k); top, low = f(top), f(low); v = (Y - top) / np.maximum(low - top, 1); inside = lambda g=0.: np.clip(np.minimum(np.minimum(Y - top + g, low - Y + g), np.minimum(X - 33 + g, 143.5 - X + g)) * k * .7 + .5, 0, 1)
    # scales: rows of overlapping discs that follow the body
    body = inside(); sy = (v - .5) * 9.5; sx = X / 6.6; best = np.zeros(X.shape); sc = np.zeros(X.shape)
    for row in range(-6, 7):
        off = .5 * (row % 2); cx = np.round(sx - off) + off; d = np.hypot((sx - cx) * 1.02, (sy - row) * .62 + 0); m = d < .66; sc = np.where(m, np.clip(1 - np.abs(d - .60) / .09, 0, 1), sc)
    ridge = sc * np.clip((116 - X) / 10, 0, 1) * np.clip((X - 40) / 10, 0, 1); lit = np.clip(1.22 - 1.05 * np.clip(v, 0, 1) ** 1.2, .2, 1.3) + .35 * np.exp(-((v - .22) / .10) ** 2); n = fbm(h * k, w * k, 9, 4, 3)
    back = np.array([150, 104, 30.]); side = np.array([214, 176, 92.]); belly = np.array([206, 226, 236.]); t = np.clip((v - .12) / .38, 0, 1)[..., None]; q = np.clip((v - .52) / .26, 0, 1)[..., None]; col = back * (1 - t) + side * t; col = col * (1 - q) + belly * q; col = col * (1 + .06 * n)[..., None]; c = col * (.42 + .62 * lit)[..., None] * (1 - .46 * ridge * (1 - .5 * q[..., 0]))[..., None]; c = c + (np.roll(ridge, -k, 1) * (1 - ridge) * np.clip(1 - v * 1.4, 0, 1))[..., None] * np.array([70, 60, 30.])
    # spots on the back, gill cover, mouth
    for x, y, r in ((62, 27, 3.2), (74, 22, 2.6), (87, 24, 3.4), (99, 21, 2.4), (80, 31, 2.2), (68, 35, 2.0), (93, 32, 2.2)): m = np.clip((r - np.hypot(X - x, (Y - y) * 1.2)) * 2, 0, 1); c = c * (1 - .5 * m)[..., None]
    g = np.abs(np.hypot((X - 104) / 1., (Y - 41) / 1.55) - 13); gill = np.clip(1 - g / 1.1, 0, 1) * (X > 104) * (np.abs(Y - 41) < 19); c = c * (1 - .75 * gill)[..., None] + (np.roll(gill, 2 * k, 1) * (1 - gill))[..., None] * 40; mo = np.clip(1.3 - np.abs(Y - 46.5 - .012 * (X - 144) ** 2), 0, 1) * (X > 127); c = c * (1 - .8 * mo)[..., None]
    alpha = body.copy(); outline = np.clip(inside(1.6) - body, 0, 1)
    def fin(points, root, tone, behind=True):
        nonlocal c, alpha
        s = 1; p = curve(points + [points[0]], 90) if len(points) > 3 else np.array(points); m = np.zeros(X.shape, np.uint8); cv2.fillPoly(m, [np.round(p * k * 16).astype(np.int32)], 255, cv2.LINE_AA, 4); m = cv2.GaussianBlur(m / 255., (0, 0), .8); rim = np.clip(cv2.GaussianBlur(cv2.dilate(m, np.ones((2 * k + 3, 2 * k + 3))), (0, 0), 1), 0, 1); ang = np.arctan2(Y - root[1], X - root[0]); rad = np.hypot(X - root[0], Y - root[1]); ray = .5 + .5 * np.sin(ang * 34 + .3 * n); b = np.array(tone, float) * (.62 + .42 * ray + .012 * (24 - rad))[..., None]
        if behind: ma, ra = m * (1 - body), rim * (1 - body)
        else: ma, ra = m, rim
        c = mix(c, c * 0 + np.array([30, 20, 8.]), ra * (1 - ma)); c = mix(c, b, ma); alpha = np.maximum(alpha, np.maximum(ma, ra * .92))
    orange = (44, 128, 224)
    fin([(36, 41), (22, 24), (8, 12), (5, 16), (12, 32), (15, 41), (11, 52), (4, 68), (8, 72), (24, 58)], (42, 41), orange); fin([(62, 21), (70, 6), (88, 3), (104, 9), (106, 18), (86, 20)], (92, 44), orange); fin([(66, 60), (60, 74), (70, 77), (82, 66)], (80, 48), orange); fin([(96, 47), (82, 48), (72, 58), (78, 62), (92, 58), (99, 52)], (102, 49), (56, 146, 236), False)
    c = mix(c, c * 0 + np.array([30, 20, 8.]), outline * (1 - alpha * 0) * (1 - body)); alpha = np.maximum(alpha, outline)
    # eye
    ex, ey = 123, 35; d = np.hypot(X - ex, Y - ey); c = mix(c, c * 0 + np.array([26, 18, 8.]), np.clip((7.4 - d) * k, 0, 1)); c = mix(c, np.array([236, 244, 248.]) * np.clip(1.06 - (Y - ey) / 40, 0, 1.1)[..., None], np.clip((6.3 - d) * k, 0, 1)); d2 = np.hypot(X - ex - 1.2, Y - ey + .4); c = mix(c, c * 0 + np.array([22, 16, 12.]), np.clip((3.3 - d2) * k, 0, 1)); d3 = np.hypot(X - ex + .2, Y - ey + 2.2); c = mix(c, c * 0 + 255, np.clip((1.3 - d3) * k, 0, 1))
    s = lambda q: cv2.resize(q, (w, h), interpolation=cv2.INTER_AREA); al = s(alpha); save(D + 'fish.png', s(c * alpha[..., None]) / np.maximum(al, 1e-3)[..., None], al)


def tail():
    """The crocodile leaves the water here, so the painted back runs out into a tail."""
    s = load('art/level_13/crocodile_lower.png'); w, h = 190, 100; o = np.zeros((h, w, 4)); Y, X = np.mgrid[0:h, 0:w].astype(float); col = s[:, 503, 3]; r = np.where(col > 128)[0]; y0, y1 = r[0], r[-1]; print('tail root', y0, y1); u = X / w; mid = (y0 + y1) / 2 - 150; half0 = (y1 - y0) / 2; half = half0 * (1 - u ** 1.5) + .6; yc = mid + (half0 - half) * .82 - 9 * np.sin(u * np.pi) * u; t = (Y - yc) / half; sx = 502.5 - np.abs(np.mod(X * 1.15, 180) - 0) ; sx = np.where(X * 1.15 > 90, 502.5 - 180 + X * 1.15, sx); f = lambda q: q.astype(np.float32); pre = s.copy(); pre[..., :3] *= pre[..., 3:] / 255
    # follow the body's own upper and lower edge along the sampled column
    A = s[..., 3] > 128; e0 = np.array([np.where(A[:, x])[0][0] if A[:, x].any() else 0 for x in range(504)], float); e1 = np.array([np.where(A[:, x])[0][-1] if A[:, x].any() else 0 for x in range(504)], float); e0 = np.minimum(e0, 220); i = np.clip(sx, 0, 503); a0 = np.interp(i, np.arange(504), e0); a1 = np.interp(i, np.arange(504), e1); a0 = np.maximum(a0, a1 - 95); sy = (a0 + a1) / 2 + np.clip(t, -1, 1) * (a1 - a0) / 2 * .97
    c = cv2.remap(s[..., :3].astype(np.float32), f(sx), f(sy), cv2.INTER_LINEAR).astype(float); a = np.clip((1 - np.abs(t)) * half + .5, 0, 1); c = c * (1.0 + .5 * u - .35 * np.clip(t, 0, 1))[..., None]
    # a comb of small scutes along the top
    for i in range(7):
        x = 14 + i * 24; ht = 11 * (1 - x / 200); top = np.interp(x, X[0], (yc - half)[0]); m = shape([(x - 9, top + 4), (x + 3, top - ht), (x + 10, top + 4)], .7, (h, w)); g = np.array([20, 74, 84.]) + np.clip((X - x + 4) / 12, 0, 1)[..., None] * np.array([20, 90, 130.]); c = np.where((a < .5)[..., None], g, c); a = np.maximum(a, m)
    save(D + 'tail.png', c, a)


if __name__ == '__main__':
    base, a, g, ga, h = hall(); den(h); a = a * np.clip((1512 - YY) / 12, 0, 1); base = base * (1 - ga[..., None]) + g * ga[..., None]; hole = h * (1 - ga) * (YY < FLOOR - 1); save(D + 'hall.png', base[170:1515], (a * (1 - hole))[170:1515])
    import level_108; r = np.rot90(level_108.rope(240, 8)); save('art/shared/rope.png', r, np.ones(r.shape[:2]) * np.clip(4.2 - np.abs(np.arange(8) - 3.5), 0, 1)[None])
    bell(); bars(); fish(); tail(); preview([(base, a * (1 - hole))], 170, 1515, vista=False, gamma=.65)
