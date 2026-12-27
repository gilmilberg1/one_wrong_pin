extends RefCounted
## Steam Steps.


func tell(g: Glimpse, b: Level102, pin_id: String) -> void:
	match pin_id:
		"water":
			g.light(Vector2(420, 750), Vector2(520, 750), 74.0)
			g.light(b.CHANNEL + Vector2(-70, 22), b.CHANNEL + Vector2(70, 22), 40.0)
			g.pours([Vector2(470, 850), Vector2(470, 1312)])
		"gate":
			# Out of his corner and up to the channel. What is in it anybody can see.
			g.light(b.CHANNEL + Vector2(-60, 22), b.CHANNEL + Vector2(60, 22), 34.0)
			g.walks(b._miner, [b._miner.position, Vector2(372, b.ledge_y)])
