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
    # two rows of the far viaduct, the nearer one larger and lower
    far = load('art/shared/cave_far.png')[..., :3]; F = np.zeros((H, W, 3)); F[:660] = far
    m = box(106, 441, 792, 600, 4) * np.clip((612 - YY) / 60, 0, 1)
    def row(sx, sy, x, y, k, haze):
        nonlocal c
        g, a = place(F, m, [[sx, 0, x - 106 * abs(sx) if sx > 0 else x], [0, sy, y - 441 * sy]])
        g = g * (1 - haze) + c * haze; a = a * k * np.clip((XX - 60) / 120, 0, 1) * np.clip((W - 60 - XX) / 120, 0, 1); c = c * (1 - a[..., None]) + g * a[..., None]
    row(1.06, 1.06, 96, 352, .85, .52); row(1.42, 1.5, -10, 470, .95, .30)
    # painted waterfalls dropping from the nearer row
    R = ref(13); wf = cv2.GaussianBlur(box(872, 384, 920, 700, 5), (0, 0), 2)
    lum = np.clip((R[..., 0] - 75) / 120., 0, 1) * wf
    for x, y, k, sc in ((262, 505, .8, .62), (655, 498, .75, .7), (742, 520, .5, .45)):
        g, a = place(R, lum, shift(x - 872 * sc, y - 384 * sc, sc, sc * .95)); a = a * k * np.clip((y + 210 - YY) / 90, 0, 1); c = c * (1 - a[..., None]) + g * a[..., None]
    low = np.clip((YY - 560) / 170., 0, 1) * np.clip((1100 - YY) / 200., 0, 1) * mid[..., 0]; mist = np.array([128, 90, 36.]); c = c * (1 - .55 * low[..., None]) + mist * .55 * low[..., None]
    a = np.clip((YY - 176) / 90., 0, 1) * np.clip((1441 - YY) / 12., 0, 1)
    return c, a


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
