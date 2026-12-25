"""Board 110, The Fork. One plank, a tongue that chooses, the troll's deck above
and the hot lane below. Both ways end at the same treasure."""
from mason import *
D = 'art/level_110/'


def hall():
    h = Hall(3); h.body([(58, 372), (60, 262), (120, 236), (300, 226)] + OUTLINE[4:-1])
    m = union(arched(356, 836, 700, 118, 1326), [(480, 640), (480, 540), (640, 540), (640, 640)], arched(62, 292, 880, 66, 1040), [(280, 860), (370, 860), (370, 1040), (280, 1040)], [(218, 1030), (365, 1030), (365, 1326), (218, 1326)])
    h.wall(m, 1.1, 12, warm=[(150, 950, 140, 120, .75), (440, 860, 130, 170, .45), (700, 830, 150, 170, .5), (840, 1090, 130, 120, .8), (600, 1210, 160, 100, .35)])
    # the alcove behind the troll
    h.wall(arched(488, 632, 858, 62, 985), .45, 6); h.hood(488, 632, 858, 62, 20); h.post(477, 858, 985, True, .6, 20); h.post(643, 858, 985, False, .6, 20)
    h.arch(96, 316, 350, 84, 505, 28, base=1.0, seed=5, tone=(1.5, 1.1, .8))
    h.arch(476, 644, 344, 92, 545, 28, base=.9, seed=8, warm=[(560, 300, 90, 90, .35)])
    h.hood(356, 836, 700, 118, 30); h.post(852, 700, 1150, False); h.post(340, 700, 846, True, .9); h.cap(340, 838, .8)
    h.hood(62, 292, 880, 66, 26); h.post(48, 880, 1040, True, .8, 26)
    # openings under the two chambers
    h.base(); h.slab(34, 222, 1040, 44)
    h.post(352, 1062, 1326, True, 0, 24); h.mass([(486, 1238), (654, 1238), (654, 1322), (486, 1322)]); h.stairs(400, 1118, 492, 1240, 3); h.stairs(646, 1240, 716, 1150, 2); h.mass([(708, 1150), (884, 1150), (884, 1322), (708, 1322)]); h.slab(490, 648, 1240, 20, ends=False, under=False); h.slab(706, 884, 1150, 34, ends=False)
    h.trim(np.array([(642., 1236), (642, 1302), (496, 1302), (496, 1236)]), 15, shadow=.5)
    h.dim([(218, 1080), (344, 1080), (344, 1322), (218, 1322)], .45, 14)
    # the steps down to the hot lane lie in the shade, so that only the prints on them give light
    for x0, x1, y0, y1 in ((400, 432, 1104, 1130), (430, 463, 1144, 1171), (461, 494, 1185, 1212), (654, 694, 1180, 1212)): h.dim([(x0 - 12, y0 - 8), (x1 + 8, y0 - 8), (x1 + 8, y1 + 8), (x0 - 12, y1 + 8)], .42, 2)
    h.keystone(560, 222, .84); h.corner(842, 330, 1., True); h.moss(1, 84, 262, .9); h.moss(0, 70, 1070, .85); h.moss(1, 850, 1180, .8, True); h.moss(2, 400, 420, 1.1); h.moss(3, 740, 470, 1.); h.moss(4, 780, 560, 1.); h.shrooms(0, 116, 1328, .5); h.shrooms(2, 844, 1328, .6)
    h.lantern(120, 862); h.lantern(806, 742, .62, 170); h.lantern(400, 740, .62, 160)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); hall_png(D, c, a); look([(c, a)], '/tmp/w/110.png')
