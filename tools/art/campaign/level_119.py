"""Board 119, The Flood Clock. A press over the miner's bay, a dry dock, a clock
with five teeth above it, and the lift to the chest on the right."""
from dock import *
D = 'art/level_119/'
DECK = 1180
LOCK = (264, 655)


def hall():
    h = Hall(8); h.body([(x, 1505 if y == 1330 else y) for x, y in OUTLINE])
    m = union(arched(56, 234, 600, 34, DECK), [(226, 1010), (300, 1010), (300, DECK), (226, DECK)], [(266, 540), (324, 540), (324, DECK), (266, DECK)], arched(344, 638, 366, 124, 590), [(310, 630), (640, 630), (640, DECK), (310, DECK)], arched(664, 792, 330, 64, DECK), arched(770, 884, 536, 40, 640), [(630, 1030), (670, 1030), (670, DECK), (630, DECK)])
    h.wall(m, 1.1, 12, warm=[(145, 1110, 110, 110, .85), (500, 480, 160, 120, .7), (480, 1000, 160, 150, .6), (728, 1090, 80, 120, .7), (820, 600, 90, 70, .9), (728, 400, 70, 100, .5), (145, 720, 90, 100, .3)])
    h.arch(92, 304, 340, 82, 520, 26, base=1.0, seed=5, tone=(1.5, 1.1, .8)); channel(h, *LOCK, DECK)
    h.trim(np.array([(264., 538), (76, 538)]), 22, .95); h.hood(56, 234, 600, 34, 22); h.post(44, 600, DECK, True, .7, 24); h.trim(np.array([(250., 548), (250, 1006)][::-1]), 26); h.trim(np.array([(330., 1006), (330, 548)][::-1]), 18, .95)
    h.hood(344, 638, 366, 124, 28); h.post(329, 366, 540, True, .8, 24); h.trim(np.array([(651., 336), (651, 1026)]), 24); h.cap(651, 362, .8, True); h.slab(334, 650, 590, 40, ends=False); h.cap(651, 1034, .7, True)
    h.hood(664, 792, 330, 64, 24); h.trim(np.array([(804., 332), (804, 500)]), 22); h.cap(804, 330, .75, True); h.hood(790, 884, 536, 40, 20); h.slab(790, 902, 640, 40, ends=False); h.post(894, 540, 640, False, .66, 18); h.trim(np.array([(804., 690), (804, DECK)]), 24)
    h.slab(24, 276, DECK, 42, ends=False); h.slab(642, 914, DECK, 42, ends=False); h.trim(np.array([(272., 1420), (272, DECK + 46)]), 18, .8); h.trim(np.array([(647., DECK + 46), (647, 1300)]), 18, .8); arrows(h, 700, 1262, 3); arrows(h, 290, 1262, 3)
    h.keystone(491, 236, .84); h.keystone(198, 240, .6); h.moss(1, 74, 330, .9); h.moss(3, 806, 246, 1.); h.moss(0, 90, 1226, .8); h.moss(1, 868, 720, .9, True); h.moss(2, 360, 640, 1.); h.moss(4, 860, 960, 1.); h.moss(0, 850, 1080, .8); h.moss(3, 860, 1226, .9); h.shrooms(0, 330, 1426, .5); h.shrooms(2, 600, 1426, .6)
    h.lantern(92, 1000, .5, 140); h.lantern(515, 900, .6, 180); h.lantern(364, 470, .5, 120, .28); h.lantern(700, 1010, .46, 120); h.lantern(840, 530, .4, 110)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); hall_png(D, c, a, y1=1505); look([(c, a)], '/tmp/w/119.png', y1=1505)
