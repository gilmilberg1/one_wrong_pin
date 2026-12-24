"""Board 15, Let Sleeping Giants Lie. The painting is taken apart: the empty hall,
the giant in parts, three boulders and the planks."""
from kit import *
import sys
sys.path.insert(0, os.path.join(ROOT, 'tools', 'art'))
D = 'art/level_15/'
UP = 36                    # the planks and their pin move up to ledge height
LEDGE = 1099
OUTER = [(92, 240), (96, 222), (128, 202), (150, 199), (154, 179), (222, 178), (238, 190), (232, 201), (300, 203), (340, 209), (380, 202), (417, 199), (418, 176), (495, 176), (496, 199), (534, 202), (570, 208), (600, 203), (690, 202), (702, 199), (706, 182), (716, 178), (786, 179), (789, 199), (815, 207), (832, 226), (838, 300), (824, 320), (824, 366), (812, 372), (812, 392), (806, 400), (806, 470), (806, 556), (814, 560), (816, 582), (850, 610), (890, 660), (906, 706), (926, 708), (926, 742), (918, 748), (922, 880), (918, 1060), (930, 1066), (941, 1100), (941, 1520), (0, 1520), (0, 1100), (6, 1064), (14, 1060), (14, 890), (18, 740), (6, 735), (6, 706), (28, 702), (46, 655), (80, 610), (100, 584), (98, 560), (106, 556), (106, 500), (100, 494), (100, 472), (106, 468), (108, 400), (102, 392), (102, 368), (94, 330), (90, 290)]
ROOM = [(168, 600), (232, 575), (285, 592), (285, 540), (640, 540), (640, 592), (690, 575), (755, 600), (800, 630), (836, 680), (852, 720), (862, 760), (862, 1064), (856, LEDGE), (655, LEDGE), (655, 1230), (262, 1230), (262, LEDGE), (72, LEDGE), (66, 1064), (66, 760), (76, 720), (96, 680), (130, 630)]


def clean():
    """The hall without the giant, miner, chest, boulders and pins."""
    im = ref(15).copy(); src15 = ref(15)
    def paint(new, m):
        nonlocal im
        im = im * (1 - m[..., None]) + new * m[..., None]
    mirror = lambda axis: src15[:, np.clip(axis * 2 - np.arange(W), 0, W - 1).astype(int)]
    # cave behind the big ring, from paintings that show it
    paint(ref(14), box(832, 440, 930, 576, 4)); paint(ref(13), box(808, 440, 846, 552, 4)); paint(ref(14), box(815, 546, 846, 574, 4))
    # column behind the collar and the slanted beams where the rod crossed them
    paint(mirror(457), box(745, 462, 814, 552, 4))
    beams = [[(158, 395), (197, 395), (250, 497), (285, 533), (285, 584), (266, 588), (224, 530), (205, 497)], [(754, 395), (715, 395), (661, 497), (640, 533), (640, 584), (656, 588), (701, 530), (717, 497)]]
    for side, p in ((1, beams[0]), (-1, beams[1])):
        d = 46; s = cv2.warpAffine(src15.astype(np.float32), np.float32([[1, 0, .52 * d * side], [0, 1, d]]), (W, H)).astype(float); paint(s, shape(p, .8) * box(0, 489, W, 536, 3))
    # back wall: its own colours spread behind everything that stood in front of it
    room = shape(ROOM, 0) > 0
    known = room & (YY < 1060) & ~(box(60, 800, 290, 1110) > 0) & ~(box(170, 730, 290, 1110) > 0) & ~(box(282, 655, 660, 1240) > 0) & ~(box(600, 790, 870, 1110) > 0)
    val = src15.max(2); chain = room & (cv2.dilate((val > 62).astype(np.uint8), np.ones((7, 7))) > 0) & (YY < 850) & ~(box(282, 655, 660, 1240) > 0) & ~(box(176, 730, 275, 1110) > 0)
    col = spread(src15, known & ~chain); col *= np.array([1., 1, 1]) * (1 - .30 * np.clip((YY - 1010) / 130, 0, 1))[..., None]
    n = fbm(H, W, 30, 5); n2 = cv2.GaussianBlur(np.random.default_rng(8).normal(size=(H, W)), (0, 0), sigmaX=3, sigmaY=34); n2 /= n2.std()
    wall = col * (1 + .05 * n + .06 * n2)[..., None] * (1 + (bricks() - 1) * .55)
    paint(wall, cv2.GaussianBlur((room & ~chain).astype(float), (0, 0), 1.2) * shape(ROOM, .8))
    # the hopper behind the boulders is black and opens into the hall below
    hopper = shape([(186, 398), (232, 398), (300, 372), (640, 372), (705, 398), (752, 398), (750, 545), (640, 562), (285, 562), (170, 545), (176, 470)], 2.); circles = np.zeros((H, W))
    for x, y in ((303, 437), (462, 436), (616, 437)): circles = np.maximum(circles, np.clip((82 - np.hypot(XX - x, YY - y)) / 3, 0, 1))
    hop = np.maximum(circles, hopper * box(150, 393, 780, 556, 10)) * (1 - shape(beams, .8)); down = np.clip((YY - 455) / 110, 0, 1)[..., None]; down = down * down * (3 - 2 * down)
    paint(np.array([13, 9, 7.]) * (1 - down) + wall * down, hop)
    # ledge tops, then the stone behind the lower ring, its collar and the end cap
    right = box(655, LEDGE - 3, 858, 1114, 1); paint(mirror(458.5), right)
    pav = load('art/level_13/masonry_open.png')[1157 - 170:1171 - 170, 84:256, :3]; strip = np.zeros((H, W, 3)); t = cv2.resize(np.hstack([pav, pav[:, ::-1]]), (344, 10), interpolation=cv2.INTER_AREA)
    strip[LEDGE - 3:LEDGE + 7, 66:262] = t[:, :196]; strip[LEDGE - 3:LEDGE + 7, 655:862] = t[:, 100:307]
    strip = strip.mean(2, keepdims=True) * np.array([.66, .90, 1.12]) * .5 + strip * .5; paint(strip * 1.05, (box(72, LEDGE - 3, 262, LEDGE + 7, 1) + box(655, LEDGE - 3, 858, LEDGE + 7, 1)))
    ring = np.maximum(np.clip((66 - np.hypot(XX - 183, YY - 1195)) / 6, 0, 1), box(226, 1168, 250, 1222, 4)); paint(mirror(458.5), ring * (YY > 1130))
    for d, y0, y1 in ((45, 1165, 1197), (73, 1193, 1226)):
        paint(np.roll(src15, d, 0), box(653, y0, 692, y1, 3)); paint(np.roll(mirror(458.5), d, 0), box(225, y0, 264, y1, 3))
    # the pit behind planks and rod
    pit = shape([(262, 1112), (655, 1112), (655, 1232), (262, 1232)], 0) > 0; src = (box(262, 1232, 655, 1420) > 0)
    k = src15.copy(); p = spread(k, box(262, 1232, 655, 1330) > 0); deep = np.clip((YY - 1080) / 150, 0, 1)[..., None]
    rock = np.roll(src15[::-1], 0, 0); flipped = src15[np.clip(2 * 1236 - np.arange(H), 0, H - 1)]
    paint(flipped * .8, box(262, 1100, 655, 1236, 6) * np.clip((YY - 1100) / 50, 0, 1))
    return im


def corbel(im):
    """A stone the gate slides up behind, set under the left beam."""
    s = ref(16); m = box(366, 489, 451, 516, 1.2); g, a = place(s, m, [[-1.28, 0, 285 + 366 * 1.28], [0, 1.1, 572 - 489 * 1.1]]); sh = cv2.GaussianBlur(a, (0, 0), 7); sh = np.roll(sh, 12, 0)
    im = im * (1 - .55 * sh[..., None]); return im * (1 - a[..., None]) + g * a[..., None]


ALCOVE = (464, 742, 1.22)   # centre, top of the arch, scale


def alcove():
    """A recessed doorway in the back wall, wide enough for a giant who hurries."""
    from gallery import tower
    T = Layer(); tower(T, 290, 475)
    keep = shape([(126, 330), (150, 270), (190, 225), (240, 204), (290, 198), (340, 204), (390, 225), (430, 270), (454, 330), (454, 487), (126, 487)], .8)
    cx, top, s = ALCOVE; sy = (LEDGE - 4 - top) / (487 - 200.)
    a = T.a * keep * (1 - box(231, 480, 349, 560)); g, ga = place(T.rgb(), a, [[s, 0, cx - 290 * s], [0, sy, top - 200 * sy]])
    v = g @ np.array([.11, .59, .30]); g = (v[..., None] * np.array([1.12, .98, .90]) * .45 + g * .55) * .62
    hole = shape([(161, 487), (161, 336), (172, 318), (190, 294), (214, 272), (240, 257), (268, 248), (290, 246), (312, 248), (340, 257), (366, 272), (390, 294), (408, 318), (419, 336), (419, 487)], .8)
    _, h = place(T.rgb() * 0, hole, [[s, 0, cx - 290 * s], [0, sy, top - 200 * sy]]); return g, ga, h


CHUTE = [(0, 0)]


def chutes(im):
    """Two stone gutters in the pit that lead the boulders down and away."""
    s = ref(15); beam = shape([(163, 398), (194, 398), (232, 470), (286, 556), (286, 585), (268, 590), (236, 545), (190, 470)], .8)
    src = clean_beam()
    for k, x in ((1, 258), (-1, 659)):
        t = np.deg2rad(-24 * k); c, q = np.cos(t), np.sin(t); M = np.array([[c * k, -q, 0], [q * k, c, 0]]); p = M[:, :2] @ np.array([163, 398]); M[:, 2] = np.array([x, 1262]) - p
        g, a = place(src, beam, M); sh = np.roll(cv2.GaussianBlur(a, (0, 0), 8), 14, 0); im = im * (1 - .6 * sh[..., None]); g = g * np.clip(1.02 - (YY - 1262) / 520, .4, 1)[..., None]; im = im * (1 - a[..., None]) + g * a[..., None]
    return im


def clean_beam():
    return CLEAN


def giant():
    """Cut the giant loose from the painting."""
    out = [(419, 671), (395, 678), (377, 698), (375, 718), (383, 736), (396, 744), (380, 741), (350, 744), (343, 760), (358, 776), (338, 775), (322, 784), (308, 794), (292, 812), (289, 830), (283, 862), (287, 880), (288, 900), (298, 920), (309, 937), (316, 950), (312, 965), (322, 985), (342, 987), (336, 1000), (322, 1015), (325, 1052), (345, 1061), (354, 1056), (349, 1080), (335, 1100), (325, 1122), (328, 1137), (340, 1142), (376, 1145), (420, 1143), (431, 1134), (431, 1113), (427, 1100), (440, 1101), (456, 1092), (470, 1112), (484, 1098), (497, 1088), (489, 1102), (487, 1120), (491, 1135), (505, 1139), (550, 1142), (598, 1139), (612, 1126), (605, 1105), (592, 1092), (577, 1080), (581, 1062), (595, 1058), (592, 1042), (601, 1038), (599, 1010), (593, 995), (601, 986), (602, 966), (616, 968), (637, 952), (648, 925), (648, 898), (640, 878), (648, 886), (651, 870), (647, 850), (635, 823), (622, 806), (602, 792), (588, 782), (598, 777), (597, 763), (582, 753), (568, 752), (583, 744), (597, 725), (597, 700), (582, 682), (554, 669), (553, 680), (567, 700), (562, 713), (552, 718), (520, 698), (498, 690), (480, 689), (453, 702), (435, 712), (416, 712), (408, 706), (410, 694), (420, 680)]
    im = ref(15); z = shape(out, 0); x0, y0, x1, y1 = 270, 655, 665, 1160; I = im[y0:y1, x0:x1]
    m = np.where(z[y0:y1, x0:x1] > 0, cv2.GC_PR_FGD, cv2.GC_BGD).astype(np.uint8); m[cv2.erode((z[y0:y1, x0:x1] > 0).astype(np.uint8), np.ones((27, 27))) > 0] = cv2.GC_FGD
    gap = shape([(434, 1090), (452, 1085), (470, 1113), (486, 1095), (489, 1090), (488, 1140), (434, 1140)], 0)[y0:y1, x0:x1] > 0; m[gap] = cv2.GC_PR_BGD
    feet = (cv2.erode((z > 0).astype(np.uint8), np.ones((5, 5))) > 0) & (YY > 1108) & ~((XX > 430) & (XX < 492)); m[feet[y0:y1, x0:x1]] = cv2.GC_FGD
    dark = (I.max(2) < 52) & (YY[y0:y1, x0:x1] > 1094) & ~(box(487, 1090, 530, 1143) > 0)[y0:y1, x0:x1]; m[dark] = cv2.GC_BGD
    between = (np.maximum(box(424, 1070, 498, 1092), box(424, 1088, 488, 1146)) > 0)[y0:y1, x0:x1] & (I[..., 0] > I[..., 2] * 1.05) & (I.max(2) < 75); m[between] = cv2.GC_BGD
    cv2.setRNGSeed(3); cv2.grabCut(np.clip(255 * (I / 255) ** .5, 0, 255).astype(np.uint8), m, None, np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_MASK)
    f = ((m == 1) | (m == 3)).astype(np.uint8); n, l, st, _ = cv2.connectedComponentsWithStats(f); f[l != 1 + np.argmax(st[1:, 4])] = 0
    n, l, st, _ = cv2.connectedComponentsWithStats(1 - f)
    for i in range(1, n):
        if st[i, 4] < 60 and st[i, 1] + y0 < 1060: f[l == i] = 1
    F = np.zeros((H, W)); F[y0:y1, x0:x1] = f; return matte(im, F, 7)


BOX = (270, 655, 660, 1155)     # the giant's parts share this frame
HEAD = [(330, 640), (336, 764), (360, 786), (392, 800), (402, 816), (410, 834), (428, 848), (455, 855), (482, 857), (520, 856), (546, 848), (562, 832), (573, 814), (577, 798), (592, 784), (612, 780), (612, 640)]
MOUTH = [(434, 803), (442, 799), (456, 794), (480, 789.5), (500, 787), (520, 787.5), (540, 791), (556, 797), (570, 810)]
TUSKS = [[(451, 797), (453, 782), (461, 768), (467, 778), (472, 792)], [(473, 791), (478, 781), (485, 789)], [(548, 794), (556, 786), (558, 776), (563, 776), (566, 788), (565, 803)], [(541, 791), (545, 787), (549, 794)]]
BROW_L = [(452, 727), (458, 723), (474, 729), (494, 732), (509, 738), (509, 748), (497, 747), (478, 743), (460, 741), (453, 735)]
BROW_R = [(515, 731), (530, 730), (543, 723), (551, 720), (552, 736), (545, 744), (530, 746), (517, 741)]


def giant_parts():
    C, a = giant(); x0, y0, x1, y1 = BOX; out = {}
    head = shape(HEAD, 1.0); skin = C.copy()
    # skin behind brows, eyes and tusks
    hide = np.maximum(shape([BROW_L, BROW_R], 1.2), shape([[(463, 742), (476, 737), (492, 738), (501, 747), (498, 760), (482, 763), (468, 758)], [(546, 742), (555, 742), (555, 760), (550, 762)]], 1.2)) > .25
    hide &= ~((C[..., 2] > C[..., 0] * 1.35) & (XX > 535) & (YY < 745))
    allowed = shape([(455, 748), (450, 770), (440, 790), (500, 782), (560, 780), (556, 760), (520, 712), (480, 708)], 0) > 0; nose = shape([(486, 770), (492, 755), (505, 746), (530, 743), (548, 752), (549, 770), (538, 784), (510, 784), (492, 780)], 0) > 0
    skin = fill(skin, hide, allowed & ~hide & ~nose & (YY < 790), 40, 3)
    k = hide & (YY > 736); skin = np.where(k[..., None], cv2.GaussianBlur(skin, (0, 0), 1.6), skin)
    tusk = shape(TUSKS, .5); th = cv2.dilate((tusk > .2).astype(np.uint8), np.ones((3, 3))) > 0
    up = fill(skin, th, (shape([(436, 770), (500, 782), (560, 780), (570, 800), (440, 800)], 0) > 0) & ~th & ~nose, 30, 3)
    line = np.interp(XX[0], [p[0] for p in MOUTH], [p[1] for p in MOUTH]); below = np.clip(YY - line[None] + .5, 0, 1)
    jawm = np.maximum(below * shape([(428, 786), (574, 786), (582, 800), (566, 835), (545, 850), (520, 860), (455, 860), (430, 852), (424, 836), (426, 812)], 3.), tusk)
    # behind the jaw the head ends in a dark mouth
    dark = np.array([22, 16, 46.]) + 10 * np.clip((YY[..., None] - 800) / 40, 0, 1); cav = below * shape([(444, 780), (562, 780), (566, 806), (548, 832), (505, 842), (462, 834), (446, 812)], 2.)
    skull = up * (1 - cav[..., None]) + dark * cav[..., None]
    out['head'] = (skull, a * head)
    out['jaw'] = (C, a * head * jawm)
    out['brow_l'] = (C, a * shape(BROW_L, .8)); out['brow_r'] = (C, a * shape(BROW_R, .8))
    # shoulders and neck behind the head
    b = C.copy(); hm = (head > .02) & (a > 0)
    neck = shape([(384, 822), (404, 806), (440, 797), (490, 794), (540, 797), (574, 806), (594, 822), (588, 860), (420, 880)], 1.)
    # skin of the upper arm, in the shade of the head
    arm = cv2.remap(C.astype(np.float32), (346 + 14 * np.sin((XX - 380) / 14.)).astype(np.float32), (898 + 14 * np.sin((YY - 780) / 14.)).astype(np.float32), cv2.INTER_LINEAR).astype(float)
    b = np.where(hm[..., None], arm * .55, b); ba = np.where(hm, neck * .999, a)
    # moss collar from tufts of the painted shoulder
    green = np.clip((C[..., 1] - 1.12 * C[..., 0] - 6) / 14, 0, 1) * a * shape([(306, 790), (345, 782), (392, 800), (400, 822), (372, 832), (330, 846), (308, 850)], 5.)
    green = cv2.GaussianBlur(cv2.morphologyEx(green, cv2.MORPH_CLOSE, np.ones((7, 7))), (0, 0), .7)
    for x, y, r, f, k in ((598, 826, 24, -1, .8), (400, 822, -16, 1, .8), (568, 812, 14, -1, .85), (428, 810, -8, 1, .85), (536, 805, 6, 1, .9), (462, 803, -4, -1, .9), (500, 802, 0, 1, .9)):
        t = np.radians(r); M = np.array([[k * f * np.cos(t), -k * np.sin(t)], [k * f * np.sin(t), k * np.cos(t)]]); M = np.c_[M, np.array([x, y]) - M @ np.array([352, 812])]
        g, ga = place(C, green, M); g, ga = g * .72, ga * hm; b = b * (1 - ga[..., None]) + g * ga[..., None]; ba = np.maximum(ba, ga)
    out['body'] = (b, ba)
    for k, (c, al) in out.items(): save(D + f'giant_{k}.png', c[y0:y1, x0:x1], al[y0:y1, x0:x1])


def boulders():
    """Three round stones. The rod hid their undersides, which are mirrored back in."""
    for n, (cx, cy) in enumerate(((305.5, 442.), (461.5, 441.), (616., 442.))):
        r = 73.5; half = lambda y: np.sqrt(np.maximum(r * r - (y - cy) ** 2, 4)); y2 = np.where(YY > 494, 988 - YY, YY); x2 = np.where(YY > 494, cx + (XX - cx) * half(y2) / half(YY), XX)
        c = cv2.remap(ref(15).astype(np.float32), x2.astype(np.float32), y2.astype(np.float32), cv2.INTER_CUBIC).astype(float)
        c *= (1 - .55 * np.clip((YY - 488) / 28, 0, 1))[..., None]; a = np.clip(r - np.hypot(XX - cx, YY - cy) + .5, 0, 1)
        g, ga = place(c, a, shift(300 - cx, 300 - cy)); save(D + f'boulder_{n + 1}.png', g[220:380, 220:380], ga[220:380, 220:380])


def bridge():
    """The planks without the giant's feet: each board is continued towards the back."""
    s = lambda y: 170 + (y - 1131) * 31 / 34.; feet = ((XX > 322) & (XX < 434)) | ((XX > 487) & (XX < 617)); far = feet & (YY < 1146)
    y2 = np.where(far, 1146 + (1146 - YY) * .35, YY); x2 = np.where(far, 462 + (XX - 462) * s(y2) / s(YY), XX)
    c = cv2.remap(ref(15).astype(np.float32), x2.astype(np.float32), y2.astype(np.float32), cv2.INTER_CUBIC).astype(float)
    c *= (1 - .42 * np.clip((1147 - YY) / 15, 0, 1))[..., None]; save(D + 'planks.png', c[1128:1186, 256:668], box(256, 1129, 668, 1185)[1128:1186, 256:668])


if __name__ == '__main__':
    CLEAN = clean(); base = corbel(CLEAN.copy())
    g, ga, h = alcove(); dark = np.array([12, 8, 6.]) * (1 + .5 * np.clip((YY - 900) / 200, 0, 1))[..., None]
    base = base * (1 - h[..., None]) + dark * h[..., None]; base = base * (1 - ga[..., None]) + g * ga[..., None]; base = chutes(base)
    a = np.clip(cv2.GaussianBlur(cv2.dilate(shape(OUTER, 0), np.ones((13, 13))), (0, 0), 4), 0, 1) * np.clip((1512 - YY) / 12, 0, 1)
    save(D + 'hall.png', base[160:1515], a[160:1515])
    # the doorway's frame once more, to stand in front of whoever hides in it
    save(D + 'doorway.png', g[730:1100, 250:680], ga[730:1100, 250:680])
    # beams in front of the falling boulders
    beams = shape([[(158, 395), (197, 395), (250, 497), (285, 533), (285, 584), (266, 588), (224, 530), (205, 497)], [(754, 395), (715, 395), (661, 497), (640, 533), (640, 584), (656, 588), (701, 530), (717, 497)]], .8)
    save(D + 'beams.png', base[388:600, 150:770], beams[388:600, 150:770])
    giant_parts(); boulders(); bridge(); preview([(base, a)], 150, 1520, gamma=.75)
