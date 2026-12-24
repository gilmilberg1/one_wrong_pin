"""Board 115, The Bell and the Beast. One road past two dangers. On the left the
bell and the barred pen, on the right the rock over the giant. A column between
them tells that the two jobs have nothing to do with each other."""
from mason import *
D = 'art/level_115/'
ROAD = 1150
PEN = (232, 430, 1010, 82)


def hall():
    h = Hall(3); h.body(OUTLINE)
    m = union(arched(222, 446, 344, 108, 760), [(222, 700), (446, 700), (446, ROAD), (222, ROAD)], arched(500, 850, 740, 116, ROAD), arched(546, 706, 330, 88, 570), [(546, 560), (706, 560), (706, 690), (546, 690)], arched(62, 190, 978, 56, ROAD), [(180, 980), (240, 980), (240, ROAD), (180, ROAD)], [(430, 1000), (520, 1000), (520, ROAD), (430, ROAD)])
    h.wall(m, 1.1, 12, warm=[(120, 1060, 110, 120, .85), (334, 840, 130, 160, .6), (334, 400, 120, 130, .45), (600, 860, 120, 140, .45), (790, 1000, 120, 180, .85), (626, 440, 90, 120, .5)])
    # the vaults below the road, one of them the pit
    for x0, x1, k in ((70, 196, .5), (244, 420, .55), (704, 846, .6)): h.wall(arched(x0, x1, 1250, 42, 1326), .75, 8, warm=[((x0 + x1) / 2, 1290, 70, 50, k)]); h.hood(x0, x1, 1250, 42, 18)
    h.wall([(458, ROAD), (536, ROAD), (536, 1326), (458, 1326)], .5, 10)
    # the pen and the giant's alcove
    x0, x1, sp, rs = PEN; h.wall(arched(x0, x1, sp, rs, ROAD), .95, 21, warm=[(331, 1080, 120, 110, 1.0)]); h.hood(x0, x1, sp, rs, 24); h.post(x0 - 13, sp, ROAD, True, .7, 24); h.post(x1 + 13, sp, ROAD, False, .7, 24)
    h.wall(arched(558, 694, 1020, 62, ROAD), .45, 6); h.hood(558, 694, 1020, 62, 20); h.post(547, 1020, ROAD, True, .6, 20); h.post(705, 1020, ROAD, False, .6, 20)
    # frames of the rooms
    h.hood(222, 446, 344, 108, 30); h.post(207, 344, 992, True, .9, 34); h.post(461, 344, 1002, False, .9, 30); h.hood(546, 706, 330, 88, 26); h.post(533, 330, 560, True, .8, 26); h.post(719, 330, 560, False, .8, 26)
    h.hood(500, 850, 740, 116, 28); h.post(486, 740, 1002, True, .8, 24); h.post(865, 740, ROAD, False, .9, 28); h.hood(62, 190, 978, 56, 24); h.post(49, 978, ROAD, True, .8, 24)
    h.window(786, 330, 78, 150); h.window(122, 420, 92, 170)
    h.base(); h.slab(34, 460, ROAD, 44, ends=False); h.slab(536, 892, ROAD, 44, ends=False); h.trim(np.array([(450., 1322), (450, 1196)]), 18, .9); h.trim(np.array([(544., 1196), (544, 1322)]), 18, .9)
    h.keystone(334, 222, .84); h.moss(0, 82, 900, .85); h.moss(1, 74, 330, .9); h.moss(1, 850, 660, .9, True); h.moss(2, 150, 720, 1.1); h.moss(3, 740, 610, 1.); h.moss(4, 270, 1196, .9); h.moss(0, 800, 1194, .8); h.moss(3, 500, 262, 1.); h.shrooms(0, 116, 1328, .5); h.shrooms(2, 830, 1328, .6); h.shrooms(1, 420, 1328, .6)
    h.lantern(102, 1000, .5, 130); h.lantern(252, 740, .56, 150); h.lantern(808, 900, .62, 180); h.lantern(560, 860, .5, 130, .3)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); m = shape([tuple(p) for p in arched(*PEN, ROAD - 2)], .8); x0, x1, sp, rs = PEN; s = (slice(sp - rs - 4, ROAD + 2), slice(x0 - 6, x1 + 7)); save(D + 'pen.png', c[s], a[s]); look([(c, a)], '/tmp/w/115.png'); hall_png(D, c, a * (1 - m))
