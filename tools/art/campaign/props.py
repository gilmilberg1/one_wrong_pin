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
    n = int(2 * r + 4); Y, X = np.mgrid[0:n * k, 0:n * k] / float(k) - n / 2.; R = np.hypot(X, Y); z = np.sqrt(np.clip(1 - (R / r) ** 2, 0, 1)); l = np.clip(.35 + .7 * (z * .55 - X / r * .32 - Y / r * .55), .1, 1.3); c = l[..., None] * np.array([40, 140, 220.]) * bright + np.clip(l - .92, 0, 1)[..., None] * np.array([120, 220, 160.]); return down(c, np.clip((r - R) * k + .5, 0, 1), n, n)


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
    plate = poly([(76, 6), (111, 6), (111, 22), (72, 22)], w, h, k); g = np.array([44, 140, 205.]) * (1.15 - .35 * Y / 22)[..., None]; c = mix(c, g, plate); a = np.maximum(a, plate); q = lambda x, y, rx, ry: np.clip((1 - np.hypot((X - x) / rx, (Y - y) / ry)) * 8, 0, 1); sole = np.maximum(q(92, 17, 9, 4.6), q(94, 10, 6.5, 2.6)); c = mix(c, np.array([12, 34, 60.]) * np.ones(c.shape), sole)
    c, a = rim(c, a, 2); save('art/level_111/leaf.png', *down(c, a, w, h))


def collar():
    """The golden stop on the lift's chain, which the latch holds down."""
    w, h, k = 40, 34, 3; c, a, Y, X, k = turned([(0, 7), (5, 8), (6, 15), (12, 17), (22, 17), (28, 15), (29, 8), (34, 7)], w, h, seed=4); c, a = rim(c, a, 2); save('art/level_111/collar.png', *down(c, a, w, h))


def lantern_(): lantern()


ALL = {f.__name__: f for f in (key_beam, lift, collar, lantern_)}
if __name__ == '__main__':
    for n in sys.argv[1:] or ALL: ALL[n]()
