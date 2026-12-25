"""Pin jams for the five new scenes that replace the repeated bonus rooms 4 to 8.
Same search and same rule as jams.py, but what has to be clear is any capsule: the
way of a runner, a shaft, a cable. Writes tools/bonus/next_rooms.json.
Run: python3 tools/bonus/next_rooms.py SECONDS [ROOM ...]"""
import json, math, os, random, sys, time
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jams
from jams import apart, fits, graph, layers, knots, orders, RING, ROD
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'next_rooms.json')
# id: scene, pins, decoys, least depth, seconds, zone, clear capsules (x, y, x, y, half width), way the mover goes
ROOMS = {
    4: ('pier', 7, 1, 4, 25, (120, 560, 885, 1235), [(320, 1200, 690, 560, 52)], (370, -640)),
    5: ('springs', 7, 0, 4, 25, (250, 600, 885, 1190), [(655, 600, 655, 1190, 78)], (0, 1)),
    6: ('ice', 8, 2, 5, 26, (90, 650, 850, 1250), [(470, 660, 470, 1260, 78)], (0, 1)),
    7: ('jungle', 8, 1, 5, 28, (70, 560, 880, 1050), [(335, 540, 335, 1100, 142)], (0, 1)),
    8: ('bridge', 7, 0, 5, 28, (70, 500, 880, 1330), [(330, 730, 830, 1080, 72)], (730, 510)),
}
# where the hero or its vehicle waits: no pin may cover it
KEEP = {4: (110, 1070, 270, 1320), 5: (565, 420, 745, 585), 6: (365, 420, 575, 645), 7: (190, 420, 480, 545), 8: (80, 500, 300, 740)}

# long parts of the scenery (x, y, x, y, half width): bridge, stairs, ropes, posts. A pin may end on one
# or run along it, but never lie across it, because that reads as a cross, and the owner wants none.
LONG = {4: [(262, 1268, 690, 545, 46), (105, 1290, 105, 1420, 14)], 5: [(62, 300, 62, 1180, 22), (880, 300, 880, 1180, 22), (165, 352, 165, 1080, 4), (655, 352, 655, 420, 4)],
        6: [], 7: [(35, 400, 35, 1250, 34), (905, 400, 905, 1250, 34)], 8: [(150, 668, 510, 952, 56), (510, 952, 868, 1172, 56), (118, 530, 118, 670, 12), (822, 1020, 822, 1160, 12), (905, 1145, 905, 1285, 12)]}


def crosses(room, p):
    """The pin sticks out on both sides of a long part and is not nearly parallel to it."""
    (rx, ry), (tx, ty) = p; L = math.hypot(tx - rx, ty - ry); ux, uy = (rx - tx) / L, (ry - ty) / L; ends = (tx - ux * 8, ty - uy * 8), (rx + ux * RING, ry + uy * RING)
    for x0, y0, x1, y1, half in LONG[room]:
        M = math.hypot(x1 - x0, y1 - y0); vx, vy = (x1 - x0) / M, (y1 - y0) / M; a, b = (((x - x0) * vy - (y - y0) * vx) for x, y in ends)
        if a * b < 0 and min(abs(a), abs(b)) > half - 14 and abs(ux * vy - uy * vx) > math.sin(math.radians(25)):
            t = a / (a - b); along = (ends[0][0] + (ends[1][0] - ends[0][0]) * t - x0) * vx + (ends[0][1] + (ends[1][1] - ends[0][1]) * t - y0) * vy
            if -25 < along < M + 25: return True
    return False


def holds(room, p): return any(apart(*p, (c[0], c[1]), (c[2], c[3])) < c[4] + ROD or jams.segdist(p[0], (c[0], c[1]), (c[2], c[3])) < c[4] + RING for c in ROOMS[room][6])


def needed(room, ps, g):
    todo = [i for i in range(len(ps)) if holds(room, ps[i])]; seen = set()
    while todo:
        i = todo.pop()
        if i not in seen: seen.add(i); todo += list(g[i])
    return seen


def draw(rnd, room):
    x0, y0, x1, y1 = ROOMS[room][5]; th = rnd.uniform(0, 2 * math.pi); L = rnd.uniform(215, 410); ring = (rnd.uniform(max(x0, 62), min(x1, 880)), rnd.uniform(y0, y1)); tip = (ring[0] - math.cos(th) * L, ring[1] - math.sin(th) * L)
    b = KEEP[room]; far = lambda x, y: math.hypot(max(b[0] - x, 0, x - b[2]), max(b[1] - y, 0, y - b[3]))
    if far(*ring) < 42 or any(far(ring[0] + (tip[0] - ring[0]) * k / 12, ring[1] + (tip[1] - ring[1]) * k / 12) < 20 for k in range(13)): return None
    if crosses(room, (ring, tip)): return None
    return (ring, tip) if x0 <= tip[0] <= x1 and y0 <= tip[1] <= y1 and abs(math.sin(th)) < .94 else None


def score(room, ps):
    _, n, decoys, depth, _, _, caps, way = ROOMS[room]; g = graph(ps); la = layers(g)
    if la is None: return None
    s = -60 * (n - len(ps)) - 14 * abs(len(ps) - len(needed(room, ps, g)) - decoys) - 12 * max(0, depth - len(la)) + min(len(la), depth + 1) * 2 - 2.2 * max(0, len(la[0]) - 2) - math.log10(orders(g))
    an = sorted(math.degrees(math.atan2(p[0][1] - p[1][1], p[0][0] - p[1][0])) % 180 for p in ps); s -= max((an[(i + 1) % len(an)] - an[i]) % 180 for i in range(len(an))) / 18
    # good pulls show at once: what lies first on the way can go early
    rank = {i: d for d, f in enumerate(la) for i in f}; W = math.hypot(*way); at = [((p[0][0] + p[1][0]) * way[0] + (p[0][1] + p[1][1]) * way[1]) / 2 / W for p in ps]; on = [i for i in range(len(ps)) if holds(room, ps[i])]
    for i in on:
        for j in on:
            if j < i and rank[i] != rank[j]: s += .6 if (at[i] < at[j]) == (rank[i] < rank[j]) else -.6
    return s


def search(job):
    room, seed, seconds = job; rnd = random.Random(room * 1000 + seed); t0 = time.time(); best = None; ps = []; now = -1e9; n = ROOMS[room][1]
    while time.time() - t0 < seconds:
        q = list(ps)
        for _ in range(rnd.choice((1, 1, 2, 3)) if len(q) >= n else rnd.choice((0, 0, 1))):
            if q: q.pop(rnd.randrange(len(q)))
        for _ in range(260):
            if len(q) >= n: break
            p = draw(rnd, room)
            if p and fits(p, q) and layers(graph(q + [p])): q.append(p)
        s = score(room, q) if q else None
        if s is None: continue
        T = 3. * (1 - (time.time() - t0) / seconds) + .05
        if s >= now or rnd.random() < math.exp((s - now) / T): ps, now = q, s
        if best is None or s > best[0]: best = (s, q)
    return room, best


if __name__ == '__main__':
    want = [int(a) for a in sys.argv[2:]] or list(ROOMS)
    with Pool(4) as pool: found = pool.map(search, [(r, s, float(sys.argv[1])) for r in want for s in range(4)], chunksize=1)
    old = json.load(open(OUT)) if os.path.exists(OUT) else {}
    for r in want:
        s, ps = max((b for i, b in found if i == r and b), key=lambda b: b[0]); ps = [tuple((round(x), round(y)) for x, y in p) for p in ps]; assert not any(crosses(r, p) for p in ps); g = graph(ps); la = layers(g)
        print(r, ROOMS[r][0], round(s, 1), 'pins', len(ps), 'needed', len(needed(r, ps, g)), 'layers', [len(f) for f in la], 'orders', orders(g), 'way', [i + 1 for f in la for i in f])
        old[str(r)] = {'scene': ROOMS[r][0], 'seconds': ROOMS[r][4], 'pins': {f'p{i + 1}': [*p[0], *p[1]] for i, p in enumerate(ps)}, 'holds': [f'p{i + 1}' for i, p in enumerate(ps) if holds(r, p)]}
    json.dump(old, open(OUT, 'w'), indent=1)
