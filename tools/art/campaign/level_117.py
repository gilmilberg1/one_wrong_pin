"""Board 117, The Return Trip. One flooded channel between two banks, and an
island on a corbel in the middle, so low that only an empty ferry fits below."""
from dock import *
D = 'art/level_117/'
DECK, ISLE = 1180, 1076
CHANNEL = (160, 780)


def hall():
    h = Hall(4); h.body([(x, 1505 if y == 1330 else y) for x, y in OUTLINE])
    m = union([(96, 560), (850, 560), (850, DECK), (96, DECK)], arched(420, 650, 400, 130, 700), arched(694, 846, 344, 84, 600), arched(42, 138, 1016, 48, DECK), arched(803, 899, 1016, 48, DECK), [(100, 1020), (180, 1020), (180, DECK), (100, DECK)], [(760, 1020), (840, 1020), (840, DECK), (760, DECK)])
    h.wall(m, 1.1, 12, warm=[(92, 1100, 90, 110, .8), (849, 1100, 90, 110, .8), (470, 960, 170, 130, .8), (300, 880, 120, 150, .35), (660, 860, 130, 160, .45), (770, 420, 90, 110, .4)])
    h.arch(112, 398, 352, 96, 520, 28, base=1.0, seed=5, tone=(1.5, 1.1, .8)); channel(h, *CHANNEL, DECK); h.trim(np.array([(302., 540), (96, 540)]), 24, .95); h.trim(np.array([(408., 540), (358, 540)]), 24, .95)
    h.hood(420, 650, 400, 130, 28); h.post(405, 400, 540, True, .85, 28); h.post(665, 400, 590, False, .85, 28); h.hood(694, 846, 344, 84, 26); h.post(681, 344, 590, True, .8, 26); h.post(859, 344, DECK, False, .8, 26); h.trim(np.array([(690., 588), (650, 588)]), 22, .9)
    h.post(82, 556, 966, True, 0, 26); h.window(535, 420, 128, 230)
    for x0, x1, l in ((42, 138, 1), (803, 899, 0)): h.hood(x0, x1, 1016, 48, 22); h.post(x0 - 12, 1016, DECK, True, .66, 22) if l else h.post(x1 + 12, 1016, DECK, False, .66, 22)
    h.cap(150, 1020, .6, True); h.cap(791, 1020, .6)
    # the island: a niche for the chest, its ledge and the corbel that carries it
    h.wall(arched(400, 540, 992, 66, ISLE), .95, 21, warm=[(470, 1010, 90, 80, 1.)]); h.hood(400, 540, 992, 66, 22); h.post(388, 992, ISLE, True, .66, 22); h.post(552, 992, ISLE, False, .66, 22)
    h.mass([(384, ISLE + 26), (556, ISLE + 26), (520, ISLE + 52), (420, ISLE + 52)], 1.1); h.slab(356, 584, ISLE, 30)
    h.slab(24, 172, DECK, 42, ends=False); h.slab(768, 914, DECK, 42, ends=False); h.trim(np.array([(168., 1420), (168, DECK + 46)]), 18, .8); h.trim(np.array([(772., DECK + 46), (772, 1300)]), 18, .8); arrows(h, 190, 1262, 3); arrows(h, 676, 1262, 3)
    h.keystone(535, 246, .84); h.keystone(255, 232, .62); h.moss(1, 74, 330, .9); h.moss(3, 800, 246, 1.); h.moss(0, 90, 900, .8); h.moss(1, 868, 700, .9, True); h.moss(2, 330, 566, 1.); h.moss(0, 850, 1226, .8); h.moss(3, 90, 1226, .9); h.shrooms(2, 230, 1426, .6); h.shrooms(0, 700, 1426, .5)
    h.lantern(72, 1030, .46, 120); h.lantern(870, 1030, .46, 120); h.lantern(612, 870, .6, 170); h.lantern(352, 880, .56, 150, .3); h.lantern(730, 380, .5, 120, .28)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); hall_png(D, c, a, y1=1505); look([(c, a)], '/tmp/w/117.png', y1=1505)
