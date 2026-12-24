"""Board 16, The Mixing Vault. The composition of the painting, laid again by the
mason, because the painting lacks the ways the water and the lava need: a slope
from each neck into the one bowl, and a pipe that leaves each neck higher up."""
from mason import *
D = 'art/level_16/'
AXIS = 470.5
LEDGE = 1258
BODY = [(84, 330), (82, 246), (98, 210), (150, 198), (300, 194), (420, 200), (470, 196)]
SIDE = [(84, 330), (96, 344), (98, 520), (128, 540), (128, 612), (104, 636), (104, 742), (84, 762), (82, 868), (30, 900), (24, 1000), (32, 1040), (32, 1244), (16, 1256), (16, 1302), (34, 1312), (40, 1444)]


def m_(pts): return [(2 * AXIS - x, y) for x, y in pts]


def both(f):
    """Lay something on the left and once more, mirrored, on the right."""
    f(1); f(-1)


def X(x, k): return x if k > 0 else 2 * AXIS - x


def hall():
    h = Hall(9); h.body(BODY + m_(BODY)[::-1] + m_(SIDE)[1:] + SIDE[::-1])
    # everything a liquid can reach is one dark room: necks, slopes, bowl and shaft
    ways = [[(282, 480), (398, 480), (398, 660), (350, 700), (282, 676)], [(282, 640), (350, 700), (398, 640), (424, 640), (424, 560), (446, 530), (495, 530), (517, 560), (517, 640), (543, 640), (591, 700), (659, 640), (659, 676), (591, 766), (591, 1444), (350, 1444), (350, 766), (282, 676)]]
    ways.append(m_(ways[0])); h.wall(union(*ways), .92, 14, tone=(1.25, 1.02, .86), deep=30.)
    both(lambda k: h.wall(sorted_([(X(336, k), 1090), (X(352, k), 1090), (X(352, k), LEDGE), (X(236, k), LEDGE), (X(236, k), 1090)]), .95, 12, warm=[(X(300, k), 1200, 70, 90, .5)]))
    # the tall rooms of the miner and of the chest, with the overflow above them
    both(lambda k: (h.wall(arched(*sorted((X(98, k), X(238, k))), 738, 52, LEDGE), 1.1, 12, warm=[(X(168, k), 1130, 110, 170, .95), (X(168, k), 860, 80, 90, .3)])))
    both(lambda k: h.wall(arched(*sorted((X(162, k), X(420, k))), 334, 82, 476), .95, 5, tone=(1.5, 1.1, .8)))
    # frames
    def side(k):
        r = lambda p: [(X(x, k), y) for x, y in p][::1 if k > 0 else -1]
        h.trim(np.array(r([(267, 496), (267, 676), (336, 768), (336, 1096)])[::-1]), 28); h.trim(np.array(r([(411, 648), (411, 496)])[::-1]), 26)
        h.trim(np.array(r([(276, 1090), (350, 1090)])), 22, .95)
        h.hood(*sorted((X(98, k), X(238, k))), 738, 52, 24); h.post(X(86, k), 738, LEDGE, k > 0, .7, 24); h.post(X(251, k), 738, 1086, k < 0, 0, 24)
        h.trim(np.array(r([(336, LEDGE + 30), (336, 1440)])[::-1]), 28)
        h.trim(np.array(r([(150, 490), (280, 490)])), 24, .95); h.trim(np.array(r([(400, 490), (432, 490)])), 24, .95)
        h.hood(*sorted((X(162, k), X(420, k))), 334, 82, 30); h.post(X(146, k), 334, 482, k > 0, .9, 30); h.post(X(436, k), 334, 482, k < 0, .9, 30); h.keystone(X(291, k), 236, .62)
        h.slab(*sorted((X(18, k), X(352, k))), LEDGE, 44)
        # vaults under the ledge
        h.wall(arched(*sorted((X(80, k), X(196, k))), 1376, 40, 1440), .7, 8, warm=[(X(138, k), 1420, 60, 50, .35)]); h.hood(*sorted((X(80, k), X(196, k))), 1376, 40, 18)
    both(side); h.trim(np.array([(424., 540), (440, 520), (501, 520), (517, 540)]), 24, .95); h.keystone(AXIS, 222, .9)
    for i, x, y, k, f in ((1, 92, 238, .9, False), (3, 806, 228, 1.1, False), (0, 70, 906, .85, False), (1, 872, 906, .9, True), (2, 128, 560, 1., False), (4, 806, 566, .9, False), (3, 250, 1310, 1., False), (0, 800, 1312, .9, False), (2, 470, 560, .9, False), (4, 296, 1110, .8, False)): h.moss(i, x, y, k, f)
    h.shrooms(0, 236, 1440, .5); h.shrooms(2, 716, 1440, .6); h.lantern(112, 1010, .5, 150); h.lantern(829, 1010, .5, 150); h.lantern(300, 1112, .46, 110, .3); h.lantern(641, 1112, .46, 110, .3); h.lantern(AXIS, 566, .5, 130, .3)
    return h.done()


def sorted_(p): return p


def pieces():
    """The overflow pipe (left one, the right one is its mirror image), the lift and the slab."""
    from props import ramp, rod, down, bar, rim, ring_bolt, put
    g = ramp()[:, :230]; v = lum(g)[..., None]; s = (g * .40 + v * np.array([.50, .74, .90]) * .52) * .86; L = Layer(); path = np.vstack([[(282, 588), (236, 588)], curve([(216, 588), (192, 592), (172, 606), (168, 630)], 20), [(168, 650), (168, 768)]]); c, a, _ = ribbon(path, s, 26); L.put(c * 0 + 8, np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((3, 3))), (0, 0), .8), 0, 1) * .9); L.put(c, a)
    def band(x, y, w, hh, vert, k=.78):
        q = down(rod(w, hh, 3, k), np.ones((hh * 3, w * 3)), w, hh)[0]; q = np.rot90(q, 1) if vert else q; P = np.zeros((H, W, 3)); A = np.zeros((H, W)); a_, b_ = q.shape[:2]; P[y - a_ // 2:y - a_ // 2 + a_, x - b_ // 2:x - b_ // 2 + b_] = q; A[y - a_ // 2:y - a_ // 2 + a_, x - b_ // 2:x - b_ // 2 + b_] = 1; L.put(P * 0 + 6, cv2.GaussianBlur(cv2.dilate(A, np.ones((3, 3))), (0, 0), .7) * .9); L.put(P, A)
    band(274, 588, 34, 12, True); band(226, 588, 33, 9, True); band(168, 640, 33, 9, False); band(168, 720, 33, 9, False); band(168, 768, 40, 14, False)
    r = (slice(566, 778), slice(142, 284)); save(D + 'pipe.png', L.rgb()[r], L.a[r])
    w, h = 238, 78; c, a = np.zeros((h, w, 3)), np.zeros((h, w))
    for x in (34, 187): p = np.rot90(cv2.resize(bar(56, 17, 1.2), (56, 17), interpolation=cv2.INTER_AREA), 1); put(c, a, p, np.ones(p.shape[:2]), x, 18)
    q = cv2.resize(bar(150, 9, 1.0), (150, 9), interpolation=cv2.INTER_AREA); put(c, a, q, np.ones(q.shape[:2]), 44, 48); q = down(rod(50, 34, 3, .9), np.ones((102, 150)), 50, 34)[0]; q = np.rot90(q, 1); put(c, a, q, np.ones(q.shape[:2]), 102, 22)
    b = cv2.resize(bar(230, 20, 1.45), (230, 20), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 4, 4); b = cv2.resize(bar(200, 8, 1.3), (200, 8), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 19, 68); c, a = rim(c, a)
    for x in (16, 119, 222): ring_bolt(c, a, x, 14, 6, .95)
    save(D + 'lift.png', c, a); cooled(238, 84, 5, D + 'slab')


if __name__ == '__main__':
    c, a = hall(); hall_png(D, c, a); look([(c, a)], '/tmp/w/16.png'); pieces()
