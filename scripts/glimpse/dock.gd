extends RefCounted
## What the three rooms with a lock share: one wave, a stone on a chain that shuts
## the way out, and a hatch in the floor.


## The stone comes down in front of the tunnel.
func anchor(g: Glimpse, stone: Sprite2D, chain: Node2D, socket: Node2D, rest: float) -> void:
	g.shifts([stone], Vector2(0, rest - stone.position.y))
	g.rim([socket])
	g.spot(g.extent(socket))
	g.light(chain.position, stone.position, 14.0)


## The wave falls on the floor and runs off to the right. What floats goes up with it,
## and the stone stands in its way if it is there.
func wave(g: Glimpse, b: Board, tank: Vector2, points: PackedVector2Array, mouth: Vector2) -> void:
	g.light(tank + Vector2(-60, 0), tank + Vector2(60, 0), 80.0)
	points.append(Vector2(points[points.size() - 1].x + 60.0, 1372.0))
	points.append(Vector2(mouth.x - 46.0 if b._anchored else mouth.x + 130.0, 1372.0))
	g.pours(points)
	if b._anchored:
		g.bright([b._chain, b._anchor], [b._chain.position, b._anchor.position])
		g.spot(g.extent(b._anchor))
	if b._raft_down and b._level < 1.0:
		g.shifts([b._raft], Vector2(6, -56))


func drain(g: Glimpse, b: Board) -> void:
	for i in 2:
		var leaf: Node2D = b._shutters[i]
		g.swings([leaf], g.place(leaf).origin, 1.45 if i == 0 else -1.45, false)
	g.light(Vector2(458, 1440), Vector2(458, 1490), 44.0)
	if b._level > 1.0:
		g.pours([Vector2(458, 1392), Vector2(458, 1498)])
		return
	if b._raft_down:
		g.rim([b._raft])
		g.spot(g.extent(b._raft))
	g.way([Vector2(458, 1412), Vector2(458, 1498)])
