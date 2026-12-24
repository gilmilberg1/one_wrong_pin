"""Board 108, The Raft Comes First. No painting shows it. The towers of the mixing
vault stand on the giant's hall, whose pit becomes a lock with a floor, a drain
and a tunnel downstream. The raft is a bundle of logs that opens on landing."""
import level_106
from level_106 import *
D = 'art/level_108/'
UP = 81
DECK = 1180                # ledges and the floating raft
MARK = 1196                # water line of the full lock
FLOOR = 1424               # floor of the lock
LOCK = (264, 655)          # its side walls
ROOF = 1262                # roof of the tunnel
DRAIN = (404, 512)         # hole in the floor


def body():
    level_106.UP = UP; c, a = level_106.body(); return c, a


def lock(c):
    """Floor with a drain, a tunnel through the right ledge, the water line."""
    o = c.copy(); x0, x1 = LOCK; s = ref(16)
    # back wall of the pit: courses of the hall, darker with depth
    wall = back_wall(9); m = shape([(x0 - 2, DECK - 6), (x1 + 2, DECK - 6), (x1 + 2, FLOOR + 90), (x0 - 2, FLOOR + 90)], .8); fade = np.clip(1.0 - (YY - DECK) / 620, .5, 1)[..., None]
    room = cv2.GaussianBlur(c[1090:1150, 270:650].mean((0, 1))[None, None], (1, 1), 0); wall = wall / wall.mean((0, 1)) * room; o = mix(o, wall * 1.05 * fade, m * np.clip((YY - DECK + 6) / 26, 0, 1))
    # everything below the line has been under water before: darker, green, with a crust on top
    rng = np.random.default_rng(4); edge = MARK + cv2.GaussianBlur(rng.normal(size=(1, W)), (0, 0), 7)[0] * 7 + cv2.GaussianBlur(rng.normal(size=(1, W)), (0, 0), 2)[0] * 2; wet = np.clip(YY - edge[None], 0, 1) * m
    v = (o @ np.array([.11, .59, .30]))[..., None]; o = mix(o, v * np.array([1.05, 1.18, .74]) * .92, wet * .8); n = np.clip(.5 + .5 * fbm(H, W, 5, 14), 0, 1)
    line = np.exp(-((YY - edge[None] - 1.5) / 2.6) ** 2) * m * (.45 + .55 * n); o = o + line[..., None] * np.array([92, 104, 88.]); drip = np.exp(-np.clip(YY - edge[None], 0, 99) / 16.) * wet * np.clip(fbm(H, W, 3, 8, 2)[MARK][None].repeat(H, 0), 0, 1.5); o = o + drip[..., None] * np.array([34, 40, 32.])
    # solid stone under the floor, from the courses of the left ledge
    k = c[1262:1360, 84:204]; k = np.hstack([k, k[:, ::-1]]); k = np.vstack([k, k[::-1]]); k = np.tile(k, (1, 3, 1)); f = c.copy(); f[FLOOR + 8:FLOOR + 88, x0 - 4:x1 + 6] = k[:80, :x1 - x0 + 10] * .7
    return mix(o, f, box(x0 - 4, FLOOR + 8, x1 + 6, FLOOR + 88) * 1.)


def tunnel(o):
    """A low passage from the lock out through the right ledge."""
    x1 = LOCK[1]; s = ref(16); wall = back_wall(9); room = shape([(x1 - 3, ROOF), (936, ROOF), (936, FLOOR), (x1 - 3, FLOOR)], .7); dark = np.clip(1 - (XX - x1) / 330, .12, 1)[..., None] * np.clip(.62 + (YY - ROOF) / 420, 0, 1)[..., None]
    o0 = o.copy(); o = mix(o, wall * .62 * dark, room); o = o * (1 - .6 * (np.clip((ROOF + 60 - YY) / 60, 0, 1) * room)[..., None])
    # lintel and sill in the light stone of the vault
    strip = s[611:634, 164:262]
    for y, k in ((ROOF - 10, 1.), (FLOOR + 11, .82)):      # 912 is where the building ends
        g, a, _ = ribbon([(x1 - 6 if k == 1. else LOCK[0] - 4, y), (912, y)], strip, 24); sh = np.roll(cv2.GaussianBlur(a, (0, 0), 6), 9, 0) * (YY > y); o = o * (1 - .55 * sh[..., None]); f = np.clip(1.1 - (XX - x1) / 420, .5, 1)[..., None]; o = mix(o, g * k * f, a)
    # the light of the cave falls in from the far end
    glow = np.clip((XX - 700) / 210, 0, 1) ** 1.8 * room; o = o + glow[..., None] * wall / wall.mean() * np.array([62, 40, 12.])
    n = cv2.GaussianBlur(np.random.default_rng(6).normal(size=(H, 1)), (0, 0), 5).repeat(W, 1) * 60; out = np.clip((XX - 850 + n * .4) / 60, 0, 1); return mix(o, o0, out * out * (3 - 2 * out) * box(660, ROOF + 2, W + 9, FLOOR))


def drain(o):
    """The hole in the floor and the slab around it."""
    x0, x1 = DRAIN; hole = box(x0, FLOOR - 1, x1, 1520, 1.2); o = mix(o, back_wall(9) * .28, hole); s = ref(16); side = s[611:634, 164:262]
    for x in (x0 - 8, x1 + 8):
        g, a, _ = ribbon([(x, FLOOR + 2), (x, 1500)], side, 18); o = mix(o, g * .72, a)
    return o


def arrows(o):
    """Current: three chevrons cut into the ledge above the tunnel."""
    for k in range(3):
        x = 700 + k * 24; c = [(x, 1206), (x + 14, 1220), (x, 1234)]; m = np.zeros((H, W), np.uint8); cv2.polylines(m, [np.int32(np.array(c) * 16)], False, 255, 6, cv2.LINE_AA, 4); m = cv2.GaussianBlur(m / 255., (0, 0), .7)
        o = o * (1 - .8 * np.roll(m, (-2, -1), (0, 1))[..., None]); o = mix(o, np.array([150, 176, 160.]) * (.7 + .3 * np.clip(fbm(H, W, 3, 5), -1, 1))[..., None], m * .95)
    return o


def hall():
    c, a = body(); a = np.maximum(a, box(LOCK[0], 1190, LOCK[1], 1505)); a = np.maximum(a, box(660, ROOF, 912, FLOOR + 1)); a = np.maximum(a, box(660, FLOOR, 912, 1505)); o = arrows(drain(tunnel(lock(c)))); L = Layer(); L.put(o, a); T = upper()
    sh = np.clip(1 - (YY - 522) / 70, 0, 1) * (YY > 515) * box(150, 500, 790, 640, 4); L.c *= (1 - .6 * sh)[..., None]; L.put(T.rgb(), T.a)
    s = ref(16); slab, sa, _ = ribbon([(84, 517), (236, 517)], s[611:634, 164:262], 27)
    for k, dx in ((1, 0), (-1, 940)): g, ga = place(slab, sa, [[k, 0, dx], [0, 1, 0]]); L.put(g, ga)
    return L


def tank():
    """The painted water of the blue vault."""
    s = ref(16); im = np.roll(s, 0, 0); r = shape([(161, 330), (419, 330), (419, 474), (161, 474)], .6); b, r_ = s[..., 0], s[..., 2]
    im[466:474] = im[458:466][::-1]; col = np.array([YY[:, x][(YY[:, x] > 330) & (b[:, x] > 135)].min() if ((YY[:, x] > 330) & (YY[:, x] < 470) & (b[:, x] > 135)).any() else 345 for x in range(W)]); col = cv2.GaussianBlur(col[None].astype(float), (0, 0), 2)[0]
    a = r * np.clip(YY - col[None] + 1.5, 0, 1); box_ = (slice(330, 474), slice(161, 420)); save(D + 'tank.png', im[box_], a[box_])


def pool():
    """The water of the full lock: the crocodile board's tank, stretched to fit."""
    w = load('art/level_13/water.png'); print('pool source', w.shape); return w


ROPE = None


def rope(length=240, h=20):
    """A twisted rope lying down."""
    Y, X = np.mgrid[0:h, 0:length].astype(float); v = (Y - (h - 1) / 2) / (h / 2); tw = np.mod(X / 15. + v * .55 + .12 * np.sin(v * 3), 1.); strand = np.sin(tw * np.pi) ** .6; l = (.35 + .75 * strand) * (1.05 - .5 * v) * np.sqrt(np.clip(1.08 - v * v, 0, 1)); n = fbm(h, length, 2, 5, 2)
    return np.clip(np.array([88, 138, 176.]) * (l * (1 + .07 * n))[..., None], 0, 255)


def log():
    """One log of the raft: the sawn end, the bark on top of it, a turn of rope."""
    k = 4; w, h = 36 * k, 60 * k; Y, X = np.mgrid[0:h, 0:w].astype(float); cx, cy, R = 18 * k, 41 * k, 16.4 * k; out = []
    for n in range(3):
        r = np.random.default_rng(30 + n); th = np.arctan2(Y - cy, X - cx); d = np.hypot(X - cx, Y - cy); wob = sum(r.uniform(.006, .02) * np.cos((j + 2) * th + r.uniform(0, 6.3)) for j in range(5)); lim = R * (1 + wob); top = cy - 33 * k
        # bark of the body that lies behind the sawn end
        bark = np.rot90(grain(400, w, 7 + n, (50, 76, 112)), 1)[:h]; side = (X - cx) / R; body = np.clip(R * np.sqrt(1.) - np.abs(X - cx) + .5, 0, 1) * (Y > top + (np.abs(side) ** 2) * 5 * k) * (Y < cy); f = fbm(h, w, 7, 50 + n, 3); c = bark * np.clip(1.25 - .75 * np.abs(side + .25) ** 1.5 - .15 * side + .13 * f, .15, 1.5)[..., None]; c = c * (1.15 + .35 * np.clip((Y - top) / (20 * k), 0, 1))[..., None]
        # rope over the bark
        ry = cy - 25 * k + side ** 2 * 5 * k; strip = rope(w, 5 * k + 1); rv = np.clip((Y - ry) + 2.5 * k, 0, 5 * k).astype(int); rc = strip[rv, X.astype(int)]; ra = np.clip(2.6 * k - np.abs(Y - ry) + .5, 0, 1) * body; sh = np.clip(1 - np.abs(Y - ry - 3 * k) / (2.5 * k), 0, 1) * body; c = c * (1 - .6 * sh)[..., None]; c = mix(c, rc, ra)
        # sawn end: bark rim, rings around an off-centre heart, two dry cracks
        hx, hy = cx + r.uniform(-2, 2) * k, cy + r.uniform(-2, 2) * k; e = d / lim; q = np.hypot(X - hx, Y - hy) / (R * .9) + .03 * f; ring = .5 + .5 * np.cos(q * 2 * np.pi * 3.6 + r.uniform(0, 6)); face = np.array([70, 122, 176.]) * (1.16 - .46 * ring - .22 * q)[..., None]
        for j in range(3):
            ta = r.uniform(0, 6.3); off = np.abs(np.sin(th - ta)) * d; crack = np.clip(1 - off / (.55 * k), 0, 1) * (np.cos(th - ta) > 0) * (d < R * r.uniform(.45, .85)); face = face * (1 - .6 * crack)[..., None]
        shade = np.clip(1.08 - .42 * (Y - cy) / R - .20 * (X - cx) / R + .05 * f, .3, 1.4); rim = np.clip((e - .80) / .06, 0, 1); face = mix(face, np.array([26, 42, 66.]) * np.ones((h, w, 1)) * (1.1 + .25 * f)[..., None], rim) * shade[..., None]
        ends = np.clip((lim - d) + .5, 0, 1); low = np.clip(lim + 1.2 * k - d + .5, 0, 1); c = c * (1 - .7 * low * (Y < cy + R))[..., None]; a = np.maximum(body, ends); c = mix(c, face, ends); s = lambda v: cv2.resize(v, (36, 60), interpolation=cv2.INTER_AREA); al = s(a); out.append(np.dstack([s(c * a[..., None]) / np.maximum(al, 1e-3)[..., None], al * 255]))
    o = np.hstack(out); save(D + 'log.png', o[..., :3], o[..., 3] / 255)


def strap():
    """The rope around the bundle with the two ends that go up to the rod."""
    st = rope(); L = Layer(); cx, cy = 200, 200; r = 17; hexa = []
    for t in np.linspace(0, 2 * np.pi, 361):      # hull of the seven outer logs
        n = np.array([np.cos(t), np.sin(t)]); best = max(((x, y) for y, row in ((-29, 3), (0, 4), (29, 3)) for x in [(-(row - 1) / 2 + i) * 34 for i in range(row)]), key=lambda p: p[0] * n[0] + p[1] * n[1]); hexa.append((cx + best[0] + n[0] * (r + 1.5), cy + best[1] + n[1] * (r + 1.5)))
    for side in (-1, 1):
        g, a, _ = ribbon([(cx + side * 38, cy - 92), (cx + side * 36, cy - 44)], st, 6); L.put(g * .3, np.roll(cv2.GaussianBlur(a, (0, 0), 1.5), 1, 1) * .5); L.put(g, a)
    g, a, _ = ribbon(hexa, st, 6); L.put(g * .2, cv2.GaussianBlur(cv2.dilate(a, np.ones((3, 3))), (0, 0), 1.2) * .6); L.put(g, a); b = (slice(100, 256), slice(120, 280)); save(D + 'strap.png', L.rgb()[b], L.a[b])


def mouth():
    """The outer stones once more, to stand in front of the water that leaves the tunnel."""
    c, _ = body(); n = cv2.GaussianBlur(np.random.default_rng(6).normal(size=(H, 1)), (0, 0), 5).repeat(W, 1) * 60; out = np.clip((XX - 850 + n * .4) / 60, 0, 1); a = out * out * (3 - 2 * out) * box(660, ROOF + 2, W + 9, FLOOR); save(D + 'mouth.png', c[ROOF:FLOOR, 846:916], a[ROOF:FLOOR, 846:916])


def iron_parts():
    """Shutter of the drain and the socket for the hanging stone."""
    g = iron(); q = cv2.resize(g[:, 40:200], (55, 12), interpolation=cv2.INTER_AREA) * 1.45; a = shape([(0, 1), (54, 1), (54, 10), (52, 11), (1, 11), (0, 10)], .4, (12, 55)); q[0:2] = q[0:2] * .5 + 60; save(D + 'shutter.png', q, a)
    w, h = 74, 26; c = cv2.resize(g[:, 60:250], (w, h), interpolation=cv2.INTER_AREA) * 1.5; a = shape([(3, 0), (18, 0), (22, 11), (52, 11), (56, 0), (71, 0), (73, 25), (1, 25)], .5, (h, w)); c[:2] += 50; c[11:13, 20:54] = 18; save(D + 'socket.png', c, a)
    ch = level_106.chain(105, 11); save(D + 'hanger.png', ch[..., :3], ch[..., 3] / 255)


if __name__ == '__main__':
    L = hall(); a = L.a * np.clip((1512 - YY) / 12, 0, 1); save(D + 'hall.png', L.rgb()[170:1515], a[170:1515]); tank(); pool(); log(); strap(); mouth(); iron_parts(); preview([(L.rgb(), a)], 170, 1515, vista=False, gamma=.65)
