extends RefCounted
## Dinner Bell. The crocodile goes where the fish is.


func tell(g: Glimpse, b: Level109, pin_id: String) -> void:
	match pin_id:
		"bait":
			_drop_the_fish(g, b)
			g.arrives(b._beast, Transform2D(0.0, Vector2(-1, 1) * b.DEN_SIZE, 0.0, b.DEN), [Vector2(440, 1140), Vector2(b.DEN.x - 40.0, 1140)])
		"cage":
			g.moves([b._door], Transform2D(0.0, Vector2(0, b.DOOR_FALL)), [Vector2(604, 850), Vector2(604, 1080)], true, false)
			if "bait" not in b.state.open:
				# The bars knock the other rod out as they fall.
				_drop_the_fish(g, b)
			if b.extras._tie != null:
				g.bright([b.extras._tie, b.extras._awning], [Vector2(742, 822), Vector2(742, 892)])
		"gate":
			g.walks(b._miner, [b._miner.position, Vector2(372.0 if b._in_den else 166.0, b.ledge_y)])
		"hatch":
			g.shifts(b._planks, Vector2(0, 150))
			if not b._in_den:
				g.rim([b._beast])
				g.spot(g.extent(b._beast))
		"basket":
			var x := b.extras
			var far := 0.80 if "basket" in b.Rules.apply_pin(b.state, "basket").marks else 0.34
			var road: Vector2 = (x.TO - x.FROM) * far
			g.shifts([x._basket, x._wheel], road, [x._basket.position + Vector2(40, 6), x._basket.position + road])


func _drop_the_fish(g: Glimpse, b: Level109) -> void:
	g.arrives(b._catch, Transform2D(0.0, Vector2(688, 1142)) * Transform2D(0.12 - b._fish.rotation, Vector2.ZERO) * Transform2D(0.0, -b._fish.position))
	g.bright([b._bell_rope], [Vector2(452, 600), Vector2(452, 980)])
