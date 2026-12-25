"""The little fox and its family, in parts for scripts/fox.gd, looking right.
Soft bodies are built from fields: the outline gives the height, the height the
light, and brushed strokes the fur. Writes to art/fox/."""
from keepsakes import *

OUTF = 'art/fox/'
ORANGE = ((14, 34, 92), (34, 104, 214), (120, 196, 250))
CREAM = ((58, 78, 112), (164, 198, 228), (238, 250, 255))
DARK = ((8, 10, 18), (30, 34, 52), (96, 110, 140))
K = 3


def cap(X, Y, x0, y0, r0, x1, y1, r1):
    """Signed distance, positive inside, of a bone with two different ends."""
    d = np.array([x1 - x0, y1 - y0], float); n = d @ d; t = np.clip(((X - x0) * d[0] + (Y - y0) * d[1]) / n, 0, 1)
    return r0 + (r1 - r0) * t - np.hypot(X - x0 - t * d[0], Y - y0 - t * d[1])


def join(*parts, k=7.):
    """Soft union, so that bones become one body."""
    m = np.maximum.reduce(parts); return m + k * np.log(sum(np.exp((p - m) / k) for p in parts)) - k * .25


def strokes(h, w, angle, seed, length=22, fine=1.1):
    """Brush hairs along one direction, mean 0, about 1 strong."""
    r = np.random.default_rng(seed); n = cv2.GaussianBlur(r.normal(size=(h, w)), (0, 0), fine * K / 2); s = length * K // 2 * 2 + 1; ker = np.zeros((s, s)); c = s // 2
    cv2.line(ker, (int(c - np.cos(angle) * c), int(c - np.sin(angle) * c)), (int(c + np.cos(angle) * c), int(c + np.sin(angle) * c)), 1., 1, cv2.LINE_AA); o = cv2.filter2D(n, -1, ker / ker.sum()); return o / o.std()


def fur(d, X, Y, angle, seed, fluff=1.6, round_=16., tufts=1.):
    """Alpha and light of a furry body from its field d."""
    h, w = d.shape; s = strokes(h, w, angle, seed); d = d + np.clip(s, -1.5, 1.5) * fluff * tufts * np.exp(-np.abs(d) / 4.)
    m = np.clip(d * K * .8 + .5, 0, 1); z = np.sqrt(np.clip(1 - (1 - np.clip(d / round_, 0, 1)) ** 2, 0, 1)) * round_; z = cv2.GaussianBlur(z, (0, 0), 1.6 * K)
    gx, gy = cv2.Sobel(z, cv2.CV_64F, 1, 0, ksize=3) * K / 8, cv2.Sobel(z, cv2.CV_64F, 0, 1, ksize=3) * K / 8; n = np.sqrt(1 + gx * gx + gy * gy)
    return m, .56 + (.30 * -gx * -1 - .52 * gy * -1) / n * 1. + .085 * s


def paint(l, tones): return tint(np.clip(l, .02, 1.12), *tones)


def patch(edge, seed_field, soft=2.2, jag=2.4):
    """A colour border that runs in hairs. edge is positive where the patch is."""
    return np.clip((edge + seed_field * jag) / soft + .5, 0, 1)


def out(name, c, a, w, h):
    c, a = rim(c, a, 3, 10.); save(OUTF + name + '.png', *down(c, a, w, h))


def head(name='head', big=False):
    w, h = 150, 136; X, Y, _ = field(w, h, K); H_, W_ = X.shape; s = strokes(H_, W_, .35, 3)
    skull = join(cap(X, Y, 58, 74, 34, 76, 78, 30), cap(X, Y, 76, 84, 21, 120, 94, 8.5), k=5.); cheek = poly([(30, 74), (14, 100), (34, 98), (32, 118), (52, 108), (62, 122), (74, 104), (70, 80)], w, h, K, .8) * 9 - 4.5
    m, l = fur(np.maximum(skull, cheek), X, Y, .35, 5, 1.5, 20.)
    far = poly([(72, 48), (92, 6), (104, 60)], w, h, K, .7); near = poly([(24, 60), (30, 2), (68, 44)], w, h, K, .7)
    c = np.zeros((H_, W_, 3)); a = np.zeros((H_, W_))
    for e, x0, tone, g, seed in ((far, 90, ORANGE, .78, 8), (near, 40, ORANGE, 1., 9)):
        d = cv2.distanceTransform((e > .5).astype(np.uint8), cv2.DIST_L2, 5) / K; t = strokes(H_, W_, 1.35, seed); q = paint((.50 + .18 * np.clip(d / 8, 0, 1) - (X - x0) / 130 + .08 * t) * g, tone)
        q = mix(q, paint(.42 + .10 * t, DARK), patch(18 - Y, t)); inner = np.clip((d - 5.5) / 2.5, 0, 1) * np.clip((Y - 16) / 10, 0, 1); q = mix(q, paint((.34 + .10 * t + (Y - 30) / 130) * g, ((30, 34, 66), (96, 120, 176), (190, 210, 236))), inner * .9); c = mix(c, q, e); a = np.maximum(a, e)
    c = c * (1 - .55 * np.clip(cv2.GaussianBlur(m, (0, 0), 3 * K), 0, 1) * (1 - m))[..., None]
    q = paint(l, ORANGE); below = Y - (86 + 10 * np.sin((X - 52) / 30.)) + np.clip(X - 92, 0, 60) * .10; white = patch(np.maximum(below, 40 - X * .0 - 200), s) * (X > 0); white = np.maximum(white, patch(np.minimum(30 - X * .5 + (Y - 92) * .9, 12.), s) * (Y > 84)); q = mix(q, paint(l + .06, CREAM), np.clip(white, 0, 1))
    brow = np.exp(-(((X - 98) / 11) ** 2 + ((Y - 66) / 5) ** 2)); q = q * (1 - .0 * brow)[..., None]
    mouth = np.exp(-((Y - (100 + .05 * (X - 100) + 5 * np.clip((104 - X) / 20, 0, 1) ** 2)) / 1.1) ** 2) * np.clip((X - 82) / 8, 0, 1) * np.clip((121 - X) / 6, 0, 1); q = q * (1 - .72 * mouth)[..., None]
    c = mix(c, q, m); a = np.maximum(a, m)
    nose = np.clip((1 - np.hypot((X - 124) / 7.2, (Y - 89) / 5.8)) * 14, 0, 1); c = mix(c, tint(.30 + .5 * np.exp(-(((X - 122) / 3) ** 2 + ((Y - 86) / 1.8) ** 2)), (10, 10, 14), (34, 32, 42), (200, 200, 210)), nose); a = np.maximum(a, nose)
    # the eye: a dark almond with an amber iris
    u, v = (X - 86) * np.cos(-.12) + (Y - 74) * np.sin(-.12), -(X - 86) * np.sin(-.12) + (Y - 74) * np.cos(-.12); e = 1 - (np.abs(u) / 10.5) ** 2.2 - (np.abs(v) / 8.6) ** 2; eye = np.clip(e * 10, 0, 1); ringed = np.clip((e + .34) * 8, 0, 1)
    c = mix(c, np.ones(c.shape) * np.array([12, 14, 24.]), ringed * .92); iris = np.clip((1 - np.hypot(u - 1.2, v) / 7.8) * 8, 0, 1) * eye; c = mix(c, np.array([16, 104, 196.]) * (.75 + .06 * (v + 7))[..., None], iris); pupil = np.clip((1 - np.hypot((u - 1.8) / 4.9, v / 5.9)) * 8, 0, 1); c = mix(c, np.ones(c.shape) * 8., pupil)
    c = c + (np.exp(-(((u + 1.6) / 2.) ** 2 + ((v + 3.4) / 2.) ** 2)) * 1.3 + .45 * np.exp(-(((u - 4) / 1.3) ** 2 + ((v - 3) / 1.3) ** 2)))[..., None] * 235
    out(name, c, a, w, h)
    # the closed lid lies over the eye
    lid = np.clip((e + .42) * 8, 0, 1); lc = paint(l * .96, ORANGE); arc = np.exp(-((v - 4.6 + (u / 9.5) ** 2 * 3.6) / 1.35) ** 2) * (np.abs(u) < 11); lc = lc * (1 - .85 * arc)[..., None]; r = (slice(60 * K, 90 * K), slice(70 * K, 104 * K)); save(OUTF + 'lid.png', *down(lc[r], lid[r], 34, 30))


def torso():
    """Standing body without legs, 200 x 120. The neck joins at (158, 34), the tail at (22, 50)."""
    w, h = 200, 120; X, Y, _ = field(w, h, K); d = join(cap(X, Y, 48, 60, 33, 100, 62, 28), cap(X, Y, 100, 62, 28, 142, 58, 32), cap(X, Y, 142, 54, 28, 166, 30, 19)); m, l = fur(d, X, Y, .12, 11, 1.8, 24.); s = strokes(*X.shape, .3, 12)
    q = paint(l, ORANGE); belly = Y - (80 - 26 * np.clip((X - 128) / 34, 0, 1)) - 0 * X; q = mix(q, paint(l + .14, CREAM), patch(belly, s)); out('torso', q, m, w, h)


def leg():
    """One leg, 52 x 92, pivot at (24, 14). Dark socks as every fox wears."""
    w, h = 52, 92; X, Y, _ = field(w, h, K); d = join(cap(X, Y, 24, 16, 14, 22, 48, 8.5), cap(X, Y, 22, 48, 8.5, 23, 76, 6.5), cap(X, Y, 23, 79, 6.5, 32, 80, 6.), k=3.); m, l = fur(d, X, Y, 1.5, 14, 1., 8.); s = strokes(*X.shape, 1.5, 15); q = mix(paint(l, ORANGE), paint(l + .02, DARK), patch(Y - 46, s, 3, 3)); out('leg', q, m, w, h)


def sit():
    """The body of a sitting fox, 140 x 168, paws on row 162. The neck joins at (92, 38), the tail at (30, 140)."""
    w, h = 140, 168; X, Y, _ = field(w, h, K); s = strokes(*X.shape, 1.2, 17)
    back = join(cap(X, Y, 84, 44, 22, 70, 92, 34), cap(X, Y, 70, 92, 34, 56, 124, 36), k=8.); m, l = fur(back, X, Y, 1.25, 18, 1.8, 26.); q = paint(l, ORANGE); bib = X - (84 + (Y - 40) * .06) - 8 * np.sin((Y - 30) / 40.); q = mix(q, paint(l + .12, CREAM), patch(np.minimum(bib, 116 - Y), s, 3, 4)); c, a = q, m.copy()
    for x, g, seed in ((104, .72, 19), (90, 1., 20)):
        d = join(cap(X, Y, x - 6, 78, 14, x, 128, 8.5), cap(X, Y, x, 128, 8.5, x + 1, 152, 7.), cap(X, Y, x + 1, 155, 7., x + 10, 156, 6.4), k=3.); lm, ll = fur(d, X, Y, 1.5, seed, 1., 9.); lq = mix(paint(ll * g, ORANGE), paint(ll * g, DARK), patch(Y - 116, s, 3, 3)); c = c * (1 - .35 * np.clip(cv2.GaussianBlur(lm, (0, 0), 2 * K), 0, 1) * (1 - lm))[..., None]; c = mix(c, lq, lm * np.clip((Y - 66) / 22, 0, 1)); a = np.maximum(a, lm)
    d = join(cap(X, Y, 48, 122, 32, 62, 138, 22), k=1.); hm, hl = fur(d, X, Y, .5, 21, 1.6, 20.); c = c * (1 - .42 * np.clip(cv2.GaussianBlur(hm, (0, 0), 3 * K), 0, 1) * (1 - hm))[..., None]; c = mix(c, paint(hl, ORANGE), hm); a = np.maximum(a, hm)
    d = cap(X, Y, 46, 156, 7.4, 82, 157, 7.); pm, pl = fur(d, X, Y, .1, 22, .8, 7.); c = mix(c * (1 - .4 * np.clip(cv2.GaussianBlur(pm, (0, 0), 1.6 * K), 0, 1) * (1 - pm))[..., None], paint(pl, DARK), pm); a = np.maximum(a, pm); out('sit', c, a, w, h)


def tail():
    """The brush, lying to the left, 176 x 84. It hangs on (166, 34)."""
    w, h = 176, 84; X, Y, _ = field(w, h, K); d = join(cap(X, Y, 166, 34, 8, 128, 40, 20), cap(X, Y, 128, 40, 20, 74, 46, 27), cap(X, Y, 74, 46, 27, 40, 40, 20), cap(X, Y, 40, 40, 19, 10, 26, 3), k=5.); m, l = fur(d, X, Y, np.pi - .15, 24, 2.3, 24.); s = strokes(*X.shape, .15, 25, 30); q = mix(paint(l, ORANGE), paint(l + .10, CREAM), patch(52 - X + 7 * np.sin(Y / 7.), s, 4, 6)); out('tail', q, m, w, h)


def lantern_blue():
    """The lantern of the fox family: the miner's lantern with a cold flame and silver fittings."""
    q = load('art/shared/lantern.png'); c, a = q[..., :3], q[..., 3] / 255; v = lum(c)[..., None]; hot = np.clip((c[..., 2:] - 130) / 90, 0, 1); steel = v * np.array([1.5, 1.12, .86]); flame = np.array([255, 190, 70.]) * np.clip(v / 150, .25, 1.) + np.clip(v - 150, 0, 99) * np.array([.2, .8, 1.6]); save(OUTF + 'lantern_blue.png', steel * (1 - hot) + flame * hot, a)


def badges():
    """Stamps of room 10 for the picker, 64 x 64: a warm burrow, and two foxes on blue."""
    w = h = 64; X, Y, k = field(w, h); R = np.hypot(X - 32, Y - 32); disc_ = np.clip((29 - R) * k, 0, 1); ring = np.clip((2.6 - np.abs(R - 27.5)) * k, 0, 1); l, _, _ = solid(ring, k, 2.5)
    small = lambda n: cv2.resize(load(OUTF + n + '.png'), None, fx=k * .5, fy=k * .5, interpolation=cv2.INTER_AREA)
    def stamp(c, art, x, y, z, flip=False):
        q = art[:, ::-1] if flip else art; q = cv2.resize(q, None, fx=z, fy=z, interpolation=cv2.INTER_AREA); P = np.zeros((h * k, w * k, 4)); x0, y0 = int(x * k), int(y * k); hh, ww = min(q.shape[0], h * k - y0), min(q.shape[1], w * k - x0); P[y0:y0 + hh, x0:x0 + ww] = q[:hh, :ww]; return mix(c, P[..., :3], P[..., 3] / 255)
    hd = small('head')
    c = np.ones(X.shape + (3,)) * np.array([26, 52, 84.]) * (1.1 - Y / 90)[..., None]; door = np.clip((1 - np.maximum(np.hypot((X - 32) / 19, (Y - 30) / 19) * (Y < 30), (np.abs(X - 32) / 19) * (Y >= 30))) * 20, 0, 1) * (Y < 52); c = mix(c, np.array([60, 150, 235.]) * (.55 + .5 * np.exp(-(((X - 32) / 13) ** 2 + ((Y - 38) / 14) ** 2)))[..., None], door); c = stamp(c, hd, 14, 20, .52); save(OUT + 'badge_shelter.png', *down(mix(c, tint(l, (12, 44, 92), (34, 142, 226), (170, 236, 255)), ring), np.maximum(disc_, ring), w, h))
    c = np.ones(X.shape + (3,)) * np.array([150, 84, 24.]) * (1.15 - Y / 80)[..., None] + (np.exp(-(((X - 32) / 16) ** 2 + ((Y - 14) / 12) ** 2)) * 90)[..., None] * np.array([1., .9, .5]); c = stamp(c, hd, 4, 10, .58); c = stamp(c, hd, 29, 27, .42, True); save(OUT + 'badge_reunion.png', *down(mix(c, tint(l, (60, 30, 12), (220, 150, 60), (255, 240, 190)), ring), np.maximum(disc_, ring), w, h))


ALL = {f.__name__: f for f in (head, torso, leg, sit, tail, lantern_blue, badges)}
if __name__ == '__main__':
    for n in sys.argv[1:] or ALL: ALL[n]()
