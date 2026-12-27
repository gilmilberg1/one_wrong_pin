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
			bag(g, b, 1)
			if b._raft_down:
				g.shifts([b._raft], Vector2(b.RIGHT_BANK - b._drift, 0), [Vector2(b._drift + 90.0, b._raft.position.y), Vector2(b.RIGHT_BANK - 20.0, b._raft.position.y)])
		"dock":
			bag(g, b, 0)
			var to: float = b.ISLE_RIGHT if b._explorer in b._aboard else b.LEFT_BANK
			if b._raft_down and b._drift > to + 20.0:
				g.shifts([b._raft], Vector2(to - b._drift, 0), [Vector2(b._drift - 20.0, b._raft.position.y), Vector2(to - 20.0, b._raft.position.y)])
		"drain":
			drain(g, b)
		"hook":
			var x := b.extras
			g.shifts([x._hook], Vector2(0, 300))



## The bag falls, and the rope over the wheel ties it to the ferry.
func bag(g: Glimpse, b: Level117, i: int) -> void:
	var from: Vector2 = b._bags[i].position
	g.shifts([b._bags[i]], Vector2(0, b.BAG_FALL), [from + Vector2(0, 20), from + Vector2(0, b.BAG_FALL)])
	g.bright([b._ropes[i], b._wheels[i]], b._ropes[i].points)
