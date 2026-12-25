"""The four windows of the last arch, one for every hidden diamond. Together they
are one sunrise in coloured glass. Writes to art/finale/: glass_0 to glass_3, their
clear versions, and the brass leads between them. All lie on one sheet, whose middle
is the middle of the arch and whose foot is the ledge.
The leads of neighbouring panes never meet, so that nothing crosses the brass."""
from catchers import *
OUTM = 'art/finale/'
W_, H_, K = 470, 450, 2          # the opening of the arch, units
SPRING, RISE = 244., 206.        # rows of the sheet, from its foot and its top
SUN = (324., 266.)
PANES = [(14, 112), (126, 230), (240, 344), (358, 456)]
SIGNS = [
    [[(22, 15), (22, 28)] + arc_pts(30, 28, 8, 8, 180, 0, 14) + [(38, 15)], [(30, 37), (30, 46)]],
    [arc_pts(30 + 9 * np.cos(q), 30 + 9 * np.sin(q), 4.4, 4.4, 0, 360, 20) for q in (-np.pi / 2, np.pi / 6, np.pi * 5 / 6)],
    [[(19, 38), (22, 32), (23, 24)] + arc_pts(30, 23, 7, 8, 180, 360, 14) + [(38, 32), (41, 38)], [(18, 39), (42, 39)], [(29, 45), (31, 45)]],
    [[(30 + (2 + 14 * t) * np.cos(t * 11.5), 30 + (2 + 14 * t) * np.sin(t * 11.5)) for t in np.linspace(0, 1, 60)]]]
MEDAL = [(63, 214), (178, 128), (292, 128), (407, 214)]


def glass():
    X, Y, _ = field(W_, H_, K); x = X - W_ / 2; top = SPRING - RISE * np.sqrt(np.clip(1 - (x / 235.) ** 2, 0, 1)); base = {}
    d, ang = np.hypot(X - SUN[0], Y - SUN[1]), np.degrees(np.arctan2(SUN[1] - Y, X - SUN[0])); n = fbm(H_ * K, W_ * K, 60, 4, 11)
    clear_lead = np.zeros(X.shape)
    for i, (x0, x1) in enumerate(PANES):
        edge = np.minimum(np.minimum(X - x0, x1 - X), np.minimum(Y - top - 11, H_ - 5 - Y)); pane = np.clip(edge * K, 0, 1)
        rings = np.array([34., 78, 132, 190, 262, 340]) + (0, 21, -13, 9)[i]; ring = np.searchsorted(rings, d); near = np.min([np.abs(d - r) for r in rings], 0); wide = np.choose(np.clip(ring, 0, 6), [360, 60, 36, 30, 24, 20, 18]); a = ang + ring * wide * .5 + i * 7; seg = np.floor(a / wide); side = np.abs(np.mod(a / wide + .5, 1) - .5) * wide * np.pi / 180 * d
        hue = np.mod(seg * 7 + ring * 3 + i, 5) / 4.; t = np.clip(d / 300., 0, 1)
        sky = np.stack([np.interp(t, [0, .25, .55, 1], q) for q in ([150, 70, 84, 150], [240, 178, 98, 62], [255, 250, 232, 138])], 2) * (.80 + .34 * hue)[..., None]
        lift = (0, 11, -7, 8)[i]; hill1 = 330 + lift + 16 * np.sin(X / 46. + 1) + 8 * np.sin(X / 21.); hill2 = 372 - lift + 13 * np.sin(X / 58. + 3); far, close = Y > hill1, Y > hill2
        c = np.where(far[..., None], np.array([150., 120, 58]) * (.86 + .2 * n)[..., None], sky); c = np.where(close[..., None], np.array([104., 84, 30]) * (.86 + .25 * n)[..., None], c)
        lead = np.where(far, 9., np.minimum(near, np.where(ring > 0, side, 9.))); lead = np.minimum(lead, np.minimum(np.abs(Y - hill1), np.abs(Y - hill2))); lead = np.minimum(lead, np.maximum(edge, 0) + .2)
        mx, my = MEDAL[i]; r = np.hypot(X - mx, Y - my); c = np.where((r < 30)[..., None], np.array([120., 62, 24]) * (1.25 - r / 60)[..., None], c); lead = np.where(r < 30, 9., lead); lead = np.minimum(lead, np.abs(r - 30))
        line = np.clip((1.9 - lead) * K * .6, 0, 1); shine = 1 + .16 * n + .30 * np.exp(-((X - x0 - 16 - (Y - 100) * .06) / 7.) ** 2); c = c * shine[..., None]; c = c * (1 - .86 * line)[..., None]
        cut = np.zeros(X.shape); light = np.zeros(X.shape)
        for pts in SIGNS[i]:
            m, l = bent([(mx + (p - 30) * 1.12, my + (q - 30) * 1.12) for p, q in pts], 2.5, W_, H_, K); light = np.where(m > cut, l, light); cut = np.maximum(cut, m)
        c = mix(c, tint(light, *BRASS), cut); save(OUTM + f'glass_{i}.png', np.clip(c, 0, 255), pane * .94)
        clear_lead = np.maximum(clear_lead, pane * np.clip((1.4 - np.abs(r - 30)) * K, 0, 1) * .5 + pane * cut * .42)
    save(OUTM + 'glass_clear.png', np.full(X.shape + (3,), 1.) * np.array([96., 110, 150]), np.clip(clear_lead, 0, 1))
    frame, g = np.zeros(X.shape), np.zeros(X.shape)
    for q in (119, 235, 351):
        t0 = SPRING - RISE * np.sqrt(1 - ((q - 235) / 235.) ** 2) + 9; m, l = bent([(q, t0), (q, H_ - 2)], 4.6, W_, H_, K); g = np.where(m > frame, l, g); frame = np.maximum(frame, m)
    m, l = bent([(6, H_)] + [(235 - 229 * np.cos(q), SPRING - (RISE - 5) * np.sin(q)) for q in np.linspace(0, np.pi, 60)] + [(464, H_)], 4., W_, H_, K); g = np.where(m > frame, l, g); frame = np.maximum(frame, m)
    save(OUTM + 'glass_leads.png', tint(g * .8, *BRASS), frame)


if __name__ == '__main__': glass()
