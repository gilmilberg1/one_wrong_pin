extends "res://scripts/glimpse/clock.gd"
## Three Teeth.


func tell(g: Glimpse, b: Level113, pin_id: String) -> void:
	var open: Array = b.state.open
	if "fuse" in open:
		tooth(g, b._drum, b._tooth[3 - int(b.state.teeth)], b.STOP)
		if int(b.state.teeth) == 1:
			burn(g, b._cord, b._path, [b.get_node("%Barrels")], b._burn)
			return
	match pin_id:
		"key":
			g.arrives(b._key, Transform2D(0.0, Vector2.ONE * 0.46, 0.0, b._miner.position + b.KEY_HAND + Vector2(-4, -16)))
		"guard":
			g.swings([b._canopy], b._canopy.position, -b._canopy.rotation)
		"fuse":
			burn(g, b._cord, b._path, [b.get_node("%Barrels")])
			# The spark bites through the rope, and nothing holds the trolley any more.
			g.bright(b._strands, PackedVector2Array(b.TIE))
			g.light(b.TIE[0], b.TIE[0], 44.0)
			g.rim([b._trolley.get_node("Bed")] if b._trolley.has_node("Bed") else [])
			g.light(Vector2(660, 1270), Vector2(780, 1270), 60.0)
			g.way([Vector2(472, 660), Vector2(472, b.ROOF if b._covered else b.FLOOR - 20.0)], Glimpse.LAVA)
		"trolley":
			var parts: Array = b._trolley.get_children().filter(func(item: Node) -> bool: return item is Sprite2D and item.visible)
			g.shifts(parts, Vector2(b.DOCK + 22.0 if "fuse" in open else -24.0, 0))
			if "fuse" not in open:
				g.bright(b._strands, PackedVector2Array(b.TIE))
		"gate":
			g.walks(b._miner, [b._miner.position, Vector2(390, b.ledge_y)])
		"vent":
			g.rim([b.get_node("Clock/Vent")])
			g.spot(g.extent(b.get_node("Clock/Vent")))
			g.pours([Vector2(748, 1176), Vector2(748, 1290), Vector2(690, 1300), Vector2(470, 1300)], Glimpse.LAVA)
		"pouch":
			var x := b.extras
			var out: float = 1.0 if "pouch" in b.Rules.apply_pin(b.state, "pouch").marks else 0.12
			g.shifts([x._bag], (x.HANG - x.HINGE) * out, [] if out > 0.5 else [x.HINGE, x.HINGE + (x.HANG - x.HINGE) * 0.3])
