"""Board 118, Choose Your Crew. A lift with two booths in the middle, one job on
either side, and one lane below that leads left through the door to the chest."""
from mason import *
D = 'art/level_118/'
LANE = 1326


def hall():
    h = Hall(6); h.body(OUTLINE)
    m = union(arched(384, 596, 366, 120, LANE), arched(92, 330, 366, 104, 760), [(320, 376), (392, 376), (392, 512), (320, 512)], arched(650, 872, 366, 104, 980), [(588, 376), (660, 376), (660, 512), (588, 512)], arched(56, 330, 1190, 70, LANE), [(320, 1150), (400, 1150), (400, LANE), (320, LANE)], [(320, 632), (400, 632), (400, 760), (320, 760)], [(588, 632), (660, 632), (660, 760), (588, 760)])
    h.wall(m, 1.1, 12, warm=[(490, 440, 120, 130, .7), (490, 1210, 130, 130, .8), (180, 1240, 130, 100, .85), (210, 640, 130, 130, .6), (690, 700, 100, 150, .5), (790, 880, 120, 120, .55), (780, 440, 100, 120, .4), (490, 860, 110, 160, .3)])
    # two booths behind the lift
    for x0, x1 in ((398, 480), (500, 582)): h.wall(arched(x0, x1, 402, 41, 498), .62, 21, warm=[((x0 + x1) / 2, 450, 50, 60, .9)]); h.hood(x0, x1, 402, 41, 14)
    h.hood(384, 596, 366, 120, 28)
    for x, l in ((369, True), (611, False)): h.post(x, 366, 372, l, .85, 28); h.trim(np.array([(x, 626), (x, 530)] if l else [(x, 530), (x, 626)], float), 28); h.trim(np.array([(x, 1150), (x, 800)] if l else [(x, 800), (x, LANE)], float), 28)
    # the key's room, the stone's room
    h.hood(92, 330, 366, 104, 28); h.post(77, 366, 760, True, .85, 28); h.post(345, 366, 372, False, .85, 28); h.trim(np.array([(345., 530), (345, 626)]), 28, .95); h.hood(650, 872, 366, 104, 28); h.post(887, 366, 980, False, .85, 28); h.post(635, 366, 372, True, .85, 28); h.trim(np.array([(635., 626), (635, 530)]), 28, .95); h.trim(np.array([(635., 980), (635, 800)]), 28, .95)
    h.slab(322, 398, 512, 18); h.slab(582, 658, 512, 18); h.slab(62, 392, 760, 34); h.slab(590, 736, 760, 34); h.slab(620, 902, 980, 40, ends=False); h.window(806, 586, 84, 150)
    # the lane and the vaults on its right
    h.hood(56, 330, 1190, 70, 26); h.post(42, 1190, LANE, True, .8, 26); h.trim(np.array([(398., 1142), (326, 1142)]), 22, .95)
    # the cell of the chest, shut by bars
    h.wall([(52, 1192), (184, 1192), (184, LANE), (52, LANE)], .7, 6, warm=[(118, 1290, 70, 60, .7)]); h.trim(np.array([(196., LANE), (196, 1186)][::-1]), 20, .95); h.trim(np.array([(206., 1184), (40, 1184)]), 20, .95)
    for x0, x1, k in ((650, 754, .5), (784, 868, .5)): h.wall(arched(x0, x1, 1240, 46, LANE), .8, 8, warm=[((x0 + x1) / 2, 1290, 70, 60, k)]); h.hood(x0, x1, 1240, 46, 18)
    h.base(); h.wall([(440, 1330), (540, 1330), (540, 1436), (440, 1436)], .5, 10); h.trim(np.array([(432., 1430), (432, 1322)]), 16, .9); h.trim(np.array([(548., 1322), (548, 1430)]), 16, .9)
    h.keystone(490, 216, .84); h.moss(1, 74, 330, .9); h.moss(3, 800, 250, 1.); h.moss(0, 110, 806, .8); h.moss(2, 700, 1030, 1.); h.moss(1, 868, 1040, .9, True); h.moss(4, 330, 640, .9); h.moss(0, 640, 900, .7); h.shrooms(0, 96, 1328, .45); h.shrooms(2, 702, 1328, .6); h.shrooms(1, 826, 1328, .6)
    h.lantern(490, 1010, .56, 170, .3); h.lantern(420, 1172, .5, 130); h.lantern(128, 590, .56, 150); h.lantern(676, 590, .5, 130); h.lantern(748, 830, .5, 140); h.lantern(214, 1140, .5, 140)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); hall_png(D, c, a); look([(c, a)], '/tmp/w/118.png')
