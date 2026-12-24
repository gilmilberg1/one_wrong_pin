"""The last picture: the way out of the mine. A broken wall with one big arch, and
the painted viaducts of the cave turned to morning colours behind it."""
from mason import *
LEDGE = 700


def morning(h, x0, x1, spring, rise):
    """The far viaducts of the cave, redrawn in the light of the first sun."""
    q = load('art/shared/cave_far.png')[..., :3]; k = .92; q = cv2.resize(q, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); hh, ww = q.shape[:2]; c = np.zeros((H, W, 3)); ox = 470 - int(ww * .60); y0 = LEDGE + 60 - hh; sx = max(0, -ox)
    a = max(ox, 0); n = min(W - a, ww - sx); c[y0:y0 + hh, a:a + n] = q[:, sx:sx + n]; v = lum(c) / 255.; soft = cv2.GaussianBlur(v, (0, 0), 26); line = np.clip((v - soft) * 3.4, -1, 1)
    t = np.clip((YY - (spring - rise)) / float(LEDGE - spring + rise), 0, 1); sky = np.stack([np.interp(t, [0, .35, .62, 1], q) for q in ([148, 126, 120, 128], [104, 142, 186, 176], [128, 214, 250, 236])], 2)
    sun = np.exp(-np.hypot((XX - 560) / 150., (YY - spring - 60) / 120.) ** 2); core = np.exp(-np.hypot((XX - 560) / 44., (YY - spring - 60) / 44.) ** 4); sky = sky + sun[..., None] * np.array([70, 60, 26.])
    sky = sky * (1 + .62 * np.minimum(line, 0))[..., None] + np.maximum(line, 0)[..., None] * np.array([60, 80, 84.]); near = np.clip((t - .55) / .45, 0, 1) * np.clip(1 - v * 2.6, 0, 1); sky = sky * (1 - .55 * near[..., None]) + near[..., None] * np.array([70, 42, 58.]) * .55; sky = mix(sky, np.array([216, 246, 255.]) * np.ones((H, W, 3)), core * .85)
    m = shape(arched(x0, x1, spring, rise, LEDGE), .8); h.L.put(np.clip(sky, 0, 255), m)
    h.glow += (np.exp(-(((XX - 500) / 300.) ** 2 + ((YY - spring) / 260.) ** 2)) * .22)[..., None] * np.array([50, 110, 180.])


def gate():
    h = Hall(4); h.body([(150, LEDGE + 30), (142, 640), (150, 632), (146, 520), (158, 512), (156, 420), (172, 410), (176, 330), (206, 322), (214, 262), (262, 254), (270, 214), (352, 206), (360, 186), (590, 186), (598, 210), (668, 218), (676, 268), (716, 276), (722, 340), (752, 350), (756, 470), (770, 478), (768, 600), (782, 608), (778, LEDGE + 30)])
    morning(h, 236, 706, 456, 206); h.hood(236, 706, 456, 206, 34); h.post(218, 456, LEDGE, True, 1., 32); h.post(724, 456, LEDGE, False, 1., 32); h.keystone(471, 222, 1.)
    h.slab(96, 846, LEDGE, 46); h.mass([(150, LEDGE + 44), (792, LEDGE + 44), (770, LEDGE + 62), (700, LEDGE + 66), (690, LEDGE + 80), (330, LEDGE + 82), (322, LEDGE + 68), (190, LEDGE + 64)], .8)
    h.moss(1, 196, 330, 1.); h.moss(3, 744, 356, 1.1); h.moss(0, 130, LEDGE + 44, 1.); h.moss(2, 800, LEDGE + 44, 1., True); h.moss(4, 300, LEDGE + 80, .9)
    return h.done()


if __name__ == '__main__':
    c, a = gate(); r = slice(176, 796); save('art/finale/gate.png', c[r][:, 90:852], a[r][:, 90:852]); look([(c, a)], '/tmp/w/finale.png', 170, 800)
