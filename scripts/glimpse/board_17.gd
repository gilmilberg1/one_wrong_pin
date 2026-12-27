extends RefCounted
## Two Lamps. The heat of the tank runs down both strips to the landings.


func tell(g: Glimpse, b: Level17, pin_id: String) -> void:
	match pin_id:
		"water":
			g.light(Vector2(400, 520), Vector2(510, 520), 84.0)
			g.light(Vector2(400, 840), Vector2(510, 840), 56.0)
			g.pours([Vector2(456, 664), Vector2(456, 812)])
			if "lava" not in b.state.open:
				g.bright(b._strips, [Vector2(330, 960), Vector2(368, 1080), Vector2(346, 1300)])
				g.light(Vector2(580, 960), Vector2(543, 1080), 26.0)
				g.light(Vector2(543, 1080), Vector2(566, 1300), 26.0)
		"lava":
			g.light(Vector2(400, 860), Vector2(510, 860), 56.0)
			g.light(b.CHEST, b.CHEST, 70.0)
			var points := PackedVector2Array([Vector2(456, 958), Vector2(456, 1186)])
			if "water" in b.state.open:
				g.rim([b._crust])
				g.way(points)
			else:
				g.pours(points, Glimpse.LAVA)
		"left", "right":
			var who: Miner = b._who(pin_id)
			var points := PackedVector2Array()
			for p: Vector2 in [b.FALL[1], b.FALL[2]] + b.SLOPE.slice(1) + [b.LANDING]:
				points.append(b._side(p, who))
			g.walks(who, points)
		"chute":
			var x := b.extras
			g.swings([x._trough], x.HINGE, x.OPEN - x._trough.rotation)
			if "water" in b.state.open and b._landed.is_empty():
				g.rim([x._wheel])
				g.light(x.WHEEL, x.WHEEL, 40.0)
				g.pours([Vector2(446, 970), Vector2(446, 1030)])
