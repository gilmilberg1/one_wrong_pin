"""Level 2, Steam Steps: a water tower above a shallow channel of lava."""
from gallery import *
from pm import inpaint
CX, PIN_Y = 470, 822
GAP = (352, 588)          # the channel in the floor
LIP = 1328                # level of the liquid
BED = 1410                # floor of the channel


def roof():
    """Ceiling of the gallery. The clean right shoulder is mirrored to the left."""
    im = ref(12)
    out = [(786, 866), (790, 858), (834, 860), (846, 880), (870, 892), (880, 910), (879, 955), (893, 978), (780, 978)]
    arch = [(465, 867), (786, 867), (800, 930), (850, 978), (776, 978), (776, 958), (752, 926), (728, 904), (700, 890), (465, 890)]
    hole = box(465, 850, 770, 872) > 0
    s = (shape(out, 0) > 0) | (shape(arch, 0) > 0)
    im = fill(im, hole & s, s & ~hole & (YY < 960), 40, 3)
    C, a = matte(im, np.maximum(shape(out, .5), shape(arch, .5)))
    m = np.maximum(shape(out, .6), shape(arch, .6)); a = np.where((YY > 960) | (XX < 780), m, a) * (XX >= 465)
    L = Layer()
    for k in (1, -1):
        g, ga = place(C, a, [[k, 0, 465 - 465 * k], [0, 1, 0]]); L.put(g, ga)
    # a low parapet with a moonlit edge closes the step between tower and shoulder
    b = ref(12); m = box(232, 202, 299, 237, 1.5)
    for k in (1, -1):
        for q, x in ((1, 672), (-1, 804)):
            K = k * q; g, ga = place(b, m, [[K, 0, (x if k == 1 else 930 - x) - (232 if q == 1 else 232) * K], [0, 1, 838 - 202]]); under = Layer(); under.put(g, ga); under.put(L.rgb(), L.a); L.c, L.a = under.c, under.a
    L.cut(box(CX - 54, 850, CX + 54, 900, 1.5))
    return L


def channel(L):
    """Cut the floor open and line the gap with stone."""
    x0, x1 = GAP; im = ref(15); f = floor_clean()
    L.cut(box(x0, 1296, x1, 1441, 1))
    # dressed corner posts of the giant's ledges, on both sides of the gap
    post = box(652, 1102, 704, 1166, 1)
    # bed: a row of the slab, set lower
    row = f[1340:1382, 262:588]; n = x1 - x0 + 60; row = row[:, :n]; bed = np.zeros((H, W, 3)); y = BED; bed[y:y + row.shape[0], x0 - 30:x0 - 30 + row.shape[1]] = row
    L.put(bed * .8, box(x0 - 30, y, x1 + 30, y + 36, 2) * np.clip((1441 - YY) / 8, 0, 1))
    for k, x in ((1, x1), (-1, x0)):
        for y in (1384, 1331):
            s = .84; g, ga = place(im, post, [[k * s, 0, x - 652 * k * s], [0, s, y - 1102 * s]]); L.put(g, ga * np.clip((1440 - YY) / 8, 0, 1))


def build():
    L = Layer(); r = roof(); T = Layer(); tower(T, CX, PIN_Y)
    ground(L); channel(L)
    A = Layer(); A.put(T.rgb(), T.a); A.put(r.rgb(), r.a); A.put(L.rgb(), L.a)
    # the ledge of the tank lies on the roof
    A.put(T.rgb(), T.a * box(300, 828, 640, 866, 3))
    return A


def walls():
    """Tank, gallery and channel seen from inside."""
    t = bricks(); room = shape([(80, 978), (110, 930), (160, 885), (780, 885), (830, 930), (850, 978), (850, 1322), (80, 1322)], 1.)
    tank = np.maximum(box(330, 590, 610, 850, 1), box(405, 840, 535, 905, 1)); g = back_wall()
    warm = np.exp(-(((XX - 470) / 230) ** 2 + ((YY - 1330) / 190) ** 2))[..., None]
    g = g * np.clip(1.2 - .5 * np.hypot((XX - 470) / 420, (YY - 1120) / 300), .3, 1.1)[..., None]
    b = ref(16); col = spread(b, box(200, 262, 380, 330) * (YY > 262) > 0); col = np.roll(col, (347, 180), (0, 1)); b = col * (1 + (t - 1) * .7)
    w = g * room[..., None] + b * (1 - room[..., None]) * tank[..., None]; a = np.maximum(room, tank)
    bed = box(GAP[0] - 3, 1312, GAP[1] + 3, BED + 8, 2); w = w * (1 - bed[..., None]) + g * .55 * bed[..., None]; a = np.maximum(a, bed)
    return w / np.maximum(a, 1e-3)[..., None], a


def liquids():
    b = ref(16); crest = [(156, 344), (165, 341), (180, 338), (196, 337), (215, 340), (236, 345), (258, 348), (280, 348), (300, 345), (318, 340), (336, 337), (352, 338), (372, 342), (392, 345), (408, 342), (424, 339)]
    a = shape(crest + [(424, 486), (156, 486)], .7); hole = (YY > 462) & (YY < 490) & (XX > 150) & (XX < 430)
    im = fill(b, hole, (a > .9) & (YY < 460) & (YY > 410) & (XX > 170) & (XX < 412), 60, 3); g, ga = place(im, a, shift(180, 347))
    l = ref(17); top = [(338, 818), (360, 818), (366, 814), (384, 808), (400, 806), (412, 803), (430, 802), (446, 808), (458, 815), (474, 820), (500, 820), (520, 821), (536, 818), (552, 822), (570, 822)]
    m = shape(top + [(570, 906), (338, 906)], .7); sx = (GAP[1] - GAP[0]) / 230.; sy = (BED - 1316) / 90.
    h, ha = place(l, m, [[sx, 0, GAP[0] - 339 * sx], [0, sy, 1316 - 818 * sy]]); ha = ha * box(GAP[0], 0, GAP[1], H, 1)
    return (g, ga), (h, ha)


def light():
    """Where the glowing channel lights the stone. Red is unused, green is the channel."""
    dx = np.maximum(np.maximum(GAP[0] - XX, XX - GAP[1]), 0); d = np.hypot(dx, np.maximum(1322 - YY, 0) * .8)
    g = np.exp(-d / 46.) * (YY > 1100) + .22 * np.exp(-((XX - 470) / 260) ** 2) * np.exp(-((YY - 885) / 26) ** 2)
    return np.dstack([g * 0, np.clip(g, 0, 1), g * 0])


if __name__ == '__main__':
    A = build(); w, wa = walls(); water, lava = liquids(); D = 'art/level_102/'
    save(D + 'masonry.png', A.rgb()[520:1441], A.a[520:1441]); save(D + 'wall.png', w[580:1420, 60:880], wa[580:1420, 60:880])
    save(D + 'water.png', water[0][676:840, 332:608], water[1][676:840, 332:608]); save(D + 'lava.png', lava[0][1294:1414, 348:592], lava[1][1294:1414, 348:592])
    save(D + 'light_map.png', cv2.resize(light()[520:1441], (235, 230), interpolation=cv2.INTER_AREA) * 255); cooled(244, 104, 9, D + 'bridge')
    preview([(w, wa), water, lava, (A.rgb(), A.a)], 480, 1460)
