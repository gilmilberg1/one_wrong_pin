"""A stonemason for boards without a painting. Every stone, arch, capital, moss
patch and beam of light is cut from the reference paintings and laid again in a
new plan. Hall collects the building, then lamp() lights walls and stone alike."""
from gallery import *

# single painted blocks: painting, x0, y0, x1, y1 with their dark joints
BLOCKS = [(17, 54, 1123, 136, 1198), (17, 88, 1201, 136, 1261), (17, 150, 1266, 238, 1317), (13, 87, 1209, 170, 1275), (13, 173, 1208, 227, 1263), (15, 720, 1152, 779, 1188), (15, 783, 1148, 864, 1186), (15, 748, 1189, 828, 1241), (15, 831, 1189, 878, 1241), (15, 720, 1266, 785, 1321), (15, 145, 205, 224, 258), (17, 742, 1202, 818, 1258), (17, 776, 1124, 856, 1196)]
_cache = {}


def keep(name, make):
    """Remember a part for this run and, as a file outside the repository, for the next ones."""
    if name not in _cache:
        import pickle, hashlib, inspect, tempfile
        f = os.path.join(tempfile.gettempdir(), 'mason_' + hashlib.md5((name + inspect.getsource(make)).encode()).hexdigest()[:16] + '.pkl')
        if os.path.exists(f): _cache[name] = pickle.load(open(f, 'rb'))
        else: _cache[name] = make(); pickle.dump(_cache[name], open(f, 'wb'))
    return _cache[name]


def lum(c): return c @ np.array([.11, .59, .30])


def smooth(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)


def blocks(seed=5, row=54):
    """Painted blocks laid in courses over the whole picture, without moss."""
    r = np.random.default_rng(seed); o = np.zeros((H + 90, W + 200, 3)); y = 0; k = 0
    def art(i):
        n, x0, y0, x1, y1 = BLOCKS[i]; s = ref(n)[y0:y1, x0:x1]; m = lum(s).mean(); return s * (56. / m) ** .7
    while y < H:
        h = int(row * r.uniform(.8, 1.2)); x = -int(r.integers(10, 80))
        while x < W + 90:
            i = int(r.integers(len(BLOCKS))); s = art(i); w = int(np.clip(s.shape[1] * h / s.shape[0] * r.uniform(.9, 1.25), h * .8, h * 2.1)); s = cv2.resize(s, (w, h), interpolation=cv2.INTER_AREA if h < s.shape[0] else cv2.INTER_CUBIC)
            if r.random() < .4: s = s[:, ::-1]
            x0 = max(x, 0); x1 = min(x + w, o.shape[1])
            if x1 > x0: Y, X = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y)) + 0.; c = 7 - np.hypot(np.clip(7 - np.minimum(X, w - 1 - X), 0, 7), np.clip(7 - np.minimum(Y, h - 1 - Y), 0, 7)); e = np.minimum(e, c); s = s * (.16 + .84 * smooth((e + .5) / 4.5))[..., None]; o[y:y + h, x0:x1] = s[:, x0 - x:x1 - x] * r.uniform(.84, 1.12)
            x += w
        y += h
    j = cv2.GaussianBlur(o[:H, :W], (0, 0), 1.0); return np.clip(o[:H, :W] * .85 + j * .15, 0, 255)


def relief(seed, rowh=46):
    """Old bricks: soft edges, dark joints, a lit upper edge and brushed grain, mean about 1."""
    r = np.random.default_rng(seed); ids = np.zeros((H, W)); y = 0; prev = []; tone = np.ones((H, W)); mask = np.zeros((H, W), np.uint8)
    while y < H:
        rh = int(rowh * r.uniform(.86, 1.14)); x = -int(r.integers(20, 90)); js = []
        while x < W:
            bw = int(rowh * r.uniform(1.7, 2.6))
            while any(abs(x + bw - p) < 20 for p in prev): bw += 11
            cv2.rectangle(mask, (int(x + 3), y + 3), (int(x + bw - 3), y + rh - 3), 255, -1); cv2.rectangle(tone, (int(x), y), (int(x + bw), y + rh), 1 + r.normal(0, .10), -1); x += bw; js.append(x)
        prev = js; y += rh
    nx, ny = fbm(H, W, 14, seed + 1, 2) * 1.7, fbm(H, W, 14, seed + 2, 2) * 1.7; f = lambda a: cv2.remap(a.astype(np.float32), (XX + nx).astype(np.float32), (YY + ny).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT).astype(float)
    d = cv2.distanceTransform((f(mask) > 127).astype(np.uint8), cv2.DIST_L2, 5); body = 1 - np.exp(-(d / 3.) ** 1.2); lit = np.exp(-((d - 4.5) / 2.) ** 2) * np.clip(cv2.Sobel(cv2.GaussianBlur(d, (0, 0), 1.2), cv2.CV_64F, 0, 1) / 7, -1, 1)
    worn = np.clip(.62 + .30 * fbm(H, W, 60, seed + 5, 2), .2, 1); brush = fbm(H, W, 5, seed + 6, 3) * .035 + fbm(H, W, 34, seed + 7, 3) * .09
    return ((1 + (cv2.GaussianBlur(f(tone), (0, 0), 1) - 1)) * (1 - .52 * worn * (1 - body)) * (1 + .20 * worn * lit) * (1 + brush))[..., None]


def strip_arch():
    """The painted arch of the giant's hall as a straight strip: 34 rows of stone, 20 rows of its inner side."""
    def make():
        s = ref(15); outer = curve([(143, 366), (170, 318), (210, 275), (262, 238), (340, 209), (424, 196)], 300); inner = curve([(181, 366), (203, 322), (232, 295), (284, 259), (345, 235), (424, 223)], 300); mid = (outer + inner) / 2
        t = np.gradient(mid, axis=0); t /= np.hypot(t[:, 0], t[:, 1])[:, None]; n = np.stack([-t[:, 1], t[:, 0]], 1); q = unroll(s, mid + n * 9.0, 58); q = q[:, 6:-6]; q[:4] = q[4:8][::-1]; v = lum(q)[..., None]; k = np.clip((q[..., :1] - q[..., 2:] * .85) / 12, 0, 1); k[33:] = 0; return q * (1 - k) + np.minimum(v, 95) * np.array([.55, .95, 1.4]) * k
    return keep('arch', make)


def strip_column():
    """Straight bronze stone of a column with its lit edge at the bottom, 40 rows."""
    def make():
        s = ref(15); c = s[925:1060, 862:908]; a = s[766:890, 862:908]; q = np.vstack([a, c]); return np.rot90(q, 1).copy()
    return keep('column', make)


def cut(name, poly, n, band=7):
    """A painted piece with a clean outline, as colour and alpha."""
    return keep(name, lambda: matte(ref(n).copy(), shape(poly, .6), band=band))


CAP = [(41, 435), (98, 433), (111, 444), (111, 465), (105, 468), (103, 481), (55, 478), (54, 460), (42, 458)]
FOOT = [(32, 1276), (37, 1258), (50, 1256), (133, 1256), (138, 1262), (139, 1278), (147, 1284), (147, 1327), (20, 1330), (20, 1284)]
KEYSTONE = [(419, 175), (496, 175), (496, 187), (489, 190), (481, 266), (436, 266), (426, 190), (419, 187)]


def moss_art(i):
    """Painted moss by its green. 0 wide with a beard, 1 a hanging corner, 2 a tuft, 3 a slope."""
    n, x0, y0, x1, y1 = [(17, 24, 1040, 128, 1104), (13, 26, 1166, 120, 1252), (15, 704, 1216, 764, 1272), (13, 114, 1328, 202, 1396), (17, 754, 176, 800, 250)][i]
    def make():
        s = ref(n)[y0:y1, x0:x1]; g = cv2.GaussianBlur(s, (0, 0), .8); a = np.clip((g[..., 1] / np.maximum(g[..., 0], 1) - 1.28) / .35, 0, 1) * np.clip((g[..., 1] - 26) / 18, 0, 1) * np.clip((g[..., 1] / np.maximum(g[..., 2], 1) - .80) / .12, 0, 1); a = np.clip(cv2.GaussianBlur(cv2.morphologyEx(a, cv2.MORPH_CLOSE, np.ones((3, 3))), (0, 0), .7) * 1.35, 0, 1); return s, a
    return keep(f'moss{i}', make)


def shroom_art(i):
    n, x0, y0, x1, y1 = [(12, 34, 1444, 162, 1556), (12, 860, 1384, 912, 1452), (12, 106, 1492, 158, 1544)][i]
    def make():
        s = ref(n)[y0:y1, x0:x1]; v = s[..., 0] - s[..., 2] * .6; a = np.clip((v - 128) / 60, 0, 1) * np.clip((s[..., 1] - 105) / 50, 0, 1); a = np.clip(cv2.GaussianBlur(a, (0, 0), .6) * 1.2, 0, 1); return s, a
    return keep(f'shroom{i}', make)


def arch_path(x0, x1, spring, rise, n=80):
    """Half an ellipse from the left springer over the top to the right one."""
    t = np.linspace(np.pi, 0, n); cx, rx = (x0 + x1) / 2., (x1 - x0) / 2.; return np.stack([cx + rx * np.cos(t), spring - rise * np.sin(t)], 1)


class Hall:
    """Stone first, then rooms, frames, floors and light."""

    def __init__(s, seed=5, row=54):
        s.L = Layer(); s.stone = keep(f'blocks{seed}_{row}', lambda: blocks(seed, row)); s.light = np.ones((H, W, 3)); s.glow = np.zeros((H, W, 3)); s.rooms = np.zeros((H, W)); s.outline = None; s.seed = seed

    def body(s, outline):
        """The building's silhouette, with moonlight along its upper and outer edges."""
        m = shape(outline, .8); s.outline = m; d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5); gy = cv2.Sobel(cv2.GaussianBlur(m, (0, 0), 3), cv2.CV_64F, 0, 1); gx = np.abs(cv2.Sobel(cv2.GaussianBlur(m, (0, 0), 3), cv2.CV_64F, 1, 0))
        rim = np.exp(-(d / 2.4) ** 1.5) * np.clip(gy * 2.2 + gx * 1.2, 0, 1); shade = .72 + .28 * smooth(d / 26); c = s.stone * shade[..., None] * np.array([1.06, 1., .97]); n = .6 + .4 * np.clip(fbm(H, W, 12, s.seed), -1, 1)
        c = c + (rim * n)[..., None] * np.array([190, 132, 44.]); s.L.put(c, m)

    def wall(s, poly, base=1., seed=11, soft=.8, deep=20., tone=(1.06, 1., .98), warm=()):
        """A recessed room: old bricks, a shadow under its upper edges, warm light where lamps are."""
        m = shape(poly, soft) if not isinstance(poly, np.ndarray) or poly.ndim == 2 and poly.shape[1] == 2 else poly
        t = keep(f'relief{seed}', lambda: relief(seed)); col = np.array([46, 37, 34.]) * np.array(tone) * base; add = np.zeros((H, W, 3))
        for x, y, rx, ry, k in warm: add += (k * np.exp(-(((XX - x) / rx) ** 2 + ((YY - y) / ry) ** 2)))[..., None] * np.array([24, 58, 104.])
        d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5); up = np.zeros((H, W)); M = (m > .5).astype(np.float64)
        for q in (3, 7, 12, 18, 25): up += np.roll(1 - M, q, 0) * .2      # the arch throws its shadow down
        ao = (.45 + .55 * smooth(d / deep)) * (1 - .5 * cv2.GaussianBlur(up, (0, 0), 4)); s.L.put((col + add) * t * ao[..., None], m); s.rooms = np.maximum(s.rooms, m)
        return m

    def window(s, cx, y0, w, h, haze=.0, bright=1.05):
        """An opening in the back wall with the moonlit cave behind it."""
        r = w / 2.; p = np.vstack([[(cx - r, y0 + h)], arch_path(cx - r, cx + r, y0 + r * 1.05, r * 1.05, 40), [(cx + r, y0 + h)]]); m = shape([tuple(q) for q in p], .8); q = ref(12)[376:494, 855:939]; q = q[:, ::-1] if int(cx) % 2 else q; k = max(w / 84., h / 118.) * 1.04  # only the fall: the ledge and pillar over it would read as a cross
        q = cv2.resize(q, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); ox = (q.shape[1] - int(w)) // 2; c = np.zeros((H, W, 3)); c[int(y0):int(y0) + int(h) + 1, int(cx - r):int(cx - r) + int(w) + 1] = q[:int(h) + 1, ox:ox + int(w) + 1]
        g = np.array([150, 96, 34.]) * (1.15 - .75 * (YY - y0) / h)[..., None]; c = np.clip(c * bright * (1 - haze) + g * haze, 0, 255); s.L.put(c, m)
        path = np.vstack([[(cx - r - 5, y0 + h)], arch_path(cx - r - 5, cx + r + 5, y0 + r * 1.05, r * 1.05 + 5, 60), [(cx + r + 5, y0 + h)]]); s.trim(path, 14, .62, cool=.6); s.slab(cx - r - 16, cx + r + 16, y0 + h + 6, 12)
        s.beam(cx, y0 + h, w, 210)

    def beam(s, x, y, w, reach):
        t = np.clip((YY - y + 60) / reach, 0, 1); a = np.clip(1 - np.abs(XX - x) / np.maximum(w * .5 + (YY - y) * .18 + 8, 1), 0, 1) * np.clip((YY - y + 80) / 60, 0, 1) * (1 - t); s.glow += (a * .16)[..., None] * np.array([150, 98, 40.])

    def trim(s, path, width=30, gain=1., cool=0., strip=None, shadow=.7):
        """Dressed bronze stone along a path. The room lies to the right of the walk."""
        q = strip_arch() if strip is None else strip; c, a, _ = ribbon(path, q, width * (58 / 34. if strip is None else 1)); c = c * gain
        if cool: v = lum(c)[..., None]; c = c * (1 - cool) + v * np.array([1.5, 1.04, .72]) * cool
        sh = cv2.GaussianBlur(np.roll(a, 5, 0), (0, 0), 6); s.L.c *= (1 - shadow * sh * (1 - a))[..., None] ** 1; s.L.put(c * 0 + 9, np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((3, 3))), (0, 0), .8), 0, 1) * .85 * np.minimum(s.L.a, 1)); s.L.put(c, a)
        return a

    def stamp(s, art, x, y, k=1., flip=False, gain=1., at=(0, 0), shadow=0.):
        """A painted cut-out. art is (colour, alpha) of any size, at its point of contact."""
        c, a = art; f = -1 if flip else 1
        if a.shape == (H, W): ys, xs = np.where(a > .004); r = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1)); c, a, at = c[r], a[r], (at[0] - xs.min(), at[1] - ys.min())
        P, A = np.zeros((H, W, 3)), np.zeros((H, W)); P[2:c.shape[0] + 2, 2:c.shape[1] + 2] = c; A[2:c.shape[0] + 2, 2:c.shape[1] + 2] = a; at = (at[0] + 2, at[1] + 2)
        g, ga = place(P, A, [[k * f, 0, x - at[0] * k * f], [0, k, y - at[1] * k]])
        if shadow: s.L.c *= (1 - shadow * cv2.GaussianBlur(np.roll(ga, 6, 0), (0, 0), 6) * (1 - ga))[..., None]
        s.L.put(g * gain, ga)

    def cap(s, x, y, k=1., flip=False, gain=1.): s.stamp(cut('cap', CAP, 17), x, y, k, flip, gain, at=(78, 440), shadow=.5)

    def foot(s, x, y, k=1., flip=False, gain=1.): s.stamp(cut('foot', FOOT, 12), x, y, k, flip, gain, at=(86, 1328), shadow=.5)

    def keystone(s, x, y, k=1.): s.stamp(cut('keystone', KEYSTONE, 12), x, y, k, at=(458, 220), shadow=.6)

    def moss(s, i, x, y, k=1., flip=False, gain=1.): c, a = moss_art(i); s.stamp((c, a), x, y, k, flip, gain, at=(c.shape[1] / 2., 6), shadow=.35)

    def shrooms(s, i, x, y, k=1., flip=False):
        c, a = shroom_art(i); s.glow += (np.exp(-(((XX - x) / (70. * k + 20)) ** 2 + ((YY - y + 30 * k) / (60. * k + 20)) ** 2)) * .55)[..., None] * np.array([110, 74, 10.]); s.stamp((c, a), x, y, k, flip, 1.08, at=(c.shape[1] / 2., c.shape[0] - 4))

    def arch(s, x0, x1, spring, rise, bottom, width=30, gain=1., caps=True, feet=0., **wall):
        """A room under an arch on two columns. Returns its outline."""
        a = arch_path(x0, x1, spring, rise); p = np.vstack([[(x0, bottom)], a, [(x1, bottom)]]); m = s.wall([tuple(q) for q in p], **wall); o = width / 2. + 1
        big = arch_path(x0 - o, x1 + o, spring, rise + o); s.trim(np.vstack([[(x0 - o, bottom)], [(x0 - o, spring + 1)]]), width, gain); s.trim(np.vstack([[(x1 + o, spring + 1)], [(x1 + o, bottom)]]), width, gain); s.trim(big, width, gain)
        if caps: k = width / 34. * 1.0; s.cap(x0 - o, spring - 4 * k, k, gain=gain); s.cap(x1 + o, spring - 4 * k, k, True, gain)
        if feet: s.foot(x0 - o, bottom + 2, feet, gain=gain); s.foot(x1 + o, bottom + 2, feet, True, gain)
        return m

    def slab(s, x0, x1, y, front=40, gain=1., under=True, ends=True):
        """A paved ledge: the lit top of the painted floor and its row of blocks. y is where boots stand."""
        f = keep('floor', floor_clean); k = .92; t = f[1319:1339, 300:760]; w0 = int(460 * k); q = np.vstack([cv2.resize(t, (w0, 25), interpolation=cv2.INTER_CUBIC), cv2.resize(f[1339:1386, 300:760], (w0, 43), interpolation=cv2.INTER_AREA)]); q[:3] *= np.array([.55, .75, .9])[:, None, None]; off = int((x0 * 1.7) % 330); n = int(x1 - x0)
        q = np.hstack([q, q[:, ::-1], q])[:, off:off + n]; top = int(round(y - 14)); hh = min(q.shape[0], int(front + 14)); c = np.zeros((H, W, 3)); c[top:top + hh, int(x0):int(x0) + n] = q[:hh]
        lead = 13 if ends else 0; p = [(x0 + lead, top), (x1 - lead, top), (x1, y + 6), (x1, top + hh), (x0, top + hh), (x0, y + 6)]; a = shape(p, .6)
        if under: s.L.c *= (1 - .62 * cv2.GaussianBlur(np.roll(a, 20, 0), (0, 0), 10) * (1 - a))[..., None]
        s.L.put(c * gain, a)

    def corner(s, x, y, k=1., flip=False):
        """The mossy top corner of the giant's hall. x, y is its outer edge and its foot."""
        s.stamp(cut('corner', [(89, 298), (88, 246), (101, 238), (106, 214), (126, 202), (148, 200), (150, 184), (166, 179), (226, 178), (238, 198), (262, 201), (252, 222), (222, 240), (198, 262), (166, 298)], 15), x, y, k, flip, 1., at=(89, 297), shadow=.4)

    def hood(s, x0, x1, spring, rise, width=30, keystone=0.):
        """Only the arch of a room, for walls that go on below in their own way."""
        o = width / 2. + 1; s.trim(arch_path(x0 - o, x1 + o, spring, rise + o), width)
        if keystone: s.keystone((x0 + x1) / 2., spring - rise - o - 4, keystone)

    def post(s, x, y0, y1, left=True, cap=.9, width=30, feet=0.):
        """A column from y0 down to y1. left: the room lies on its right."""
        s.trim(np.array([(x, y1), (x, y0)] if left else [(x, y0), (x, y1)], float), width)
        if cap: s.cap(x, y0 - 4, cap, not left)
        if feet: s.foot(x, y1 + 2, feet, not left)

    def stairs(s, x0, y0, x1, y1, n, foot=1322):
        """Stone steps between two floors. Every step is a small painted slab."""
        up = y1 < y0; w = (x1 - x0) / n; tops = [y0 + (y1 - y0) * ((i + 1) / n if up else i / n) for i in range(n)]; p = [(x0, foot)]
        for i, y in enumerate(tops): p += [(x0 + i * w, y - 6), (x0 + (i + 1) * w, y - 6)]
        s.mass(p + [(x1, foot)])
        for i in (range(n) if up else range(n - 1, -1, -1)): s.slab(int(x0 + i * w - (0 if up else 9)), int(x0 + (i + 1) * w + (9 if up else 0)), tops[i], front=16, under=False, ends=False)

    def mass(s, pts, gain=.92):
        """Solid blockwork that stands in front of the wall."""
        m = shape(pts, .7); s.L.c *= (1 - .6 * cv2.GaussianBlur(np.roll(m, 4, 0), (0, 0), 12) * (1 - m))[..., None]; d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5); s.L.put(np.roll(s.stone, 23, 1) * (gain * (.55 + .45 * smooth(d / 7)))[..., None], m)

    def lantern(s, x, y, k=.62, r=150, light=.34): s.stamp(lamp_art(), x, y, k, at=(32, 0)); s.lamp(x, y + 62 * k, r, light)

    def lamp(s, x, y, r=150, k=1., color=(.32, .62, 1.)):
        """Warm light on whatever is painted here."""
        d = np.exp(-(((XX - x) ** 2 + (YY - y) ** 2) / (2. * (r * .62) ** 2))); s.light += (d * k)[..., None] * np.array(color) * 1.25; s.glow += (d ** 2 * k * .16)[..., None] * np.array([30, 80, 150.])

    def dim(s, poly, k, soft=20): s.L.c *= (1 - k * shape(poly, soft))[..., None]

    def base(s):
        """The painted ground floor with its rocks, on its own spot: boots stand at 1326."""
        im = keep('floor', floor_clean); b = shape(BASE, .7) * np.clip((1440 - YY) / 10, 0, 1); top = smooth((YY - 1306) / 13); s.L.put(im, b * top)

    def done(s):
        c = s.L.rgb() * s.light + s.glow * np.minimum(s.L.a, 1)[..., None]; return np.where(c > 215, 215 + (c - 215) * .45, c), s.L.a


def lantern(name='art/shared/lantern.png'):
    """A small miner's lantern: painted gold on top and below, a flame behind glass."""
    from level_109 import turned
    w, h = 64, 104; prof = [(0, 0), (17, 0), (18, 5), (23, 8), (27, 20), (33, 26), (34, 29), (34.5, 20), (78, 20), (79, 25), (86, 26), (90, 22), (96, 13), (99, 5), (100, 0), (104, 0)]; c, a, Y, X, k = turned(prof, w, h, seed=9)
    glass = np.clip((17.5 + 3.2 * np.sin(np.clip((Y - 36) / 42, 0, 1) * np.pi) - np.abs(X)) * k, 0, 1) * np.clip((Y - 35.5) * k, 0, 1) * np.clip((78.5 - Y) * k, 0, 1); body = np.clip((Y - 34.5) * k, 0, 1) * np.clip((79 - Y) * k, 0, 1); a = np.where(body > .5, glass, a)
    f = np.exp(-((X / (6.2 * np.clip((Y - 40) / 22, .12, 1) * np.clip((77 - Y) / 6, .3, 1))) ** 2)) * np.clip((Y - 41) / 5, 0, 1); halo = np.exp(-((X / 17) ** 2 + ((Y - 62) / 22) ** 2)); g = np.array([14, 62, 128.]) + halo[..., None] * np.array([40, 120, 120.]) + f[..., None] * np.array([150, 150, 60.]); g *= (1 - .25 * np.clip(np.abs(X) / 20, 0, 1) ** 3)[..., None]; c = np.where((body > .5)[..., None], g, c)
    for x in (-18.5, 18.5): m = np.clip((1.9 - np.abs(X - x * (1 + .16 * np.sin(np.clip((Y - 36) / 42, 0, 1) * np.pi)))) * k, 0, 1) * (Y > 34) * (Y < 80); c = mix(c, np.array([36, 92, 140.]) * np.clip(1.1 - X / 60, .5, 1.5)[..., None], m); a = np.maximum(a, m)
    d = np.hypot(X, (Y - 9) * .9); ring = np.clip((2.4 - np.abs(d - 9)) * k, 0, 1) * (Y < 18); c = mix(c, np.array([44, 120, 170.]) * np.clip(1.2 - X / 20, .4, 1.6)[..., None], ring); a = np.maximum(a, ring)
    q = lambda v: cv2.resize(v, (w, h), interpolation=cv2.INTER_AREA); al = q(a); save(name, q(c * a[..., None]) / np.maximum(al, 1e-3)[..., None], al)


def look(layers, path, y0=170, y1=1445, z=1.):
    """A picture of the board over the cave for judging it."""
    v = load('art/shared/vista.png'); c = np.zeros((H, W, 3)); c[176:1441] = v[..., :3] * v[..., 3:] / 255
    for rgb, a in layers: c = c * (1 - a[..., None]) + rgb * a[..., None]
    cv2.imwrite(path, cv2.resize(np.clip(c, 0, 255).astype(np.uint8)[y0:y1], None, fx=z, fy=z, interpolation=cv2.INTER_AREA))


OUTLINE = [(98, 330), (104, 250), (150, 236), (300, 222), (330, 206), (420, 190), (520, 190), (600, 206), (640, 222), (790, 236), (836, 250), (842, 372), (880, 384), (884, 660), (900, 672), (902, 1000), (890, 1010), (892, 1330), (30, 1330), (30, 990), (22, 978), (24, 700), (44, 690), (46, 470), (60, 460), (62, 382), (98, 372)]


def arched(x0, x1, spring, rise, bottom):
    """Outline of a room under an arch."""
    return [(x0, bottom)] + [tuple(p) for p in arch_path(x0, x1, spring, rise)] + [(x1, bottom)]


def union(*polys): return np.maximum.reduce([shape(q, .8) for q in polys])


def lamp_art():
    q = load('art/shared/lantern.png'); return q[..., :3], q[..., 3] / 255


def hall_png(folder, c, a, y0=170, y1=1445):
    """The finished building, imported as WebP because it is large and holds no data."""
    a = a * np.clip((y1 - 1 - YY) / 8, 0, 1); save(folder + 'hall.png', c[y0:y1], a[y0:y1])
