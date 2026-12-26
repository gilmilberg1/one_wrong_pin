"""The miner on straight legs, for the scene in which everything comes down.

long.png    his painted trousers and boots, drawn out until he stands upright
shorts.png  the same stance with the trousers around his ankles
ring.png    the ring of a standing pin by itself, for his hand
python3 tools/art/clown/stand.py

The texture is the one of the other parts with TALL more rows. Skin, cloth and boots
come from the owner's painting, only the shorts and their hearts are new."""
import os
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")
OUT = os.path.join(ROOT, "art/clown")
TALL = 84
W, H = 286, 390 + TALL
K = 4


def art(name):
    return np.array(Image.open(os.path.join(ROOT, "art", name)).convert("RGBA")).astype(float)


def sample(src, x, y):
    a = src.copy()
    a[..., :3] *= a[..., 3:] / 255.0
    out = np.stack([map_coordinates(a[..., c], [y, x], order=1, cval=0.0) for c in range(4)], -1)
    keep = np.maximum(out[..., 3:], 1e-3) / 255.0
    out[..., :3] /= keep
    out[..., 3] = np.where(out[..., 3] < 2, 0, out[..., 3])
    return np.clip(out, 0, 255)


def over(low, high):
    a = high[..., 3:] / 255.0
    b = low[..., 3:] / 255.0
    full = a + b * (1 - a)
    rgb = (high[..., :3] * a + low[..., :3] * b * (1 - a)) / np.maximum(full, 1e-3)
    return np.concatenate([rgb, full * 255.0], -1)


def save(a, name):
    Image.fromarray(np.clip(a, 0, 255).round().astype("uint8")).save(os.path.join(OUT, name))
    print(name, a.shape[1], a.shape[0])


Y, X = np.mgrid[0:H, 0:W].astype(float)
LEFT, RIGHT = 16.0, -12.0   # how far the boots move together


def trousers():
    """Hips stay, the legs below them are drawn out."""
    legs = art("shared/miner/legs.png")
    rows = np.interp(Y, [0, 255, 286, 316 + TALL, H], [0, 255, 283, 316, 390])
    way = np.clip((Y - 262) / 70.0, 0, 1)
    way = way * way * (3 - 2 * way)
    side = np.where(X < 158, LEFT, RIGHT) * way
    middle = 158 + (LEFT + RIGHT) * 0.5
    side = np.where(X < middle, LEFT, RIGHT) * way
    out = sample(legs, X - side, rows)
    # Half a leg each: nothing of the other one may show in the middle.
    source = X - side
    out[..., 3] *= np.where((X < middle) == (source < 158), 1.0, np.where(way > 0.05, 0.0, 1.0))
    # Between the legs one sees the night behind him, softly.
    gap = np.clip((Y - 330) / 50.0, 0, 1) * 9.0
    out[..., 3] *= np.clip((np.abs(X - middle) - gap) / 2.5 + 0.5 + (gap < 0.5), 0, 1)
    # A fold of shade down the inside, so that the long cloth is no flat strip.
    for foot in (98 + LEFT, 214 + RIGHT):
        off = (X - foot) / 36.0
        shade = 1.0 - 0.34 * np.clip(np.abs(off) - 0.35, 0, 1) * np.clip((Y - 280) / 40, 0, 1) * (Y < 316 + TALL)
        out[..., :3] *= np.where(np.abs(off) < 1.3, shade, 1.0)[..., None]
    return out


def boots():
    legs = art("shared/miner/legs.png")
    side = np.where(X < 162, LEFT, RIGHT)
    out = sample(legs, X - side, Y - TALL)
    out[..., 3] *= (Y > 312 + TALL) * np.where((X < 162) == ((X - side) < 158), 1.0, 0.0)
    return out


def mask(draw):
    big = Image.new("L", (W * K, H * K))
    draw(ImageDraw.Draw(big))
    return np.array(big.resize((W, H), Image.LANCZOS)).astype(float)


def bare_leg(x):
    """His forearm, upright and larger."""
    arm = art("shared/miner/forearm_l.png")
    top, low, half = 318.0, 322.0 + TALL, 17.0
    t = (Y - top) / (low - top)
    calf = half * (1.0 + 0.16 * np.sin(np.clip(t * 1.5 - 0.35, 0, 1) * np.pi) - 0.10 * t)
    u = (X - x) / calf
    out = sample(arm, 82.0 + np.clip(t, 0, 1) * 44.0, 244.0 + u * 15.0)
    base = np.array([214.0, 138.0, 104.0])
    round_ = np.sqrt(np.clip(1.0 - u * u, 0.0, 1.0))
    skin = out[..., :3] * 0.55 + base * 0.45
    skin = skin * (0.52 + 0.56 * round_)[..., None]
    knee = np.exp(-((Y - 340) / 9.0) ** 2 - ((X - x - 2) / 10.0) ** 2)
    skin *= (1.0 + 0.13 * knee - 0.16 * np.exp(-((Y - 352) / 4.0) ** 2 - ((X - x) / 12.0) ** 2))[..., None]
    a = np.clip((1.0 - np.abs(u)) * calf + 0.5, 0, 1) * (Y > top - 8) * (Y < low)
    rim = np.clip((np.abs(u) - 0.86) / 0.14, 0, 1)[..., None]
    skin = skin * (1 - 0.62 * rim)
    return np.concatenate([skin, a[..., None] * 255.0], -1)


def hairs(image, x):
    rng = np.random.default_rng(int(x))
    big = Image.new("RGBA", (W * K, H * K))
    d = ImageDraw.Draw(big)
    for i in range(16):
        a, b = x + rng.uniform(-12, 12), rng.uniform(352, 392)
        d.line([(a * K, b * K), ((a + rng.uniform(-4, 4)) * K, (b + 6) * K)], fill=(74, 40, 24, 190), width=4)
    return over(image, np.array(big.resize((W, H), Image.LANCZOS)).astype(float))


def shorts():
    shape = [(84, 262), (230, 262), (238, 292), (236, 334), (208, 342), (172, 338), (160, 306), (150, 338), (116, 344), (84, 336), (80, 292)]
    a = mask(lambda d: d.polygon([(x * K, y * K) for x, y in shape], fill=255))
    a = np.array(Image.fromarray(a.round().astype("uint8")).filter(ImageFilter.GaussianBlur(1.6))).astype(float)
    a = np.clip((a - 90) * 4, 0, 255)
    inside = gaussian_filter(a, 7) / 255.0
    rng = np.random.default_rng(4)
    folds = gaussian_filter(rng.normal(size=(H, W)), (15, 3)) * 34.0
    light = 0.60 + 0.42 * inside + folds * 0.05 - 0.10 * np.clip((X - 150) / 90, 0, 1) - 0.12 * np.exp(-((X - 160) / 9.0) ** 2) * (Y > 285)
    rgb = np.array([246.0, 238.0, 224.0]) * light[..., None]
    big = Image.new("L", (W * K, H * K))
    d = ImageDraw.Draw(big)
    for x, y, r in [(104, 286, 9), (134, 278, 9), (166, 288, 9), (200, 280, 9), (222, 300, 9), (118, 314, 9), (96, 322, 8), (140, 306, 8), (186, 314, 9), (214, 326, 8), (182, 262, 7), (152, 262, 7)]:
        t = np.linspace(0, 2 * np.pi, 60)
        hx = 16 * np.sin(t) ** 3
        hy = -(13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t))
        d.polygon([((x + p * r / 16) * K, (y + q * r / 16) * K) for p, q in zip(hx, hy)], fill=255)
    heart = np.array(big.resize((W, H), Image.LANCZOS)).astype(float)[..., None] / 255.0
    rgb = rgb * (1 - heart) + np.array([206.0, 34.0, 40.0]) * light[..., None] * 1.05 * heart
    hem = np.exp(-((Y - np.interp(X, [84, 116, 150, 160, 172, 208, 236], [331, 338, 332, 300, 332, 336, 328])) / 1.4) ** 2)
    rgb *= (1 - 0.30 * hem)[..., None]
    rim = np.clip(gaussian_filter(a, 1.6) / 255.0, 0, 1)
    rgb *= np.clip(0.12 + (rim - 0.45) * 2.6, 0.12, 1)[..., None]
    return np.concatenate([rgb, a[..., None]], -1)


def crumpled():
    """The trousers in a heap over the boots."""
    legs = art("shared/miner/legs.png")
    out = np.zeros((H, W, 4))
    for foot, source in ((98 + LEFT, 108.0), (214 + RIGHT, 222.0)):
        top, low = 296.0 + TALL, 334.0 + TALL
        t = (Y - top) / (low - top)
        wide = 39.0 * np.sqrt(np.clip(1.0 - (2 * t - 1.1) ** 2 * 0.72, 0, 1))
        wave = gaussian_filter(np.random.default_rng(int(foot)).normal(size=(H, W)), (5, 9)) * 60.0
        u = (X - foot - 3) / np.maximum(wide, 1)
        s = sample(legs, source + u * 34.0, 282.0 + np.clip((Y + wave - top) / (low - top), 0, 1) * 28.0)
        fold = 0.80 + 0.26 * np.sin((Y + wave) * 0.5)
        s[..., :3] *= (fold * (0.55 + 0.5 * np.sqrt(np.clip(1 - u * u, 0, 1))))[..., None]
        s[..., 3] = np.clip((1 - np.abs(u)) * wide + 0.5, 0, 1) * 255.0 * (t > 0) * (t < 1)
        out = over(out, s)
    return out


def ring():
    pin = Image.open(os.path.join(ROOT, "art/shared/pin_gate.png")).convert("RGBA")
    a = np.array(pin.crop((0, 0, 120, 122))).astype(float)
    y, x = np.mgrid[0:122, 0:120]
    away = np.hypot(x - 59.1, y - 59.1)
    a[..., 3] *= np.clip(58.5 - away, 0, 1)
    return a


save(trousers(), "long.png")
low = np.zeros((H, W, 4))
for at in (98 + LEFT + 2, 214 + RIGHT - 4):
    low = hairs(over(low, bare_leg(at)), at)
save(over(over(over(low, boots()), crumpled()), shorts()), "shorts.png")
save(ring(), "ring.png")
