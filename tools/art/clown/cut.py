"""Pieces that the funny scenes of board 13 need, all cut from the owner's paintings.

lip.png   the near lip and teeth of the crocodile, so that somebody can stand in its mouth
hair.png  the miner's hair standing on end: his own beard, turned over, for a head without helmet
boot.png  one boot by itself
python3 tools/art/clown/cut.py
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")
OUT = os.path.join(ROOT, "art/clown")
K = 6


def art(name):
    return Image.open(os.path.join(ROOT, "art", name)).convert("RGBA")


def mask(size, points, soft=0.7):
    big = Image.new("L", (size[0] * K, size[1] * K))
    ImageDraw.Draw(big).polygon([(x * K, y * K) for x, y in points], fill=255)
    return big.resize(size, Image.LANCZOS).filter(ImageFilter.GaussianBlur(soft * 0.5))


def cut(image, points):
    a = np.array(image).astype(float)
    a[..., 3] *= np.array(mask(image.size, points)) / 255.0
    return Image.fromarray(a.round().astype("uint8"))


LIP = [(26, 168), (34, 165), (36, 154), (41, 142.5), (45, 155), (48.5, 167), (50, 168), (53, 160.5), (57, 172),
       (60, 170), (66, 174), (69, 172), (73.5, 160), (79, 175), (87, 174), (90, 164), (95.5, 152), (100, 166), (102, 171),
       (106.5, 170), (109, 163), (112, 169), (115, 167), (118, 158), (122, 147.5), (126, 160), (129, 164), (132, 160.5),
       (136, 161), (140.5, 150), (145.5, 161.5), (150, 160), (153.5, 149.5), (159, 158.5), (162, 154), (164, 146), (167, 153),
       (172, 148), (180, 140), (192, 136), (204, 136), (204, 196), (120, 201), (60, 201), (34, 192), (26, 180)]


def main():
    os.makedirs(OUT, exist_ok=True)
    cut(art("level_13/crocodile_lower.png"), LIP).save(os.path.join(OUT, "lip.png"))

    head = art("shared/miner/head.png")
    beard = cut(head, [(134, 146), (146, 138), (158, 128), (172, 124), (200, 122), (218, 122), (232, 132), (246, 150),
                       (243, 176), (226, 196), (214, 201), (190, 197), (160, 190), (140, 180), (132, 164)])
    box = beard.getbbox()
    hair = beard.crop(box).transpose(Image.FLIP_TOP_BOTTOM)
    # Darker towards the roots, where the face begins.
    a = np.array(hair).astype(float)
    rows = np.linspace(0, 1, a.shape[0])[:, None]
    a[..., :3] *= (1.0 - 0.45 * np.clip((rows - 0.55) / 0.45, 0, 1))[..., None]
    a[..., 3] *= 1.0 - np.clip((rows - 0.86) / 0.14, 0, 1)
    Image.fromarray(a.round().astype("uint8")).save(os.path.join(OUT, "hair.png"))

    legs = art("shared/miner/legs.png")
    boot = cut(legs, [(172, 312), (192, 306), (228, 312), (236, 328), (274, 344), (274, 368), (240, 374), (174, 372), (172, 340)])
    boot.crop(boot.getbbox()).save(os.path.join(OUT, "boot.png"))
    for name in ["lip", "hair", "boot"]:
        print(name, Image.open(os.path.join(OUT, name + ".png")).size)


main()
