"""Lay the rods and rings of a board over a preview, to judge room and touch targets.
python3 pins_look.py BOARD picture.png out.png"""
import json, sys, cv2, numpy as np
from kit import ROOT
if __name__ == '__main__':
    b, src, out = sys.argv[1:4]; im = cv2.imread(src); L = json.load(open(ROOT + '/logic/pins.json'))['levels'][b]
    for n, (x, y, u, v) in L.items():
        p, q = (int(x), int(y) - 170), (int(u), int(v) - 170); cv2.line(im, p, q, (40, 170, 230), 12, cv2.LINE_AA); cv2.circle(im, p, 30, (40, 170, 230), 9, cv2.LINE_AA); cv2.circle(im, p, 62, (160, 160, 160), 1, cv2.LINE_AA); cv2.putText(im, n, (p[0] - 24, p[1] + 5), 0, .5, (255, 255, 255), 1, cv2.LINE_AA)
    cv2.imwrite(out, im); d = [(a, c, np.hypot(L[a][0] - L[c][0], L[a][1] - L[c][1])) for a in L for c in L if a < c]; print([(a, c, round(x)) for a, c, x in d if x < 126])
