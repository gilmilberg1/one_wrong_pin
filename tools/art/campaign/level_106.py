"""Board 106, The Last Wagon. No painting shows it, so it is put together from
painted stone, wood and iron: the towers of the mixing vault on top, the giant's
hall below, a cart made of the treasure chest's boards, a rail and a seesaw."""
from gallery import *
D = 'art/level_106/'
UP = 141                   # the giant's hall moves down by this much
FLOOR = 1240               # height of the ledge and of the level bridge
PIVOT = (465, 1289)
RAIL = [(150, 905), (200, 905), (250, 905), (300, 905), (335, 907), (375, 928), (412, 968), (450, 1020), (488, 1075), (525, 1124), (560, 1163), (594, 1190)]


def upper():
    """Two arched chambers without liquids and rods. The right one is moved outwards."""
    s = ref(16); L = Layer(); im = s.copy(); up = np.roll(s, 96, 0)
    ax = 470.
    # left column behind the ring's collar, corbel under the rod
    im = mix(im, np.roll(s, 100, 0), box(84, 434, 160, 503, 3)); im = mix(im, np.roll(s, -80, 0) * 0 + np.roll(s, 50, 0), box(414, 448, 452, 488, 2))
    room = shape([(160, 492), (160, 340), (166, 320), (184, 292), (214, 266), (250, 252), (290, 247), (330, 252), (366, 266), (396, 292), (412, 318), (418, 340), (418, 492)], .8)
    dark = np.roll(back_wall(5), -420, 0); top = np.clip((YY - 240) / 260, 0, 1)[..., None]; im = mix(im, dark * (1.05 - .3 * top), room)
    shade = np.clip(1 - (YY - 246) / 40, 0, 1) * room; im = im * (1 - .5 * shade[..., None])
    # the water had tinted the inner faces of the columns
    tint = box(146, 336, 162, 494, 2) + box(412, 336, 430, 490, 2); v = im @ np.array([.11, .59, .30]); im = mix(im, v[..., None] * np.array([.86, .78, .74]) * .8, tint * np.clip((im[..., 0] / np.maximum(im[..., 2], 1) - 1.1) * 3, 0, 1))
    # everything below the corbels goes, with the chute's opening between them
    body = shape([(80, 212), (92, 200), (124, 192), (160, 190), (166, 184), (222, 184), (232, 199), (400, 200), (404, 192), (436, 190), (438, 176), (470, 176), (470, 520), (452, 524), (366, 522), (366, 492), (238, 492), (238, 520), (110, 524), (104, 500), (98, 480), (96, 340), (88, 332), (87, 280), (80, 270)], .7)
    hole = box(239, 486, 365.5, 530, .8); im = mix(im, dark * .62, hole); body = np.maximum(body, hole)
    half = lambda k, dx: place(im, body * (XX <= 470), [[k, 0, dx], [0, 1, 0]])
    g, a = half(1, 0); L.put(g, a); g, a = half(-1, 2 * ax); L.put(g, a)
    return L


def body():
    """Walls, ledges and pillars from the giant's hall, moved down under the towers."""
    import level_15
    c = level_15.clean(); a = np.clip(cv2.GaussianBlur(cv2.dilate(shape(level_15.OUTER, 0), np.ones((9, 9))), (0, 0), 3), 0, 1)
    # the slanted beams and the black hopper make room for plain wall
    wall = c.copy(); mid = c[640:860, 300:630]; mid = np.vstack([mid[::-1], mid]); mid = np.hstack([mid[:, ::-1], mid, mid[:, ::-1]]); wall[380:820, 0:941] = mid[:, 24:965]
    c = mix(c, wall * np.clip(.72 + (YY - 380) / 900, .7, 1)[..., None], box(161, 360, 751, 640, 1) * np.clip((640 - YY) / 60, 0, 1) * (1 - box(161, 556, 236, 700, 8)) * (1 - box(686, 556, 751, 700, 8)))
    c = mix(c, wall * .86, shape([(161, 380), (300, 380), (300, 600), (236, 600), (180, 520), (161, 520)], 6)); c = mix(c, wall * .86, shape([(751, 380), (612, 380), (612, 600), (680, 600), (732, 520), (751, 520)], 6))
    # the glowing mushrooms belong to the cave, not to the ledge
    c[1326:1382, 40:66] = c[1326:1382, 66:92][:, ::-1]
    return np.roll(c, UP, 0), np.roll(a, UP, 0) * (YY > 516)


def lower(c):
    """Cut the pit wider: a shorter ledge on the left, a stub on the right, a pillar between."""
    top = 1234; o = c.copy(); X = XX[0]
    def cols(src):
        return c[:, np.clip(np.round(src), 0, W - 1).astype(int)]
    left, right = cols(X + 47), cols(X - 145); m = box(-9, top, 311, 1700, 0); far = box(700, top, W + 9, 1700, 0)
    middle = cols(np.interp(X, [308, 705], [355, 560])); o = mix(o, middle, box(305, 1200, 708, 1700, 5) * np.clip((YY - 1200) / 40, 0, 1)); o = mix(o, left, m * 1.); o = mix(o, right, far * 1.)
    # wall behind the removed ledge tops
    back = np.roll(c, 60, 0); o = mix(o, back * .9, box(216, 1190, 800, 1262, 3) * np.clip((1262 - YY) / 60, 0, 1))
    o[:, :67] = np.where((YY[:, :67] < 1262)[..., None] & (XX[:, :67] < 67)[..., None], c[:, :67], o[:, :67]); o[:, 858:] = np.where((YY[:, 858:] < 1262)[..., None], c[:, 858:], o[:, 858:])
    # the pillar: the edge of the right ledge and its mirror image
    px = PIVOT[0]; P1 = cols(X - (px - 70) + 655); P2 = cols((px + 70) - X + 655); P2 = np.where((YY > FLOOR + 44)[..., None], np.roll(P2, -58, 0), P2); P2[1454:] = P2[1396:1454].repeat(4, 0)[:P2.shape[0] - 1454] if False else P2[1454:]; lum = 1 - .22 * np.clip((X - px) / 70, 0, 1)
    pil = np.where((X < px)[None, :, None], P1, P2) * lum[None, :, None]; sh = cv2.GaussianBlur(box(px - 70, FLOOR + 6, px + 70, 1700), (0, 0), 14); o = o * (1 - .55 * sh[..., None]); return mix(o, pil, box(px - 70, FLOOR - 4, px + 70, 1700, .8))


def shelf():
    """The stone shelf that carries the head of the rail, cut from the vault's channels."""
    s = ref(16); strip = s[611:634, 164:262]; c, a, _ = ribbon([(60, 934), (338, 934)], strip, 28); end = place(s, box(262, 611, 290, 637, .6), shift(338 - 262, 921 - 611.5, 1, 1.06))
    L = Layer(); L.put(c, a); return L


def hall():
    c, a = body(); L = Layer(); L.put(lower(c), a); T = upper()
    # shade under the towers
    sh = np.clip(1 - (YY - 522) / 70, 0, 1) * (YY > 515) * box(150, 500, 790, 640, 4); L.c *= (1 - .6 * sh)[..., None]; L.put(T.rgb(), T.a)
    # a slab closes the step between tower and hall
    s = ref(16); slab, sa, _ = ribbon([(84, 517), (236, 517)], s[611:634, 164:262], 27)
    for k, dx in ((1, 0), (-1, 940)): g, ga = place(slab, sa, [[k, 0, dx], [0, 1, 0]]); L.put(g, ga)
    S = shelf(); d = np.roll(cv2.GaussianBlur(S.a, (0, 0), 9), 16, 0) * box(67, 900, 400, 1040); L.c *= (1 - .55 * d)[..., None]; L.put(S.rgb(), S.a)
    return L


def on(points):
    """Direction of the track at some distances along it, for the sleepers."""
    p = curve(points, 600); s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; return p, s


def rail():
    """Iron on sleepers on a timber, hung from the vault with chains."""
    p, s = on(RAIL); d = np.gradient(p, axis=0); d /= np.hypot(d[:, 0], d[:, 1])[:, None]; n = np.stack([-d[:, 1], d[:, 0]], 1); L = Layer()
    for x in (400, 536):
        y1 = np.interp(x, p[:, 0], p[:, 1]) + 16; ch = chain(int(y1 - 520)); y0 = 520; c = np.zeros((H, W, 3)); a = np.zeros((H, W)); w = ch.shape[1]; c[y0:y0 + ch.shape[0], x - w // 2:x - w // 2 + w] = ch[..., :3]; a[y0:y0 + ch.shape[0], x - w // 2:x - w // 2 + w] = ch[..., 3] / 255
        L.put(c * np.clip(.62 + (YY - 520) / 700, .5, 1)[..., None], a)
    t, a, _ = ribbon(p + n * 26, grain(500, 32), 17); seam = cv2.GaussianBlur(cv2.dilate(a, np.ones((3, 3))), (0, 0), .8); L.put(t * 0 + 8, seam * .8); L.put(t * .85, a)
    block = ref(15)[1165:1183, 468:504]
    for q in np.arange(16, s[-1] - 8, 33):
        i = np.searchsorted(s, q); x, y = p[i] + n[i] * 12.5; ang = np.arctan2(d[i, 1], d[i, 0]); k = .72; co, si = np.cos(ang) * k, np.sin(ang) * k; f = np.zeros((H, W, 3)); f[1165:1183, 468:504] = block
        M = [[co, -si, x - co * 486 + si * 1174], [si, co, y - si * 486 - co * 1174]]; g, ga = place(f, box(469, 1165, 503, 1182, 1), M); L.put(g * 0 + 6, np.clip(cv2.GaussianBlur(ga, (0, 0), 1.2) * 1.2, 0, 1) * .8); L.put(g * 1.0, ga)
    r, a, _ = ribbon(p + n * 3.2, iron(), 9.5); L.put(r * 0 + 8, cv2.GaussianBlur(cv2.dilate(a, np.ones((3, 3))), (0, 0), .7) * .8); shine = np.clip(1 - np.abs(cv2.distanceTransform((a > .5).astype(np.uint8), cv2.DIST_L2, 3) - 2.2) / 2, 0, 1); L.put(r * 1.25 + 46 * shine[..., None], a)
    # a small buffer post at the head
    return L


def cart():
    """The treasure chest's boards and straps as an iron-bound cart, wider on top."""
    s = ref(12); im = s.copy(); sh = lambda d: np.roll(s, d, 1)
    im = mix(im, sh(52), box(614, 1223, 656, 1270, 1.5)); im = mix(im, np.roll(sh(60), 1, 0), box(606, 1198, 662, 1224, 2)); im = mix(im, np.roll(s, -46, 0), box(604, 1223, 616, 1246, 1)); im = mix(im, np.roll(s, -24, 0), box(604, 1244, 616, 1270, 1)); im = mix(im, np.roll(s, -46, 0), box(654, 1223, 667, 1246, 1)); im = mix(im, np.roll(s, -24, 0), box(654, 1244, 667, 1270, 1))
    im = mix(im, sh(106), box(668, 1223, 706.5, 1252, 1.2)); im = mix(im, np.roll(sh(112), 2, 0), box(672, 1196, 722, 1224, 2)); im = mix(im, np.roll(s, -40, 0), box(705, 1222, 728, 1252, 1.5))
    pts = [(544, 1201), (724, 1204), (788, 1201), (789, 1221), (781, 1223), (779, 1290), (726, 1296), (549, 1291), (547, 1222), (543, 1220)]; a = shape(pts, .7)
    # the lower band repeats the rim
    low = np.roll(im, 77, 0); im = mix(im, low * .86, box(540, 1279, 792, 1300, 1.2))
    r, g, b = im[..., 2], im[..., 1], im[..., 0]; gold = np.clip((.385 - cv2.GaussianBlur(b, (0, 0), 1.5) / np.maximum(cv2.GaussianBlur(r, (0, 0), 1.5), 1)) / .08, 0, 1) * np.clip((r - 40) / 30, 0, 1); gold = np.maximum(gold, np.clip((im.min(2) - 105) / 30, 0, 1)); gold = np.maximum(gold, box(540, 1196, 792, 1222.5, 1)); gold = np.maximum(gold, box(540, 1279, 792, 1302, 1)); lum = im @ np.array([.11, .59, .30])
    metal = np.clip(lum, 0, 255)[..., None] * np.array([1.0, .93, .90]) * .78 + 8; rust = metal * np.array([.62, .82, 1.12]); q = np.clip(.5 + .5 * fbm(H, W, 9, 4), 0, 1)[..., None] * .55; metal = metal * (1 - q) + rust * q; im = mix(im * 1.12, metal, gold)
    # wider on top, a little taller
    src = np.float32([[543, 1200], [789, 1200], [779, 1298], [549, 1298]]); dst = np.float32([[8, 6], [272, 6], [240, 134], [44, 134]]); M = cv2.getPerspectiveTransform(src, dst); w, h = 280, 140
    pre = np.dstack([im * a[..., None], a]).astype(np.float32); o = cv2.warpPerspective(pre, M, (w, h), flags=cv2.INTER_CUBIC).astype(float); al = np.clip(o[..., 3], 0, 1); save(D + 'cart.png', np.clip(o[..., :3] / np.maximum(al, 1e-3)[..., None], 0, 255), al)
    # dark inside, seen over the rim behind the load
    # wheel: the press's iron bent to a ring, with five spokes
    n = 128; Y, X = np.mgrid[0:n, 0:n] - (n - 1) / 2.; R = np.hypot(X, Y); th = np.arctan2(Y, X); pl = iron(); f = lambda v: v.astype(np.float32)
    ring = cv2.remap(pl.astype(np.float32), f((th + np.pi) / (2 * np.pi) * (pl.shape[1] - 1)), f((61 - R) / 20 * 36), cv2.INTER_LINEAR).astype(float); c = np.zeros((n, n, 3)) + 22; al = np.clip(61.5 - R, 0, 1); m = np.clip(R - 41, 0, 1); c = mix(c, ring * 1.35, m)
    for k in range(5):
        t = th - k * 2 * np.pi / 5 - .3; along, off = R * np.cos(t), R * np.sin(t); sp = np.clip(7.5 - np.abs(off), 0, 1) * (along > 0) * (R < 43); tone = 92 - off * 5; c = mix(c, np.dstack([tone * 1.02, tone * .96, tone * .95]), sp)
    hub = np.clip(18 - R, 0, 1); c = mix(c, np.dstack([1.0 * (120 - Y * 3 - X), .95 * (118 - Y * 3 - X), .93 * (116 - Y * 3 - X)]), hub); c = mix(c, c * 0 + 26, np.clip(6 - R, 0, 1)); c = c * (1 - .5 * np.clip(1 - np.abs(R - 41) / 2, 0, 1) - .4 * np.clip(1 - np.abs(R - 18) / 2, 0, 1))[..., None]
    c = c * (1.12 - Y / 220.)[..., None]; save(D + 'wheel.png', c, al)


def ore():
    """Three rough stones with gold in them, side by side."""
    o = np.zeros((96, 288, 4))
    for k, (cx, cy) in enumerate(((305.5, 442.), (461.5, 441.), (616., 442.))):
        b = load(f'art/level_15/boulder_{k + 1}.png'); r = np.random.default_rng(20 + k); n = 96; Y, X = np.mgrid[0:n, 0:n] - 47.5; th = np.arctan2(Y, X); R = np.hypot(X, Y); ph = r.uniform(0, 6.28, 5); am = r.uniform(.01, .045, 5)
        lim = 40 * (1 + sum(am[i] * np.cos((i + 2) * th + ph[i]) for i in range(5))); z = R / lim * 71; g = cv2.remap(b[..., :3].astype(np.float32), (80 + np.cos(th + k) * z).astype(np.float32), (80 + np.sin(th + k) * z).astype(np.float32), cv2.INTER_AREA).astype(float)
        a = np.clip(lim - R + .5, 0, 1); face = np.clip(.62 + .5 * (-(Y / lim) * .8 - (X / lim) * .3), .25, 1.3); v = g @ np.array([.11, .59, .30]); vein = np.clip((fbm(n, n, 11, 60 + k, 1) > .95) * 1. + (np.abs(fbm(n, n, 16, 40 + k, 2)) < .07) * 1., 0, 1); vein = cv2.GaussianBlur(vein, (0, 0), .8)
        rock = (g * .75 + v[..., None] * .35) * face[..., None] * 1.25; heap = ref(12)[1158:1190, 636:676]; heap = np.vstack([heap, heap[::-1], heap]); heap = np.hstack([heap, heap[:, ::-1], heap])[:96, :96]; gold = heap * np.clip(face[..., None] * 1.05, .4, 1.15); edge = np.clip(cv2.GaussianBlur(vein, (0, 0), 1.6) - vein, 0, 1); rock = rock * (1 - .8 * edge[..., None]); c = mix(rock, gold, vein); c = c * (.45 + .55 * np.clip((lim - R) / 6, 0, 1))[..., None]; o[:, k * 96:(k + 1) * 96] = np.dstack([c, a * 255])
    save(D + 'ore.png', o[..., :3], o[..., 3] / 255)


def beam():
    """The seesaw: the giant's planks on a riveted girder with an iron plate at the far end."""
    pl = load('art/level_15/planks.png'); w = 592; h = 84; c = np.zeros((h, w, 3)); a = np.zeros((h, w)); big = cv2.resize(pl, (584, 58), interpolation=cv2.INTER_CUBIC)
    g = iron(); s = np.hstack([g, g[:, ::-1]])[:, :580]; s = cv2.resize(s, (580, 21), interpolation=cv2.INTER_AREA); c[52:73, 6:586] = s * 1.15; a[52:73, 6:586] = 1; c[73:75, 6:586] = 14; a[73:75, 6:586] = .8
    al = np.clip(big[..., 3:] / 255., 0, 1) * shape([(51, 1), (529, 1), (574, 37), (574, 57), (7, 57), (7, 37)], .6, (58, 584))[..., None]; c[2:60, 4:588] = c[2:60, 4:588] * (1 - al) + big[..., :3] * al; a[2:60, 4:588] = np.maximum(a[2:60, 4:588], al[..., 0]); c[58:63] *= .55
    # plate for the cart: top and front, riveted
    x0, x1 = 394, 528; q = np.float32([[0, 0], [150, 0], [150, 36], [0, 36]]); to = np.float32([[x0 - 1, 5], [x1 - 16, 5], [x1 + 3, 38], [x0 + 2, 38]]); m = cv2.warpPerspective(g[:, 60:210].astype(np.float32), cv2.getPerspectiveTransform(q, to), (w, h), flags=cv2.INTER_CUBIC).astype(float); am = shape([tuple(p) for p in to], .7, (h, w)); c = mix(c, m * 1.3, am); a = np.maximum(a, am)
    f = cv2.resize(g[:, 200:350], (x1 - x0 + 1, 18), interpolation=cv2.INTER_AREA); c[38:56, x0 + 2:x1 + 3] = f * .95; a[38:56, x0 + 2:x1 + 3] = 1; c[37:39, x0 + 2:x1 + 3] = 150
    # hub
    Y, X = np.mgrid[0:h, 0:w]; R = np.hypot(X - 256, Y - 56); d = np.clip(27 - R, 0, 1); t = np.arctan2(Y - 56, X - 256); disc = cv2.remap(g.astype(np.float32), ((t + np.pi) / (2 * np.pi) * 215).astype(np.float32), ((26 - R) / 14 * 36).astype(np.float32), cv2.INTER_LINEAR).astype(float) * 1.35
    in_ = np.clip(13 - R, 0, 1); boss = np.array([40, 150, 225.]) * np.clip(1.05 - (Y - 48) / 26. - (X - 256) / 60., .3, 1.4)[..., None]; disc = mix(disc, boss, in_); disc *= (1 - .6 * np.clip(1 - np.abs(R - 13) / 1.6, 0, 1))[..., None]; sh = np.clip(30 - R, 0, 1) * .7; c = mix(c, c * 0 + 8, sh * (1 - d)); a = np.maximum(a, sh); c = mix(c, disc, d); a = np.maximum(a, d)
    save(D + 'beam.png', c, a)


def deep():
    """A length of chain for the hanging stone."""
    ch = chain(int(2 * 13 * 1.22 * 12)); save('art/shared/chain.png', ch[..., :3], ch[..., 3] / 255)
    # the little latch in front of the wheel
    g = iron(); q = np.rot90(g[:, 20:98], 1); q = cv2.resize(q, (18, 40), interpolation=cv2.INTER_AREA) * 1.25; a = shape([(1, 5), (5, 1), (13, 1), (17, 5), (17, 36), (13, 39), (5, 39), (1, 36)], .5, (40, 18)); save(D + 'latch.png', q, a)


if __name__ == '__main__':
    L = hall(); a = L.a * np.clip((1512 - YY) / 12, 0, 1); save(D + 'hall.png', L.rgb()[170:1515], a[170:1515]); R = rail(); r = (slice(516, 1236), slice(144, 636)); save(D + 'rail.png', R.rgb()[r], R.a[r]); cart(); ore(); beam(); deep()
    preview([(L.rgb(), a), (R.rgb(), R.a)], 170, 1515, vista=False, gamma=.65)
