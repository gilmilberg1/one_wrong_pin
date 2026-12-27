"""Cuts the owner's three paintings of the home screen into the layers of art/home/.

    python3 tools/home/paint.py            all layers
    godot --headless --path . --import     afterwards

Needs numpy, scipy, pillow and opencv. Every place below is a pixel of the painting,
756 x 1344, and scripts/home_screen.gd uses the same pixels. The script prints the
corner of every cut-out, they stand in HomeScreen.PLACES.
"""
import os
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
OUT = os.path.join(ROOT, "art", "home")
REF = os.path.join(ROOT, "references")
W, H = 756, 1344
# The painting is continued by this much, for tall and for wide screens.
SIDE, ABOVE, BELOW = 150, 200, 200


def load(name):
    return cv2.imread(os.path.join(REF, name)).astype(float)


def save(name, colour, alpha=None, place=None):
    picture = colour if alpha is None else np.dstack([colour, alpha * 255])
    cv2.imwrite(os.path.join(OUT, name + ".png"), picture.clip(0, 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print('\t"%s": Vector2%s, # %s' % (name, place or (0, 0), picture.shape[1::-1]))


def cut(name, colour, alpha, pad=2):
    """Save only the part that is there, and print where it belongs."""
    ys, xs = np.where(alpha > 0.004)
    y0, y1, x0, x1 = max(0, ys.min() - pad), ys.max() + 1 + pad, max(0, xs.min() - pad), xs.max() + 1 + pad
    save(name, colour[y0:y1, x0:x1], alpha[y0:y1, x0:x1], (int(x0), int(y0)))


def blend(under, over, alpha):
    alpha = alpha[..., None] if alpha.ndim == 2 else alpha
    return under * (1 - alpha) + over * alpha


def polygon(points, blur=1.0, shape=(H, W)):
    mask = np.zeros((shape[0] * 4, shape[1] * 4), np.uint8)
    cv2.fillPoly(mask, [np.array([(int(x * 4), int(y * 4)) for x, y in points])], 255)
    mask = cv2.resize(mask, shape[::-1], interpolation=cv2.INTER_AREA) / 255.0
    return cv2.GaussianBlur(mask, (0, 0), blur) if blur else mask


target, empty, sheet = load("home/target.jpg"), load("home/empty.jpg"), load("home/miner-sheet.jpg")


# --- the miner, four moods, with his backpack and crate ---------------------------
SIZE, CORNER = 0.72, (12, 772)


def miner(i):
    c = sheet[(i // 2) * 512:(i // 2 + 1) * 512, (i % 2) * 512:(i % 2 + 1) * 512]
    spill = np.minimum(c[..., 0], c[..., 2]) - c[..., 1]
    key = np.clip((spill - 20) / 215, 0, 1)
    back = spill > 150
    zone = nd.binary_dilation(back, iterations=3) | (spill > 95)
    alpha = np.where(zone, 1 - key, 1.0)
    alpha = np.where(spill > 226, 0, alpha)
    flat = np.array([255.0, 0, 255.0])
    colour = np.clip((c - flat * (1 - alpha[..., None])) / np.maximum(alpha, 0.2)[..., None], 0, 255)
    near = nd.binary_dilation(back, iterations=6)
    left = np.minimum(colour[..., 0], colour[..., 2]) - colour[..., 1]
    fix = near & (left > 0)
    colour[fix, 0] -= left[fix]
    colour[fix, 2] -= left[fix]
    # Half covered pixels of the outline take the ink of the outline, not a red rim. The
    # steam over the cup and the wet shine are light and stay as they are.
    rim = near & (key > 0.08) & (alpha > 0) & (nd.distance_transform_edt(~(alpha > 0.97)) < 4) & (colour.mean(2) < 150)
    colour[rim] = colour[rim] * 0.25 + np.array([22, 28, 44]) * 0.75
    small = (int(512 * SIZE), int(512 * SIZE))
    soft = cv2.resize(np.dstack([colour * alpha[..., None], alpha]), small, interpolation=cv2.INTER_AREA)
    colour, alpha = soft[..., :3] / np.maximum(soft[..., 3:], 1e-3), soft[..., 3]
    # What is left of the magenta in the dark outline. Browns have less blue than green.
    rim = (nd.distance_transform_edt(alpha > 0.5) < 5) & (colour[..., 2] > colour[..., 1]) & (colour[..., 1] < 90)
    colour[..., 0] = np.where(rim, np.minimum(colour[..., 0], colour[..., 1]), colour[..., 0])
    colour[..., 2] = np.where(rim, np.minimum(colour[..., 2], colour[..., 1] * 1.7 + 8), colour[..., 2])
    return colour, alpha


def miners():
    for i, name in enumerate(["miner_calm", "miner_sip", "miner_shock", "miner_soaked"]):
        colour, alpha = miner(i)
        full, mask = np.zeros((H, W, 3)), np.zeros((H, W))
        h, w = alpha.shape
        h = min(h, H - CORNER[1])
        full[CORNER[1]:CORNER[1] + h, CORNER[0]:CORNER[0] + w] = colour[:h]
        mask[CORNER[1]:CORNER[1] + h, CORNER[0]:CORNER[0] + w] = alpha[:h]
        mask[mask < 0.02] = 0
        cut(name, full, mask)


def lids():
    """Closed eyes for the soaked miner. He opens them to look at the player."""
    k, (left, top) = 8, (240, 108)
    w, h = 68, 30
    c, a = np.zeros((h * k, w * k, 3)), np.zeros((h * k, w * k))
    skin = sheet[512 + 118:512 + 121, 512 + 256:512 + 262].mean((0, 1))
    for x, y, rx, ry in [(258.0, 125.0, 10.6, 5.2), (292.7, 124.8, 8.7, 4.7)]:
        at = (int((x - left) * k), int((y - top) * k))
        one = np.zeros_like(a)
        cv2.ellipse(one, at, (int(rx * k), int(ry * k)), 0, 0, 360, 1, -1, cv2.LINE_AA)
        rows = np.linspace(0.86, 1.10, h * k)[:, None, None]
        c = blend(c, np.broadcast_to(skin, c.shape) * rows, one)
        lash = np.zeros_like(a)
        cv2.ellipse(lash, at, (int((rx - 0.6) * k), int((ry - 1.2) * k)), 0, 14, 166, 1, int(1.7 * k), cv2.LINE_AA)
        c = blend(c, np.array([22, 28, 44.0]), lash)
        a = np.maximum(a, np.maximum(one, lash))
    move = np.float32([[SIZE / k, 0, CORNER[0] + left * SIZE], [0, SIZE / k, CORNER[1] + top * SIZE]])
    f = 6
    soft = cv2.warpAffine(cv2.GaussianBlur(np.dstack([c * a[..., None], a]), (0, 0), 4), move * f, (W * f // 2, H * f)[:2], flags=cv2.INTER_LINEAR)
    soft = cv2.resize(soft, (W // 2, H), interpolation=cv2.INTER_AREA)
    whole = np.zeros((H, W, 4))
    whole[:, :W // 2] = soft
    cut("lids", whole[..., :3] / np.maximum(whole[..., 3:], 1e-3), np.where(whole[..., 3] < 0.02, 0, whole[..., 3]))


# --- the fire, when it is out ----------------------------------------------------------
PIT = [(362, 1089), (376, 1085), (390, 1083), (404, 1082), (420, 1082), (436, 1085), (450, 1092), (448, 1099), (434, 1101), (426, 1108), (419, 1109), (404, 1104),
       (392, 1106), (383, 1113), (379, 1105), (366, 1101), (358, 1096)]


def fire_pit(c):
    """His logs lay across each other, which the owner never wants to see. They go, a stone
    closes the ring behind, and three burnt ones lie side by side in the ashes."""
    logs = np.zeros((H, W), np.uint8)
    cv2.fillPoly(logs, [np.array([(380, 1075), (386, 1062), (396, 1062), (406, 1068), (413, 1061), (426, 1066), (425, 1077), (419, 1088), (386, 1088)])], 255)
    log = polygon([(357, 1095), (376, 1086), (394, 1080), (398, 1084), (396, 1090), (384, 1097), (370, 1103), (361, 1102)], 0.6)
    was = c.copy()
    c = cv2.inpaint(c.astype(np.uint8), logs, 6, cv2.INPAINT_TELEA).astype(float)
    # The stones behind are whole on their outer side. Mirrored, they are whole all round.
    stones, body = was.copy(), np.zeros((H, W))
    stones[:, 379:395] = was[:, 363:379][:, ::-1]
    stones[:, 416:431] = was[:, 431:446][:, ::-1]
    for x in (379, 403, 430):
        cv2.ellipse(body, (x, 1079), (14 if x != 430 else 13, 12), 0, 0, 360, 1, -1, cv2.LINE_AA)
    stones[:, 389:417] = stones[:, 365:393]
    c = blend(c, stones, cv2.GaussianBlur(body, (0, 0), 0.6))
    ash = polygon(PIT, 1.0)
    grain = cv2.GaussianBlur(np.random.default_rng(4).normal(size=(H, W)), (0, 0), 1.3)
    c = blend(c, np.array([30, 34, 42.0]) * (1 + 0.9 * grain)[..., None], ash)
    for dx, dy, tone in [(46, -4, 0.62), (25, 1, 0.76), (3, 0, 0.66)]:
        move = np.float32([[1, 0, dx], [0, 1, dy]])
        shape = cv2.warpAffine(log, move, (W, H)) * ash
        dark = cv2.GaussianBlur(cv2.warpAffine(log, np.float32([[1, 0, dx], [0, 1, dy + 3]]), (W, H)), (0, 0), 1.5) * ash
        c *= 1 - 0.6 * dark[..., None]
        c = blend(c, cv2.warpAffine(was, move, (W, H)) * tone, shape)
    return c


# --- the scenery without him ------------------------------------------------------
def scenery():
    # His backpack is on the sheet, so the one in the scenery goes.
    pack = np.zeros((H, W), np.uint8)
    cv2.fillPoly(pack, [np.array([(60, 1050), (76, 1012), (120, 1004), (160, 1022), (174, 1100), (168, 1128), (66, 1128)])], 255)
    clean = cv2.inpaint(empty.astype(np.uint8), pack, 9, cv2.INPAINT_TELEA).astype(float)
    # His shadow on the ground.
    shade = np.zeros((H, W))
    cv2.ellipse(shade, (185, 1112), (125, 16), 0, 0, 360, 0.55, -1)
    clean *= 1 - cv2.GaussianBlur(shade, (0, 0), 7)[..., None]
    clean = fire_pit(clean)
    top = cv2.resize(clean[1:104][::-1], (W, ABOVE), interpolation=cv2.INTER_AREA)
    top = cv2.GaussianBlur(top, (0, 0), 7)
    tall = np.concatenate([top, clean, clean[-BELOW - 1:-1][::-1]], 0)
    wide = np.concatenate([tall[:, 1:SIDE + 1][:, ::-1], tall, tall[:, -SIDE - 1:-1][:, ::-1]], 1)
    rows = np.arange(wide.shape[0]) - ABOVE
    cols = np.arange(wide.shape[1]) - SIDE
    dark = 0.22 + 0.78 * np.clip((rows + 100) / 330.0, 0, 1)
    dark *= 0.30 + 0.70 * np.clip((H + 70 - rows) / 150.0, 0, 1)
    wide *= dark[:, None, None]
    wide *= (0.35 + 0.65 * np.clip(np.minimum(cols + 90, W + 90 - cols) / 90.0, 0, 1))[None, :, None]
    save("scene", wide, None, (-SIDE, -ABOVE))
    return clean


# --- tank -------------------------------------------------------------------------
BOWL = [(160, 470), (200, 455), (300, 443), (460, 443), (560, 455), (594, 470), (590, 505), (570, 545), (538, 583), (495, 615),
        (430, 638), (378, 642), (320, 638), (265, 617), (218, 585), (185, 545), (166, 505)]
STONE = [(262, 622), (334, 642), (328, 714), (276, 704), (226, 676)]


def tank():
    mask = np.zeros((H, W), np.uint8)
    cv2.fillPoly(mask, [np.array(BOWL)], 1)
    bowl = cv2.GaussianBlur(cv2.dilate(mask, np.ones((7, 7))).astype(float), (0, 0), 1.2)
    bricks = cv2.imread(os.path.join(ROOT, "art/level_101/wall.png")).astype(float)[60:560, 150:670]
    wall = np.zeros((H, W, 3))
    wall[430:660, 140:620] = cv2.resize(bricks, (480, 230), interpolation=cv2.INTER_AREA) * 2.1 + np.array([14, 10, 6.0])
    rows = np.mgrid[0:H, 0:W][0]
    wall *= np.clip(1.15 - 0.5 * (rows - 440) / 200, 0.3, 1.2)[..., None]
    cut("tank_dry", wall, bowl)
    cut("tank_water", empty, bowl)
    top = np.zeros((80, 440))
    cv2.ellipse(top, (220, 38), (217, 36), 0, 0, 360, 1, -1, cv2.LINE_AA)
    save("tank_top", empty[440:520, 158:598], cv2.GaussianBlur(top, (0, 0), 1.0), (158, 440))
    stone = polygon(STONE, 0.7)
    cut("stone", empty, stone)
    cut("hole", np.broadcast_to(np.array([26, 18, 12.0]), empty.shape), polygon(STONE, 1.0) * 0.97)
    # How wide the bowl is at every tenth row, for the surface of the falling water.
    half = [int(np.sum(bowl[y] > 0.5)) for y in range(470, 641, 10)]
    print("\t# WIDTHS from row 470 on:", half)


# --- what moves -------------------------------------------------------------------
def movers():
    rod = [(82, 676), (94, 663), (584, 660), (584, 656), (598, 656), (599, 661), (628, 661), (628, 688), (599, 690), (597, 694), (584, 694), (584, 688), (94, 687)]
    yy, xx = np.mgrid[0:H * 4, 0:W * 4][0] / 4.0, np.mgrid[0:H * 4, 0:W * 4][1] / 4.0
    far = np.hypot(xx - 663, yy - 676)
    ring = cv2.resize(((far < 58) & (far > 37.6)).astype(np.float32), (W, H), interpolation=cv2.INTER_AREA)
    pin = cv2.GaussianBlur(np.maximum(polygon(rod, 0), ring).astype(float), (0, 0), 0.6)
    cut("pin", target, pin)
    # The crocodile with the water that touches him, fading out all round.
    crocodile = np.zeros((H, W))
    cv2.ellipse(crocodile, (606, 998), (148, 52), 0, 0, 360, 1, -1)
    # Ripples of the two paintings meet inside the fade.
    crocodile = cv2.GaussianBlur(crocodile, (0, 0), 13) * (np.mgrid[0:H, 0:W][1] < W)
    cut("crocodile", target, np.where(crocodile < 0.01, 0, crocodile))
    # A lid in the colours round his eye, with a dark lash line.
    lid = np.zeros((28 * 4, 34 * 4, 4))
    skin = np.array([74, 142, 112.0])
    body = np.zeros(lid.shape[:2])
    cv2.ellipse(body, (17 * 4, 13 * 4), (int(12.3 * 4), int(8.6 * 4)), -12, 0, 360, 1, -1, cv2.LINE_AA)
    rows = np.linspace(1.12, 0.72, lid.shape[0])[:, None, None]
    colour = np.broadcast_to(skin, (*lid.shape[:2], 3)) * rows
    line = np.zeros(lid.shape[:2])
    cv2.ellipse(line, (17 * 4, 13 * 4), (int(11.6 * 4), int(7.6 * 4)), -12, 12, 168, 1, 7, cv2.LINE_AA)
    colour = blend(colour, np.array([20, 34, 26.0]), line * 0.9)
    colour = cv2.resize(colour, (34, 28), interpolation=cv2.INTER_AREA)
    save("lid", colour, cv2.GaussianBlur(cv2.resize(body, (34, 28), interpolation=cv2.INTER_AREA), (0, 0), 0.7), (590, 963))
    # Flames: only what the fire adds to the scenery, to be laid over it as light.
    fire = np.clip(target - empty, 0, 255)
    fade = np.zeros((H, W))
    cv2.ellipse(fade, (402, 1030), (92, 118), 0, 0, 360, 1, -1)
    fire *= cv2.GaussianBlur(fade, (0, 0), 16)[..., None]
    fire[fire.max(2) < 5] = 0
    solid = np.clip((target.max(2) - 118) / 70, 0, 1) * np.clip((target[..., 2] - target[..., 0] - 60) / 60, 0, 1)
    solid *= cv2.GaussianBlur(fade, (0, 0), 6)
    region = np.zeros((H, W)); region[950:1095, 340:466] = 1
    # The white heart of the fire is as blue as it is red, and no hole.
    solid = np.maximum(solid * region, nd.binary_fill_holes(solid * region > 0.5))
    solid = cv2.GaussianBlur(solid, (0, 0), 0.7)
    # While it burns, the glowing logs are those of his first picture.
    cut("fire", target, np.maximum(solid, polygon(PIT, 1.5)))
    glow = cv2.resize(fire[900:1160, 280:530], (125, 130), interpolation=cv2.INTER_AREA)
    save("fire_glow", cv2.GaussianBlur(glow, (0, 0), 3), None, (280, 900))


# --- light round what can be pressed ----------------------------------------------
def halos():
    chest = [(273, 866), (277, 852), (292, 848), (348, 846), (369, 853), (371, 868), (363, 894), (382, 901), (381, 943), (320, 950), (284, 932), (284, 898)]
    crocodile = [(491, 1003), (496, 991), (530, 985), (553, 975), (563, 959), (576, 956), (590, 962), (612, 957), (630, 967), (660, 969), (690, 975), (712, 984),
                 (724, 1000), (700, 1018), (640, 1027), (560, 1031), (500, 1024)]
    # His backpack to the pixel, handle and side strap too. It is drawn over the miner,
    # so that the light goes all the way round.
    pack = [(118, 338), (138, 340), (141, 330), (153, 326), (164, 328), (171, 336), (175, 345), (192, 350), (200, 357), (203, 368), (203, 378), (207, 396),
            (214, 420), (220, 444), (221, 460), (218, 471), (210, 479), (199, 479), (190, 486), (168, 491), (148, 492), (124, 488), (100, 482), (86, 475),
            (80, 466), (72, 458), (72, 442), (76, 428), (79, 416), (87, 410), (92, 396), (96, 387), (93, 376), (99, 364), (106, 349), (110, 341)]
    pack = [(CORNER[0] + x * SIZE, CORNER[1] + y * SIZE) for x, y in pack]
    for name, points in {"chest": chest, "crocodile": crocodile, "pack": pack}.items():
        body = polygon(points, 1.8)
        big = cv2.dilate(body, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
        light = np.clip(cv2.GaussianBlur(big, (0, 0), 6) * 1.5 + cv2.GaussianBlur(big, (0, 0), 18) * 1.1, 0, 1) * (1 - body * 0.94)
        light = np.clip(light * 0.8 + cv2.GaussianBlur(np.clip(big - body, 0, 1), (0, 0), 0.9) * 0.55, 0, 1)
        tint = np.array([120, 208, 255.0])
        if name == "pack":
            # Leather, wood and sand are nearly as yellow as the light. A stronger, purer
            # rim looks there as the others do on blue.
            wide = cv2.dilate(body, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11)))
            rim = cv2.GaussianBlur(np.clip(wide - body, 0, 1), (0, 0), 1.0)
            light = np.clip(cv2.GaussianBlur(wide, (0, 0), 7) * (1 - body * 0.98) * 0.74 + rim * 1.0, 0, 1)
            tint = np.array([104, 220, 255.0])
        light[light < 0.01] = 0
        cut("halo_" + name, np.broadcast_to(tint, (H, W, 3)), light)


# --- signs, from the plank on his sheet of moving pieces ---------------------------
def signs():
    s = load("bonus/9-moving-pieces.jpg")[560:720, 430:860]
    spill = np.minimum(s[..., 0], s[..., 2]) - s[..., 1]
    parts, count = nd.label(spill < 60)
    body = nd.binary_fill_holes(parts == 1 + np.argmax(nd.sum(spill < 60, parts, range(1, count + 1))))
    ys, xs = np.where(body)
    s, body = s[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy(), body[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    edge = ~nd.binary_erosion(body, iterations=3) & (np.minimum(s[..., 0], s[..., 2]) - s[..., 1] > -20)
    s[edge] = np.array([21, 34, 53])
    alpha = cv2.GaussianBlur(nd.binary_erosion(body).astype(float), (0, 0), 0.7)
    board = np.dstack([s, alpha])[6:]
    # The two pegs of the plank go: both ends, and the middle stretched between them.
    end, high = 54, board.shape[0]
    for name, width in {"vault": 204, "disasters": 224, "bonus": 164, "levels": 184}.items():
        lap = 22
        middle = cv2.resize(board[:, 86:286], (width - 2 * end + 2 * lap, high), interpolation=cv2.INTER_CUBIC)
        fade = np.linspace(0, 1, lap)[None, :, None]
        left, right = board[:, :end], board[:, -end:]
        whole = np.concatenate([left[:, :-lap], left[:, -lap:] * (1 - fade) + middle[:, :lap] * fade, middle[:, lap:-lap],
                                middle[:, -lap:] * (1 - fade) + right[:, :lap] * fade, right[:, lap:]], 1)
        if name in ("disasters", "bonus"):
            whole = whole[:, ::-1]
        save("sign_" + name, whole[..., :3] * 0.92, whole[..., 3])


# --- a rolled map behind the backpack ----------------------------------------------
def scroll():
    k, wide, long = 10, 31, 116
    w, h = int(wide * 1.5) * k, (long + 16) * k
    rng = np.random.default_rng(3)
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    cx, r, top = w / 2, wide * k / 2, 9 * k
    u = (xx - cx) / (r * (1 + 0.02 * np.sin(yy / h * 9)))
    alpha = ((np.abs(u) < 1) & (yy > top) & (yy < h - 6 * k)).astype(float)
    grain = cv2.resize(nd.gaussian_filter(rng.normal(size=(h // k * 2, w // k * 2)), 1.6), (w, h), interpolation=cv2.INTER_CUBIC)
    grain /= grain.std()
    # The lantern stands on the left, the fire burns on the right.
    lit = 0.60 + 0.36 * np.clip(np.cos((u - 0.35) * 1.3), 0, 1) + 0.16 * np.clip(-u - 0.45, 0, 1)
    paper = np.array([100, 170, 224.0])
    c = paper * (lit * (1 + 0.045 * grain))[..., None]
    lap = xx - (cx + r * (0.38 + 0.10 * np.sin(yy / h * 5 + 0.4) + 0.02 * grain))
    c *= (1 - 0.42 * np.exp(-np.clip(lap, 0, None) / (2.6 * k)) * (lap > 0))[..., None]
    c = np.where((np.abs(lap) < 0.45 * k)[..., None], np.array([40, 64, 94.0]), c)
    c += np.exp(-((lap + 1.5 * k) / (1.2 * k)) ** 2)[..., None] * np.array([18, 28, 34])
    for t in np.linspace(0.30, 0.92, 9):
        cv2.ellipse(c, (int(cx - r * (0.42 - 0.22 * np.sin(t * 9))), int(h * t)), (int(1.35 * k), int(2.3 * k)), 20 * np.sin(t * 9 + 1.3), 0, 360, (40, 46, 158), -1, cv2.LINE_AA)
    m = ((xx - cx) / r) ** 2 + ((yy - top) / (r * 0.36)) ** 2
    alpha = np.maximum(alpha, m < 1)
    c = np.where((m < 1)[..., None], np.array([132, 192, 230.0]) * (0.96 - 0.12 * u)[..., None], c)
    turn = np.abs(((np.sqrt(m) * 3.1 - np.arctan2((yy - top) / (r * 0.36), (xx - cx) / r) / (2 * np.pi)) % 1) - 0.5)
    c = np.where(((m < 0.93) & (turn < 0.10))[..., None], np.array([46, 76, 110.0]), c)
    band = h * 0.40 + r * 0.30 * np.sqrt(np.clip(1 - u ** 2, 0, 1))
    red = (np.abs(yy - band) < 2.6 * k) & (np.abs(u) < 1)
    c = np.where(red[..., None], np.array([44, 42, 190.0]) * (lit * 0.95)[..., None], c)
    c = np.where(((np.abs(np.abs(yy - band) - 2.6 * k) < 0.45 * k) & (np.abs(u) < 1))[..., None], np.array([22, 18, 70.0]), c)
    ink = alpha - nd.binary_erosion(alpha > 0, iterations=int(0.9 * k))
    c = np.where((ink > 0)[..., None], np.array([20, 30, 46.0]), c)
    f, a = 3, np.deg2rad(-5)
    s = 0.84 / k * f
    co, si, bx, by = np.cos(a) * s, np.sin(a) * s, w / 2, h - 6
    move = np.float32([[co, -si, 98 * f - co * bx + si * by], [si, co, 1075 * f - si * bx - co * by]])
    soft = cv2.GaussianBlur(np.dstack([c * alpha[..., None], alpha]), (0, 0), 2.4)
    soft = cv2.resize(cv2.warpAffine(soft, move, (W * f, H * f)), (W, H), interpolation=cv2.INTER_AREA)
    cut("scroll", soft[..., :3] / np.maximum(soft[..., 3:], 1e-3), np.where(soft[..., 3] < 0.02, 0, soft[..., 3]))


# --- falling water ------------------------------------------------------------------
def water():
    fall = load("bonus/7-jungle-empty.jpg")[1008:1288, 2:114]
    light = fall.mean(2, keepdims=True) / 255
    fall = np.clip(fall * 0.55 + (np.array([190, 170, 40.0]) * (0.35 + 0.65 * light) + 110 * light ** 3) * 0.45 + light ** 4 * 40, 0, 255)
    # It runs in a circle, so the end fades into the beginning, down and across.
    n = 56
    ramp = np.linspace(0, 1, n)[:, None, None]
    fall[:n] = fall[:n] * ramp + fall[-n:] * (1 - ramp)
    fall = fall[:-n]
    n = 28
    ramp = np.linspace(0, 1, n)[None, :, None]
    fall[:, :n] = fall[:, :n] * ramp + fall[:, -n:] * (1 - ramp)
    fall = fall[:, :-n]
    save("fall", cv2.resize(fall, (128, 256), interpolation=cv2.INTER_CUBIC))
    drop = np.zeros((72, 48))
    cv2.ellipse(drop, (24, 42), (13, 20), 0, 0, 360, 1, -1, cv2.LINE_AA)
    cv2.fillPoly(drop, [np.array([(24, 4), (14, 34), (34, 34)])], 1, cv2.LINE_AA)
    c = np.array([232, 208, 120.0]) * np.linspace(1.08, 0.8, 72)[:, None, None] * np.ones((72, 48, 1))
    cv2.ellipse(c, (19, 38), (4, 8), 12, 0, 360, (255, 252, 244), -1, cv2.LINE_AA)
    save("drop", cv2.resize(c, (16, 24), interpolation=cv2.INTER_AREA), cv2.resize(cv2.GaussianBlur(drop, (0, 0), 1), (16, 24), interpolation=cv2.INTER_AREA))


# --- golden letters -----------------------------------------------------------------
K = 3
RAMP = np.array([[70, 30, 6], [140, 74, 16], [206, 132, 34], [242, 184, 70], [255, 222, 128], [255, 246, 206], [255, 255, 245]], float)


def gold(mask, bevel):
    far = nd.distance_transform_edt(mask > 0.5)
    high = nd.gaussian_filter(np.sin(np.clip(far / bevel, 0, 1) * np.pi / 2) * bevel, 1.2)
    gy, gx = np.gradient(high)
    n = np.dstack([-gx, -gy, np.full_like(high, 0.75)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    lamp = np.array([-0.42, -0.72, 0.56])
    light = n @ (lamp / np.linalg.norm(lamp))
    rows = np.linspace(0, 1, mask.shape[0])[:, None]
    v = np.clip(0.30 + 0.62 * light + 0.10 * (1 - rows) - 0.10 * rows, 0, 1)
    v = np.where(far > bevel * 1.02, v * 0.9 + 0.02 + 0.12 * np.sin(rows * 9 + 0.6), v)
    v = np.clip(v + nd.gaussian_filter(np.random.default_rng(3).normal(size=v.shape), 2.2) * 0.05, 0, 1)
    return np.dstack([np.interp(v, [0, 0.22, 0.42, 0.6, 0.78, 0.92, 1], RAMP[:, i]) for i in range(3)])


def letters(name, mask, bevel, rim, depth):
    mask = np.pad(mask, 70 * K // 2)
    far, colour = nd.distance_transform_edt(mask < 0.5), gold(mask, bevel)
    canvas = np.zeros((*mask.shape, 4))

    def over(c, a):
        a = a[..., None]
        have = canvas[..., 3:]
        both = a + have * (1 - a)
        canvas[..., :3] = np.where(both > 0, (c * a + canvas[..., :3] * have * (1 - a)) / np.maximum(both, 1e-6), 0)
        canvas[..., 3:] = both

    def deep(a, steps):
        out = np.zeros_like(a)
        for i in range(steps):
            out = np.maximum(out, np.roll(a, i, 0))
        return out

    grow, inner = np.clip(rim * K - far + 0.5, 0, 1), np.clip((rim - 2.2) * K - far + 0.5, 0, 1)
    over(np.array([2, 5, 12.0]), nd.gaussian_filter(np.roll(grow, 7 * K, 0), 4.5 * K) * 0.85)
    over(np.array([24, 12, 6.0]), deep(grow, depth * K // 2 + 1))
    over(np.array([92, 46, 14.0]), deep(inner, depth * K // 2 - K))
    over(np.array([44, 22, 10.0]), inner)
    over(colour, np.clip(nd.gaussian_filter(mask, 0.7), 0, 1))
    picture = Image.fromarray(np.dstack([canvas[..., :3], canvas[..., 3] * 255]).clip(0, 255).astype("uint8"))
    picture = picture.crop(picture.getbbox())
    picture = picture.resize((picture.width // K, picture.height // K), Image.LANCZOS)
    picture.save(os.path.join(OUT, name + ".png"), optimize=True)
    print('\t# "%s" %s' % (name, picture.size))


def word(text, size, track=0):
    font = ImageFont.truetype(os.path.join(REF, "home", "Cinzel-Black.ttf"), size * K)
    x, at = 0, []
    for letter in text:
        at.append(x)
        x += font.getlength(letter) + track * K
    picture = Image.new("L", (int(x) + 8 * K, int(size * K * 1.3)), 0)
    draw = ImageDraw.Draw(picture)
    for letter, p in zip(text, at):
        draw.text((p + 4 * K, 0), letter, font=font, fill=255)
    return np.asarray(picture.crop(picture.getbbox())) / 255.0


def standing_pin(high):
    """The I of PIN is a golden pin: ring, plain rod, wide foot. No collar, so it never reads as a cross."""
    high *= K
    ro = int(high * 0.215)
    ri, rod, wide, top = int(ro * 0.56), int(high * 0.115), 2 * ro + 4, int(ro * 0.62)
    picture = Image.new("L", (wide, high + top), 0)
    draw, c = ImageDraw.Draw(picture), wide // 2
    draw.ellipse((c - ro, 0, c + ro, 2 * ro), fill=255)
    draw.ellipse((c - ri, ro - ri, c + ri, ro + ri), fill=0)
    draw.rounded_rectangle((c - rod // 2, 2 * ro - int(ro * 0.25), c + rod // 2, high + top - 2), 4, fill=255)
    draw.rounded_rectangle((c - int(rod * 0.95), high + top - int(high * 0.10), c + int(rod * 0.95), high + top - 1), 8, fill=255)
    return np.asarray(picture) / 255.0


def title():
    p, n = word("P", 196), word("N", 196)
    parts = [p, standing_pin(p.shape[0] // K), n]
    high, gap = max(q.shape[0] for q in parts), 10 * K
    row = np.zeros((high, sum(q.shape[1] for q in parts) + 2 * gap))
    x = 0
    for q in parts:
        row[high - q.shape[0]:, x:x + q.shape[1]] = q
        x += q.shape[1] + gap
    head = word("ONE WRONG", 74, 4)
    both = np.zeros((head.shape[0] + 6 * K + row.shape[0], max(head.shape[1], row.shape[1])))
    x = (both.shape[1] - head.shape[1]) // 2
    both[:head.shape[0], x:x + head.shape[1]] = head
    x = (both.shape[1] - row.shape[1]) // 2
    both[head.shape[0] + 6 * K:, x:x + row.shape[1]] = row
    letters("title", both, 11 * K // 2, 7, 12)
    letters("play", word("PLAY", 110, 6), 8 * K // 2, 6, 9)


def icons():
    n, size = 9, 72
    big = Image.new("L", (size * 8, size * 8), 0)
    draw, c = ImageDraw.Draw(big), size * 4
    for i in range(n):
        a = i / n * 2 * np.pi
        q = lambda r, b: (c + 8 * r * np.sin(a + b), c - 8 * r * np.cos(a + b))
        draw.polygon([q(20, -0.28), q(31, -0.2), q(31, 0.2), q(20, 0.28)], fill=255)
    draw.ellipse((c - 24 * 8, c - 24 * 8, c + 24 * 8, c + 24 * 8), fill=255)
    draw.ellipse((c - 10 * 8, c - 10 * 8, c + 10 * 8, c + 10 * 8), fill=0)
    wheel = np.asarray(big.resize((size, size), Image.LANCZOS)) / 255.0
    save("icon_gear", np.broadcast_to(np.array([196, 222, 237.0]), (size, size, 3)) * np.linspace(1.05, 0.88, size)[:, None, None], wheel)
    # A small house for the way home, drawn like the other icons.
    big = Image.new("L", (size * 8, size * 8), 0)
    draw = ImageDraw.Draw(big)
    p = lambda pts: [(x * 8, y * 8) for x, y in pts]
    draw.polygon(p([(36, 10), (64, 35), (59, 40), (13, 40), (8, 35)]), fill=255)
    draw.rounded_rectangle((17 * 8, 36 * 8, 55 * 8, 61 * 8), 16, fill=255)
    draw.rounded_rectangle((30 * 8, 44 * 8, 42 * 8, 62 * 8), 40, fill=0)
    house = np.asarray(big.resize((size, size), Image.LANCZOS)) / 255.0
    save("icon_home", np.broadcast_to(np.array([196, 222, 237.0]), (size, size, 3)) * np.linspace(1.05, 0.88, size)[:, None, None], house)


# --- the balloon, and a band of scenery for each of the four trips -------------------
def balloon():
    big = cv2.imread(os.path.join(ROOT, "art/bonus/balloon_shell.png"), -1).astype(float)
    wide, room = 170, 24
    high = round(wide * big.shape[0] / big.shape[1])
    alpha = big[..., 3:] / 255
    soft = cv2.resize(np.dstack([big[..., :3] * alpha, alpha]), (wide, high), interpolation=cv2.INTER_AREA)
    soft = np.pad(soft, ((room, room), (room, room), (0, 0)))
    body = soft[..., 3]
    grown = cv2.dilate(body, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
    light = np.clip(cv2.GaussianBlur(grown, (0, 0), 1.2) * 0.85 + cv2.GaussianBlur(grown, (0, 0), 7) * 0.6, 0, 1) * 0.8
    whole = body + light * (1 - body)
    colour = (soft[..., :3] + np.array([160, 226, 255.0]) * (light * (1 - body))[..., None]) / np.maximum(whole, 1e-3)[..., None]
    whole[whole < 0.01] = 0
    save("balloon", colour, whole)


def bands():
    for i, (name, x, y, w) in enumerate([("12-style.png", 139, 262, 1007), ("level_13/cave.jpg", 0, 560, 720), ("12-style.png", 262, 775, 1233), ("level_13/cave.jpg", 40, 70, 764)]):
        whole = load(name)
        k = whole.shape[1] / w
        part = whole[int(y * k):int((y + 326) * k), int(x * k):int((x + 684) * k)]
        part = cv2.resize(part, (820, 391), interpolation=cv2.INTER_AREA if k > 1 else cv2.INTER_CUBIC)
        veil = np.interp(np.linspace(0, 1, 391), [0, 0.34, 0.55, 1], [0.90, 0.20, 0.33, 0.90])[:, None, None]
        save("trip_%d" % (i + 1), part * (1 - veil) + np.array([18, 10, 4.0]) * veil)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for step in (scenery, miners, lids, tank, movers, halos, signs, scroll, water, title, icons, balloon, bands):
        step()
