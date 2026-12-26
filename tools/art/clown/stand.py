"""The miner on straight legs, for the scene in which everything comes down.

long.png    his painted trousers and boots, drawn out until he stands upright
ring.png    the ring of a standing pin by itself, for his hand
python3 tools/art/clown/stand.py

The texture is the one of the other parts with TALL more rows. Cloth and boots come from the owner's painting."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")
OUT = os.path.join(ROOT, "art/clown")
TALL = 84
W, H = 286, 390 + TALL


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


def ring():
    pin = Image.open(os.path.join(ROOT, "art/shared/pin_gate.png")).convert("RGBA")
    a = np.array(pin.crop((0, 0, 120, 122))).astype(float)
    y, x = np.mgrid[0:122, 0:120]
    away = np.hypot(x - 59.1, y - 59.1)
    a[..., 3] *= np.clip(58.5 - away, 0, 1)
    return a


save(trousers(), "long.png")
save(ring(), "ring.png")
