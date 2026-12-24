"""Board 120, The Last Crossing. The finale: a press over the start, the beast's
pen, a solid rib, the furnace over a gap, and a winch that ends in the dawn."""
from mason import *
D = 'art/level_120/'
ROAD, TOP = 1200, 470
PEN = (276, 442, 1066, 62)


def dawn(h, cx, y0, w, hh):
    """An arch with the morning behind it."""
    r = w / 2.; p = np.vstack([[(cx - r, y0 + hh)], arch_path(cx - r, cx + r, y0 + r * .9, r * .9, 40), [(cx + r, y0 + hh)]]); m = shape([tuple(q) for q in p], .8); t = np.clip((YY - y0) / hh, 0, 1); sky = np.stack([np.interp(t, [0, .35, .7, 1], v) for v in ([150, 120, 96, 80], [96, 130, 190, 214], [120, 206, 248, 255])], 2); sun = np.exp(-np.hypot((XX - cx) / 46., (YY - y0 - hh * .80) / 34.) ** 2); sky = sky + sun[..., None] * np.array([110, 60, 20.]); cl = np.clip(fbm(H, W, 22, 31, 4) * 1.2 + np.sin(YY / 9.) * .5 - .3, 0, 1) * (1 - t) ; sky = sky * (1 - .30 * cl[..., None]) + cl[..., None] * np.array([70, 80, 110.]) * .6
    for k, (yb, amp, col) in enumerate(((.80, 12, (92, 86, 128)), (.90, 16, (52, 48, 74)))): e = y0 + hh * yb - amp * np.sin(np.arange(W) / (23. - 6 * k) + k * 2) - amp * .5 * np.sin(np.arange(W) / 9.); sky = mix(sky, np.array(col, float) * np.ones((H, W, 3)), np.clip(YY - e[None], 0, 1))
    h.L.put(np.clip(sky, 0, 255), m); o = np.vstack([[(cx - r - 6, y0 + hh)], arch_path(cx - r - 6, cx + r + 6, y0 + r * .9, r * .9 + 6, 60), [(cx + r + 6, y0 + hh)]]); h.trim(o, 15, .8)
    h.glow += (np.exp(-(((XX - cx) / 130.) ** 2 + ((YY - y0 - hh * .7) / 130.) ** 2)) * .34)[..., None] * np.array([40, 110, 190.])


def hall():
    h = Hall(2); h.body(OUTLINE)
    m = union(arched(56, 240, 690, 40, ROAD), [(230, 1040), (300, 1040), (300, ROAD), (230, ROAD)], arched(272, 446, 344, 92, ROAD), [(430, 1050), (530, 1050), (530, ROAD), (430, ROAD)], [(512, 640), (662, 640), (662, ROAD), (512, ROAD)], [(650, 1040), (710, 1040), (710, ROAD), (650, ROAD)], arched(696, 866, 344, 96, ROAD))
    h.wall(m, 1.1, 12, warm=[(150, 1130, 120, 110, .85), (359, 900, 110, 160, .5), (359, 420, 100, 110, .4), (587, 960, 100, 150, .55), (780, 1100, 100, 120, .75), (780, 820, 90, 130, .4), (150, 780, 90, 90, .3)])
    # vaults below the road, the gap and the mouth under the winch
    h.wall(arched(70, 210, 1276, 34, 1326), .8, 8, warm=[(140, 1300, 80, 40, .6)]); h.hood(70, 210, 1276, 34, 16); h.wall(arched(270, 440, 1276, 34, 1326), .8, 8, warm=[(355, 1300, 90, 40, .5)]); h.hood(270, 440, 1276, 34, 16)
    h.wall([(520, ROAD), (640, ROAD), (640, 1326), (520, 1326)], .7, 10); h.wall([(706, ROAD), (856, ROAD), (856, 1326), (706, 1326)], .7, 10, warm=[(780, 1290, 70, 60, .4)])
    # the beast's pen
    x0, x1, sp, rs = PEN; h.wall(arched(x0, x1, sp, rs, ROAD), .95, 21, warm=[(359, 1130, 100, 100, 1.)]); h.hood(x0, x1, sp, rs, 20)
    # frames, left to right
    h.hood(56, 240, 690, 40, 24); h.post(44, 690, ROAD, True, .7, 24); h.trim(np.array([(255., 340), (255, 1034)][::-1]), 28); h.cap(255, 340, .85); h.hood(272, 446, 344, 92, 28)
    h.mass([(456, 330), (498, 330), (498, 1046), (456, 1046)], 1.05); h.trim(np.array([(461., 340), (461, 1050)]), 22, .95); h.trim(np.array([(500., 1050), (500, 340)]), 22, .95); h.cap(461, 340, .7, True); h.cap(500, 340, .7)
    h.wall(arched(512, 662, 340, 76, 440), .95, 5, tone=(1.5, 1.1, .8)); h.wall([(512, 480), (662, 480), (662, 612), (512, 612)], .8, 5, tone=(.8, .9, 1.4)); h.hood(512, 662, 340, 76, 24); h.trim(np.array([(674., 340), (674, 1036)]), 22); h.cap(674, 340, .7, True)
    for y in (463, 636): h.trim(np.array([(556., y), (512, y)]), 20, .95); h.trim(np.array([(662., y), (618, y)]), 20, .95)
    h.hood(696, 866, 344, 96, 28); h.post(692, 344, 1036, True, 0, 18); h.post(881, 344, ROAD, False, .85, 28)
    dawn(h, 781, 292, 118, 160); h.slab(700, 862, TOP - 6, 20)
    h.base(); h.slab(24, 526, ROAD, 40, ends=False); h.slab(634, 712, ROAD, 40, ends=False); h.slab(850, 914, ROAD, 40, ends=False)
    for x, l in ((512, 0), (648, 1), (698, 0), (864, 1)): h.trim(np.array([(x, 1322), (x, ROAD + 42)] if not l else [(x, ROAD + 42), (x, 1322)], float), 16, .9)
    h.keystone(359, 220, .8); h.keystone(587, 236, .62); h.keystone(781, 216, .8); h.moss(1, 74, 330, .9); h.moss(0, 120, 470, .9); h.moss(2, 200, 560, 1.); h.moss(1, 868, 640, .9, True); h.moss(4, 120, 640, .9); h.moss(0, 90, 1242, .8); h.moss(3, 480, 1246, .9); h.shrooms(0, 240, 1328, .45); h.shrooms(2, 480, 1328, .55)
    h.window(150, 384, 92, 150); h.lantern(92, 1020, .46, 130); h.lantern(302, 930, .5, 140); h.lantern(587, 850, .56, 150); h.lantern(830, 1040, .46, 130); h.lantern(728, 860, .46, 120, .28); h.lantern(476, 1070, .4, 100, .28)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); m = shape([tuple(p) for p in arched(*PEN, ROAD - 2)], .8); x0, x1, sp, rs = PEN; s = (slice(sp - rs - 4, ROAD + 2), slice(x0 - 6, x1 + 7)); save(D + 'pen.png', c[s], a[s]); look([(c, a)], '/tmp/w/120.png'); hall_png(D, c, a * (1 - m))
