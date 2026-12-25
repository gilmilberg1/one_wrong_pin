"""Small precious things of the expeditions: the amber relic, the pouch, stars,
the paw, the hidden diamond, beads of the trail and the finishes of the vault.
Run with names, or without for all. Writes to art/expedition/."""
from props import *

OUT = 'art/expedition/'


def field(w, h, k=4):
    Y, X = np.mgrid[0:h * k, 0:w * k] / float(k)
    return X, Y, k


def solid(mask, k, round_=6.):
    """Height and light of a softly rounded body from its outline, lamp from the upper left."""
    d = cv2.distanceTransform((mask > .5).astype(np.uint8), cv2.DIST_L2, 5) / k
    z = np.sqrt(np.clip(1 - (1 - np.clip(d / round_, 0, 1)) ** 2, 0, 1)) * round_
    z = cv2.GaussianBlur(z, (0, 0), .6 * k)
    gx, gy = cv2.Sobel(z, cv2.CV_64F, 1, 0, ksize=3) * k / 8, cv2.Sobel(z, cv2.CV_64F, 0, 1, ksize=3) * k / 8
    n = np.sqrt(1 + gx * gx + gy * gy)
    return (.45 * gx + .75 * gy) / n * -1 + .62 / n, d, 1 / n


def tint(l, dark, mid, light):
    """Three painted tones along a light value from 0 to 1."""
    l = np.clip(l, 0, 1.15)[..., None]
    dark, mid, light = (np.array(c, float) for c in (dark, mid, light))
    return np.where(l < .5, dark + (mid - dark) * l * 2, mid + (light - mid) * (l - .5) * 2)


def finish(name, c, a, w, h, line=3, dark=8.):
    c, a = rim(c, a, line, dark)
    save(OUT + name + '.png', *down(c, a, w, h))


def relic():
    """Amber in a golden claw, 56 x 64. The light goes through it and gathers at the far side."""
    w, h = 56, 64; X, Y, k = field(w, h)
    x, y = X - 28, Y - 35
    r = np.hypot(x / 21., y / (24. + 2. * np.sin(np.arctan2(y, x) * 2)))
    m = np.clip((1 - r) * 60, 0, 1)
    z = np.sqrt(np.clip(1 - r * r, 0, 1))
    glow = np.clip(.30 + .62 * np.clip((x * .5 + y * .8) / 24. + .45, 0, 1.2) * z + .18 * fbm(h * k, w * k, 5 * k, 31, 3) * z, 0, 1.15)
    c = tint(glow, (6, 34, 118), (14, 128, 240), (120, 226, 255))
    edge = np.clip((r - .80) / .2, 0, 1); c = c * (1 - .45 * edge ** 2)[..., None]
    # a leaf of an old fern inside
    t = np.clip((y + 12) / 26., 0, 1); fern = np.exp(-((x + 2 - 5 * t) / .9) ** 2) * (np.abs(y) < 13)
    for s in (-1, 1):
        fern = np.maximum(fern, np.clip(1 - np.abs(np.mod(y + s * x * .9 + 40, 5.) - 2.5) / .9, 0, 1) * (np.abs(x + 2 - 5 * t) < 6 * (1 - t) + 1) * (np.abs(y) < 12) * .8)
    c = mix(c, np.array([10, 54, 120.]) * np.ones(c.shape), fern * .55 * m)
    for sx, sy, q, s in ((-8, -12, 5.5, 1.), (-12, -4, 2.2, .7), (10, 14, 3., .35)):
        c = c + (np.exp(-(((x - sx) / q) ** 2 + ((y - sy) / (q * .62)) ** 2)) * s)[..., None] * np.array([190, 215, 235.])
    a = m.copy()
    # the claw: a cap with an eye and three prongs
    cap = np.clip((11.5 - np.abs(x) - np.clip(Y - 14, 0, 9) * .7) * k, 0, 1) * np.clip((Y - 8.5) * k, 0, 1) * np.clip((17.5 - Y + 2 * np.cos(x / 4)) * k, 0, 1)
    for px in (-9.5, 0, 9.5):
        cap = np.maximum(cap, np.clip((2.6 - np.abs(x - px * (1 + (Y - 16) / 40)) - np.clip(Y - 24, 0, 9) * .28) * k, 0, 1) * (Y > 12) * (Y < 32))
    eye = np.clip((2.2 - np.abs(np.hypot(x, Y - 6.) - 3.6)) * k, 0, 1); cap = np.maximum(cap, eye)
    l, _, _ = solid(cap, k, 3.); g = tint(l * .95 + .05, (12, 44, 92), (34, 142, 226), (170, 236, 255))
    c = c * (1 - .5 * cv2.GaussianBlur(np.roll(cap, 2 * k, 0), (0, 0), k * 1.2) * (1 - cap))[..., None]
    finish('relic', mix(c, g, cap), np.maximum(a, cap), w, h)


def purse(name, clasp):
    """The pouch on the lower edge, 104 x 104: dark leather, a golden cord, coins on top. With clasp it closes in brass."""
    w, h = 104, 104; X, Y, k = field(w, h); x = X - 52
    half = np.interp(Y, [14, 22, 30, 35, 42, 58, 80, 94, 101], [24, 22, 15, 14, 21, 40, 45, 37, 8]); half = cv2.GaussianBlur(half, (0, 0), 3 * k / 2.)
    m = np.clip((half - np.abs(x)) * k, 0, 1) * (Y > 15 + 1.6 * np.sin(x / 3.4)) * (Y < 101)
    c = np.zeros((h * k, w * k, 3)); a = np.zeros((h * k, w * k))
    for px, py, r in ((-13, 14, 9.5), (12, 13, 9.5), (0, 10, 10.5)):      # coins look out
        q = np.hypot(x - px, (Y - py) * 1.12); coin = np.clip((r - q) * k, 0, 1); l = .62 - (x - px + Y - py) / (r * 4.2) + .22 * (np.abs(q - r * .74) < .9)
        c = mix(c, tint(l, (14, 60, 120), (40, 158, 238), (150, 232, 255)), coin); c = c * (1 - .5 * np.clip(1 - np.abs(q - r) / 1.1, 0, 1) * coin)[..., None]; a = np.maximum(a, coin)
    u = x / np.maximum(half, 1); z = np.sqrt(np.clip(1 - u * u, 0, 1)); l = .12 + .70 * z - .26 * u - .0035 * (Y - 56) + .05 * fbm(h * k, w * k, 5 * k, 8, 4)
    for q, s in ((-.66, 1.3), (-.34, 1.), (.02, 1.2), (.36, .9), (.68, 1.2)):
        l = l - .30 * np.exp(-((u - q * np.clip(.55 + (Y - 36) / 60, .5, 1.1)) / .055) ** 2) * np.clip(1 - np.abs(Y - 36) / (26 * s), 0, 1)
    body = tint(l, (10, 16, 40), (34, 62, 128), (96, 144, 214)); c = mix(c, body, m); a = np.maximum(a, m)
    seam = np.clip(1 - np.abs(np.abs(x) - 26 * np.sqrt(np.clip(1 - ((Y - 74) / 30.) ** 2, 0, 1))) / .7, 0, 1) * (Y > 56) * (np.mod(Y, 5) < 3); c = c * (1 - .45 * seam)[..., None]
    for y in (31, 36):                                                      # the cord
        d = Y - y - 1.8 * np.sqrt(np.clip(1 - (x / 17.) ** 2, 0, 1)); r = np.clip((2.4 - np.abs(d)) * k, 0, 1) * (np.abs(x) < 16)
        c = mix(c, tint(.75 - d / 5 + .22 * np.sin(x * 2.2 + Y * 2), (10, 50, 96), (40, 150, 226), (150, 226, 255)), r); a = np.maximum(a, r)
    if clasp:
        p = np.clip((13 - np.hypot(x, (Y - 40) * 1.05)) * k, 0, 1); l, d, _ = solid(p, k, 5.); c = c * (1 - .5 * cv2.GaussianBlur(np.roll(p, 2 * k, 0), (0, 0), 2 * k) * (1 - p))[..., None]
        c = mix(c, tint(l + .08, (14, 46, 86), (48, 150, 222), (176, 238, 255)), p); s = np.clip((5.2 - np.hypot(x, Y - 40)) * k, 0, 1); c = mix(c, tint(.72 - (x + Y - 40) / 13, (110, 50, 6), (226, 134, 26), (255, 236, 180)), s); a = np.maximum(a, p)
    finish(name, c, a, w, h)


def pouch(): purse('pouch', False)


def pouch_clasp(): purse('pouch_clasp', True)


def star_shape(w, h, k, r, dent=.48):
    X, Y = np.mgrid[0:h * k, 0:w * k][1] / float(k) - w / 2., np.mgrid[0:h * k, 0:w * k][0] / float(k) - h / 2. - r * .06
    pts = [(np.sin(i * np.pi / 5) * (r if i % 2 == 0 else r * dent) + w / 2., -np.cos(i * np.pi / 5) * (r if i % 2 == 0 else r * dent) + h / 2. + r * .06) for i in range(10)]
    return poly(pts, w, h, k, .5), X, Y


def stars():
    """A golden star and its empty socket, 60 x 60. Each of the five arms has a lit and a shaded side."""
    w = h = 60; k = 4; m, X, Y = star_shape(w, h, k, 27.)
    t = np.arctan2(X, -Y); arm = np.mod(t / (2 * np.pi / 5) + .5, 1) - .5; ridge = np.cos(t - .55) * .10
    lit = .58 + np.where(arm < 0, .20, -.14) * np.clip(np.hypot(X, Y) / 20, .2, 1) + ridge - Y / 130
    _, d, _ = solid(m, k, 4.); lit = lit + .30 * np.clip(1 - np.abs(d - 1.6) / 1.2, 0, 1)
    finish('star', tint(lit, (10, 58, 128), (30, 168, 250), (166, 240, 255)), m, w, h)
    l, d, _ = solid(m, k, 5.); hollow = tint(.24 - .5 * (l - .62) + .62 * np.clip(1 - np.abs(d - 1.7) / 1.5, 0, 1), (14, 12, 12), (92, 92, 104), (150, 176, 206)); finish('star_empty', hollow, m * .92, w, h)


def paw():
    """The paw print that stands for the fox, 56 x 56, pale blue like the light of its family."""
    w = h = 56; X, Y, k = field(w, h); x = X - 28; m = np.zeros(X.shape)
    for px, py, rx, ry, a_ in ((-15.5, 21, 5.4, 7.6, -.45), (-6, 12.5, 5.8, 8.2, -.12), (6, 12.5, 5.8, 8.2, .12), (15.5, 21, 5.4, 7.6, .45)):
        u, v = (x - px) * np.cos(a_) + (Y - py) * np.sin(a_), -(x - px) * np.sin(a_) + (Y - py) * np.cos(a_); m = np.maximum(m, np.clip((1 - np.hypot(u / rx, v / ry)) * 24, 0, 1))
    q = np.hypot(x / 13.2, (Y - 37) / 10.6) + .16 * np.cos(np.arctan2(Y - 37, x) * 3 + np.pi / 2); m = np.maximum(m, np.clip((1.02 - q) * 40, 0, 1)); l, _, _ = solid(m, k, 5.)
    finish('paw', tint(l + .1, (120, 74, 22), (236, 190, 110), (255, 250, 226)), m, w, h)


def diamond():
    """The hidden find: a blue stone cut like the one on the keys, 60 x 60."""
    w = h = 60; k = 4; top = [(12, 18), (22, 8), (38, 8), (48, 18), (30, 54)]; m = poly(top, w, h, k, .4)
    c = np.zeros((h * k, w * k, 3)); P = {'a': (12, 18), 'b': (22, 8), 'c': (38, 8), 'd': (48, 18), 'e': (30, 54), 'f': (21, 18), 'g': (30, 10), 'i': (39, 18)}
    for names, tone in (('abf', .70), ('bgf', .98), ('gfi', .84), ('gci', .60), ('cdi', .42), ('afe', .52), ('fie', .92), ('ide', .30), ('bcg', .75)):
        c = mix(c, tint(np.full(m.shape, tone), (92, 30, 4), (226, 126, 24), (255, 236, 186)), poly([P[n] for n in names], w, h, k))
    X, Y, _ = field(w, h); c = c + (np.exp(-(((X - 24) / 5.) ** 2 + ((Y - 14) / 2.6) ** 2)) + .6 * np.exp(-(((X - 28) / 2.) ** 2 + ((Y - 30) / 8.) ** 2)))[..., None] * np.array([190, 170, 130.])
    finish('diamond', np.clip(c, 0, 255), m, w, h)


def beads():
    """Lanterns of the trail to the vault: walked, here and ahead. 40 x 40 each."""
    w = h = 40; X, Y, k = field(w, h); q = np.hypot(X - 20, Y - 20)
    for name, r, core in (('bead_lit', 14., ((10, 60, 140), (30, 170, 250), (190, 246, 255))), ('bead_dark', 12., ((14, 11, 9), (52, 40, 32), (112, 92, 74)))):
        m = np.clip((r - q) * k, 0, 1); l, _, _ = solid(m, k, r * .9); c = tint(l + (.16 if name == 'bead_lit' else -.05), *core)
        ring = np.clip((1.7 - np.abs(q - r + 1.5)) * k, 0, 1); c = mix(c, tint(.6 - (X + Y - 40) / 60, (16, 44, 74), (54, 128, 184), (150, 214, 240)), ring * m); finish(name, c, m, w, h)


def pack_trim():
    """Backpacks with pale stitched edges and brass on the buckles, over the painted ones."""
    for who in ('miner', 'explorer'):
        q = load(f'art/shared/{who}/pack.png'); c, a = q[..., :3].copy(), q[..., 3] / 255; hsv = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV).astype(float); v = lum(c)
        d = cv2.distanceTransform((a > .5).astype(np.uint8), cv2.DIST_L2, 5); crease = np.clip((cv2.GaussianBlur(v, (0, 0), 5) - v) / 14., 0, 1)
        warm = np.clip((c[..., 2] - c[..., 0]) / 30., 0, 1)[..., None]; rich = np.clip(c * np.array([.66, .92, 1.22]) + 3, 0, 255); c = c * (1 - warm) + rich * warm      # oiled leather
        band = np.clip(1 - np.abs(d - 5.5) / 2.4, 0, 1) * (a > .9); X, Y = XX[:c.shape[0], :c.shape[1]], YY[:c.shape[0], :c.shape[1]]; dash = (np.mod(X * .72 + Y * .72, 9) < 5.4) * np.clip((np.percentile(X[a > .5], 78) - X) / 12., 0, 1)      # the back stays hidden behind the body
        c = c * (1 - .5 * np.clip(1 - np.abs(d - 5.5) / 3.6, 0, 1) * (a > .9))[..., None]; c = mix(c, np.array([112, 196, 240.]) * np.clip(.45 + v / 110, .5, 1.15)[..., None], band * dash * .92)
        save(f'{OUT}{who}_pack.png', c, a)


def helmet_finish():
    """Helmets in moonlit steel. Lamp, strap and light stay as painted."""
    for who in ('miner', 'explorer'):
        q = load(f'art/shared/{who}/helmet.png'); c, a = q[..., :3], q[..., 3] / 255; hsv = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV).astype(float); v = lum(c)
        gold = np.clip((c[..., 2] - c[..., 0] - 22) / 26., 0, 1); bright = cv2.GaussianBlur((v > 215).astype(float), (0, 0), 6); ly, lx = np.unravel_index(bright.argmax(), bright.shape); lamp = np.clip((37 - np.hypot(XX[:v.shape[0], :v.shape[1]] - lx, YY[:v.shape[0], :v.shape[1]] - ly)) / 3., 0, 1)
        gold = cv2.GaussianBlur(gold, (0, 0), .8) * (1 - lamp); l = np.clip(v / 175., 0, 1.2); steel = tint(l ** .92, (44, 24, 14), (184, 142, 104), (255, 246, 232)); c = mix(c, steel, gold); save(f'{OUT}{who}_helmet.png', c, a)


def crop_icon(name, q, box, size=100):
    """Cut a box out of a painted picture and shrink it to an icon with a dark rim."""
    x, y, s = box; pad = np.zeros((s, s, 4)); h, w = q.shape[:2]; X0, Y0 = max(x, 0), max(y, 0); X1, Y1 = min(x + s, w), min(y + s, h)
    pad[Y0 - y:Y1 - y, X0 - x:X1 - x] = q[Y0:Y1, X0:X1]
    big = cv2.resize(pad, (size * 4, size * 4), interpolation=cv2.INTER_CUBIC); c, a = np.clip(big[..., :3], 0, 255), np.clip(big[..., 3] / 255, 0, 1)
    c, a = rim(c, a, 3, 8.); save(OUT + name + '.png', *down(c, a, size, size))


def pearl(c, a):
    v = lum(c)[..., None] / 255.; s = lambda lo, hi: np.clip((v - lo) / (hi - lo), 0, 1) ** 2 * (3 - 2 * np.clip((v - lo) / (hi - lo), 0, 1))
    return np.clip(np.array([77, 41, 26.]) + (np.array([250, 199, 158.]) - np.array([77, 41, 26.])) * s(.05, .62) + np.array([56, 77, 92.]) * s(.55, .95), 0, 255)


def gold_cart():
    """The mine cart of level 6 in gold, for the last screen."""
    q = load('art/level_106/cart.png'); c, a = q[..., :3], q[..., 3] / 255; v = lum(c); v = v / np.percentile(v[a > .6], 97)
    g = tint(np.clip(v, 0, 1.1) ** .85, (10, 40, 92), (36, 146, 228), (176, 238, 255)); save(OUT + 'cart_gold.png', g, a)


def icons():
    q = load(OUT + 'miner_pack.png'); crop_icon('icon_pack', q, (-46, 136, 200))
    q = load(OUT + 'miner_helmet.png'); crop_icon('icon_helmet', q, (52, 0, 176))
    q = load('art/shared/pin_long.png'); q = q.copy(); q[..., :3] = pearl(q[..., :3], q[..., 3]); crop_icon('icon_ring', q, (540, -4, 144))
    q = load(OUT + 'cart_gold.png'); w = q.shape[1]; crop_icon('icon_cart', q, (-16, -86, w + 32))


ALL = {f.__name__: f for f in (relic, pouch, pouch_clasp, stars, paw, diamond, beads, pack_trim, helmet_finish, gold_cart, icons)}
if __name__ == '__main__':
    for n in sys.argv[1:] or ALL: ALL[n]()
