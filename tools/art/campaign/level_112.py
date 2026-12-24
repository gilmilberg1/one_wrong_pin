"""Board 112, Equal Weight. A great scale in one tall hall, two niches and a sand
loft above it, and the treasure on a ledge that only the lowered pan reaches."""
from mason import *
D = 'art/level_112/'


def hall():
    h = Hall(9); h.body(OUTLINE)
    m = union([(74, 700), (74, 1326), (850, 1326), (850, 640), (400, 640), (400, 700)], arched(400, 620, 380, 120, 760), [(170, 690), (170, 760), (850, 760), (850, 690)])
    h.wall(m, 1.1, 14, warm=[(500, 1010, 190, 190, .55), (120, 1070, 120, 130, .75), (800, 1000, 120, 200, .5), (510, 430, 110, 130, .5)])
    for x0, x1 in ((166, 262), (292, 388)): h.arch(x0, x1, 600, 46, 700, 22, base=1.2, seed=5, caps=True, warm=[((x0 + x1) / 2, 650, 70, 80, .8)])
    h.arch(636, 838, 566, 74, 690, 26, base=1.05, seed=8, warm=[(738, 620, 100, 80, .5)])
    h.hood(400, 620, 380, 120, 30, .9); h.post(384, 380, 560, True, .9); h.post(636, 380, 470, False, .9)
    h.post(58, 720, 1140, True, .9); h.post(866, 720, 1326, False, .9)
    h.window(252, 800, 96, 170); h.window(729, 800, 96, 170)
    # the lit dial behind the needle
    h.slab(150, 400, 728, 30, under=True); h.slab(622, 852, 718, 30)
    h.base(); h.mass([(40, 1150), (172, 1150), (172, 1326), (40, 1326)]); h.slab(40, 178, 1150, 34)
    # the spill chute at the far right
    h.wall([(790, 1240), (850, 1240), (850, 1318), (790, 1318)], .35, 6); h.trim(np.array([(776., 1322), (776, 1236), (850, 1236)]), 18, shadow=.4)
    # the broad foot that carries the hub
    h.mass([(452, 1150), (548, 1150), (590, 1250), (606, 1326), (394, 1326), (410, 1250)]); h.trim(np.array([(388., 1322), (404, 1246), (450, 1146), (550, 1146), (596, 1246), (612, 1322)]), 20, shadow=.4)
    h.corner(96, 330); h.corner(842, 330, 1., True); h.moss(0, 90, 1180, .85); h.moss(2, 330, 480, 1.1); h.moss(1, 850, 742, .8, True); h.moss(3, 760, 420, 1.); h.moss(4, 240, 380, 1.); h.shrooms(0, 236, 1328, .5); h.shrooms(2, 690, 1328, .6)
    h.lantern(116, 940, .62, 160); h.lantern(822, 850, .62, 170); h.lantern(620, 780, .5, 120, .2)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); hall_png(D, c, a); look([(c, a)], '/tmp/w/112.png')
