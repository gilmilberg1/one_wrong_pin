"""Search the pin jams of the bonus rooms and write logic/bonus.json.

A ring slides out along its own rod until it has left the board. Any other rod or
ring in that strip blocks it. What this file calls blocked is checked again, with
another formula, by logic/check_bonus.gd.
Run: python3 tools/bonus/jams.py SECONDS [ROOM ...]  (needs numpy and opencv)"""
import json, math, os, random, sys, time
from functools import lru_cache
from multiprocessing import Pool
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'logic', 'bonus.json')
RING, ROD, GAP = 31, 9, 24        # painted ring radius, half a rod, daylight between two pins
TARGET = 128                      # least distance of two ring centres, 49 dp
SCALE = 941 / 756                 # board units to one pixel of the paintings
COLUMN = {'gorge': (473, 183), 'volcano': (476, 118), 'island': (471, 80)}   # what has to be clear: middle, half width
ZONE = {'gorge': (40, 300, 900, 745), 'volcano': (60, 750, 880, 1170), 'island': (110, 480, 830, 1000)}
ROOMS = [  # id, after position, world, pins, decoys, least depth, least separate knots, seconds
    (1, 3, 'gorge', 5, 0, 3, 1, 22), (2, 5, 'volcano', 6, 0, 4, 1, 22), (3, 8, 'island', 7, 1, 4, 1, 24), (4, 10, 'gorge', 7, 0, 5, 1, 25),
    (5, 13, 'volcano', 7, 0, 3, 2, 25), (6, 15, 'island', 8, 2, 5, 1, 26), (7, 18, 'volcano', 8, 1, 6, 1, 28), (8, 20, 'gorge', 7, 0, 6, 1, 28)]


def segdist(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]; L = dx * dx + dy * dy; t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / L)) if L else 0
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)


def crosses(a, b, c, d):
    o = lambda p, q, r: (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return o(a, b, c) * o(a, b, d) < 0 and o(c, d, a) * o(c, d, b) < 0


def apart(a, b, c, d): return 0 if crosses(a, b, c, d) else min(segdist(a, c, d), segdist(b, c, d), segdist(c, a, b), segdist(d, a, b))


def out(p): (rx, ry), (tx, ty) = p; L = math.hypot(rx - tx, ry - ty); return (rx - tx) / L, (ry - ty) / L


def far(p): u = out(p); return p[0][0] + u[0] * 2600, p[0][1] + u[1] * 2600


def blocks(b, a):
    """How far pin a slides before it meets pin b, or None. Walks the way in small steps."""
    if apart(a[0], far(a), *b) >= RING + ROD - 2 and segdist(b[0], a[0], far(a)) >= 2 * RING - 2: return None
    u = out(a); s = 0
    while s < 2600:
        p = (a[0][0] + u[0] * s, a[0][1] + u[1] * s)
        if segdist(p, *b) < RING + ROD - 2 or math.hypot(p[0] - b[0][0], p[1] - b[0][1]) < 2 * RING - 2: return s
        s += 2


def angle(a, b): u, v = out(a), out(b); return math.degrees(math.acos(min(1, abs(u[0] * v[0] + u[1] * v[1]))))


def square(a, b):
    """No close calls: the way of a runs squarely into b, or clearly past it."""
    u = out(a)
    if crosses(a[0], far(a), *b):
        dx, dy = b[1][0] - b[0][0], b[1][1] - b[0][1]; k = ((a[0][0] - b[0][0]) * u[1] - (a[0][1] - b[0][1]) * u[0]) / (dx * u[1] - dy * u[0]); M = math.hypot(dx, dy)
        return -1 < k * M < M - 26
    return apart(a[0], far(a), *b) >= RING + ROD + 14 and segdist(b[0], a[0], far(a)) >= 2 * RING + 10


def fits(p, others):
    for q in others:
        if apart(*p, *q) < 2 * ROD + GAP or min(segdist(p[0], *q), segdist(q[0], *p)) < RING + ROD + 12: return False
        if math.dist(p[0], q[0]) < TARGET or math.dist(p[1], q[1]) < 84 or not (square(p, q) and square(q, p)): return False
        for a, b in ((p, q), (q, p)):       # close and nearly at a right angle would read as a cross
            s = blocks(b, a)
            if s is not None and s < 130 and angle(a, b) > 74: return False
    return True


def graph(ps): return [{j for j in range(len(ps)) if j != i and blocks(ps[j], ps[i]) is not None} for i in range(len(ps))]


def layers(g):
    left = set(range(len(g))); L = []
    while left:
        f = [i for i in left if not g[i] & left]
        if not f: return None
        L.append(f); left -= set(f)
    return L


def knots(g):
    n = len(g); seen = set(); k = 0
    for s in range(n):
        if s in seen: continue
        k += 1; todo = [s]
        while todo:
            i = todo.pop()
            if i in seen: continue
            seen.add(i); todo += [j for j in range(n) if j in g[i] or i in g[j]]
    return k


def orders(g):
    @lru_cache(None)
    def c(left): return 1 if not left else sum(c(left - {i}) for i in left if not g[i] & left)
    return c(frozenset(range(len(g))))


def holds(world, p):
    mid, half = COLUMN[world]; lo, hi = sorted((p[0][0], p[1][0]))
    lo -= RING if p[0][0] <= p[1][0] else ROD; hi += RING if p[0][0] > p[1][0] else ROD
    return hi > mid - half and lo < mid + half


def needed(world, ps, g):
    todo = [i for i in range(len(ps)) if holds(world, ps[i])]; seen = set()
    while todo:
        i = todo.pop()
        if i not in seen: seen.add(i); todo += list(g[i])
    return seen


_edges = None
def edges():
    """Inner edge of both cliffs of the gorge, by row of the painting (made by paint.py)."""
    global _edges
    if _edges is None: _edges = json.load(open(os.path.join(os.path.dirname(__file__), 'gorge_edges.json')))
    return _edges


def draw(rnd, world):
    x0, y0, x1, y1 = ZONE[world]
    if world == 'gorge':
        y = rnd.uniform(y0, y1); left = rnd.random() < .5; e = edges()['left' if left else 'right'][int(y / SCALE)] * SCALE; tip = (e - rnd.uniform(26, 150), y) if left else (e + rnd.uniform(26, 150), y)
        th = math.radians(rnd.uniform(-42, 42)); L = rnd.uniform(250, 520); ring = (tip[0] + math.cos(th) * L * (1 if left else -1), y + math.sin(th) * L)
        if not (y0 <= ring[1] <= y1 and 150 < ring[0] < 790): return None
        return ring, tip
    th = rnd.uniform(0, 2 * math.pi); L = rnd.uniform(215, 400); ring = (rnd.uniform(max(x0, 62), min(x1, 880)), rnd.uniform(y0, y1)); tip = (ring[0] - math.cos(th) * L, ring[1] - math.sin(th) * L)
    return (ring, tip) if x0 <= tip[0] <= x1 and y0 <= tip[1] <= y1 and abs(math.sin(th)) < .94 else None


def score(room, ps):
    _, _, world, n, decoys, depth, k, _ = room
    g = graph(ps); la = layers(g)
    if la is None: return None
    need = needed(world, ps, g); s = -60 * (n - len(ps)) - 14 * abs(len(ps) - len(need) - decoys) - 12 * max(0, depth - len(la)) - 14 * max(0, k - knots(g))
    s += min(len(la), depth + 1) * 2 - 2.2 * max(0, len(la[0]) - 2) - math.log10(orders(g))
    an = sorted(math.degrees(math.atan2(p[0][1] - p[1][1], p[0][0] - p[1][0])) % 180 for p in ps); s -= max((an[(i + 1) % len(an)] - an[i]) % 180 for i in range(len(an))) / 18
    if world == 'volcano':     # the cart starts on the ledge, so its first pin lies right below
        on = [min(p[0][1], p[1][1]) for p in ps if holds(world, p)]; s -= max(0, min(on, default=2000) - 800) / 8
    if world != 'island':      # the way opens from the hero's side, so good pulls show at once
        rank = {i: d for d, f in enumerate(la) for i in f}; up = 1 if world == 'gorge' else -1
        for i in range(len(ps)):
            for j in range(i): s += .5 * up * (1 if ((min if up < 0 else max)(ps[i][0][1], ps[i][1][1]) > (min if up < 0 else max)(ps[j][0][1], ps[j][1][1])) == (rank[i] < rank[j]) else -1) if rank[i] != rank[j] else 0
    return s


def search(job):
    room, seed, seconds = job; rnd = random.Random(room[0] * 1000 + seed); t0 = time.time(); best = None; ps = []; now = -1e9; heat = 3.0
    while time.time() - t0 < seconds:
        q = list(ps)
        for _ in range(rnd.choice((1, 1, 2, 3)) if len(q) >= room[3] else rnd.choice((0, 0, 1))):
            if q: q.pop(rnd.randrange(len(q)))
        for _ in range(260):
            if len(q) >= room[3]: break
            p = draw(rnd, room[2])
            if p and fits(p, q) and layers(graph(q + [p])): q.append(p)
        s = score(room, q) if q else None
        if s is None: continue
        T = heat * (1 - (time.time() - t0) / seconds) + .05
        if s >= now or rnd.random() < math.exp((s - now) / T): ps, now = q, s
        if best is None or s > best[0]: best = (s, q)
    return room[0], best


def report(room, ps):
    g = graph(ps); la = layers(g); return dict(pins=len(ps), needed=len(needed(room[2], ps, g)), layers=[len(f) for f in la], knots=knots(g), orders=orders(g))


if __name__ == '__main__':
    seconds = float(sys.argv[1]); want = [int(a) for a in sys.argv[2:]] or [r[0] for r in ROOMS]
    with Pool(4) as pool: found = pool.map(search, [(r, s, seconds) for r in ROOMS if r[0] in want for s in range(4)], chunksize=1)
    old = {r['id']: r for r in json.load(open(OUT))['rooms']} if os.path.exists(OUT) else {}
    for r in ROOMS:
        if r[0] not in want: continue
        s, ps = max((b for i, b in found if i == r[0] and b), key=lambda b: b[0]); ps = [tuple((round(x), round(y)) for x, y in p) for p in ps]; print(r[0], r[2], round(s, 1), report(r, ps))
        old[r[0]] = {'id': r[0], 'after': r[1], 'world': r[2], 'seconds': r[7], 'pins': {'p%d' % (i + 1): [*p[0], *p[1]] for i, p in enumerate(ps)}, 'holds': ['p%d' % (i + 1) for i, p in enumerate(ps) if holds(r[2], p)]}
    text = ',\n'.join('  ' + json.dumps(old[i]) for i in sorted(old)); open(OUT, 'w').write('{"rooms": [\n' + text + '\n]}\n')
