"""Building parts for levels 1 and 2, cut from the ground floor of the style painting."""
from kit import *


def floor_clean():
    """The paved slab without boots, gate foot, coins or slide posts. The middle comes
    from the crusher painting, both ends from the double rescue."""
    a, b, c = ref(12), np.roll(ref(14), 4, 0), ref(17)
    hole = box(372, 1290, 506, 1322) > 0; src = (box(306, 1306, 596, 1346) > 0) & ~hole
    b = fill(b, hole, src, 40, 3)
    # the back edge under the boots: shade it like the free floor beside it
    c2 = fill(c, box(590, 1300, 644, 1323) > 0, box(560, 1310, 760, 1345) > 0, 40, 3)
    im = c2.copy(); m = box(262, 1296, 588, 1384, 14)[..., None]; im = im * (1 - m) + b * m
    k = box(0, 1300, W, 1400) * (box(133, 1290, 786, 1392, 6)); return a * (1 - k[..., None]) + im * k[..., None]


# outlines on the style painting
LEFT_POST = [(36, 975), (150, 975), (150, 1008), (136, 1012), (136, 1032), (130, 1040), (130, 1255), (139, 1262), (139, 1278), (147, 1284), (147, 1327), (128, 1330), (0, 1332), (18, 1322), (20, 1284), (32, 1276), (36, 1258), (48, 1255), (49, 1205), (51, 1204), (51, 1010), (36, 1000)]
RIGHT_POST = [(780, 975), (893, 975), (893, 1000), (882, 1012), (880, 1205), (879, 1255), (892, 1262), (898, 1282), (908, 1286), (908, 1325), (922, 1335), (800, 1332), (786, 1327), (786, 1282), (793, 1276), (797, 1258), (800, 1255), (800, 1040), (793, 1034), (793, 1012), (780, 1008)]
BASE = [(0, 1322), (147, 1322), (147, 1306), (766, 1306), (766, 1326), (786, 1326), (922, 1332), (923, 1382), (905, 1384), (905, 1441), (0, 1441)]


def ground(layer):
    """Posts, paved floor and the wet rocks below, on their original spot."""
    im = floor_clean()
    # the gate ring and rod of the painting never touch the posts
    m = shape([LEFT_POST, RIGHT_POST], .7); layer.put(im, m)
    b = shape(BASE, .7) * np.clip((1440 - YY) / 10, 0, 1)
    top = np.clip((YY - 1306) / 13, 0, 1); inside = (XX > 147) & (XX < 786) & (YY < 1330)
    shade = 1 - .45 * np.clip((1322 - YY) / 16, 0, 1) * inside; layer.put(im * shade[..., None], np.where(inside, b * top, b))


def back_wall(seed=11, gain=1.0):
    """Dark recessed wall: painted colours of the gallery, painted grain, clean bricks."""
    a = ref(14); known = box(505, 905, 570, 1300) + box(330, 905, 470, 1100) + box(680, 905, 770, 1000)
    col = spread(a, known > 0); t = bricks(seed)
    w = col * t * gain
    return w


# the left water tower of the mixing vault, mirrored to stand on its own
TOWER = [(80, 214), (92, 200), (110, 195), (126, 193), (160, 192), (166, 184), (218, 185), (230, 199), (262, 200), (290, 200), (290, 516), (200, 520), (186, 524), (160, 524), (118, 524), (108, 516), (106, 500), (98, 480), (96, 340), (88, 332), (87, 280), (80, 270)]
TANK = [(161, 349), (161, 336), (172, 318), (190, 294), (214, 272), (240, 257), (268, 248), (290, 246), (290, 545), (238, 545), (238, 489), (161, 489)]


def tower(layer, x, y, open_to=556):
    """Put the tower with its tank centre at x and its rod line at y. Returns the move."""
    im = ref(16).copy()
    # stone behind the ring, collar and rod: slide clean courses over them
    ring = np.hypot(XX - 78, YY - 475); hole = ((ring < 43) & (ring > 24)) | (box(108, 446, 166, 502) > 0)
    hole &= shape(TOWER, 0) > 0
    up = np.roll(im, 96, 0); m = cv2.GaussianBlur(cv2.dilate(hole.astype(np.uint8), np.ones((5, 5))) * 1., (0, 0), 2)[..., None]
    im = im * (1 - m) + up * m
    s = shape(TOWER, .5); C, a = matte(im, s)
    a = np.where(XX > 286, s, a); a = a * (XX <= 290)
    t = shape(TANK, .7); t = np.where(XX > 280, np.maximum(t, box(280, 246, 292, 540)), t); a = a * (1 - t)
    # the rod itself is a pin of its own
    a = a * (1 - box(162, 460, 292, 488, 1))
    for k in (1, -1):
        g, ga = place(C, a, [[k, 0, x - 290 * k], [0, 1, y - 475]]); layer.put(g, ga)
