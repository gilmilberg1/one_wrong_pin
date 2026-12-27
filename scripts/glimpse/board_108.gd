extends "res://scripts/glimpse/dock.gd"
## The Raft Comes First.


func tell(g: Glimpse, b: Level108, pin_id: String) -> void:
	match pin_id:
		"raft":
			g.shifts([b._raft], Vector2(0, b.LOG_FLOOR - 29.0 - b._raft.position.y))
		"anchor":
			anchor(g, b._anchor, b._chain, b.get_node("Scenery/Socket"), b.ANCHOR_REST)
		"water":
			wave(g, b, Vector2(240, 500), PackedVector2Array([Vector2(290, 500), Vector2(300, 700), Vector2(300, 1290)]), Vector2(626, 1398))
		"gate":
			g.walks(b._miner, [b._miner.position, Vector2(258, b.ledge_y)])
		"drain":
			drain(g, b)
		"sling":
			var x := b.extras
			var depth: float = b._raft.position.y - 15.0 - x.HUNG.y - 38.0 if b._raft_down else 170.0
			g.shifts([x._sling, x.fox], Vector2(0, depth))
