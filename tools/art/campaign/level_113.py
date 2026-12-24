"""Board 113, Three Teeth. The clock and its powder upstairs, a tall key shaft
on the left, the walkway below, and the trolley behind a thick blast wall."""
from mason import *
D = 'art/level_113/'


def hall():
    h = Hall(5); h.body(OUTLINE)
    m = union(arched(74, 262, 400, 110, 1326), arched(344, 838, 430, 176, 640), [(396, 630), (548, 630), (548, 690), (396, 690)], [(306, 684), (606, 684), (606, 1326), (306, 1326)], [(590, 1160), (850, 1160), (850, 1326), (590, 1326)], [(250, 1130), (320, 1130), (320, 1326), (250, 1326)])
    h.wall(m, 1.1, 12, warm=[(150, 1160, 130, 180, .8), (150, 760, 110, 160, .3), (430, 1090, 150, 190, .65), (700, 470, 180, 150, .6), (420, 460, 120, 150, .4), (740, 1250, 130, 80, .4)])
    # the key shaft
    h.hood(74, 262, 400, 110, 28); h.post(59, 400, 1326, True, .9, 28); h.post(277, 400, 720, False, .9, 28); h.post(284, 712, 1128, True, 0, 40)
    # the room of the clock
    h.hood(344, 838, 430, 176, 30); h.post(329, 430, 640, True, .9); h.post(853, 430, 640, False, .9); h.slab(308, 400, 640, 44, ends=False); h.slab(544, 872, 640, 44, ends=False)
    # the blast wall, and the low tunnel under it
    h.trim(np.array([(606., 1156), (606, 690)]), 26, .9); h.trim(np.array([(872., 1150), (592, 1150)]), 26, 1.); h.cap(606, 1132, .9, True); h.post(866, 1170, 1326, False, 0, 24)
    h.window(430, 716, 92, 150)
    h.base(); h.keystone(591, 238, .84); h.moss(3, 800, 262, 1.1); h.moss(0, 330, 222, 1.); h.moss(1, 74, 330, .9)
    h.moss(0, 90, 1080, .8); h.moss(1, 850, 760, .9, True); h.moss(2, 318, 520, 1.); h.moss(3, 730, 900, 1.); h.moss(4, 690, 780, 1.); h.shrooms(0, 116, 1328, .5); h.shrooms(2, 340, 1328, .6)
    h.lantern(104, 1080, .62, 160); h.lantern(540, 1010, .62, 170); h.lantern(772, 344, .62, 170); h.lantern(110, 640, .5, 120, .25)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); hall_png(D, c, a); look([(c, a)], '/tmp/w/113.png')
