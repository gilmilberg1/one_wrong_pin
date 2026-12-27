extends RefCounted
## One Tooth Left. Whatever is pulled first, the press moves with it.


func tell(g: Glimpse, b: Level14, pin_id: String) -> void:
	if "stop" not in b.state.open:
		if pin_id != "stop":
			g.shifts([b._press.get_node("Plate")], Vector2(118, 0), [Vector2(330, 1100), Vector2(430, 1100)])
			g.bright(b._gears, [Vector2(130, 940), Vector2(130, 1220)])
	match pin_id:
		"stop":
			g.shifts([b._stone], Vector2(0, b.STONE_DROP))
		"key":
			var hand: Vector2 = Vector2(566, b.ledge_y) + b.KEY_HAND
			if "stop" not in b.state.open:
				g.arrives(b._key, Transform2D(0.4, b.KEY_EDGE), [b.KEY_REST + Vector2(0, 60), b.KEY_RAMP, b.KEY_EDGE])
			else:
				g.arrives(b._key, Transform2D(-0.6, Vector2.ONE * 0.6, 0.0, hand), [b.KEY_REST + Vector2(0, 60), b.KEY_RAMP, b.KEY_EDGE, Vector2(570, 852), hand])
		"gate":
			var points := PackedVector2Array([b._miner.position, Vector2(b.treasure_x - 16.0, b.ledge_y)])
			if "stop" in b.state.open:
				g.walks(b._miner, points)
			else:
				g.sets_out(b._miner, points)
		"tray":
			g.swings([b.extras._tray], b.extras.HINGE, b.extras.OUT - b.extras._tray.rotation)
		"echo":
			g.rim([b.extras._rivet])
			g.light(Vector2(190, 900), Vector2(190, 1220), 60.0)
			var down := Vector2(0, 22)
			g.ghost(b.extras._second, g.place(b.extras._second).translated(down))
			g.light(b.extras.NICHE, b.extras.NICHE, 52.0)
			g.way([Vector2(216, 896), Vector2(360, 800), b.extras.NICHE + Vector2(-34, 20)])
