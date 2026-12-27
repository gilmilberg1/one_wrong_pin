"""Parts for room 16: the iron lining of the casting mould, its two leaves, and the
pillar under the seat of the slab."""
from props import *


def lining():
    """The left wall of the mould: down the slope and to the leaf. The right one is its mirror image."""
    path = [(290, 668), (354, 752), (354, 878)]; s = cv2.resize(iron(), (430, 37), interpolation=cv2.INTER_CUBIC) * 1.5; s = np.clip(s + 26 * np.exp(-((np.arange(37)[:, None, None] - 5) / 4.) ** 2), 0, 255)
    L = Layer(); c, a, _ = ribbon(path, s, 19); L.put(c * 0 + 8, np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((5, 5))), (0, 0), 1.), 0, 1) * .92); L.put(c, a); c, a = L.rgb().copy(), L.a.copy()
    for x, y in ((300, 681), (345, 740), (354, 800)): ring_bolt(c, a, x, y, 5, .95)
    # a golden lip where the metal begins, square to the slope
    lip = down(rod(30, 11, 3, .95), np.ones((33, 90)), 30, 11); q = np.dstack([lip[0], lip[1] * 255]); M = cv2.getRotationMatrix2D((20, 20), 37, 1); b = np.zeros((40, 40, 4)); b[14:25, 5:35] = q; b[..., :3] *= b[..., 3:] / 255.; b = cv2.warpAffine(b, M, (40, 40), flags=cv2.INTER_CUBIC); al = np.clip(b[..., 3] / 255., 0, 1); dark = np.clip(cv2.GaussianBlur(cv2.dilate(al, np.ones((3, 3))), (0, 0), .7), 0, 1)
    put(c, a, b[..., :3] * 0 + 8, dark * .9, 270, 648); put(c, a, np.clip(b[..., :3] / np.maximum(al, 1e-3)[..., None], 0, 255), al, 270, 648)
    r = (slice(640, 892), slice(262, 372)); save('art/level_16/lining.png', c[r], a[r])


def leaf():
    """One half of the floor of the mould, 122 x 20, turning on the boss at (10, 10)."""
    w, h = 122, 20; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); b = cv2.resize(bar(108, 11, 1.5), (108, 11), interpolation=cv2.INTER_AREA); put(c, a, b, np.ones(b.shape[:2]), 10, 5); c, a = rim(c, a); ring_bolt(c, a, 10, 10, 8, 1.); ring_bolt(c, a, 62, 10, 4, .9); ring_bolt(c, a, 108, 10, 4, .9); save('art/level_16/leaf.png', c, a)


def pillar():
    """A stub of the stone frame, standing: 62 x 60."""
    s = cv2.imread(os.path.join(ROOT, 'art/level_16/hall.png'), -1).astype(float); y0 = 1258 - 170; top = cv2.resize(s[y0:y0 + 44, 60:200], (74, 22), interpolation=cv2.INTER_AREA); body = cv2.resize(s[950 - 170:1000 - 170, 322:338, :3], (26, 44), interpolation=cv2.INTER_CUBIC); body = np.concatenate([body, body[:, ::-1]], 1)
    w, h = 80, 70; c, a = np.zeros((h, w, 3)), np.zeros((h, w)); x = np.linspace(-1, 1, 52)[None, :, None]; put(c, a, body * (1.05 - .45 * np.abs(x) ** 2), np.ones((44, 52)), 14, 24); put(c, a, top[..., :3], np.ones((22, 74)), 3, 3); c, a = rim(c, a); save('art/level_16/pillar.png', c, a)


if __name__ == '__main__': lining(); leaf(); pillar()
