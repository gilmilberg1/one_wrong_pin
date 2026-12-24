"""Board 114, The Moving Target. A tank over a bucket on a rail, one tall hall,
and the hot strip in the floor that the bucket has to reach before it tips."""
from mason import *
D = 'art/level_114/'


def hall():
    h = Hall(7); h.body([(58, 372), (60, 262), (120, 236), (300, 222)] + OUTLINE[4:])
    m = union([(238, 546), (846, 546), (846, 1326), (238, 1326)], arched(448, 838, 420, 176, 700), arched(62, 200, 1130, 56, 1326), [(180, 1120), (260, 1120), (260, 1326), (180, 1326)])
    h.wall(m, 1.1, 17, warm=[(130, 1220, 110, 130, .85), (450, 1060, 170, 200, .6), (800, 1130, 120, 220, .75), (640, 340, 170, 110, .35), (560, 1180, 160, 130, .35)])
    h.arch(98, 396, 336, 92, 492, 28, base=1.0, seed=5, tone=(1.5, 1.1, .8))
    h.hood(448, 838, 420, 176, 30); h.post(853, 420, 1326, False, .9); h.post(432, 420, 560, True, .8)
    h.window(716, 372, 108, 168)
    h.trim(np.array([(420., 552), (238, 552)]), 26, .9)
    h.post(219, 560, 1110, True, 0, 36); h.hood(62, 200, 1130, 56, 26); h.post(48, 1130, 1326, True, .8, 26)
    # where water has run down the wall and dried, right over the hot strip
    n = fbm(H, W, 26, 4, 3); drip = np.exp(-((XX - 622 - 2 * n) / (30 + 22 * np.clip((YY - 900) / 380, 0, 1))) ** 2) * np.clip((YY - 900) / 90, 0, 1) * np.clip((1312 - YY) / 20, 0, 1); streak = .82 + .18 * np.sin(XX * .42 + n); s_ = (drip * streak)[..., None] * h.rooms[..., None]; h.L.c = h.L.c * (1 - .55 * s_) + np.array([110, 74, 30.]) * .34 * s_
    h.base(); h.trim(np.array([(714., 1322), (714, 1402), (530, 1402), (530, 1322)]), 16, shadow=.4)
    h.keystone(643, 228, .84); h.moss(1, 84, 262, .9); h.moss(3, 800, 262, 1.1); h.moss(0, 90, 1000, .9); h.moss(2, 150, 610, 1.1); h.moss(4, 130, 900, 1.); h.moss(1, 850, 980, .8, True); h.moss(2, 420, 440, .8); h.shrooms(0, 96, 1328, .5); h.shrooms(2, 462, 1328, .6)
    h.lantern(104, 1168, .56, 150); h.lantern(462, 1000, .62, 180); h.lantern(806, 1050, .62, 170); h.lantern(560, 330, .56, 140, .28)
    return h.done()


if __name__ == '__main__':
    c, a = hall(); hall_png(D, c, a); look([(c, a)], '/tmp/w/114.png')
