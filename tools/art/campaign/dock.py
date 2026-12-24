"""A stone channel that can be flooded, for boards 117 and 119: a wet pit with a
floor drain, a low tunnel downstream and arrows that show the current."""
from mason import *
MARK, FLOOR, DRAIN = 1196, 1424, (404, 512)


def channel(h, x0, x1, deck, roof=1306, end=912):
    """Dig the pit between x0 and x1 and its way out below the right bank."""
    h.wall([(x0, deck - 8), (x1, deck - 8), (x1, FLOOR + 90), (x0, FLOOR + 90)], 1.0, 14, tone=(1.15, 1.04, .9)); h.wall([(x1 - 4, roof), (end, roof), (end, FLOOR), (x1 - 4, FLOOR)], .72, 10, tone=(1.3, 1.04, .8)); m = box(x0, deck, x1, FLOOR + 8)
    r = np.random.default_rng(4); edge = MARK + cv2.GaussianBlur(r.normal(size=(1, W)), (0, 0), 7)[0] * 7 + cv2.GaussianBlur(r.normal(size=(1, W)), (0, 0), 2)[0] * 2; wet = np.clip(YY - edge[None], 0, 1) * m; c = h.L.c; v = lum(c)[..., None]
    c = mix(c, v * np.array([1.12, 1.22, .74]) * .86, wet * .8); n = np.clip(.5 + .5 * fbm(H, W, 5, 14), 0, 1); c = c + (np.exp(-((YY - edge[None] - 1.5) / 2.6) ** 2) * m * (.45 + .55 * n))[..., None] * np.array([92, 104, 88.]); drip = np.exp(-np.clip(YY - edge[None], 0, 99) / 16.) * wet * np.clip(fbm(H, W, 3, 8, 2)[MARK][None].repeat(H, 0), 0, 1.5); c = c + drip[..., None] * np.array([34, 40, 32.])
    glow = np.clip((XX - end + 190) / 190, 0, 1) ** 1.8 * box(x1, roof, end, FLOOR); h.L.c = c + glow[..., None] * np.array([70, 44, 12.])
    h.trim(np.array([(end, roof - 9), (x1 - 6, roof - 9)]), 18, .9); a, b = DRAIN; h.wall([(a, FLOOR - 1), (b, FLOOR - 1), (b, 1520), (a, 1520)], .35, 10)
    for p, q in ((x0 - 4, a), (b, end + 6)): h.mass([(p, FLOOR + 6), (q, FLOOR + 6), (q, 1520), (p, 1520)], .7); h.slab(p, q, FLOOR + 4, 26, .82, False, False)
    h.trim(np.array([(a - 8., 1500), (a - 8, FLOOR + 6)]), 16, .8); h.trim(np.array([(b + 8., FLOOR + 6), (b + 8, 1500)]), 16, .8)


def arrows(h, x, y, n=3, s=1.):
    """The current, cut into the stone."""
    for k in range(n):
        q = x + k * 24 * s; p = [(q, y - 14 * s), (q + 14 * s, y), (q, y + 14 * s)]; m = np.zeros((H, W), np.uint8); cv2.polylines(m, [np.int32(np.array(p) * 16)], False, 255, 5, cv2.LINE_AA, 4); m = cv2.GaussianBlur(m / 255., (0, 0), .7); h.L.c *= (1 - .8 * np.roll(m, (-2, -1), (0, 1)))[..., None]; h.L.c = mix(h.L.c, np.array([170, 190, 160.]) * np.ones((H, W, 3)), m * .9)
