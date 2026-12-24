"""The open cave behind boards that leave the middle of the picture free.

The paintings only show the cave beside the buildings. The sides stay as painted.
The middle is rebuilt from the far viaduct, painted waterfalls, mist and light."""
from kit import *


def vista():
    c = np.zeros((H, W, 3)); s = load('art/shared/cave_sides.png')[..., :3]
    c[180:1440] = s; c[1440:] = s[-1]; c[:180] = s[60]
    q = c.copy(); a, b = 235, 275          # the first rows of the layer are transparent mist
    c[:b] = q[b:b + 1]; w = np.clip((YY - a) / (b - a), 0, 1)[..., None]; c = np.where(YY[..., None] < b, q * w + c * (1 - w), c)
    # paint the real cave back wherever a painting shows it beside its building
    def real(k, where, soft=9):
        nonlocal c
        m = cv2.GaussianBlur(where, (0, 0), soft)[..., None]; c = c * (1 - m) + ref(k) * m
    sides = lambda l, r, y0, y1: box(-50, y0, l, y1) + box(r, y0, W + 50, y1)
    real(13, box(-50, 420, 98, 740) + box(905, 300, 1000, 850))
    real(12, sides(40, 838, 640, 790)); real(14, sides(2, 926, 850, 1000)); real(12, sides(28, 912, 940, 1440), 6)
    # even the mist in the middle, darker towards the ground
    mid = box(150, 150, 790, 1500, 150)[..., None]
    fog = np.array([118, 78, 27.]) * (1.02 - .50 * np.clip((YY - 260) / 900, 0, 1))[..., None]
    n = np.random.default_rng(3).normal(size=(H, W)); n = cv2.GaussianBlur(n, (0, 0), sigmaX=90, sigmaY=26); n /= n.std()
    fog = fog * (1 + .07 * n[..., None]); c = c * (1 - mid) + fog * mid
    # the far viaduct, near and sharp enough to count its stones
    far = load('art/shared/cave_far.png')[..., :3]; F = np.zeros((H, W, 3)); F[:660] = far
    m = box(106, 441, 792, 600, 4) * np.clip((604 - YY) / 40, 0, 1)
    def row(sx, sy, x, y, k, haze):
        nonlocal c
        g, a = place(F, m, [[sx, 0, x - 106 * abs(sx) if sx > 0 else x], [0, sy, y - 441 * sy]])
        g = g * (1 - haze) + c * haze; a = a * k * np.clip((XX - 60) / 120, 0, 1) * np.clip((W - 60 - XX) / 120, 0, 1); c = c * (1 - a[..., None]) + g * a[..., None]
    row(1.30, 1.42, 24, 452, 1., .12)
    # painted waterfalls dropping from it
    R = ref(13); wf = cv2.GaussianBlur(box(872, 384, 920, 700, 5), (0, 0), 2)
    lum = np.clip((R[..., 0] - 75) / 120., 0, 1) * wf
    for x, y, k, sc in ((286, 486, 1., .74), (600, 482, .95, .82), (438, 500, .7, .5)):
        g, a = place(R, lum, shift(x - 872 * sc, y - 384 * sc, sc, sc * 1.1)); a = a * k * np.clip((y + 300 - YY) / 120, 0, 1); c = c * (1 - a[..., None]) + g * a[..., None]
    low = np.clip((YY - 600) / 150., 0, 1) * np.clip((1100 - YY) / 200., 0, 1) * mid[..., 0]; mist = np.array([120, 82, 31.]); c = c * (1 - .5 * low[..., None]) + mist * .5 * low[..., None]
    c = gateway(c)
    a = np.clip((YY - 176) / 90., 0, 1) * np.clip((1441 - YY) / 12., 0, 1)
    return c, a


GATE = (.86, 74, 60)      # scale and offset of the great gate


def gateway(c):
    """A ruined gate of the same masonry in moonlight, standing behind the board."""
    h = load('art/level_14/hall.png'); G = np.zeros((H, W, 3)); A = np.zeros((H, W)); G[170:170 + h.shape[0]] = h[..., :3]; A[170:170 + h.shape[0]] = h[..., 3] / 255
    from level_14 import OUTER
    inner = [(134, 1000), (134, 490), (150, 470), (156, 432), (176, 382), (214, 332), (262, 296), (320, 270), (392, 256), (436, 252), (440, 282), (488, 282), (492, 252), (560, 260), (630, 288), (690, 332), (730, 382), (752, 430), (734, 432), (734, 466), (752, 488), (752, 1000)]
    # both piers run on downwards with their own stones
    for y in range(3):
        d = 118 * (y + 1); src = np.roll(G, d, 0); m = box(0, 610 + 118 * y, W, 610 + 118 * (y + 1) + 6, 4); G = G * (1 - m[..., None]) + src * m[..., None]
    pier = lambda x0, x1: box(x0, 480, x1, 960, 1.5); lp = np.array([(YY * 0 + np.roll(G, 0, 0)[..., k]) for k in range(3)]).transpose(1, 2, 0)
    # the left pier is only painted down to the small arch, the right one is whole
    R = lp[:, np.clip(896 - np.arange(W), 0, W - 1)]; mm = box(60, 470, 160, 980, 2)[..., None]; G = G * (1 - mm) + R * mm
    top = shape(OUTER, .8) * (YY < 480); a = np.maximum(top * (1 - shape(inner, .8)), np.maximum(pier(78, 142), pier(752, 818)) * (YY >= 478))
    k, dx, dy = GATE; g, a = place(G, a, shift(dx, dy, k))
    # moonlight from above: blue, brighter on top, dissolving into mist below
    v = g @ np.array([.11, .59, .30]); sat = g * np.array([1.25, .92, .62]); g = v[..., None] * np.array([1.62, 1.06, .52]) * .62 + sat * .38
    depth = np.clip((YY - 200) / 640, 0, 1)[..., None]; g = g * (1.04 - .30 * depth); haze = .14 + .42 * depth ** 1.5; g = g * (1 - haze) + c * haze
    a = a * np.clip((880 - YY) / 160, 0, 1); sh = np.roll(cv2.GaussianBlur(a, (0, 0), 16), 14, 0); c = c * (1 - .30 * sh[..., None])
    return c * (1 - a[..., None]) + g * a[..., None]


def rays():
    """Moonlight from the opening in the ceiling, added on top."""
    x0, y0 = 612., 40.; t = np.arctan2(XX - x0, YY - y0); s = np.zeros((H, W))
    for c, w, k in ((-.36, .022, .5), (-.27, .035, .9), (-.19, .018, .6), (-.10, .04, 1.), (-.02, .02, .6), (.05, .03, .7), (.13, .018, .4)):
        s += k * np.exp(-((t - c) / w) ** 2)
    s *= np.clip((YY - 120) / 160, 0, 1) * np.clip((1000 - YY) / 760, 0, 1)
    s = cv2.GaussianBlur(s, (0, 0), 2.); return np.clip(s, 0, 1.2)[..., None] * np.array([78, 54, 20.])


if __name__ == '__main__':
    c, a = vista(); save('art/shared/vista.png', c[176:1441], a[176:1441])
    r = rays(); r = cv2.resize(r[100:1020, 60:860], (400, 460), interpolation=cv2.INTER_AREA); save('art/shared/moon_rays.png', r)
