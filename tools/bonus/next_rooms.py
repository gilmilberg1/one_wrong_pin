"""Pin jams for the five new scenes that replace the repeated bonus rooms 4 to 8.
Same search and same rule as jams.py, but what has to be clear is any capsule: the
way of a runner, a shaft, a cable. Writes tools/bonus/next_rooms.json.
Run: python3 tools/bonus/next_rooms.py SECONDS [ROOM ...], or with the word apply to write
what was found into logic/bonus.json only."""
import json, math, os, random, sys, time
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jams
from jams import apart, fits, graph, layers, knots, orders, RING, ROD
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'next_rooms.json')
# id: scene, pins, decoys, least depth, seconds, zone, clear capsules (x, y, x, y, half width), way the mover goes
ROOMS = {
    4: ('pier', 7, 1, 4, 25, (110, 600, 885, 1235), [(330, 1185, 700, 640, 52)], (370, -545)),
    5: ('springs', 7, 0, 4, 25, (250, 610, 858, 1190), [(670, 640, 670, 1060, 84)], (0, 1)),
    6: ('ice', 7, 1, 4, 26, (95, 725, 850, 1240), [(470, 715, 470, 1190, 78)], (0, 1)),
    7: ('jungle', 7, 1, 4, 28, (72, 545, 862, 995), [(225, 530, 225, 1080, 142)], (0, 1)),
    8: ('bridge', 7, 0, 5, 28, (72, 500, 880, 1245), [(290, 845, 415, 925, 66), (415, 925, 671, 1078, 66)], (597, 417)),
}
# where the hero or its vehicle waits: no pin may cover it
KEEP = {4: (120, 1065, 290, 1320), 5: (575, 440, 765, 628), 6: (365, 455, 575, 700), 7: (70, 400, 380, 512), 8: (80, 510, 285, 750)}
# long parts of the scenery (x, y, x, y, half width): bridge, stairs, ropes, posts. A pin may end on one
# or run along it, but never lie across it, because that reads as a cross, and the owner wants none.
LONG = {4: [(262, 1262, 704, 630, 46)], 5: [(50, 410, 50, 1110, 20), (890, 410, 890, 1110, 20), (153, 423, 153, 1060, 4), (670, 423, 670, 460, 4)],
        6: [], 7: [(35, 400, 35, 1100, 30), (915, 400, 915, 1100, 34)], 8: [(116, 682, 415, 925, 50), (415, 925, 713, 1099, 50), (87, 570, 87, 682, 10), (668, 971, 668, 1021, 9), (737, 1058, 737, 1189, 9)]}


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
    want = [] if sys.argv[1] == 'apply' else [int(a) for a in sys.argv[2:]] or list(ROOMS)
    with Pool(4) as pool: found = pool.map(search, [(r, s, float(sys.argv[1])) for r in want for s in range(4)], chunksize=1)
    old = json.load(open(OUT)) if os.path.exists(OUT) else {}
    for r in want:
        s, ps = max((b for i, b in found if i == r and b), key=lambda b: b[0]); ps = [tuple((round(x), round(y)) for x, y in p) for p in ps]; assert not any(crosses(r, p) for p in ps); g = graph(ps); la = layers(g)
        print(r, ROOMS[r][0], round(s, 1), 'pins', len(ps), 'needed', len(needed(r, ps, g)), 'layers', [len(f) for f in la], 'orders', orders(g), 'way', [i + 1 for f in la for i in f])
        old[str(r)] = {'scene': ROOMS[r][0], 'seconds': ROOMS[r][4], 'pins': {f'p{i + 1}': [*p[0], *p[1]] for i, p in enumerate(ps)}, 'holds': [f'p{i + 1}' for i, p in enumerate(ps) if holds(r, p)]}
    json.dump(old, open(OUT, 'w'), indent=1)
    # rooms 4 to 8 of the game
    path = os.path.join(os.path.dirname(OUT), '..', '..', 'logic', 'bonus.json'); game = json.load(open(path))
    for r, v in old.items(): room = game['rooms'][int(r) - 1]; room.update(world=v['scene'], seconds=v['seconds'], pins=v['pins'], holds=v['holds'], long=[list(q) for q in LONG[int(r)]])
    open(path, 'w').write('{"rooms": [\n' + ',\n'.join('  ' + json.dumps(q) for q in game['rooms']) + '\n]}\n')
