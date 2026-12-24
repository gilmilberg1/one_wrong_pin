"""Level 1, First Light: one low arch on the paved gallery."""
from gallery import *

A = [(104, 362), (104, 300), (98, 292), (98, 246), (110, 222), (128, 202), (150, 199), (154, 179), (222, 178), (238, 190), (232, 201), (300, 203), (340, 209), (380, 202), (417, 199), (418, 176), (495, 176), (496, 199), (534, 202), (570, 208), (600, 203), (690, 202), (702, 199), (706, 182), (716, 178), (786, 179), (789, 199), (800, 202), (815, 210), (818, 290), (802, 300), (802, 362)]


def build():
    L = Layer(); im = ref(12)
    # upper arch: the bronze band with its lit underside, bricks and keystone
    outer = shape(A, .5); C, a = matte(im, outer)
    band = [(x, y) for x, y in [(192, 372), (206, 344), (228, 316), (258, 290), (296, 270), (340, 256), (400, 247), (424, 245), (436, 266), (478, 266), (490, 246), (520, 247), (560, 254), (604, 266), (646, 284), (682, 308), (706, 332), (722, 352), (732, 372)]]
    inside = shape(band + [(732, 420), (192, 420)], .7); a = a * (1 - inside)
    sx, sy = 1.225, 1.42; M = shift(465 - 457 * sx, 978 - 366 * sy, sx, sy)
    g, ga = place(C, a, M); L.put(g, ga)
    ground(L)
    wall = back_wall(); room = shape([(100, 978), (140, 890), (210, 815), (300, 762), (400, 742), (530, 742), (640, 762), (730, 815), (800, 890), (840, 978), (840, 1320), (90, 1320)], 1.)
    f = np.clip(1.25 - .55 * np.hypot((XX - 470) / 420, (YY - 1120) / 330), .25, 1.1)[..., None]; wall = wall * f
    # moonlight that comes in under the arch
    return L, wall, room * np.clip((1322 - YY) / 8, 0, 1)


if __name__ == '__main__':
    L, w, r = build()
    save('art/level_101/masonry.png', L.rgb()[690:1441], L.a[690:1441]); save('art/level_101/wall.png', w[690:1330, 60:880], r[690:1330, 60:880])
    preview([(w, r), (L.rgb(), L.a)], 600, 1460)
