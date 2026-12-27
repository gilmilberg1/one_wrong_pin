extends "res://scripts/glimpse/dock.gd"
## The Return Trip.


func tell(g: Glimpse, b: Level117, pin_id: String) -> void:
	var there: bool = b._raft_down and b._afloat > 0.5
	match pin_id:
		"raft":
			g.shifts([b._raft], Vector2(0, b.LOG_FLOOR - b._raft.position.y))
		"anchor":
			anchor(g, b._anchor, b._chain, b.get_node("Masonry/Socket"), b.ANCHOR_REST)
		"water":
			wave(g, b, Vector2(230, 440), PackedVector2Array([Vector2(330, 560), Vector2(330, 1290)]), Vector2(768, 1398))
		"left":
			if there and b._drift < 300.0:
				g.walks(b._miner, [b._miner.position, Vector2(b.LEFT_BANK - 4.0, b.DECK)])
				g.shifts([b._raft], Vector2(b.ISLE_LEFT - b._drift, 0))
			else:
				g.walks(b._miner, [b._miner.position, Vector2(152, b.DECK)])
		"right":
			if there and b._drift > 600.0:
				g.walks(b._explorer, [b._explorer.position, Vector2(b.RIGHT_BANK + 4.0, b.DECK)])
			else:
				g.walks(b._explorer, [b._explorer.position, Vector2(789, b.DECK)])
		"return":
			g.rim([b.get_node("%Capstan")])
			g.light(Vector2(470, 1140), Vector2(470, 1140), 54.0)
			g.light(Vector2(184, 1160), Vector2(756, 1160), 24.0)
			if there:
				g.shifts([b._raft], Vector2(b.RIGHT_BANK - b._drift, 0), [Vector2(520, 1206), Vector2(b.RIGHT_BANK, 1206)])
			else:
				# It winds a cable with nothing on it.
				g.way([Vector2(520, 1196), Vector2(b.RIGHT_BANK, 1196)])
		"dock":
			g.rim([b._clamp])
			g.light(Vector2(184, 1160), Vector2(756, 1160), 24.0)
			var to: float = b.ISLE_RIGHT if b._drift > 600.0 else 690.0
			if there:
				g.shifts([b._raft], Vector2(to - b._drift, 0), [Vector2(b._drift + 80.0 * signf(to - b._drift), 1210), Vector2(to, 1210)])
			else:
				g.way([Vector2(620, 1180), Vector2(620, 1244)])
		"drain":
			drain(g, b)
		"hook":
			var x := b.extras
			g.shifts([x._hook], Vector2(0, 300))
