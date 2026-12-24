"""Board 111, Stand on the Mark. A lift shaft between the miner's ledge, the key's
light and the treasure's balcony, with the counterweight in a shaft of its own."""
from mason import *
D = 'art/level_111/'
OUT = [(98, 330), (104, 250), (150, 236), (300, 222), (330, 206), (420, 190), (520, 190), (600, 206), (640, 222), (790, 236), (836, 250), (842, 372), (880, 384), (884, 660), (900, 672), (902, 1000), (890, 1010), (892, 1330), (30, 1330), (30, 990), (22, 978), (24, 700), (44, 690), (46, 470), (60, 460), (62, 382), (98, 372)]


def hall():
    h = Hall(7); h.body(OUT)
    # one room: shaft, his ledge with its doorway, the treasure's balcony with its own
    ar = lambda x0, x1, sp, ri, bot: [(x0, bot)] + [tuple(p) for p in arch_path(x0, x1, sp, ri)] + [(x1, bot)]
    m = np.maximum.reduce([shape(q, .8) for q in (ar(338, 566, 330, 100, 1322), ar(74, 300, 850, 78, 1010), ar(612, 850, 440, 88, 650), [(290, 850), (350, 850), (350, 1010), (290, 1010)], [(550, 470), (640, 470), (640, 650), (550, 650)])])
    h.wall(m, 1.1, 4, warm=[(150, 900, 150, 130, .75), (640, 560, 150, 130, .8), (452, 760, 110, 220, .22), (452, 1290, 110, 90, .3)])
    h.arch(646, 790, 770, 46, 1322, 26, base=1.05, seed=8, warm=[(716, 1230, 90, 120, .6)])
    h.arch(84, 290, 1156, 60, 1322, 26, base=1.1, seed=9, warm=[(186, 1230, 110, 90, .85)])
    # stone frames around the open doorways
    col = lambda x, y0, y1: h.trim(np.array([(x, y0), (x, y1)] if y1 < y0 else [(x, y0), (x, y1)], float), 30)
    h.trim(arch_path(58, 316, 850, 94), 30); h.trim(np.array([(58., 1010), (58, 851)]), 30); h.cap(58, 846, .9)
    h.trim(arch_path(596, 866, 440, 104), 30); h.trim(np.array([(866., 441), (866, 650)]), 30); h.cap(866, 436, .9, True)
    h.trim(arch_path(322, 582, 330, 116), 30); h.trim(np.array([(322., 846), (322, 331)]), 30); h.trim(np.array([(322., 1322), (322, 1050)]), 30); h.trim(np.array([(582., 331), (582, 480)]), 30); h.trim(np.array([(582., 690), (582, 1322)]), 30); h.cap(322, 326, .9); h.cap(582, 326, .9, True); h.cap(322, 838, .8); h.cap(582, 474, .8, True)
    h.base(); h.slab(44, 338, 1010); h.slab(566, 884, 650); h.keystone(452, 216, .92); h.corner(96, 330); h.corner(842, 330, 1., True)
    h.moss(0, 90, 1040, .9); h.moss(1, 850, 684, .9, True); h.moss(2, 230, 420, 1.1); h.moss(3, 860, 900, 1.); h.shrooms(2, 250, 1326, .8); h.shrooms(0, 108, 1328, .55)
    for x, y in ((150, 872), (640, 500), (186, 1200)): h.stamp(lamp_art(), x, y, .62, at=(32, 0)); h.lamp(x, y + 40, 150, .34)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); hall_png(D, c, a); look([(c, a)], '/tmp/w/111.png')
