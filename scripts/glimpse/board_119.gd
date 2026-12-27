extends "res://scripts/glimpse/clock.gd"
## The Flood Clock: the press of room 5, the lock of room 8 and the clock of room 13.

const Dock := preload("res://scripts/glimpse/dock.gd")
const Crush := preload("res://scripts/glimpse/crush.gd")


func tell(g: Glimpse, b: Level119, pin_id: String) -> void:
	var open: Array = b.state.open
	var dock := Dock.new()
	if "stop" not in open:
		Crush.new().tell(g, b._crusher, pin_id, 118.0)
		if pin_id not in ["raft", "chain", "locker"]:
			return
	elif "fuse" in open:
		tooth(g, b._drum, b._tooth[5 - int(b.state.teeth)], b.STOP)
		if int(b.state.teeth) == 1:
			burn(g, b._cord, b._path, [b.get_node("%Barrel")], b._burn)
			return
	match pin_id:
		"raft":
			g.shifts([b._raft], Vector2(0, b.LOG_FLOOR - 29.0 - b._raft.position.y))
		"chain":
			dock.anchor(g, b._anchor, b._chain, b.get_node("Masonry/Socket"), b.ANCHOR_REST)
		"fuse":
			burn(g, b._cord, b._path, [b.get_node("%Barrel")])
			g.rim([b._drum])
			g.light(b.HUB, b.HUB, 92.0)
			# Its first jerk springs the clasp under the tank.
			g.swings([b.get_node("%Seal")], (b.get_node("%Seal") as Node2D).position, 1.42)
		"flood":
			if "fuse" in open:
				dock.wave(g, b, Vector2(176, 430), PackedVector2Array([Vector2(236, 516), Vector2(297, 560), Vector2(297, 1290)]), Vector2(620, 1398))
			else:
				g.light(Vector2(130, 430), Vector2(240, 430), 74.0)
				g.rim([b.get_node("%Seal")])
				g.light(Vector2(266, 566), Vector2(330, 566), 26.0)
				g.pours([Vector2(236, 500), Vector2(296, 512), Vector2(296, 552)])
		"gate":
			g.walks(b._miner, [b._miner.position, Vector2(260, b.DECK)])
		"key":
			var to := Vector2(728, b.DECK - 16.0)
			if b._rides:
				to = b._miner.position + b.KEY_HAND + Vector2(-20, -40)
				g.light(b._miner.position + Vector2(0, -30), b._miner.position + Vector2(0, -110), 56.0)
			g.arrives(b._key, Transform2D(0.4, Vector2.ONE * 0.46, 0.0, to))
		"lift":
			var parts: Array = [b.get_node("Lift/LeafLeft"), b.get_node("Lift/LeafRight")]
			if b._rides:
				parts.append(b._miner)
			g.rim([b.get_node("Lift/Collar")])
			g.shifts(parts, Vector2(0, b.LEDGE - b._car))
		"drain":
			dock.drain(g, b)
		"locker":
			var x := b.extras
			var on_logs: bool = b._raft_down and b._drift < 700.0 and "stop" in open
			var y: float = b._raft.position.y - 84.0 if on_logs else 1364.0
			g.shifts([x._locker], Vector2(0, y - x._locker.position.y))
