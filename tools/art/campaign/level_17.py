"""Board 17, Two Lamps. The painting without its explorers, pins, liquids and
treasure, with the iron strips that carry the heat to the landing."""
from gallery import *
D = 'art/level_17/'
AXIS = 455.5
OUTER = [(98, 240), (104, 212), (120, 204), (142, 200), (150, 180), (166, 175), (228, 177), (238, 190), (240, 203), (300, 206), (386, 200), (398, 190), (414, 190), (416, 174), (498, 174), (500, 190), (520, 192), (524, 200), (600, 204), (690, 204), (700, 196), (706, 178), (760, 175), (792, 180), (796, 198), (814, 206), (816, 284), (832, 298), (832, 362), (858, 374), (862, 404), (862, 430), (870, 434), (868, 462), (862, 470), (864, 730), (880, 734), (880, 758), (870, 764), (870, 1044), (886, 1052), (892, 1070), (890, 1254), (906, 1266), (914, 1288), (914, 1322), (926, 1330), (926, 1384), (890, 1388), (890, 1444), (20, 1444), (16, 1388), (4, 1384), (4, 1330), (12, 1324), (14, 1290), (26, 1264), (24, 1130), (34, 1108), (30, 1060), (40, 1044), (44, 764), (32, 758), (32, 734), (42, 728), (42, 470), (40, 434), (46, 400), (50, 376), (80, 362), (82, 300), (98, 290)]
LEFT = [(103, 745), (103, 480), (110, 468), (111, 440), (117, 418), (128, 398), (146, 380), (170, 365), (200, 358), (232, 362), (256, 374), (274, 392), (283, 404), (291, 408), (297, 436), (297, 700), (290, 712), (290, 722), (297, 732), (299, 900), (268, 862), (244, 800), (244, 655), (214, 655), (214, 790), (290, 945), (330, 1020), (375, 1080), (384, 1120), (384, 1320), (313, 1320), (311, 1190), (300, 1150), (260, 1090), (200, 1025), (150, 960), (116, 895), (103, 830)]
WATER_ROOM = [(338, 628), (338, 412), (344, 380), (352, 350), (372, 312), (400, 284), (424, 274), (456, 279), (488, 274), (512, 284), (540, 312), (560, 350), (568, 380), (575, 412), (575, 628)]
LAVA_ROOM = [(338, 918), (338, 742), (345, 712), (360, 680), (390, 655), (396, 644), (516, 644), (522, 655), (552, 680), (566, 712), (575, 742), (575, 918)]
FUNNEL_IN = [(338, 916), (575, 916), (572, 950), (554, 985), (520, 1024), (500, 1050), (494, 1082), (494, 1200), (418, 1200), (418, 1082), (412, 1050), (392, 1024), (358, 985), (342, 950)]


def hall():
    s = ref(17); im = s.copy(); right = [(2 * AXIS - x, y) for x, y in LEFT]; M = mirror(s, AXIS); br = courses()
    # columns behind the collars of the pins, the cave behind their rings
    im = mix(im, ref(13), box(-9, 590, 58, 690, 3)); im = mix(im, ref(12), box(860, 590, 950, 690, 3))
    im = mix(im, np.roll(s, 88, 0), box(44, 590, 104, 676, 3)); im = mix(im, np.roll(s, 88, 0), box(808, 590, 868, 676, 3)); im = mix(im, np.roll(s, 72, 0), box(576, 610, 614, 668, 2))
    # the big ring and collar on the left: the right side shows the same stones
    im = mix(im, M, np.clip(cv2.GaussianBlur((np.hypot(XX - 257, YY - 928) < 47).astype(float), (0, 0), 4), 0, 1)); im = mix(im, M, box(286, 898, 336, 956, 3))
    # rooms of the explorers
    front = np.maximum.reduce([box(104, 436, 262, 640), box(100, 618, 300, 662), box(188, 420, 262, 520)])
    for side, room in ((1, LEFT), (-1, right)):
        f = front if side == 1 else mirror(front, AXIS); r = shape(room, 0) > 0; up = r & (YY < 760)
        if side == -1: f = np.maximum(f, box(596, 592, 690, 690))
        f = cv2.dilate(f, np.ones((9, 9))); glow = np.hypot(XX - (190 if side == 1 else 716), YY - 460) < 92
        col = spread(s, up & (f < .5) & ~glow, (90, 40, 20)); w = col * br
        im = mix(im, w, cv2.GaussianBlur(np.maximum(f, glow * 1.), (0, 0), 7) * shape(room, .8) * (YY < 700))
    # both tanks, seen empty
    back = back_wall(); tone = np.array([1.05, 1.0, .96])
    top = spread(s, (shape(WATER_ROOM, 0) > 0) & (YY < 388) & (YY > 300), (60, 30)) * br
    im = mix(im, top * np.clip(1.05 - (YY - 390) / 620, .55, 1)[..., None], shape(WATER_ROOM, .8) * np.clip((YY - 372) / 26, 0, 1))
    im = mix(im, back * tone * 1.0, np.maximum(shape(LAVA_ROOM, .8), 0)); im = mix(im, back * tone * .92, np.maximum(shape(FUNNEL_IN, .8), box(339, 905, 574, 925, 1)))
    # the opening between the tanks
    im = mix(im, back * np.clip(.85 - (YY - 626) / 90, .5, 1)[..., None], box(333, 604, 577, 653.5, 1.6) * np.clip((YY - 604) / 22, 0, 1)); im = mix(im, np.roll(s, 60, 0), box(576, 604, 600, 672, 1.5)); im = mix(im, mirror(im, AXIS), box(560, 650, 577, 664, 1)); im = mix(im, np.roll(im, -30, 0), box(604.5, 654, 622, 676, 1.5)); im = mix(im, im * 1.5 + 14, (box(338, 653, 392, 656, 1) + box(521, 653, 575, 656, 1)) * .5)
    # the rod's ends and its collar on the lava tank
    im = mix(im, np.roll(s, 60, 0), box(603, 604, 616, 672, 2)); im = mix(im, back * .92, box(337.5, 896, 350, 956, 1) + box(564, 896, 574.5, 956, 1))
    for x0, x1 in ((326, 338), (574, 586)): im = mix(im, np.roll(s, 50, 0) if x0 < 400 else np.roll(s, 50, 0), box(x0, 900, x1, 950, 1.5))
    # behind the chest: the slides' warm light fades into the dark wall
    k = box(314, 1090, 597, 1313, 1) * np.clip((YY - 1090) / 60, 0, 1); inner = np.maximum(box(388, 1080, 524, 1330, 12), box(336, 1140, 575, 1330, 30)); im = mix(im, back * np.array([.98, 1.0, 1.06]), k * np.clip(inner + np.clip((YY - 1120) / 70, 0, 1), 0, 1))
    # the funnel's walls get a proper end above the landing
    for side in (1, -1):
        x0, x1 = (384, 419) if side == 1 else (493, 528); q = np.roll(s, 57, 0) if side == 1 else np.roll(s, 57, 0)
        im = mix(im, np.roll(s, 40, 0) * .98, box(x0, 1118, x1, 1160, 3) * box(x0, 1100, x1, 1200, .8)); im = mix(im, np.roll(s, 78, 0) * .92, box(x0, 1150, x1, 1196, 1))
        im = im * (1 - .6 * (box(x0, 1196, x1, 1216, 1) * np.clip((1216 - YY) / 20, 0, 1))[..., None])
        cap = s[1300 - 0:1318, 146:240]
    fl = floor_clean(); fl = mix(fl, mirror(fl, 455), box(300, 1300, 455, 1324, 3)); im = mix(im, fl, box(313, 1309, 598, 1346, 2)); im = im * (1 - .45 * (box(314, 1300, 597, 1313, 1) * np.clip((1314 - YY) / 14, 0, 1))[..., None])
    return im


def water():
    s = ref(17); top = np.array([396 + np.argmax(s[396:450, x, 0] > 165) for x in range(338, 576)], float); top = cv2.GaussianBlur(cv2.medianBlur(top.astype(np.float32)[None], 5), (0, 0), 1.2)[0]
    a = np.clip(YY - np.interp(XX[0], np.arange(338, 576), top)[None] + .5, 0, 1) * box(337.5, 380, 575.5, 640); c = s.copy()
    # the rod shades the last rows
    c[616:640] = c[592:616][::-1]
    save(D + 'water.png', c[396:640, 334:580], a[396:640, 334:580])


def strips():
    """Riveted iron from the tank to the floor plates. The second picture tells the
    shader how far along the heat has to travel and where the iron is thickest."""
    plate = iron(); path = np.vstack([curve([(324, 948), (346, 991), (373, 1030), (395, 1060), (401, 1090)], 40), [(401, y) for y in range(1096, 1186, 6)], curve([(401, 1186), (397, 1212), (376, 1246), (357, 1280), (354, 1314)], 30)])
    c, a, s = ribbon(path, plate, 14); edge = 1 - np.clip(cv2.distanceTransform((a > .5).astype(np.uint8), cv2.DIST_L2, 5) / 7, 0, 1)
    # a thin dark seam sets the strip into the stone
    seam = cv2.GaussianBlur(cv2.dilate(a, np.ones((5, 5))), (0, 0), 1.); L = Layer(); L.put(c * 0 + np.array([12, 10, 10.]), seam * .85); L.put(c * 1.1, a)
    # floor plate in perspective
    q = np.float32([[0, 0], [150, 0], [150, 36], [0, 36]]); to = np.float32([[325, 1309], [384, 1309], [392, 1333], [316, 1333]]); M = cv2.getPerspectiveTransform(q, to)
    pc = cv2.warpPerspective(np.vstack([plate[:, 40:190]] * 1).astype(np.float32), M, (W, H), flags=cv2.INTER_CUBIC).astype(float); pa = shape([tuple(p) for p in to], .7)
    lip = shape([(316, 1333), (392, 1333), (391, 1338), (317, 1338)], .6); L.put(pc * 0 + np.array([14, 12, 12.]), cv2.GaussianBlur(cv2.dilate(np.maximum(pa, lip), np.ones((3, 3))), (0, 0), 1) * .8); L.put(pc * 1.15, pa); L.put(pc * 0 + np.array([44, 42, 44.]), lip)
    core = np.maximum(a * (1 - edge * .8), 0); d = cv2.distanceTransform((pa > .5).astype(np.uint8), cv2.DIST_L2, 5); core = np.maximum(core, pa * np.clip(d / 9, 0, 1) * (.72 + .28 * np.cos((XX - 354) / 6.2)) ); core = np.maximum(core, lip * .4)
    along = np.where(np.maximum(pa, lip) > .02, .92, s * .9); box_ = (slice(930, 1346), slice(308, 456))
    save(D + 'strip.png', L.rgb()[box_], L.a[box_]); save(D + 'strip_heat.png', np.dstack([along * 0, core, along])[box_] * 255)
    g = np.maximum(a, pa); g = cv2.GaussianBlur(g, (0, 0), 9) * 1.5 + cv2.GaussianBlur(g, (0, 0), 24) * 1.6; r = (slice(880, 1392), slice(200, 520)); g = cv2.resize(g[r], (80, 128), interpolation=cv2.INTER_AREA)
    save(D + 'strip_glow.png', np.clip(g, 0, 1)[..., None] * np.array([20, 92, 255.]))


def light():
    """Red: stone lit by the tank. Green: stone lit from the landing."""
    m = cv2.GaussianBlur(cv2.dilate(np.maximum(shape(LAVA_ROOM, 0), shape(FUNNEL_IN, 0) * (YY < 1090)), np.ones((41, 41))), (0, 0), 8)
    dx = np.maximum(np.maximum(330 - XX, XX - 581), 0); g = np.exp(-dx / 60.) * np.clip((YY - 1020) / 160, 0, 1) * np.clip((1420 - YY) / 80, 0, 1)
    save(D + 'light_map.png', cv2.resize(np.dstack([m * 0, g, m])[170:1445], (235, 319), interpolation=cv2.INTER_AREA) * 255)


def frame(im):
    """The stones in front of the liquids: shoulders of the lower tank, funnel, columns."""
    y0, y1, x0, x1 = 560, 1204, 290, 622; rooms = np.maximum.reduce([shape(WATER_ROOM, .6), shape(LAVA_ROOM, .6), shape(FUNNEL_IN, .6), box(337, 600, 576, 654, .6), box(338, 900, 575, 930, .6)])
    wall = np.maximum.reduce([box(300, 540, 338, 950, .6), box(575, 540, 613, 950, .6), box(338, 652.5, 396, 760, .5), box(516, 652.5, 575, 760, .5), box(292, 700, 340, 745, .6), box(573, 700, 620, 745, .6)])
    f = shape([(300, 944), (338, 944), (342, 950), (358, 985), (392, 1024), (412, 1050), (418, 1082), (418, 1196), (384, 1196), (384, 1086), (372, 1060), (330, 1010), (306, 966)], .6); f = np.maximum(f, mirror(f, AXIS))
    a = np.maximum(wall * (1 - rooms), f * (1 - shape(FUNNEL_IN, .6))); save(D + 'frame.png', im[y0:y1, x0:x1], a[y0:y1, x0:x1])


if __name__ == '__main__':
    im = hall()
    im = mix(im, np.roll(im, 30, 0), box(604, 655, 622, 680, 1.5))
    a = np.clip(cv2.GaussianBlur(cv2.dilate(shape(OUTER, 0), np.ones((5, 5))), (0, 0), 2.5), 0, 1) * np.clip((1444 - YY) / 12, 0, 1)
    save(D + 'hall.png', im[170:1445], a[170:1445]); water(); strips(); light(); frame(im)
    if os.environ.get('BOARD_PREVIEW'):
        L = [(im, a)]
        for f, x, y in (('level_17/water', 334, 396), ('level_102/lava', 334, 803), ('level_17/frame', 290, 560), ('level_17/strip', 308, 930)):
            q = load(f'art/{f}.png'); c = np.zeros((H, W, 3)); al = np.zeros((H, W)); c[y:y + q.shape[0], x:x + q.shape[1]] = q[..., :3]; al[y:y + q.shape[0], x:x + q.shape[1]] = q[..., 3] / 255; L.append((c, al))
        preview(L, 170, 1445, vista=False, gamma=.7)
