"""Light for the halls of boards 106, 108 and 109. The flat dark behind their
frames becomes the brick wall of the newer boards, with lanterns, windows and
moss. Frames, ledges and everything the rules need stay where they are."""
from mason import *


# the stone between the two towers of the upper floor
TOWERS = shape([(424, 236), (516, 236), (516, 470), (560, 500), (560, 540), (380, 540), (380, 500), (424, 470)], 1.5)


def dark(c, poly, lo=30, hi=46):
    """Where the painted hall shows nothing but dark, inside an outline."""
    v = lum(cv2.GaussianBlur(c, (0, 0), 1.2)); m = 1 - smooth((v - lo) / (hi - lo)); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5))); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((7, 7))); return cv2.GaussianBlur(m, (0, 0), 1.0) * (shape(poly, 1.5) if isinstance(poly, list) else poly)


def wall(h, m, seed, warm, base=1.15):
    """Bricks into a mask. Its small holes, like hanging chains, throw no wide shadow."""
    big = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((25, 25))); t = keep(f'relief{seed}', lambda: relief(seed)); col = np.array([48, 38, 35.]) * base; add = np.zeros((H, W, 3))
    for x, y, rx, ry, k in warm: add += (k * np.exp(-(((XX - x) / rx) ** 2 + ((YY - y) / ry) ** 2)))[..., None] * np.array([24, 58, 104.])
    d = cv2.distanceTransform((big > .5).astype(np.uint8), cv2.DIST_L2, 5); up = np.zeros((H, W)); M = (big > .5).astype(float)
    for q in (3, 7, 12, 18, 25): up += np.roll(1 - M, q, 0) * .2
    ao = (.42 + .58 * smooth(d / 26)) * (1 - .5 * cv2.GaussianBlur(up, (0, 0), 4)); c = (col + add) * t * ao[..., None]; h.L.c = h.L.c * (1 - m[..., None]) + c * m[..., None]; h.rooms = np.maximum(h.rooms, m)


def start(c, a, seed):
    h = Hall(seed); h.L.put(c, a); return h


def finish(h, a, folder, hole=None):
    c, _ = h.done(); a = a * np.clip((1512 - YY) / 12, 0, 1); a = a if hole is None else a * (1 - hole); save(folder + 'hall.png', c[170:1515], a[170:1515]); return c, a


def hall_106():
    import level_106 as b
    L = b.hall(); c, a = L.rgb(), L.a; h = start(c, a, 9); poly = [(150, 240), (800, 240), (800, 560), (880, 800), (870, 1250), (62, 1250), (62, 800), (140, 560)]
    wall(h, dark(c, poly) * (1 - TOWERS), 14, [(250, 700, 130, 170, .7), (470, 620, 130, 130, .45), (690, 900, 140, 170, .75), (300, 1120, 200, 120, .55), (620, 1120, 170, 130, .55), (290, 400, 120, 110, .55), (610, 400, 110, 100, .55)])
    pit = np.maximum(shape([(262, 1262), (384, 1262), (384, 1510), (262, 1510)], 12), shape([(548, 1262), (724, 1262), (724, 1510), (548, 1510)], 12)) * dark(c, [(0, 1240), (W, 1240), (W, 1520), (0, 1520)], 30, 46); wall(h, pit, 21, [(520, 1290, 260, 90, .25)], .55)
    h.window(604, 600, 100, 168); h.moss(2, 330, 545, 1.1); h.moss(4, 560, 545, 1.); h.shrooms(0, 128, 1244, .45); h.shrooms(2, 840, 1244, .55)
    h.lantern(236, 640, .62, 170); h.lantern(700, 930, .62, 180); h.lantern(462, 640, .5, 130, .25); return finish(h, a, 'art/level_106/')


def hall_108():
    import level_108 as b
    L = b.hall(); c, a = L.rgb(), L.a; a = np.maximum(a, 0); h = start(c, a, 9); poly = [(150, 240), (800, 240), (800, 560), (880, 800), (870, 1186), (62, 1186), (62, 800), (140, 560)]
    wall(h, dark(c, poly) * (1 - TOWERS), 17, [(300, 900, 170, 190, .75), (690, 960, 150, 180, .8), (450, 1090, 220, 110, .5), (640, 640, 110, 120, .3), (630, 400, 110, 100, .55)])
    pit = shape([(266, 1186), (654, 1186), (654, 1424), (266, 1424)], 6) + shape([(655, 1264), (905, 1264), (905, 1424), (655, 1424)], 6); g = 1 + .75 * np.clip(pit, 0, 1) * (1 - .5 * np.clip((YY - 1200) / 260, 0, 1)); h.L.c *= g[..., None]
    h.window(284, 610, 92, 160); h.moss(3, 520, 1210, .8); h.shrooms(0, 700, 1184, .45); h.shrooms(2, 240, 1184, .5)
    h.lantern(330, 890, .62, 190); h.lantern(690, 900, .62, 180); h.lantern(650, 640, .56, 150, .28); return finish(h, a, 'art/level_108/')


def hall_109():
    import level_109 as b
    base, a, g, ga, o = b.hall(); c = base * (1 - ga[..., None]) + g * ga[..., None]; hole = o * (1 - ga) * (YY < b.FLOOR - 1); h = start(c, a, 9); poly = [(150, 466), (800, 466), (800, 560), (880, 800), (870, 1168), (62, 1168), (62, 800), (140, 560)]
    wall(h, dark(c, poly) * (1 - o), 12, [(300, 930, 170, 190, .75), (360, 1080, 160, 120, .55), (460, 480, 160, 130, .5), (700, 700, 150, 130, .7), (820, 1040, 90, 160, .75)])
    pit = shape([(266, 1200), (400, 1200), (400, 1510), (266, 1510)], 12); wall(h, pit, 21, [(330, 1240, 120, 80, .3)], .55)
    h.window(278, 700, 96, 170); h.moss(2, 420, 1205, .9); h.shrooms(0, 128, 1168, .45)
    h.lantern(372, 900, .62, 180); h.lantern(570, 610, .62, 170); h.lamp(800, 1000, 130, .3); c2, a2 = finish(h, a, 'art/level_109/', hole)
    p = Hall(9); x0, x1, y0 = b.CAGE[0] - 146, b.CAGE[0] + 146, 790; p.wall([(x0 - 40, y0 - 60), (x1 + 40, y0 - 60), (x1 + 40, b.FLOOR + 60), (x0 - 40, b.FLOOR + 60)], 1.0, 21, warm=[(b.CAGE[0], 1060, 140, 130, 1.0)]); w = p.L.c * np.clip(.30 + (YY - 800) / 150, .3, 1)[..., None]; f = keep('floor', floor_clean)[1319:1339, 300:300 + x1 - x0]; w[b.FLOOR - 16:b.FLOOR + 4, x0:x1] = f * .9; save('art/level_109/den.png', w[y0:b.FLOOR + 2, x0:x1]); return c2, a2


if __name__ == '__main__':
    for n in sys.argv[1:] or ('106', '108', '109'): look([globals()['hall_' + n]()], f'/tmp/w/{n}.png', 170, 1515)
