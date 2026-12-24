"""The second explorer, cut from the double rescue painting into the same kind of
puppet as the miner. She is turned to face right and doubled in size, so one
painted pixel of her parts is as large as one of his."""
from kit import *
from pm import inpaint
D = 'art/shared/explorer/'
X0, Y0, X1, Y1, S = 672, 436, 812, 648, 2
src = ref(17)[Y0:Y1, X0:X1][:, ::-1]
big = cv2.resize(src, None, fx=S, fy=S, interpolation=cv2.INTER_CUBIC); big = np.clip(big + .55 * (big - cv2.GaussianBlur(big, (0, 0), 1.6)), 0, 255)
h, w = big.shape[:2]; yy, xx = np.mgrid[0:h, 0:w] / float(S)


def P(pts, blur=1., smooth=False):
    """Mask of an outline traced in painted pixels."""
    p = np.array(pts, float)
    if smooth:
        from scipy.interpolate import splprep, splev
        q = np.vstack([p, p[:1]]); t, _ = splprep([q[:, 0], q[:, 1]], s=0, per=True); p = np.stack(splev(np.linspace(0, 1, len(p) * 10), t), 1)
    return shape([tuple(q) for q in p * S], blur, (h, w))


OUT = [(46, 62), (47, 52), (52, 42), (62, 30), (72, 25), (82, 25), (86, 19), (94, 15), (104, 17), (110, 25), (110, 33), (107, 39), (113, 40), (118, 44), (118, 50), (114, 53), (113, 60), (111, 64), (112, 70), (119, 79), (117, 81), (116, 88), (111, 90), (114, 84), (111, 78), (108, 84), (103, 90), (108, 97), (113, 101), (117, 113), (123, 118), (126, 126), (124, 134), (117, 138), (111, 135), (108, 129), (106, 138), (108, 149), (103, 146), (108, 151), (111, 160), (108, 170), (107, 178), (105, 182), (113, 186), (117, 191), (117, 196), (84, 196), (84, 190), (87, 180), (86, 172), (85, 164), (79, 154), (73, 165), (70, 171), (70, 178), (66, 183), (68, 190), (68, 196), (43, 196), (43, 189), (47, 182), (47, 171), (52, 158), (51, 153), (40, 154), (31, 146), (29, 137), (24, 135), (25, 129), (28, 127), (28, 119), (21, 113), (18, 104), (21, 95), (30, 90), (48, 89), (49, 85), (46, 80), (47, 72)]


def whole():
    """Cut her out of the dark wall."""
    z = P(OUT, 0) > 0; m = np.where(z, cv2.GC_PR_FGD, cv2.GC_BGD).astype(np.uint8); m[cv2.erode(z.astype(np.uint8), np.ones((15, 15))) > 0] = cv2.GC_FGD
    legs = P([(70, 158), (79, 152), (88, 160), (86, 196), (68, 196), (68, 178)], 0) > 0; dark = (big.max(2) < 62) & (big[..., 0] >= big[..., 2] - 4); m[legs & dark] = cv2.GC_BGD; m[(xx > 104) & (yy > 136) & (yy < 148) & dark] = cv2.GC_BGD
    # boots and the light edges are hers
    m[P([(44, 188), (46, 180), (66, 180), (67, 195), (44, 195)], 0) > 0] = cv2.GC_FGD; m[P([(86, 188), (88, 180), (104, 182), (115, 190), (115, 195), (86, 195)], 0) > 0] = cv2.GC_FGD
    cv2.setRNGSeed(5); cv2.grabCut(np.clip(255 * (big / 255) ** .5, 0, 255).astype(np.uint8), m, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK)
    f = ((m == 1) | (m == 3)).astype(np.uint8); n, l, st, _ = cv2.connectedComponentsWithStats(f); f[l != 1 + np.argmax(st[1:, 4])] = 0
    f[(yy > 196.3)] = 0
    return matte(big, f.astype(float), 7)


HELMET = [(45, 60), (46, 50), (54, 38), (64, 27), (80, 23), (86, 17), (96, 14), (108, 18), (112, 28), (109, 38), (120, 42), (120, 51), (115, 55), (112, 50), (105, 46.5), (96, 46), (86, 49), (76, 54), (66, 61), (57, 70), (52, 80), (50.5, 86), (44, 82), (45, 72)]
HEAD = [(50, 84), (52, 74), (64, 56), (86, 44), (112, 44), (118, 56), (113, 62), (113, 70), (120, 79), (117, 90), (110, 91), (111, 84), (106, 88), (100, 91), (97, 92), (98, 104), (80, 104), (76, 96), (74, 88), (66, 88), (60, 88), (52, 90)]
BRAID = [(52, 82), (60, 80), (68, 82), (74, 88), (75, 95), (78, 100), (79, 107), (76, 109), (70, 112), (66, 107), (62, 100), (54, 95), (51, 88)]
SCARF = [(74, 91), (80, 94), (88, 99), (96, 99), (100, 95), (102, 90), (104, 95), (104, 103), (99, 113), (96, 118), (90, 114), (82, 108), (77, 101)]
SLEEVE = [(66, 98), (58, 100), (50, 110), (44, 122), (44, 130), (50, 137), (58, 137), (61, 131), (56, 127), (57, 121), (64, 118), (67, 112), (68, 104)]
FORE = [(53, 122), (60, 119), (67, 117), (69, 111), (74, 107), (81, 107), (85, 113), (84, 120), (78, 124), (72, 127), (66, 132), (60, 135), (54, 134)]
FAR_SLEEVE = [(106, 99), (113, 100), (117, 111), (124, 117), (127, 126), (125, 135), (117, 139), (110, 134), (110, 128), (117, 130), (120, 124), (118, 118), (112, 112), (106, 107)]
FAR_FORE = [(102, 108), (108, 106), (114, 110), (120, 117), (121, 125), (117, 131), (111, 131), (110, 124), (105, 121), (102, 114)]
PACK = [(16, 88), (50, 86), (56, 96), (62, 102), (56, 106), (48, 114), (44, 122), (44, 131), (50, 138), (60, 138), (66, 133), (66, 142), (56, 150), (50, 156), (28, 156), (20, 136), (16, 110)]
LEGS = [(50, 143), (60, 138), (72, 141), (86, 144), (100, 143), (106, 140), (112, 156), (112, 176), (120, 188), (120, 200), (40, 200), (40, 186), (46, 170)]
EYES = [[(80, 63), (83, 58.5), (89, 56.5), (95, 59), (97, 64), (94, 69), (88, 70), (83, 68)], [(99, 63), (101, 58), (105, 57), (109.5, 60), (111, 66), (108, 69), (103, 69.5), (100, 67)]]
BROWS = [[(83, 58), (85, 54.5), (90, 52), (94, 51), (96, 53), (94, 56), (89, 56.5), (85, 59)], [(99, 53), (103, 51.5), (107, 54), (109, 57), (104, 56.5), (100, 56.5)]]
MOUTH = [(94, 81), (97, 78), (101, 76), (106, 77), (106, 81), (103, 81.5), (99, 82.5), (96, 84)]


def smoothfill(rgb, known, sig):
    k = known.astype(float); o = None
    for s in sig:
        d = cv2.GaussianBlur(k, (0, 0), s); n = cv2.GaussianBlur(rgb * k[..., None], (0, 0), s) / np.maximum(d, 1e-6)[..., None]; t = np.clip(d * 3, 0, 1)[..., None]; o = n if o is None else o * (1 - t) + n * t
    return np.where(known[..., None], rgb, o)


def out(name, c, a):
    save(D + name + '.png', c, np.clip(a, 0, 1))


def parts():
    C, A = whole(); helmet, head, braid, scarf = P(HELMET), P(HEAD), P(BRAID), P(SCARF)
    sleeve, fore, fs, ff = P(SLEEVE), P(FORE), P(FAR_SLEEVE), P(FAR_FORE); pack = P(PACK); legs = P(LEGS)
    out('helmet', C, A * helmet)
    # face without eyes, brows, mouth and tears
    tear = P([(80, 70), (86, 69), (88, 76), (82, 77), (79, 74)]); marks = np.maximum.reduce([P(p, 1.2) for p in EYES + BROWS + [MOUTH]] + [tear]) > .05
    skin = (C[..., 2] > 165) & (C[..., 1] > 95) & (C[..., 1] < C[..., 2] * .82) & (C[..., 0] > C[..., 2] * .36); area = P([(80, 58), (92, 50), (106, 50), (112, 62), (112, 78), (104, 90), (92, 90), (80, 80), (79, 66)], 0) > 0
    marks &= P([(78.5, 66), (81, 58), (90, 51), (104, 50), (112, 60), (113, 72), (108, 86), (90, 88), (78, 76)], 0) > 0
    face = np.where(marks[..., None], smoothfill(C, skin & area & ~marks, (24, 12, 6, 3)), C); face = np.where(marks[..., None], cv2.GaussianBlur(face, (0, 0), 1.6), face)
    # hair goes on under the helmet
    under = helmet > .3; hair = smoothfill(face, (~under) & (head > .9) & (A > .95), (16, 8, 4)); face = np.where(under[..., None], hair * .5, face)
    ah = np.where(under, head * P([(52, 84), (56, 70), (68, 57), (86, 47), (110, 47), (120, 60), (120, 95), (50, 95)], 1.5), A * head) * (1 - braid * (yy > 86))
    neck = P([(79, 88), (100, 88), (99, 104), (82, 104)], 1.5); hid = scarf > .4; face = np.where(hid[..., None], smoothfill(face, (~hid) & (neck > .9) & (yy < 96) & (C[..., 2] > 120), (10, 5)) * .82, face); ah = np.where(hid, neck, ah)
    out('head', face, ah)
    lash = np.clip((95 - big.max(2)) / 45, 0, 1) * np.maximum(P([(80, 62), (84, 57.5), (90, 55.8), (96, 59), (97, 63), (93, 60.5), (88, 59.5), (84, 61), (81, 64.5)], .8), P([(98.5, 62), (101, 57.5), (105, 56.8), (110, 60), (110, 63), (106, 60), (102, 60.2), (99.5, 64)], .8)); out('lashes', np.minimum(C, 60), lash)
    out('mouth_fear', C, A * P(MOUTH, .8, True)); out('brow_l', C, A * P(BROWS[0], .8, True)); out('brow_r', C, A * P(BROWS[1], .8, True))
    bh = P([(54, 78), (68, 76), (74, 84), (74, 94), (58, 94), (52, 88)], 1.5); out('braid', C, A * braid)
    # the blouse, the belt and the scarf go on behind the arms
    torso = P([(56, 104), (62, 98), (72, 95), (86, 94), (100, 94), (109, 98), (114, 105), (111, 116), (108, 126), (107, 136), (108, 144), (100, 147), (74, 146), (56, 143), (57, 134), (61, 122), (58, 112)], 1.4, True)
    over = np.maximum.reduce([sleeve, fore, fs, ff, braid * (yy > 84)]) > .05; free = (~over) & (torso > .9) & (A > .97) & (head * (1 - scarf) < .1); free = cv2.erode(free.astype(np.uint8), np.ones((3, 3))) > 0; hole = (torso > .01) & ~free
    y0, y1, x0, x1 = 170, 304, 96, 240; t = C.copy(); s2 = (slice(y0, y1), slice(x0, x1)); t[s2] = inpaint(C[s2], hole[s2], free[s2], levels=4); linen = free & (C[..., 0] > C[..., 2] * .55) & (C[..., 0] < C[..., 2] * .95) & (C[..., 2] > 120); soft = smoothfill(C, free, (16, 8, 4)); cloth = smoothfill(C, linen, (30, 14, 6))
    k = np.clip((128 - yy) / 8, 0, 1)[..., None]; shade = (.66 + .16 * np.clip((yy - 96) / 20, 0, 1) - .22 * np.clip((66 - xx) / 10, 0, 1) - .18 * np.clip((xx - 102) / 10, 0, 1))[..., None]
    t = np.where(hole[..., None], (t * .55 + soft * .35) * (1 - k) + cloth * shade * k, t)
    out('torso', t, torso * np.where(free, A, 1.)); out('scarf', C, A * scarf * (1 - fore) * (1 - braid * .9))
    # arms, split at the elbow with an overlap under the cuffs
    cuff = P([(50, 120), (60, 117), (64, 126), (62, 137), (52, 138), (47, 130)], 1.5); fk = (fore > .9) & (sleeve < .1) & (A > .95) & (C[..., 2] > 130); f2 = smoothfill(C, fk, (12, 6, 3)); only = np.clip(fore - sleeve, 0, 1)
    cap = P([(50, 124), (55, 119), (62, 119), (64, 128), (58, 135), (52, 133)], 1.5, True)
    out('forearm_l', np.where((sleeve > .05)[..., None] & (xx < 66)[..., None], f2 * .85, C), np.maximum(A * only, cap)); out('sleeve_l', C, A * sleeve * (1 - only * .98))
    arm = np.maximum(fs, ff); out('arm_r', C, A * arm)
    # pack behind everything
    pk = np.clip(pack - np.maximum(sleeve, braid), 0, 1); known = (pk > .9) & (A > .95) & (xx < 62) & ~((yy > 97) & (xx > 52) & (C.min(2) > 120)); pf = smoothfill(C, known, (14, 7, 3)); body = P([(30, 92), (56, 92), (66, 100), (68, 130), (62, 146), (50, 152), (36, 150)], 1.5)
    out('pack', np.where(known[..., None], C, pf * .8), np.maximum(A * pk * known, body * (1 - known) * .999))
    # trousers and boots, carried up under the belt
    known = (legs > .9) & (A > .95) & (torso * (yy < 143) < .5) & (pack * (yy < 154) * (xx < 54) < .5); lf = smoothfill(C, known, (14, 6, 3)); up = P([(56, 142), (62, 136), (104, 136), (108, 146), (104, 154), (60, 154)], 1.5)
    out('legs', np.where(known[..., None], C, lf * .85), np.maximum(A * legs * (yy > 142) * (1 - pack * (xx < 53) * (yy < 155)), up))


def mouths():
    """Smile, dismay and surprise in the shades of the painted face."""
    k = 4; mw, mh = 40, 28; ox, oy = 88., 72.
    m = lambda pts: cv2.resize(shape([((x - ox) * 2 * k, (y - oy) * 2 * k) for x, y in _spline(pts)], 2., (mh * k, mw * k)), (mw, mh), interpolation=cv2.INTER_AREA)
    lip, dark, teeth, tongue = (np.array(c, float) for c in ([70, 88, 178], [26, 20, 74], [226, 238, 246], [92, 84, 206]))
    def paint(name, lips, inner=None, tt=None, tg=None):
        a = m(lips); c = np.zeros((mh, mw, 3)) + lip
        if inner is not None:
            i = m(inner); c = mix_(c, dark, i)
            if tg is not None: c = mix_(c, tongue, m(tg) * i)
            if tt is not None: c = mix_(c, teeth, m(tt) * i)
        save(D + f'mouth_{name}.png', c, a)
    paint('grin', [(92.5, 78), (97, 78.6), (102, 77.6), (107, 75), (106.4, 79), (103, 83), (99, 84), (95, 82)], [(93.8, 78.8), (98, 79.4), (102.4, 78.4), (106.2, 76.4), (105.4, 79.4), (102.4, 82.2), (99, 83), (95.8, 81.4)], [(93, 78), (98, 79), (103, 78), (107, 75.6), (106, 78.4), (102, 80.2), (98, 80.8), (94.6, 80)], [(97, 83), (100, 81.4), (103, 81.2), (102, 83.6)])
    paint('sad', [(95.5, 83), (97.5, 80.4), (101, 79), (104.6, 79.4), (105.6, 81), (102.4, 80.8), (99, 81.8), (96.8, 83.8)], [(96.4, 82.8), (98, 81), (101, 79.7), (104.4, 80), (104.9, 80.7), (101.4, 80.4), (98.6, 81.7), (97, 83)])
    paint('oh', [(97.4, 80.6), (99, 77.6), (102, 76.8), (104, 78.8), (103.6, 81.8), (101, 83.4), (98.4, 82.8)], [(98.8, 80.6), (100, 78.6), (101.8, 78.2), (102.9, 79.6), (102.5, 81.4), (100.9, 82.3), (99.3, 81.9)])


def mix_(im, new, a):
    return im * (1 - a[..., None]) + new * a[..., None]


def _spline(pts):
    from scipy.interpolate import splprep, splev
    q = np.array(pts + pts[:1], float); t, _ = splprep([q[:, 0], q[:, 1]], s=0, per=True); return list(zip(*splev(np.linspace(0, 1, 60), t)))


if __name__ == '__main__':
    parts(); mouths()
