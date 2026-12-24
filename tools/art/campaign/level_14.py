"""Board 14, One Tooth Left. The painting is taken apart: the empty hall with an
opening under the key, the spiked press with its gears, the stop stone, the key
and the chest, open and closed."""
from kit import *
D = 'art/level_14/'
FLOOR = 1316
CHUTE_X = (530, 612)      # opening under the key, on the miner's side of the gate
OUTER = [(64, 262), (72, 246), (96, 232), (110, 228), (190, 228), (206, 238), (222, 246), (250, 244), (290, 222), (350, 204), (416, 196), (416, 183), (504, 183), (506, 200), (560, 204), (630, 218), (676, 240), (716, 246), (722, 232), (740, 228), (818, 228), (826, 242), (850, 250), (862, 266), (858, 338), (840, 346), (836, 428), (850, 430), (850, 462), (836, 468), (834, 488), (818, 490), (816, 590), (812, 640), (814, 740), (838, 760), (846, 806), (846, 832), (886, 846), (912, 872), (910, 900), (908, 940), (906, 956), (922, 958), (922, 986), (908, 994), (904, 1010), (904, 1266), (912, 1274), (928, 1310), (941, 1330), (941, 1530), (0, 1530), (0, 1330), (2, 1330), (14, 1322), (16, 1292), (30, 1268), (38, 1262), (36, 1010), (30, 988), (18, 984), (18, 958), (30, 954), (34, 900), (34, 892), (50, 868), (52, 838), (52, 700), (66, 670), (68, 640), (92, 620), (74, 600), (74, 470), (66, 462), (66, 436), (76, 428), (76, 350), (66, 330)]
# rooms, as the empty wall should show in them
UPPER = [(146, 500), (150, 440), (180, 370), (230, 318), (300, 284), (380, 266), (480, 262), (480, 556), (460, 566), (460, 648), (484, 652), (484, 836), (478, 900), (299, 900), (299, 690), (304, 660), (304, 600), (276, 566), (244, 548), (152, 540)]
SMALL = [(118, 862), (118, 740), (128, 690), (150, 650), (186, 622), (230, 612), (268, 622), (268, 862)]
KEYROOM = [(526, 838), (526, 396), (540, 372), (560, 346), (590, 322), (636, 314), (680, 324), (712, 350), (736, 392), (744, 440), (744, 790), (736, 838)]
LOWER = [(98, 1304), (98, 1288), (88, 1282), (88, 1268), (77, 1262), (77, 960), (84, 926), (98, 896), (120, 870), (150, 850), (190, 846), (270, 850), (276, 880), (306, 896), (484, 896), (740, 894), (790, 908), (826, 940), (838, 976), (838, 1010), (848, 1030), (848, 1270), (838, 1304)]


def over(im, new, m):
    return im * (1 - m[..., None]) + new * m[..., None]


def hall():
    src = ref(14); im = src.copy(); room = np.maximum.reduce([shape(p, 0) for p in (UPPER, SMALL, KEYROOM, LOWER)]) > 0
    # what stands in front of the wall
    front = np.maximum.reduce([box(298, 640, 486, 905), box(108, 770, 310, 850), box(70, 840, 330, 1330), box(340, 1040, 860, 1330), box(570, 860, 690, 1345), box(600, 1040, 860, 1330), box(520, 610, 752, 675), box(570, 430, 700, 620)]) > 0
    known = room & ~front; kr = shape(KEYROOM, 0) > 0; low = shape(LOWER, 0) > 0
    base = known & ~kr & ~(low & (XX < 330)); col = spread(src, base, (120, 50, 22)); col *= (1 - .28 * np.clip((YY - 1100) / 220, 0, 1))[..., None]
    # painted brickwork, flattened and mirrored into an endless wall
    p = src[902:1094, 324:566]; d = p.mean(2) / cv2.GaussianBlur(p.mean(2), (0, 0), 26); d = np.vstack([np.hstack([d, d[:, ::-1]]), np.hstack([d, d[:, ::-1]])[::-1]])
    ty, tx = np.mgrid[0:H, 0:W]; detail = d[(ty - 902) % d.shape[0], (tx - 324) % d.shape[1]]
    wall = col * (1 + (detail - 1) * 1.05)[..., None]
    # the shaft of light behind the key, measured above it and carried on
    light = np.zeros((H, W, 3)); prof = cv2.GaussianBlur(src[412:430].mean(0), (1, 0), sigmaX=.01, sigmaY=1.5) if False else src[410:430].mean(0)
    for y in range(400, 838):
        half = 30 + (y - 315) * .42; hs = 30 + (420 - 315) * .42; u = (XX[0] - 636) / half
        light[y] = np.stack([np.interp(636 + u * hs, XX[0], prof[:, c]) for c in range(3)], 1) * (np.clip(1 - (y - 420) / 300, 0, 1.1) ** 1.5 * np.clip((1.25 - np.abs(u)) / .45, 0, 1))[:, None]
    lit = np.maximum(wall, light * (1 + (detail - 1) * .5)[..., None] + wall * .4)
    wall = np.where(kr[..., None], lit, wall)
    rooms = np.maximum.reduce([shape(p, .8) for p in (UPPER, SMALL, KEYROOM, LOWER)])
    h = front | (kr & (YY > 436)) | (low & (XX < 335)); d2 = cv2.distanceTransform((~h).astype(np.uint8), cv2.DIST_L2, 5); hole = np.clip(1 - d2 / 14, 0, 1) ** .8 * rooms
    im = over(im, wall, hole); hall.wall = wall
    # right column behind the collar, left column of the key room behind the rod's tip
    im = over(im, np.roll(src, 96, 0), box(742, 596, 822, 688, 3)); im = over(im, np.roll(src, 70, 0), box(500, 610, 527, 646, 3) * (XX < 526.5))
    im = over(im, np.roll(src, -52, 0), box(484, 640, 528, 672, 0) * 0)
    # small arch: right pillar behind the rod
    im = over(im, np.roll(src, 70, 0), box(268, 790, 298.5, 832, 1))
    im = over(im, np.roll(src, 32, 0), box(266, 868, 304, 896, 4) * 0)
    # left column behind the ring
    im = over(im, np.roll(src, 72, 0), box(40, 750, 118, 827, 3)); im = over(im, np.roll(src, 113, 0), box(40, 826, 118, 867, 3))
    # underside of the lower beam behind the gate ring
    im = over(im, np.roll(src, 88, 1), box(575, 862, 640, 898, 4)); im = over(im, np.roll(src, -52, 1), box(638, 862, 690, 898, 4))
    # floor
    block = np.maximum.reduce([box(98, 1290, 308, 1322), box(368, 1296, 512, 1322), box(586, 1286, 666, 1336), box(640, 1290, 850, 1322)]) > 0
    src_floor = (box(306, 1302, 370, 1336) > 0) | (box(512, 1302, 588, 1336) > 0)
    strip = np.zeros((H, W, 3)); band = src[1300:1338, 510:588]; tile = np.hstack([band, band[:, ::-1], src[1300:1338, 306:368], src[1300:1338, 306:368][:, ::-1]])
    tile = np.hstack([tile] * 4)[:, :W]; strip[1300:1338] = tile; glow = cv2.GaussianBlur(src.mean(2), (0, 0), 30)
    im = over(im, strip, cv2.GaussianBlur(block.astype(float), (0, 0), 2) * (YY > 1301) * (YY < 1337))
    return im


def opening(im):
    """Cut the beam under the key and lead there with a sloping stone."""
    x0, x1 = CHUTE_X; m = shape([(x0, 834), (x1, 834), (x1 - 3, 899), (x0 + 3, 899)], .7); inside = hall.wall * .8
    im = over(im, inside, m)
    # cut faces of the beam
    s = ref(14)
    for a, b, k in ((x0, x0 + 9, .55), (x1 - 9, x1, .95)):
        im = over(im, s[:, np.clip(XX[0] - a + 496, 0, W - 1).astype(int)] * k, box(a, 838, b, 869, 1))
    im = over(im, np.array([92, 128, 168.]) * .8, box(x1 - 2, 840, x1, 868, 1) * .5)
    # ramp: a painted beam stone from board 15
    h15 = load('art/level_15/hall.png'); r = np.zeros((H, W, 3)); r[160:160 + h15.shape[0]] = h15[..., :3]; beam = shape([(163, 398), (194, 398), (232, 470), (286, 556), (286, 585), (268, 590), (236, 545), (190, 470)], .8)
    t = np.deg2rad(23); c, q = np.cos(t), np.sin(t); f = -.74
    M = np.array([[c * f, -q * .74, 0], [q * f, c * .74, 0]]); p = M @ np.array([163, 398, 1]); M[:, 2] = np.array([756, 742]) - p
    g, a = place(r, beam, M); a = a * (XX < 746) * (YY < 846); sh = np.roll(cv2.GaussianBlur(a, (0, 0), 8), 12, 0) * (shape(KEYROOM, .8)); im = im * (1 - .5 * sh[..., None])
    return over(im, g * .95, a)


def press():
    """The spiked plate, one spike shorter so that it passes under the hanging stone."""
    s = ref(14); pts = [(175, 924), (198, 924), (198, 1070), (198, 1262), (201, 1262), (201, 1319), (237, 1319)]
    plate = box(201, 832, 236, 1319, .8); rail = shape([(177, 925), (197, 925), (197.5, 1258), (184, 1258), (182, 1074), (178, 1070)], .7)
    spikes = np.zeros((H, W))
    for y, tip in ((969, 312), (1036, 313), (1103.5, 313), (1171, 313), (1240, 313), (1301, 297)):
        spikes = np.maximum(spikes, shape([(234, y - 29 if y < 1290 else y - 21), (tip, y - .5), (tip, y + 1), (234, y + 34 if y < 1290 else 1317)], .7))
    a = np.maximum.reduce([plate, spikes]); im = s.copy(); cap = np.roll(s, 66, 0); im = over(im, cap, box(0, 0, W, 935, 2)); a = np.where(YY < 935, box(201, 898, 236, 960, .8), a); a = np.maximum(a, spikes)
    # smoke in front of the plate's foot
    im[1270:1319, 201:236] = im[1200:1249, 201:236] * .92
    flange = shape([(164, 1090), (166, 1078), (172, 1072), (178, 1074), (180, 1090), (180, 1140), (178, 1154), (172, 1159), (166, 1152), (164, 1138)], .7)
    a = np.maximum.reduce([a, rail * (YY > 926), flange]); save(D + 'press.png', im[890:1325, 155:320], a[890:1325, 155:320])
    # the rod behind it, stretched while it pushes
    rod = np.repeat(s[1076:1148, 120:150].mean(1, keepdims=True), 300, 1) * (1 + .035 * cv2.GaussianBlur(np.random.default_rng(2).normal(size=(72, 300)), (0, 0), sigmaX=22, sigmaY=.8) * 5)[..., None]
    save(D + 'rod.png', rod, box(0, 3, 300, 69, 1.2)[:72, :300])


def gear():
    """One whole gear. The hidden side repeats the teeth that show."""
    s = ref(14); cx, cy, R = 130.5, 1224., 56; teeth = 12; n = 256; Y, X = np.mgrid[0:n, 0:n].astype(float); k = 2.; dx, dy = (X - n / 2 + .5) / k, (Y - n / 2 + .5) / k
    r = np.hypot(dx, dy); th = np.degrees(np.arctan2(dy, dx)); step = 360 / teeth
    # the curl and the smoke cover the lower right, the rail the far right
    good = (th < -28) | (th > 135); t2 = th.copy()
    t2 = np.where(good, t2, t2 - 180)
    t2 = np.radians(t2); a = lambda q: q.astype(np.float32)
    g = cv2.remap(s.astype(np.float32), a(cx + r * np.cos(t2)), a(cy + r * np.sin(t2)), cv2.INTER_CUBIC).astype(float)
    lum = g @ np.array([.05, .35, .60]); m = (lum > 46).astype(np.uint8); m[r < 40] = 1; m[r > R] = 0; m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((5, 5))); m = cv2.GaussianBlur(m.astype(float), (0, 0), 1.1)
    save(D + 'gear.png', g, np.clip(m * 1.4 - .2, 0, 1))


def machine(im):
    """The press's bed without its gears, which turn on their own."""
    s = ref(14); m = np.maximum.reduce([shape([(74, 1075), (78, 1064), (92, 1062), (100, 1066), (108, 1080), (164, 1080), (164, 1146), (108, 1146), (104, 1160), (92, 1168), (80, 1162), (74, 1140)], .8), box(88, 975, 110, 1068, 1) * .9])
    arc = shape([(112, 872), (130, 860), (190, 850), (199, 846), (199, 872), (190, 872), (176, 866), (140, 868), (118, 882)], 1.2) * 0
    return over(im, s, np.maximum(m, arc))


def stone():
    s = ref(14); m = shape([(301, 694), (306, 692), (306, 672), (316, 656), (462, 655), (476, 670), (476, 692), (482, 693), (482, 722), (476, 723), (476, 810), (482, 811), (482, 839), (476, 840), (476, 876), (464, 893), (318, 893), (306, 880), (306, 840), (301, 839), (301, 811), (306, 810), (306, 723), (301, 722)], .7); c = s.copy()
    # the rod's tip covers the edge of the lower band
    c = over(c, np.roll(s, 116, 0), box(296, 796, 312, 826, 2)); save(D + 'stone.png', c[645:900, 295:490], m[645:900, 295:490])


def door():
    """The one-way door seen edge on: the riveted bar of the press without its spikes."""
    s = ref(14); im = np.roll(s, 0, 0); c = s[935:1319, 200:237].copy(); c[1270 - 935:] = s[1206:1255, 200:237]; top = s[832:872, 200:237]; c = np.vstack([top, c])
    c *= np.array([1.06, 1.0, .94]); save(D + 'door.png', c, box(1, 0, 36, 424, .8)[:424, :37])


def key():
    s = ref(14); m = shape([(610, 456), (634, 446), (660, 455), (664, 474), (682, 482), (685, 498), (674, 512), (654, 514), (642, 512), (640, 540), (618, 606), (602, 603), (606, 590), (596, 596), (582, 592), (590, 562), (612, 566), (616, 530), (614, 508), (596, 506), (586, 490), (592, 474), (610, 472)], 0)
    v = s[..., 2]; z = m > 0; near = z & (v > 118); near = cv2.morphologyEx(near.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5))); gem = shape([(636, 462), (658, 486), (634, 510), (612, 486)], 0) > 0; near[gem] = 1
    for x, y, r in ((636, 462, 8), (605, 487, 8), (664, 494, 8)): near[(np.hypot(XX - x, YY - y) < r) & (v < 150) & ~gem] = 0
    n, l, st, _ = cv2.connectedComponentsWithStats(near); near[l != 1 + np.argmax(st[1:, 4])] = 0
    c, a = matte(s, near.astype(float), 5); save(D + 'key.png', c[440:612, 575:692], a[440:612, 575:692])


def chest():
    """The locked chest with the blue gem, open as painted and with its lid shut."""
    s = ref(14); body = [(655, 1218), (812, 1219), (840, 1219), (841, 1236), (838, 1240), (838, 1300), (812, 1316), (664, 1314), (660, 1300), (657, 1236)]
    gold = [(655, 1222), (664, 1204), (688, 1190), (712, 1184), (735, 1174), (760, 1168), (790, 1176), (815, 1186), (838, 1206), (840, 1222)]
    lid = [(700, 1122), (706, 1117), (742, 1115), (746, 1106), (764, 1104), (774, 1112), (826, 1111), (838, 1122), (848, 1150), (846, 1190), (838, 1212), (826, 1212), (712, 1190)]
    m = np.maximum.reduce([shape(body, 0), shape(gold, 0), shape(lid, 0)]); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((3, 3))); c, a = matte(s, m, 7)
    save(D + 'chest_open.png', c[1095:1325, 645:855], a[1095:1325, 645:855])
    # closed: the front's own planks and straps, rolled into a barrel lid
    L = s.copy(); al = np.zeros((H, W)); hgt = 60.; v = (1222 - YY) / hgt; vi = np.clip(v, 0, 1)
    lean = 24 * vi ** 1.6; narrow = 1 - .07 * vi ** 2; u = 656 + (XX - 656 - lean) / narrow; ang = np.arcsin(vi)
    sy = 1300 - 62 * (ang / (np.pi / 2)); tex = cv2.remap(s.astype(np.float32), u.astype(np.float32), sy.astype(np.float32), cv2.INTER_CUBIC).astype(float)
    # the gem plate covers the middle strap, borrow the strap beside it
    side = cv2.remap(s.astype(np.float32), (u + 43.5).astype(np.float32), sy.astype(np.float32), cv2.INTER_CUBIC).astype(float); tex = np.where(((u > 700) & (u < 750))[..., None], side, tex)
    light = .62 + .75 * np.exp(-((vi - .62) / .24) ** 2) - .25 * np.clip((vi - .86) / .14, 0, 1); tex = tex * light[..., None]
    front = ((u >= 655) & (u <= 813) & (v >= 0) & (v <= 1)).astype(float)
    # its round end, in shade
    vv = np.linspace(0, 1, 12); end = shape([(811 + 24 * q ** 1.6 - 11 * q * q, 1222 - hgt * q) for q in vv] + [(836, 1165), (843, 1174), (847, 1188), (845, 1205), (841, 1221)], .6)
    e = np.roll(np.roll(s, -52, 0), 6, 1) * .7; L = over(L, e, end); L = over(L, tex, cv2.GaussianBlur(front, (0, 0), .6)); al = np.maximum(front, end)
    # gold rim along the lid's lower edge and its end
    rim = np.roll(s, -14, 0); rim = np.where(((XX > 698) & (XX < 754))[..., None], np.roll(rim, -58, 1), rim); L = over(L, rim * 1.02, box(655, 1206, 841, 1222, .8) * np.maximum(front, end))
    edge = np.clip(1 - np.abs(v - .97) * hgt / 2.2, 0, 1) * front; L = over(L, np.array([70, 170, 235.]), edge * .55)
    # the lock hangs over both halves
    lock = shape([(702, 1220), (750, 1220), (750, 1246), (726, 1268), (702, 1246)], .6); L = over(L, s, lock); L = over(L, np.roll(s, 0, 0), shape(body, .6) * (YY > 1221))
    m = np.maximum(al, shape(body, .7) * (YY > 1219)); m = cv2.GaussianBlur(m, (0, 0), .6); c2, a2 = matte(s, shape(body, 0), 7)
    L = np.where((YY > 1224)[..., None], c2, L); A = np.where(YY > 1224, a2, m); save(D + 'chest_shut.png', L[1095:1325, 645:855], A[1095:1325, 645:855])


if __name__ == '__main__':
    im = opening(machine(hall())); a = np.clip(cv2.GaussianBlur(cv2.dilate(shape(OUTER, 0), np.ones((9, 9))), (0, 0), 3), 0, 1) * np.clip((1512 - YY) / 12, 0, 1)
    save(D + 'hall.png', im[170:1515], a[170:1515]); press(); gear(); stone(); door(); key(); chest(); preview([(im, a)], 170, 1400, gamma=.7)
