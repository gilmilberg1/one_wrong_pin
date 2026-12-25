"""Make the art of the bonus rooms from the owner's six paintings in references/bonus:
three finished rooms and the same three without pins, heroes and buttons. The empty
ones become the backdrops, continued above and below for tall phones. What differs
between a pair is cut out as a sprite. Everything keeps the size of the paintings,
756 pixels for the 941 units of a board. Run: python3 tools/bonus/paint.py [part ...]"""
import json, os, sys, numpy as np, cv2
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'art'))
from pm import inpaint
from pymatting import estimate_alpha_cf, estimate_foreground_ml
W, H = 756, 1344
TMP = os.environ.get('BONUS_TMP', '/tmp/bonus')
os.makedirs(TMP, exist_ok=True)
NAMES = {1: 'island', 2: 'volcano', 3: 'gorge'}
OUT = f'{ROOT}/art/bonus'
os.makedirs(OUT, exist_ok=True)
ABOVE, BELOW = 230, 270          # rows added to every backdrop


def painting(name): return cv2.imread(f'{ROOT}/references/bonus/{name}.jpg').astype(np.float64)


def save(name, img, a=None):
    o = np.clip(img, 0, 255) if a is None else np.dstack([np.clip(img, 0, 255), np.clip(a, 0, 1) * 255])
    cv2.imwrite(f'{OUT}/{name}.png', np.round(o).astype(np.uint8)); print(name, o.shape[1], o.shape[0])


def poly(points, soft=0., size=(H, W)):
    m = np.zeros(size, np.uint8); cv2.fillPoly(m, [np.round(np.array(points, float) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4); m = m / 255.
    return cv2.GaussianBlur(m, (0, 0), soft) if soft else m


# --- Backdrops ---------------------------------------------------------------

def low(img, s=34): return cv2.GaussianBlur(img, (0, 0), s, borderType=cv2.BORDER_REFLECT)


def stitch(upper, lower, lap):
    """Lay lower under upper so that they share lap rows, cut along the least visible path."""
    e = ((upper[-lap:] - lower[:lap]) ** 2).sum(2); e = cv2.GaussianBlur(e, (0, 0), 1.2).T; c = e.copy()
    for x in range(1, len(c)): p = np.pad(c[x - 1], 1, constant_values=1e18); c[x] += np.minimum(np.minimum(p[:-2], p[1:-1]), p[2:])
    k = [int(np.argmin(c[-1]))]
    for x in range(len(c) - 2, -1, -1): j = k[-1]; r = range(max(j - 1, 0), min(j + 2, lap)); k.append(min(r, key=lambda q: c[x][q]))
    cut = np.array(k[::-1], float)[None]; m = np.clip((np.arange(lap)[:, None] - cut) / 3 + .5, 0, 1)[..., None]
    return np.vstack([upper[:-lap], upper[-lap:] * (1 - m) + lower[:lap] * m, lower[lap:]])


def sea(img, patch, rows, ramp, lap=44):
    """More water under a painting: its own waves, mirrored, over a ground that goes on smoothly."""
    o = img; base = low(img, 40)[-1]; base = cv2.GaussianBlur(base[None], (0, 0), 90)[0]; flip = 1
    while len(o) < len(img) + rows:
        p = patch[:, ::-1] if flip else patch[::-1]; flip = 1 - flip
        d = p - low(p); y = len(o) - lap - len(img) + np.arange(len(p)); g = base[None] * (1 + np.clip(y / rows, 0, 1)[:, None] * np.array(ramp))[:, None, :]
        if len(o) == len(img): k = np.clip((np.arange(len(p)) - lap) / 90., 0, 1)[:, None, None]; g = g * k + low(np.vstack([o[-lap:], np.repeat(o[-1:], len(p) - lap, 0)]), 20) * (1 - k)
        o = stitch(o, g + d, lap)
    return o[:len(img) + rows]


def backdrops():
    # Gorge: clear sky above, below the pool and its rocks go on into the dark
    im = painting('gorge-empty'); edge = low(im[:60], 12)[3]; edge = cv2.GaussianBlur(edge[None], (0, 0), 40)[0]; t = np.arange(ABOVE)[::-1, None, None] / ABOVE
    sky = edge[None] * (1 + t * np.array((.10, -.10, -.26))); grain = im[5:45, 250:560] - low(im[5:45, 250:560], 6); grain = np.tile(np.vstack([grain, grain[::-1]]), (4, 3, 1))[:ABOVE, :W]
    k = np.clip((np.arange(ABOVE) - ABOVE + 30) / 30., 0, 1)[:, None, None]; sky = (sky + grain) * (1 - k) + (im[:1] * .6 + (sky + grain) * .4) * k
    save('gorge', np.vstack([sky, im, im[-BELOW:][::-1] * np.linspace(1, .45, BELOW)[:, None, None]]))
    # Volcano: the smoke rises on and thins out
    im = painting('volcano-empty'); edge = low(im[:40, :], 10)[2]; side = np.r_[edge[:120], edge[660:]].mean(0)
    sky = np.repeat(np.linspace(1.04, 1, ABOVE)[:, None], W, 1)[..., None] * side; sky *= 1 + t * np.array((.06, -.06, -.14))
    rng = np.random.default_rng(4); n = sum(cv2.GaussianBlur(rng.normal(size=(ABOVE, W)), (0, 0), s) * s for s in (44, 22, 11, 6)); n /= n.std()
    m = im[:ABOVE][::-1]
    y = np.arange(ABOVE)[:, None]; a = np.clip((y - 152 - n * 15) / 30., 0, 1)[..., None]
    save('volcano', sea(np.vstack([sky * (1 - a) + m * a, im]), im[1204:1340], BELOW, (-.12, -.2, -.3)))
    im = painting('island-empty'); wave = im[4:158]; o = sea(im[::-1], wave, ABOVE, (-.06, -.14, -.2))[::-1]; save('island', sea(o, wave, BELOW, (-.06, -.14, -.2)))


# --- Sprites -----------------------------------------------------------------

def cut(full, empty, inside, outside, thr=20, band=2, loose=1.):
    """Colour and alpha of what stands in front of empty. inside is surely part of it,
    outside bounds it. The difference of the two paintings says where, matting how soft."""
    d = np.sqrt(((cv2.GaussianBlur(full, (0, 0), .7) - cv2.GaussianBlur(empty, (0, 0), .7)) ** 2).sum(2)); out = outside > .5
    core = ((d > thr) & out | (inside > .5)).astype(np.uint8); core = cv2.morphologyEx(core, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)); n, lab, st, _ = cv2.connectedComponentsWithStats(core, connectivity=8)
    core = np.isin(lab, [i for i in range(1, n) if st[i][4] > 60]).astype(np.uint8); e = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1,) * 2)
    sure = (inside > .5) | (cv2.erode(core, e(band)) > 0) & (d > 2 * thr); none = (cv2.dilate(core, e(2)) == 0) | ~out & (cv2.erode(1 - out.astype(np.uint8), e(1)) > 0)
    ys, xs = np.where(core); q = (slice(max(ys.min() - 12, 0), ys.max() + 13), slice(max(xs.min() - 12, 0), xs.max() + 13)); tri = np.full(core.shape, .5); tri[none] = 0; tri[sure] = 1
    I = np.clip(full[q][..., ::-1] / 255., 0, 1); al = np.clip((estimate_alpha_cf(I, tri[q]) - .08) / .84, 0, 1); F = estimate_foreground_ml(I, al)[..., ::-1] * 255
    A = np.zeros((H, W)); C = full.copy(); A[q] = al; C[q] = np.where((al > .98)[..., None], full[q], F); return C, A


def trim(name, c, a, pad=2):
    ys, xs = np.where(a > .02); y0, y1, x0, x1 = max(ys.min() - pad, 0), ys.max() + pad + 1, max(xs.min() - pad, 0), xs.max() + pad + 1
    save(name, c[y0:y1, x0:x1], a[y0:y1, x0:x1]); PLACES[name] = [int(x0), int(y0)]


PLACES = {}


YY, XX = np.mgrid[0:H, 0:W]


def disc(x, y, r): return np.clip(r + .5 - np.hypot(XX - x, YY - y), 0, 1)


def sprites():
    g, g0, v, v0, i, i0 = [painting(n + e) for n in ('gorge', 'volcano', 'island') for e in ('', '-empty')]
    # the balloon, its basket and the miner in it are one piece
    skin = [(380, 623), (330, 632), (288, 656), (256, 692), (240, 736), (243, 768), (262, 812), (300, 866), (338, 915), (342, 924), (418, 924), (424, 912), (462, 862), (498, 806), (518, 764), (522, 732), (506, 692), (474, 656), (430, 632)]
    bask = [(298, 1010), (464, 1010), (460, 1040), (450, 1112), (314, 1112), (304, 1040)]; man = [(346, 958), (352, 944), (372, 936), (396, 938), (402, 956), (404, 972), (418, 990), (418, 1008), (346, 1008)]
    outer = [(380, 612), (310, 622), (262, 652), (232, 700), (224, 750), (232, 800), (290, 1000), (288, 1020), (304, 1124), (460, 1124), (476, 1010), (474, 1000), (536, 790), (536, 720), (510, 660), (450, 622)]
    c, a = cut(g, g0, np.maximum(np.maximum(poly(skin), poly(bask)), poly(man)), poly(outer)); trim('balloon', c, a)
    # the cart has straight iron edges, only the man over its rim needs matting
    man = [(352, 456), (346, 436), (352, 408), (366, 390), (392, 386), (404, 398), (408, 412), (406, 440), (424, 456)]
    outer = [(324, 462), (322, 444), (332, 432), (345, 432), (342, 408), (346, 386), (366, 374), (398, 376), (404, 392), (416, 408), (412, 416), (412, 436), (420, 446), (434, 452), (434, 474), (324, 474)]
    c, a = cut(v, v0, poly(man), poly(outer), 34, 1)
    tub = np.maximum(np.maximum(poly([(288, 455), (293, 453.5), (464, 453.5), (476, 465.5), (475.5, 479), (469, 481), (456.5, 546), (459.5, 547), (459.5, 563), (452, 566), (314, 566), (310, 562), (310, 547), (306, 545), (299, 482), (292, 479)], .5), disc(343.5, 570.5, 20.8)), disc(427.5, 571, 20.8))
    a = a * (1 - (v[..., 1] > v[..., 2] + 4) * 1.); tub = tub * (1 - (v[..., 1] > v[..., 2] + 6) * (XX > 440) * (YY < 470) * 1.); c = np.where((tub > .02)[..., None], v, c); trim('cart', c, np.maximum(a * (YY < 470), tub))
    body = [(352, 850), (354, 822), (372, 806), (390, 798), (402, 804), (410, 824), (404, 850), (400, 880), (412, 892), (404, 906), (402, 930), (399, 950), (408, 966), (392, 966), (385, 942), (376, 924), (366, 940), (362, 972), (348, 972), (356, 930), (338, 912), (330, 880), (334, 868), (350, 870)]
    outer = [(322, 862), (330, 912), (346, 930), (341, 978), (366, 980), (368, 958), (369, 942), (374, 929), (383, 945), (384, 962), (391, 973), (411, 973), (412, 962), (402, 948), (399, 932), (402, 914), (418, 904), (418, 886), (404, 868), (410, 862), (410, 846), (406, 834), (412, 826), (411, 819), (403, 812), (402, 800), (384, 793), (372, 800), (350, 814), (342, 846), (346, 862)]
    c, a = cut(i, i0, poly(body), poly(outer), 62, 1); trim('scout', c, a)
    # one pin, laid level with its ring on the left: ring and rod off the clear sky, the foot off the dark wall
    def level(im, im0, x, y, tx, ty, thr):
        box = np.zeros((H, W)); cv2.line(box, (int(x), int(y)), (int(tx + (tx - x) * .02), int(ty + (ty - y) * .02)), 1, 38); cv2.circle(box, (int(x), int(y)), 31, 1, -1); inner = np.zeros((H, W)); u = np.array([tx - x, ty - y], float); u /= np.hypot(*u)
        cv2.line(inner, tuple(int(q) for q in (x + u[0] * 36, y + u[1] * 36)), tuple(int(q) for q in (tx - u[0] * 8, ty - u[1] * 8)), 1, 5); c, a = cut(im, im0, inner, box, thr, 1)
        M = cv2.getRotationMatrix2D((x, y), np.degrees(np.arctan2(ty - y, tx - x)), 2.); M[:, 2] += (60 - x, 60 - y); p = cv2.warpAffine(np.dstack([c * a[..., None], a]), M, (640, 120), flags=cv2.INTER_CUBIC); al = np.clip(p[..., 3], 0, 1); return p[..., :3] / np.maximum(al, .02)[..., None], al
    c, a = level(g, g0, 345.5, 256.5, 621, 266.5, 26); f, fa = level(v, v0, 290, 920, 394, 730, 40); a = np.clip((a - .3) / .66, 0, 1); fa = np.clip((fa - .12) / .8, 0, 1); q = cv2.warpAffine(np.dstack([f * fa[..., None], fa]), np.array([[1.1, 0, 578 - 468 * 1.1], [0, 1.1, 60.5 - 60 * 1.1]]), (640, 120), flags=cv2.INTER_CUBIC)
    qa = np.clip(q[..., 3], 0, 1); k = np.clip((np.arange(640) - 582) / 5., 0, 1)[None]; o = c * (1 - k[..., None]) + q[..., :3] / np.maximum(qa, .02)[..., None] * k[..., None]; save('pin', o, a * (1 - k) + qa * k)
    # interface: round buttons, the title and the two plates without their numbers
    for name, im, x, y, r in (('pause', g, 69, 85, 37.5), ('restart', g, 686.5, 84.5, 37.5), ('bulb_lit', g, 378.5, 1270.5, 55)): trim(name, im, disc(x, y, r))
    box = np.zeros((H, W)); box[50:122, 212:546] = 1; c, a = cut(g, g0, np.zeros((H, W)), box, 30, 1); trim('title', c, a)
    for name, x0, y0, x1, y1, hole in (('plate_pouch', 62, 1238, 221, 1308, (126, 1258, 186, 1292)), ('plate_coin', 536, 1242, 694, 1308, (590, 1258, 662, 1292))):
        m = np.zeros((H, W), np.uint8); r = 31; X0 = x0 + (12 if 'pouch' in name else 1); cv2.rectangle(m, (X0 + r, 1244), (x1 - 2 - r, 1305), 255, -1); cv2.circle(m, (X0 + r, 1274), r, 255, -1, cv2.LINE_AA); cv2.circle(m, (x1 - 2 - r, 1274), r, 255, -1, cv2.LINE_AA)
        box = np.zeros((H, W)); box[y0:y1 + 4, x0 - 2:x1 + 4] = 1; c, a = cut(v, v0, m / 255., box, 30, 1); h = np.zeros((H, W), bool); h[hole[1]:hole[3], hole[0]:hole[2]] = True
        c = np.where(h[..., None], cv2.inpaint(np.clip(c, 0, 255).astype(np.uint8), h.astype(np.uint8), 3, cv2.INPAINT_TELEA), c); trim(name, c, a)
    # the boat of the volcano once more, to lie in front of the cart
    boat = [(212, 1088), (232, 1084), (300, 1052), (350, 1034), (366, 1026), (396, 1026), (440, 1008), (452, 1010), (440, 1024), (500, 1018), (534, 1008), (536, 998), (552, 1000), (550, 1040), (520, 1100), (470, 1136), (420, 1158), (340, 1178), (270, 1180), (238, 1160), (222, 1120)]
    trim('boat_front', v0, poly(boat, 1.0))
    json.dump({k: PLACES[k] for k in ('balloon', 'cart', 'scout', 'boat_front')}, open(f'{ROOT}/logic/bonus_places.json', 'w')); print(PLACES)

# --- Maps for the shaders ----------------------------------------------------

# inner edge of the two near cliffs of the gorge, (row, column), snapped to the painting below
LEFT = [(190, 60), (205, 110), (218, 128), (245, 160), (286, 208), (330, 214), (371, 214), (420, 196), (478, 187), (541, 181), (600, 182), (650, 185), (690, 185), (720, 195), (745, 206), (760, 232), (775, 235), (790, 225), (810, 232), (835, 239), (847, 249), (855, 238), (880, 235), (900, 226), (950, 225), (975, 235), (1000, 238), (1040, 236), (1048, 225), (1060, 228), (1068, 241), (1090, 241), (1105, 230), (1140, 227), (1165, 205), (1175, 215), (1190, 226), (1235, 222), (1250, 226), (1280, 225), (1295, 241), (1330, 249), (1344, 249)]
RIGHT = [(190, 680), (210, 640), (235, 595), (269, 567), (325, 567), (405, 533), (450, 533), (495, 555), (541, 573), (575, 555), (609, 578), (630, 577), (650, 565), (665, 554), (700, 556), (740, 564), (752, 547), (766, 552), (775, 572), (800, 570), (815, 555), (845, 536), (870, 537), (890, 522), (920, 505), (940, 510), (960, 525), (1000, 525), (1030, 530), (1042, 545), (1060, 537), (1085, 547), (1110, 536), (1140, 532), (1170, 532), (1200, 540), (1220, 547), (1250, 556), (1266, 545), (1280, 535), (1300, 515), (1320, 507), (1344, 505)]


def edge_of(im, trace, sign):
    ys = np.arange(H); x = np.interp(ys, *zip(*trace)); g = cv2.GaussianBlur(im, (0, 0), 1.); g = np.abs(np.gradient(g, axis=1)).sum(2); o = x.copy()
    for y in range(200, H):
        c = int(round(x[y])); r = np.arange(max(c - 7, 1), min(c + 8, W - 1)); o[y] = r[np.argmax(g[y, r] * np.exp(-((r - c) / 6.) ** 2))]
    from scipy.ndimage import median_filter
    return np.where(ys < 200, x, cv2.GaussianBlur(median_filter(o, 7).astype(np.float32)[:, None], (1, 5), 1.2)[:, 0])


def tile(p, lap):
    """Make a patch repeat in both directions with least visible seams."""
    for _ in range(2):
        n = len(p) - lap; q = stitch(p[-lap - 4:], p[:n], lap); p = np.vstack([q[4 + lap:], q[4:4 + lap]])[:n]; p = p.transpose(1, 0, 2)
    return p


def maps():
    im = painting('gorge-empty'); L, R = edge_of(im, LEFT, 1), edge_of(im, RIGHT, -1); json.dump({'left': [round(float(v), 1) for v in L], 'right': [round(float(v), 1) for v in R]}, open(f'{os.path.dirname(os.path.abspath(__file__))}/gorge_edges.json', 'w'))
    near = np.clip(np.maximum(L[:, None] - XX, XX - R[:, None]) + .5, 0, 1) * (YY > 150); near = np.vstack([np.zeros((ABOVE, W)), near, near[-BELOW:][::-1]]); save('gorge_near', near * 255)
    # the pool of the gorge, each row pulled to one width
    y = np.arange(1156, H); l, r = np.interp(y, *zip(*LEFT)) + 9, np.interp(y, *zip(*RIGHT)) - 9; u = np.linspace(0, 1, 384)[None]
    save('lava', cv2.remap(im.astype(np.float32), (l[:, None] + (r - l)[:, None] * u).astype(np.float32), np.repeat(y[:, None], 384, 1).astype(np.float32), cv2.INTER_CUBIC))
    # the river of the volcano: red says when the lava comes, green where its bed is
    v = painting('volcano-empty'); X0, Y0, X1, Y1 = 150, 400, 520, 520; yy, xx = np.mgrid[Y0:Y1, X0:X1].astype(float); rng = np.random.default_rng(7); n = cv2.GaussianBlur(rng.normal(size=xx.shape), (0, 0), 3); n /= n.std()
    path = [(470, 424, 11), (440, 432, 8), (400, 435, 8), (350, 437, 8.5), (300, 441, 9), (272, 446, 10), (240, 462, 21), (218, 470, 25), (236, 478, 21), (262, 487, 14), (285, 494, 11), (306, 500, 13)]
    T, A, seen, total = np.ones(xx.shape), np.zeros(xx.shape), 0., sum(np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(path, path[1:])); best = np.full(xx.shape, 1e9)
    for a, b in zip(path, path[1:]):
        d = np.array([b[0] - a[0], b[1] - a[1]], float); m = np.hypot(*d); t = np.clip(((xx - a[0]) * d[0] + (yy - a[1]) * d[1]) / m ** 2, 0, 1); w = a[2] + (b[2] - a[2]) * t; q = np.hypot(xx - a[0] - d[0] * t, (yy - a[1] - d[1] * t) * 1.15) - w - n * 1.1
        T = np.where(q < best, (seen + m * t) / total, T); best = np.minimum(best, q); seen += m
    A = np.clip(.5 - best / 1.6, 0, 1); hold = np.clip(poly([(150, 500), (178, 497), (262, 501), (275, 497), (283, 506), (330, 512), (520, 512), (520, 540), (150, 540)], 1.)[Y0:Y1, X0:X1], 0, 1); A *= 1 - hold
    T = cv2.GaussianBlur(T, (0, 0), 3); save('volcano_flow', np.dstack([np.zeros_like(A), A * 255, T * 255]))
    p = v[374:424, 506:548]; p = cv2.resize(p, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC); save('river', cv2.resize(tile(p, 20), (128, 128), interpolation=cv2.INTER_CUBIC))
    # the island: red says when the water comes (.2 at the painted shore), green what stands out of it
    i = painting('island-empty'); b, g, r = [cv2.GaussianBlur(i, (0, 0), .8)[..., k] for k in range(3)]
    shore = [(365, 352), (390, 358), (440, 354), (510, 356), (550, 375), (600, 405), (640, 440), (660, 480), (675, 520), (672, 560), (668, 600), (675, 660), (665, 700), (655, 745), (650, 800), (640, 850), (600, 885), (585, 900), (565, 930), (555, 950), (520, 965), (480, 985), (460, 996), (440, 995), (415, 986), (380, 990), (350, 990), (300, 1000), (200, 1000), (185, 985), (180, 965), (155, 940), (150, 900), (140, 870), (125, 850), (110, 840), (85, 820), (75, 760), (70, 700), (72, 650), (78, 600), (75, 545), (85, 520), (110, 490), (145, 460), (165, 425), (190, 395), (220, 380), (255, 382), (300, 368), (340, 355)]
    P = poly(shore); e = lambda k: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * k + 1,) * 2); sand = (r - b > 38) & (r > 120); land = (((cv2.dilate(P, e(9)) > .5) & sand) | (cv2.erode(P, e(9)) > .5)).astype(np.uint8)
    land = cv2.morphologyEx(cv2.morphologyEx(land, cv2.MORPH_OPEN, e(5)), cv2.MORPH_CLOSE, e(9)); inn = cv2.distanceTransform(land, cv2.DIST_L2, 5); outd = cv2.distanceTransform(1 - land, cv2.DIST_L2, 5)
    core = np.maximum(np.hypot((XX - 378) / 1.25, YY - 966) - 27, 0); n = sum(cv2.GaussianBlur(rng.normal(size=(H, W)), (0, 0), s) * s for s in (60, 30, 15)); n /= n.std()
    k = inn * (1 + .16 * n); T = np.where(land > 0, .2 + .8 * k / np.maximum(k + core * .9, 1e-3), .2 - .2 * np.clip(outd / 46., 0, 1)); T = np.where(core <= 0, 1, T); T = cv2.GaussianBlur(np.clip(T, 0, 1), (0, 0), 4)
    green = ((g - r > 6) & (g - b > 30) | (g > r) & (g - b > 45)) & (b < 125); wood = [[(97, 366), (118, 362), (163, 472), (158, 482), (132, 484), (126, 470)], [(668, 362), (681, 372), (650, 470), (643, 490), (616, 484), (640, 420)], [(40, 780), (58, 778), (100, 815), (114, 818), (116, 848), (94, 850), (66, 820)], [(612, 862), (618, 855), (680, 846), (690, 866), (640, 880), (620, 880)]]
    stones = [[(22, 590), (34, 562), (62, 556), (86, 578), (98, 592), (96, 602), (70, 604), (40, 602)], [(614, 520), (632, 516), (654, 530), (656, 548), (644, 552), (616, 538)], [(566, 846), (582, 824), (612, 826), (622, 846), (606, 862), (572, 858)], [(569, 878), (590, 871), (598, 884), (588, 896), (570, 890)], [(184, 984), (204, 952), (246, 949), (258, 976), (274, 984), (277, 1000), (246, 1004), (196, 1004)], [(674, 640), (690, 633), (706, 644), (694, 658), (676, 652)], [(24, 804), (50, 796), (52, 822), (30, 826)], [(702, 624), (718, 618), (730, 626), (718, 636), (704, 634)], [(658, 440), (672, 442), (668, 452), (658, 450)], [(695, 415), (712, 412), (714, 428), (700, 434)], [(722, 850), (740, 848), (742, 868), (724, 868)]]
    st = cv2.morphologyEx((green & (YY < 1080)).astype(np.uint8), cv2.MORPH_CLOSE, e(2)); cnt, lab, stt, _ = cv2.connectedComponentsWithStats(st); st = np.isin(lab, [j for j in range(1, cnt) if stt[j][4] > 90]).astype(float)
    for q in wood + stones: st = np.maximum(st, poly(q))
    st = np.clip(cv2.GaussianBlur(st, (0, 0), .8), 0, 1); m = np.dstack([np.zeros((H, W)), st * 255, T * 255]); save('island_tide', m)
    p = i[4:150, 90:330]; save('water', tile(p - low(p, 26) + 128, 30))



def thumbs():
    """Small views of the three finished paintings for the pause screen."""
    for name, x, y, w in (('gorge', 130, 590, 500), ('volcano', 120, 300, 500), ('island', 170, 700, 440)):
        c = painting(name)[y:y + w * 9 // 20, x:x + w]; save('thumb_' + name, cv2.resize(c, (360, 162), interpolation=cv2.INTER_AREA))
    for name, x, y, w in (('4-pier', 330, 330, 400), ('5-springs', 120, 960, 500), ('6-ice', 150, 1070, 460), ('7-jungle', 0, 780, 500), ('8-bridge', 30, 500, 480)):
        c = cv2.imread(f'{OUT}/{name[2:]}.png')[y + ABOVE:y + ABOVE + w * 9 // 20, x:x + w]; save('thumb_' + name[2:], cv2.resize(c, (360, 162), interpolation=cv2.INTER_AREA))


# --- The heroes apart from what they sit in ----------------------------------

def shift(points, x, y): return [(a + x, b + y) for a, b in points]


def piece(name, c, a, box, down=0):
    """Save a cut-out by a fixed box, with its lowest row drawn on downwards for a hop."""
    x0, y0, x1, y1 = box; c, a = c[y0:y1, x0:x1], a[y0:y1, x0:x1]
    if down: c = np.vstack([c, np.full((down, c.shape[1], 3), (30., 46., 68.)) * np.linspace(1, .6, down)[:, None, None]]); a = np.vstack([a, np.repeat(np.minimum(a[-2:-1], a[-9:-1].min(0)), down, 0)])
    save(name, c, a); PLACES[name] = [int(x0), int(y0)]


def across(c, a, x0, x1, y0, y1):
    """Fill a gap row by row from what lies left and right of it."""
    t = np.linspace(0, 1, x1 - x0)[None, :, None]; grain = np.random.default_rng(3).normal(size=(y1 - y0, x1 - x0, 1)) * 2.5
    c[y0:y1, x0:x1] = c[y0:y1, x0 - 3:x0].mean(1, keepdims=True) * (1 - t) + c[y0:y1, x1:x1 + 3].mean(1, keepdims=True) * t + grain
    a[y0:y1, x0:x1] = a[y0:y1, x0 - 3:x0].mean(1, keepdims=True) * (1 - t[..., 0]) + a[y0:y1, x1:x1 + 3].mean(1, keepdims=True) * t[..., 0]


def people():
    """The miner without his cart and his basket, and both without him."""
    def full(name):
        i = cv2.imread(f'{OUT}/{name}.png', -1).astype(np.float64); x, y = PLACES_NOW[name]; c = np.zeros((H, W, 3)); a = np.zeros((H, W)); c[y:y + i.shape[0], x:x + i.shape[1]] = i[..., :3]; a[y:y + i.shape[0], x:x + i.shape[1]] = i[..., 3] / 255; return c, a, i.shape
    PLACES_NOW = json.load(open(f'{ROOT}/logic/bonus_places.json'))
    c, a, n = full('cart'); X, Y = PLACES_NOW['cart']
    a[Y + 12:Y + 24, X + 104:X + 117] = 1        # the lamp has no hole
    man = [(39, 81), (40, 68), (47, 60), (58, 57), (60, 52), (60, 48), (63, 42), (62, 36), (66, 26), (67, 18), (76, 8), (92, 2), (110, 3), (118, 8), (121, 18), (123, 26), (131, 34), (128, 40), (121, 45), (124, 55), (126, 68), (133, 74), (142, 79), (147, 83), (147, 91), (41, 91), (41, 88)]
    hands = [[(59, 85), (63, 81), (72, 81), (79, 85), (82, 90), (80, 93), (76, 97), (68, 97), (63, 92)], [(123, 88), (128, 86), (130, 82), (136, 80), (145, 82), (148, 88), (146, 94), (136, 96), (128, 93)]]
    h = np.maximum(poly(shift(hands[0], X, Y), .4), poly(shift(hands[1], X, Y), .4)); piece('miner_hands', c, a * h, (X + 54, Y + 76, X + 154, Y + 100))
    body = c * (1 - h[..., None]) + h[..., None] * np.array([62., 96., 124.]); piece('miner_cart', body, a * poly(shift(man, X, Y), .5), (X + 34, Y, X + 154, Y + 90), 26)
    a[:Y + 78, :] = 0; across(c, a, X + 38, X + 151, Y + 78, Y + 91); across(c, a, X + 58, X + 84, Y + 90, Y + 100); across(c, a, X + 121, X + 151, Y + 90, Y + 99)
    piece('cart_shell', c, a, (X, Y + 76, X + n[1], Y + n[0]))
    c, a, n = full('balloon'); X, Y = PLACES_NOW['balloon']
    man = [(110, 393), (117, 385), (114, 378), (114, 362), (116, 345), (122, 332), (132, 324), (142, 323), (148, 318), (155, 315), (165, 316), (171, 324), (170, 333), (178, 338), (181, 345), (179, 351), (174, 352), (179, 362), (186, 370), (193, 376), (195, 386), (192, 393)]
    gone = [(104, 393), (110, 380), (109, 345), (117, 330), (123, 318.5), (184, 318.5), (186, 330), (190, 370), (198, 382), (196, 393)]
    piece('miner_basket', c, a * poly(shift(man, X, Y), .5), (X + 104, Y + 312, X + 200, Y + 392), 26)
    out = poly(shift(gone, X, Y), .4); a = a * (1 - out)
    for p, q in (((106, 332), (121, 392)), ((196, 333), (187, 392))):
        r = np.zeros((H, W)); cv2.line(r, (X + p[0], Y + p[1]), (X + q[0], Y + q[1]), 1, 4, cv2.LINE_AA); r2 = np.zeros((H, W)); cv2.line(r2, (X + p[0] - 1, Y + p[1]), (X + q[0] - 1, Y + q[1]), 1, 1, cv2.LINE_AA)
        r = r * out; c = c * (1 - r[..., None]) + r[..., None] * (np.array([52, 92, 150]) + r2[..., None] * 50); a = np.maximum(a, r)
    inside = poly(shift([(84, 391), (92, 386), (212, 386), (220, 391), (220, 395), (84, 395)], X, Y), .6); c = c * (1 - inside[..., None]) + inside[..., None] * np.array([20, 36, 62]); a = np.where(YY < Y + 393, np.maximum(a, inside), a)
    piece('balloon_shell', c, a, (X, Y, X + n[1], Y + n[0]))
    PLACES_NOW.update({k: PLACES[k] for k in ('miner_cart', 'miner_hands', 'cart_shell', 'miner_basket', 'balloon_shell')}); json.dump(PLACES_NOW, open(f'{ROOT}/logic/bonus_places.json', 'w'))


def keyed(path):
    """Colour and alpha of a sheet on flat magenta."""
    im = cv2.imread(path).astype(np.float64); key = np.median(np.vstack([im[:12].reshape(-1, 3), im[-12:].reshape(-1, 3)]), 0)
    far = np.sqrt(((im - key) ** 2).sum(2)); m = im[..., [0, 2]].min(2) - im[..., 1]; magenta = np.clip(m / max(key[[0, 2]].min() - key[1], 1), 0, 1)
    a = np.clip((1 - magenta * 1.12), 0, 1); a = np.where(far < 40, 0, a); c = np.clip((im - key * (1 - a[..., None])) / np.maximum(a, .05)[..., None], 0, 255)
    spill = np.maximum(np.minimum(c[..., 0], c[..., 2]) - c[..., 1] - 25, 0) * (a < .98); c[..., 0] -= spill; c[..., 2] -= spill
    return c, a


def lumps(a, cell):
    """Parts of a sheet, gathered by cell(x, y) of their middles, x and y from 0 to 1."""
    h, w = a.shape; core = cv2.morphologyEx((a > .5).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)); n, lab, st, mid = cv2.connectedComponentsWithStats(core); cells = {}
    for j in range(1, n):
        if st[j][4] > w * h * 2e-5: cells.setdefault(cell(mid[j][0] / w, mid[j][1] / h), []).append(j)
    o = {}
    for key, js in cells.items(): k = np.isin(lab, js); ys, xs = np.where(k & (a > .1)); o[key] = (cv2.dilate(k.astype(np.uint8), np.ones((5, 5), np.uint8)), xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    return o


def lift(name, c, a, box, size):
    k, x0, y0, x1, y1 = box; p = np.dstack([c * a[..., None], a])[y0:y1, x0:x1] * k[y0:y1, x0:x1, None]
    p = cv2.resize(p, None, fx=size, fy=size, interpolation=cv2.INTER_AREA if size < 1 else cv2.INTER_CUBIC); al = np.clip(p[..., 3], 0, 1); save(name, p[..., :3] / np.maximum(al, .02)[..., None], al)


def given(name):
    """A picture of the owner, or a stand-in from BONUS_STANDIN while it is still to come."""
    for folder in (f'{ROOT}/references/bonus', os.environ.get('BONUS_STANDIN', '')):
        for end in ('jpg', 'png'):
            if folder and os.path.exists(f'{folder}/{name}.{end}'): return f'{folder}/{name}.{end}'
    print('no picture', name)


def poses():
    """Six poses of a hero from a sheet on flat magenta, 3 by 2, in the order of
    BonusHero.POSES. All are scaled alike, so that the head keeps its size."""
    for name, tall in (('miner', 150), ('scout', 250)):
        path = given(f'poses-{name}')
        if not path: continue
        c, a = keyed(path); boxes = lumps(a, lambda x, y: min(int(y * 2), 1) * 3 + min(int(x * 3), 2)); size = tall / np.median([boxes[i][4] - boxes[i][2] for i in range(3)])
        for i in range(6): lift(f'pose_{name}_{i + 1}', c, a, boxes[i], size)


# --- The five later scenes ---------------------------------------------------

def fill(im, holes, r=5):
    """Paint small parts out: x0, y0, x1, y1."""
    m = np.zeros(im.shape[:2], np.uint8)
    for x0, y0, x1, y1 in holes: m[y0:y1, x0:x1] = 255
    return np.where(m[..., None] > 0, cv2.inpaint(np.clip(im, 0, 255).astype(np.uint8), m, r, cv2.INPAINT_TELEA), im).astype(np.float64)


def more_sky(im, tint=(.10, -.10, -.26)):
    edge = low(im[:60], 12)[3]; edge = cv2.GaussianBlur(edge[None], (0, 0), 40)[0]; t = np.arange(ABOVE)[::-1, None, None] / ABOVE; sky = edge[None] * (1 + t * np.array(tint))
    k = np.clip((np.arange(ABOVE) - ABOVE + 30) / 30., 0, 1)[:, None, None]; return sky * (1 - k) + (im[:1] * .6 + sky * .4) * k


def bounce(strip, rows):
    """strip read to and fro, so that it goes on without a seam."""
    n = len(strip); y = np.arange(rows) % (2 * n); return strip[np.where(y < n, y, 2 * n - 1 - y)]


def scenes():
    """Backdrops of the five later scenes, painted without pins and heroes. No cross
    may show, so window bars and the knobs of the railing are painted out."""
    im = painting('4-pier-empty'); im = fill(im, [(x - 3, y - 2, x + 4, y + 3) for x, y in ((507, 204), (520, 196), (536, 192), (552, 191), (568, 190), (584, 191), (600, 192), (615, 197), (628, 205))], 3)
    half = im[1238:1340, :378]; save('pier', sea(np.vstack([more_sky(im), im]), np.hstack([half, half[:, ::-1]]), BELOW, (-.08, -.14, -.2), 30))
    im = painting('5-springs-empty'); save('springs', np.vstack([more_sky(im), im, bounce(im[1214:][::-1], BELOW) * np.linspace(1, .72, BELOW)[:, None, None]]))
    p = im[1024:1150, 170:600]; save('spring', tile(p - low(p, 40) + 128, 34))
    im = painting('6-ice-empty')
    for x in (289, 437):       # both windows: glass without bars
        g = im[1222:1242, x:x + 33]; bright = np.sort(g.reshape(-1, 3).sum(1))[-260]; tone = np.array([np.median(q[q.sum(1) > bright - 40], 0) if (q.sum(1) > bright - 40).any() else np.median(g[g.sum(2) > bright - 40], 0) for q in g]); tone = cv2.GaussianBlur(tone[:, None], (1, 9), 3)
        m = np.zeros(im.shape[:2]); m[1223:1241, x + 1:x + 32] = 1; m = cv2.GaussianBlur(m, (0, 0), .8)[..., None]; full = im.copy(); full[1222:1242, x:x + 33] = tone; im = im * (1 - m) + full * m
    snow = cv2.GaussianBlur(np.median(im[1300:1340, 200:560], (0, 1))[None, None] * np.ones((BELOW, W, 3)), (0, 0), 3); k = np.clip((np.arange(BELOW) - 12) / 70., 0, 1)[:, None, None]
    save('ice', np.vstack([bounce(im[:112], ABOVE)[::-1], im, bounce(im[1244:][::-1], BELOW) * (1 - k) + snow * k * np.linspace(1, .86, BELOW)[:, None, None]]))
    b, g, r = [cv2.GaussianBlur(im, (0, 0), 1.2)[..., i] for i in range(3)]; lake = ((b - r > 52) & (YY > 404) & (YY < 962) & (XX > 62) & (XX < 712)).astype(np.uint8); e = lambda q: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * q + 1,) * 2)
    lake = cv2.morphologyEx(cv2.morphologyEx(lake, cv2.MORPH_CLOSE, e(13)), cv2.MORPH_OPEN, e(12)); n, lab, st, _ = cv2.connectedComponentsWithStats(lake); lake = (lab == 1 + np.argmax(st[1:, 4])).astype(np.float64)
    save('ice_lake', np.vstack([np.zeros((ABOVE, W)), cv2.GaussianBlur(lake, (0, 0), 2.) * 255, np.zeros((BELOW, W))]))
    im = painting('7-jungle-empty'); save('jungle', np.vstack([more_sky(im), im, bounce(im[1130:][::-1], BELOW) * np.linspace(1, .6, BELOW)[:, None, None]]))
    im = painting('8-bridge-empty'); save('bridge', np.vstack([more_sky(im), im, bounce(im[1236:][::-1], BELOW) * np.linspace(1, .6, BELOW)[:, None, None]]))


def props():
    """What moves in them, from the sheet on magenta: the wave on the left, the others below each other."""
    path = given('9-moving-pieces')
    if not path: return
    c, a = keyed(path); a[966:1000, 538:739] = 0       # planks that stick out under the bar of the sled looked like crosses
    c[..., 2] = np.where(np.arange(c.shape[1]) < c.shape[1] / 2, np.minimum(c[..., 2], c[..., 1]), c[..., 2])     # no red in water
    boxes = lumps(a, lambda x, y: 'wave' if x < .5 else ['boulder', 'log', 'raft', 'sled'][int(np.digitize(y, (.25, .45, .65)))])
    for name, wide in (('wave', 520), ('boulder', 134), ('log', 236), ('raft', 214), ('sled', 112)): lift(name, c, a, boxes[name], wide / (boxes[name][3] - boxes[name][1]))


if __name__ == '__main__':
    for part in sys.argv[1:] or ['backdrops', 'sprites', 'people', 'poses', 'scenes', 'props', 'maps', 'thumbs']: globals()[part]()
