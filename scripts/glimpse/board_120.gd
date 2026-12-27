extends RefCounted
## The Last Crossing.

const Crush := preload("res://scripts/glimpse/crush.gd")


func tell(g: Glimpse, b: Level120, pin_id: String) -> void:
	var open: Array = b.state.open
	if "stop" not in open:
		Crush.new().tell(g, b._crusher, pin_id, 100.0)
		return
	match pin_id:
		"bait":
			g.arrives(b._catch, Transform2D(1.69, Vector2.ONE * 0.8, 0.0, Vector2(414, b.FISH_FLOOR)))
			g.arrives(b._beast, Transform2D(0.0, Vector2(-1, 1) * 0.285, 0.0, b.PEN + Vector2(-26, 0)), [Vector2(440, 1186), Vector2(350, 1186)])
		"cage":
			g.shifts([b._door], Vector2(0, b.DOOR_FALL))
		"lava":
			g.spot(g.extent(b.get_node("%LavaTank")))
			_gap(g)
			g.pours([Vector2(587, 640), Vector2(587, 1230)], Glimpse.LAVA)
		"water":
			g.spot(g.extent(b.get_node("%WaterTank")))
			if "lava" in open:
				_gap(g)
				g.pours([Vector2(587, 468), Vector2(587, 1190)])
			else:
				g.spot(g.extent(b.get_node("%LavaTank")))
				g.pours([Vector2(587, 462), Vector2(587, 536)])
		"scout":
			g.walks(b._scout, [b._scout.position, Vector2(494.0 if "cage" in open else 234.0, b.ROAD)])
		"partner":
			if "scout" in open:
				g.walks(b._partner, [b._partner.position, Vector2(b.PARTNER_SEAT, b.ROAD)])
				g.swings([b._chute], b._chute.position, 1.52 - b._chute.rotation)
				g.bright([b.get_node("Winch/Car")], [Vector2(700, 1200), Vector2(860, 1200)])
			else:
				g.walks(b._partner, [b._partner.position, Vector2(136, b.ROAD)])
		"key":
			var to := Vector2(820, b.ROAD - 12.0)
			if "scout" in open:
				to = b._scout.position + b.KEY_HAND + Vector2(-26, -20)
				g.light(b._scout.position + Vector2(0, -30), b._scout.position + Vector2(0, -100), 50.0)
			g.arrives(b._key, Transform2D(0.4, Vector2.ONE * 0.38, 0.0, to), [b._key.position + Vector2(0, 40), Vector2(820, 770), to])
			g.rim([b._chute])
			g.spot(g.extent(b._chute))
		"winch":
			g.rim([b.get_node("Winch/Collar")])
			g.shifts([b.get_node("Winch/Car")] + b._riders, Vector2(0, -150))
		"bridge":
			var trap: Node2D = b.get_node("%Trap")
			_gap(g)
			g.arrives(trap, Transform2D(1.1, trap.scale, 0.0, Vector2(517, 1300)))
			if b.get_node("%Crust").visible:
				g.shifts([b.get_node("%Crust")], Vector2(0, 120))
		"spill":
			g.rim([b.get_node("Gap/Pipe")])
			g.spot(g.extent(b.get_node("Gap/Pipe")))
			g.shifts([b.get_node("Winch/Car")], Vector2(0, -78))
			g.pours([Vector2(781, 1330), Vector2(781, 1140)])
		"parcel":
			var x := b.extras
			var held: bool = b.Rules.apply_pin(b.state, "parcel").relic == "held"
			var to: Vector2 = x.FUNNEL + Vector2(0, -16) if held else Vector2(668, 1240)
			g.shifts([x._parcel], to - x._parcel.position)
		"haul":
			var x := b.extras
			g.shifts([x._stone], Vector2(-62, 0))
			g.ghost(x._locker, Transform2D(0.0, x._locker.scale, 0.0, Vector2(x._locker.position.x, x.HOISTED)))
			g.light(Vector2(x._locker.position.x, x.HOISTED), x._locker.position, 40.0)
			g.way([x._locker.position + Vector2(0, -20), Vector2(x._locker.position.x, x.HOISTED + 60.0)])


func _gap(g: Glimpse) -> void:
	g.light(Vector2(540, 1226), Vector2(620, 1226), 46.0)
