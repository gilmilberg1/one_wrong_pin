extends RefCounted
## What the two rooms with a burning clock share.


## While the fuse burns every pull costs a tooth: the next one, at the anvil.
func tooth(g: Glimpse, drum: Node2D, next: Node2D, anvil: Vector2) -> void:
	g.light(drum.position, drum.position, 104.0)
	g.rim([next])
	var from := g.extent(next).get_center() - drum.position
	var points := PackedVector2Array()
	var turn := fposmod((anvil - drum.position).angle() - from.angle(), TAU)
	for i in 13:
		points.append(drum.position + from.rotated(turn * i / 12.0).normalized() * (from.length() + 6.0))
	g.way(points)
	g.light(anvil, anvil, 30.0)


## Fire runs along what is left of the cord toward the powder. With the last tooth
## it gets there before anything else moves.
func burn(g: Glimpse, cord: Line2D, path: Curve2D, powder: Array, from := 0.0) -> void:
	var points := PackedVector2Array()
	for i in 9:
		points.append(path.sample_baked(path.get_baked_length() * lerpf(from, 1.0, i / 8.0)))
	g.way(points, Glimpse.LAVA)
	g.rim(powder)
	g.spot(g._box(powder))
	g.light(cord.points[0], cord.points[0], 26.0)
