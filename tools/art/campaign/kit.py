"""Shared helpers for the campaign boards. Everything works in 941 x 1672 art pixels."""
import os, sys, numpy as np, cv2
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'art'))
from pm import inpaint
from pymatting import estimate_alpha_cf, estimate_foreground_ml
W, H = 941, 1672
YY, XX = np.mgrid[0:H, 0:W].astype(np.float64)
_refs = {}


def ref(name):
    """One painting as float BGR."""
    if name not in _refs:
        _refs[name] = cv2.imread(f'{ROOT}/references/{"12-style" if name == 12 else name}.png').astype(np.float64)
    return _refs[name]


def load(path):
    return cv2.imread(os.path.join(ROOT, path), cv2.IMREAD_UNCHANGED).astype(np.float64)


def save(path, rgb, a=None):
    o = np.clip(rgb, 0, 255) if a is None else np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 1) * 255])
    path = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    cv2.imwrite(path, np.round(o).astype(np.uint8))
    print(os.path.relpath(path, ROOT), o.shape[1], o.shape[0])


def shape(pts, blur=.6, size=(H, W)):
    """Anti-aliased polygon mask, 0 to 1."""
    m = np.zeros(size, np.uint8)
    for p in (pts if isinstance(pts[0][0], (tuple, list)) else [pts]):
        cv2.fillPoly(m, [np.round(np.array(p, float) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
    m = m / 255.
    return cv2.GaussianBlur(m, (0, 0), blur) if blur else m


def box(x0, y0, x1, y1, soft=0.):
    if not soft:
        return ((XX >= x0) & (XX < x1) & (YY >= y0) & (YY < y1)).astype(float)
    s = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))
    return s((XX - x0) / soft + .5) * s((x1 - XX) / soft + .5) * s((YY - y0) / soft + .5) * s((y1 - YY) / soft + .5)


def matte(img, mask, band=9, gamma=.6):
    """Soft alpha along the outline of a mask, with the background colour removed."""
    ys, xs = np.where(mask > .02)
    y0, y1, x0, x1 = max(ys.min() - 16, 0), min(ys.max() + 17, mask.shape[0]), max(xs.min() - 16, 0), min(xs.max() + 17, mask.shape[1])
    m = (mask[y0:y1, x0:x1] > .5).astype(np.uint8)
    e = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (band, band))
    tri = np.full(m.shape, .5)
    tri[cv2.erode(m, e, borderValue=1) > 0] = 1
    tri[cv2.dilate(m, e) == 0] = 0
    I = np.clip(img[y0:y1, x0:x1, ::-1] / 255., 0, 1)
    a = np.clip((estimate_alpha_cf(I ** gamma, tri) - .05) / .9, 0, 1)
    F = estimate_foreground_ml(I, a)[..., ::-1] * 255
    F = np.where((a > .98)[..., None], img[y0:y1, x0:x1], F)
    A = np.zeros(mask.shape)
    C = img.copy()
    A[y0:y1, x0:x1] = a
    C[y0:y1, x0:x1] = F
    return C, A


class Layer:
    """A premultiplied RGBA canvas for assembling a building from painted parts."""

    def __init__(self):
        self.c = np.zeros((H, W, 3))
        self.a = np.zeros((H, W))

    def put(self, img, alpha):
        self.c = self.c * (1 - alpha[..., None]) + img * alpha[..., None]
        self.a = self.a * (1 - alpha) + alpha

    def cut(self, alpha):
        self.c *= (1 - alpha)[..., None]
        self.a *= 1 - alpha

    def rgb(self):
        return self.c / np.maximum(self.a, 1e-3)[..., None]


def place(img, alpha, matrix):
    """Move, scale or mirror a painted part. matrix maps source to target."""
    M = np.array(matrix, float)
    pre = np.dstack([img * alpha[..., None], alpha]).astype(np.float32)
    k = np.sqrt(abs(np.linalg.det(M[:, :2])))
    if k < .8:
        pre = cv2.GaussianBlur(pre, (0, 0), .45 / k)
    o = cv2.warpAffine(pre, M, (W, H), flags=cv2.INTER_CUBIC, borderValue=0).astype(np.float64)
    a = np.clip(o[..., 3], 0, 1)
    return np.clip(o[..., :3] / np.maximum(a, 1e-3)[..., None], 0, 255), a


def shift(dx, dy, sx=1., sy=None):
    return [[sx, 0, dx], [0, sx if sy is None else sy, dy]]


def bricks(seed=11, rowh=47, joint=.17):
    """Running-bond relief with real painted stone grain, mean about 1."""
    rng = np.random.default_rng(seed)
    tone = np.ones((H, W)); y = 0; prev = []
    while y < H:
        rh = int(rowh * rng.uniform(.88, 1.12)); x = -rng.integers(20, 90); js = []
        while x < W:
            bw = int(rowh * rng.uniform(1.7, 2.7))
            while any(abs(x + bw - p) < 18 for p in prev): bw += 9
            cv2.rectangle(tone, (int(x + 2), y + 2), (int(x + bw - 3), y + rh - 3), 1 + rng.normal(0, .055), -1)
            x += bw; js.append(x)
        prev = js; y += rh
    d = cv2.distanceTransform((tone != 1).astype(np.uint8), cv2.DIST_L2, 5)
    n = lambda s, k: cv2.GaussianBlur(rng.normal(size=(H, W)), (0, 0), s) * k
    nx, ny = n(9, 22), n(9, 22)
    f = lambda a: cv2.remap(a.astype(np.float32), (XX + nx).astype(np.float32), (YY + ny).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    d = f(d); tone = cv2.GaussianBlur(f(tone), (0, 0), 1.5)
    amp = np.clip(.55 + n(40, 28), .15, 1); j = 1 - np.exp(-(d / 3.2) ** 1.3)
    m = (1 + (tone - 1) * amp) * (1 - joint * amp * (1 - j))
    gy = cv2.Sobel(cv2.GaussianBlur(d, (0, 0), 1.2), cv2.CV_32F, 0, 1, ksize=3)
    m += .035 * amp * np.exp(-((d - 5) / 2.2) ** 2) * np.clip(gy / 6, -1, 1)
    g = ref(14)[900:1100, 325:570]; g = np.clip(g / cv2.GaussianBlur(g, (0, 0), 3.5, borderType=cv2.BORDER_REFLECT), .8, 1.25)
    g = np.vstack([np.hstack([g, g[:, ::-1]]), np.hstack([g[::-1], g[::-1, ::-1]])])
    return m[..., None] * np.tile(g, (H // g.shape[0] + 1, W // g.shape[1] + 1, 1))[:H, :W]


def spread(img, known, levels=(160, 70, 30, 12)):
    """Extend painted colours smoothly over everything that is not known."""
    q = .25; o = None
    K = cv2.resize(known.astype(float), None, fx=q, fy=q, interpolation=cv2.INTER_AREA)
    I = cv2.resize(img * known[..., None], None, fx=q, fy=q, interpolation=cv2.INTER_AREA)
    for s in levels:
        d = cv2.GaussianBlur(K, (0, 0), s * q); n = cv2.GaussianBlur(I, (0, 0), s * q) / np.maximum(d, 1e-6)[..., None]
        c = np.clip(d * 3, 0, 1)[..., None]; o = n if o is None else o * (1 - c) + n * c
    return cv2.resize(o, (img.shape[1], img.shape[0]), interpolation=cv2.INTER_CUBIC)


def fill(img, hole, src, pad=24, levels=4):
    """Patch-based repair of a hole from allowed source pixels nearby."""
    ys, xs = np.where(hole)
    y0, y1, x0, x1 = max(ys.min() - pad, 0), min(ys.max() + pad, img.shape[0]), max(xs.min() - pad, 0), min(xs.max() + pad, img.shape[1])
    s = (slice(y0, y1), slice(x0, x1))
    out = img.copy(); out[s] = np.where(hole[s][..., None], inpaint(img[s], hole[s], src[s] & ~hole[s], levels=levels), img[s])
    return out


def flat(layer, back=(70, 45, 25)):
    """Quick look at a layer on a plain colour."""
    return layer.c + (1 - layer.a[..., None]) * np.array(back, float)


def fbm(h, w, s, seed, octaves=4):
    r = np.random.default_rng(seed); o = np.zeros((h, w))
    for k in range(octaves):
        n = cv2.GaussianBlur(r.normal(size=(h, w)), (0, 0), max(s / 2 ** k, .6)); o += n / n.std() / 2 ** k
    return o / o.std()


def cooled(w, h, seed, name):
    """Lava turned to stone: painted boulders relit from above, with a map of its cracks."""
    def rocks(w, h, flip):
        s = ref(15)[262:364, 318:618].copy()
        g = (s[..., 1] > s[..., 2] * 1.08) & (s[..., 1] > s[..., 0] * 1.05) & (s[..., 1] > 45); g = cv2.dilate(g.astype(np.uint8), np.ones((5, 5))) > 0
        s = np.where(g[..., None], inpaint(s, g, ~g, levels=4), s); s = s[:, ::-1] if flip else s
        s = s[:, 20:20 + min(280, int(w * 1.1))]
        s = cv2.resize(s, (w, h), interpolation=cv2.INTER_CUBIC); l = s @ np.array([.11, .59, .30])
        return np.clip(l[..., None] * np.array([.92, .93, 1.06]) * 1.55 + 3, 0, 255) * .75 + s * .375
    rng = np.random.default_rng(seed); r = rocks(w, h, seed % 2 == 0); y, x = np.mgrid[0:h, 0:w]
    edge = 9 + cv2.GaussianBlur(rng.normal(size=(1, w)), (0, 0), 9)[0] * 9 + 2 * np.sin(np.arange(w) / 27.)
    edge[:26] = edge[:26] * np.linspace(0, 1, 26) + 9 * np.linspace(1, 0, 26); edge[-26:] = edge[-26:] * np.linspace(1, 0, 26) + 9 * np.linspace(0, 1, 26)
    a = np.clip(y - edge[None] + .5, 0, 1); d = y - edge[None]; band = np.exp(-((d - 9) / 8.) ** 2)[..., None]
    r = r * (1 + .7 * band) + band * np.array([34, 32, 34.]); r *= (1 - .6 * np.exp(-np.clip(d, 0, 99) / 1.3))[..., None]; r *= np.clip(1.08 - .5 * (y / h), 0, 2)[..., None]
    l = r @ np.array([.11, .59, .30]); loc = cv2.GaussianBlur(l, (0, 0), 7); crease = np.clip((loc * .80 - l) / np.maximum(loc, 8) * 2.6, 0, 1)
    veins = np.exp(-np.abs(fbm(h, w, 20, seed + 26, 3)) * 9) * .8; e = cv2.GaussianBlur(np.clip(crease + veins * np.clip(.9 - crease, 0, 1), 0, 1), (0, 0), .8)
    save(f'{name}.png', r, a); save(f'{name}_heat.png', np.dstack([np.clip(cv2.GaussianBlur(e, (0, 0), 6) * 1.6, 0, 1), e, np.clip(.5 + fbm(h, w, 26, seed + 70) * .16, 0, 1)]) * 255)


def preview(layers, y0=0, y1=H, vista=True, gamma=.8):
    """Stack (rgb, alpha) pairs over the cave for a quick look. Set BOARD_PREVIEW to a file name."""
    path = os.environ.get('BOARD_PREVIEW')
    if not path:
        return
    c = np.zeros((H, W, 3))
    if vista:
        v = load('art/shared/vista.png'); c[176:1441] = v[..., :3] * v[..., 3:] / 255
    for rgb, a in layers: c = c * (1 - a[..., None]) + rgb * a[..., None]
    cv2.imwrite(path, np.clip(255 * (np.clip(c, 0, 255) / 255) ** gamma, 0, 255).astype(np.uint8)[y0:y1])
