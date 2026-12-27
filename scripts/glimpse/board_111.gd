extends RefCounted
## Stand on the Mark. The stone goes down, the lift comes up.


func tell(g: Glimpse, b: Level111, pin_id: String) -> void:
	var open: Array = b.state.open
	var grate: Array = [b._leaves[0], b._leaves[1]]
	match pin_id:
		"dock":
			_travel(g, b, b.DOCKED)
		"gate":
			g.spot(g._box(grate))
			g.walks(b._miner, [b._miner.position, Vector2(402, b.ledge_y)])
		"key":
			var to := Vector2(b.LIFT_X + 4.0, b._floor - 34.0)
			if "gate" in open:
				to = b._miner.position + b.KEY_HAND + Vector2(-10, -20)
				g.light(b._miner.position + Vector2(0, -30), b._miner.position + Vector2(0, -120), 62.0)
			g.shifts([b._key], to - b._key.position)
		"latch":
			g.rim([b.get_node("Lift/Collar")])
			_travel(g, b, b.TOP)
		"floor":
			for i in 2:
				var leaf: Node2D = b._leaves[i]
				g.swings([leaf], g.place(leaf).origin, 1.32 if i == 0 else -1.32, false)
			g.way([Vector2(b.LIFT_X, b._floor + 16.0), Vector2(b.LIFT_X, minf(b._floor + 130.0, b.PIT))])
			if "gate" in open:
				g.light(b._miner.position + Vector2(0, -30), b._miner.position + Vector2(0, -120), 62.0)
		"pocket":
			var net: Node2D = b.extras._net
			g.arrives(net, Transform2D(0.0, Vector2(0.62, 0.70), 0.0, g.place(net).origin))


## Both ends of the same chain.
func _travel(g: Glimpse, b: Level111, to: float) -> void:
	var lift: Array = [b._leaves[0], b._leaves[1]]
	if b._aboard:
		lift.append(b._miner)
	g.bright([b.get_node("%Link")], [Vector2(560, 596), Vector2(700, 614)])
	g.shifts(lift, Vector2(0, to - b._floor))
	g.shifts([b._weight], Vector2(0, (b._floor - to) * 0.5))
	g.light(Vector2(360, 600), Vector2(360, b._floor), 12.0)
	g.light(Vector2(544, 600), Vector2(544, b._floor), 12.0)
