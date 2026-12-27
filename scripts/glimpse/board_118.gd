extends RefCounted
## Choose Your Crew.


func tell(g: Glimpse, b: Level118, pin_id: String) -> void:
	var open: Array = b.state.open
	var down: bool = "bell" in open
	match pin_id:
		"north", "south":
			if down:
				# Nobody jumps any more. The door hangs on this gate.
				_door(g, b, 0.0)
				return
			var who: Miner = b._miner if pin_id == "north" else b._explorer
			var sill := 340.0 if pin_id == "north" else 640.0
			var to := Vector2(218.0 if pin_id == "north" else 682.0, b.PERCH)
			g.walks(who, [who.position, Vector2(sill, b.TOP), Vector2(lerpf(sill, to.x, 0.6), lerpf(b.TOP, to.y, 0.36)), to])
			if pin_id == "south":
				g.bright([b.get_node("%Pedal"), b._leash], PackedVector2Array([Vector2(664, 760), Vector2(624, 930)]))
				g.rim([b._cart])
				g.spot(g.extent(b._cart))
			else:
				g.rim([b.get_node("Links/Lockbox")])
				g.spot(g.extent(b.get_node("Links/Lockbox")))
		"key":
			_key(g, b)
		"rope":
			var x := b.extras
			g.rim([b._key])
			g.spot(g.extent(b._key))
			g.way([x.PULLEY + Vector2(-16, 6), b._key.position + Vector2(20, 10)])
		"rocks":
			var there: bool = "cart" in open
			g.shifts([b._rock], Vector2(b.CART_STOP, b.TRACK - b.PLATE - (b.IN_STRAW if there else 34.0)) - b._rock.position)
			g.rim([b._plate])
			g.spot(g.extent(b._plate))
			if there:
				_line(g, b, b._plate_line)
				_door(g, b, 1.0)
		"cart":
			var parts: Array = [b._cart]
			g.shifts(parts, Vector2(780.0 - b._cart.position.x, -b.PLATE))
		"catch":
			g.shifts([b._hook], Vector2(0, b.TRACK - 30.0 - b._hook.position.y))
		"bell":
			g.rim([b._winch])
			g.light(b._winch.position, b._winch.position, 54.0)
			g.light(Vector2(394, 384), Vector2(394, 500), 18.0)
			g.light(Vector2(586, 384), Vector2(586, 500), 18.0)
			g.shifts([b.get_node("Lift/LeafLeft"), b.get_node("Lift/LeafRight")] + b._riders, Vector2(0, b.LANE - b._car))
		"exit":
			if down:
				g.walks(b._miner, [b._miner.position, Vector2(300, b.LANE)])
			else:
				g.way([Vector2(440, b.LANE - 40.0), Vector2(320, b.LANE - 40.0)])
		"floor":
			g.shifts(b._planks, Vector2(0, 90))


func _key(g: Glimpse, b: Level118) -> void:
	var open: Array = b.state.open
	var x := b.extras
	if "rope" in open:
		var points := PackedVector2Array()
		for i in 13:
			points.append(x._arc_at(i / 12.0))
		g.arrives(b._key, Transform2D(-0.9, Vector2.ONE * 0.5, 0.0, x.FAR), points)
		return
	if "north" not in open or "bell" in open:
		g.arrives(b._key, Transform2D(0.4, Vector2.ONE * 0.5, 0.0, Vector2(222, b.PERCH - 16.0)))
		return
	g.arrives(b._key, Transform2D(0.4, Vector2.ONE * 0.42, 0.0, b._miner.position + b.KEY_HAND + Vector2(-20, -30)))
	g.rim([b.get_node("Links/Lockbox")])
	g.spot(g.extent(b.get_node("Links/Lockbox")))
	_line(g, b, b._key_line)
	_door(g, b, 1.0)


## A line that pulls the door, lit along its whole way.
func _line(g: Glimpse, _b: Level118, line: Line2D) -> void:
	for i in range(1, line.points.size()):
		if line.points[i].distance_to(line.points[i - 1]) > 24.0:
			g.light(line.points[i - 1], line.points[i], 14.0)
	g.bright([line], [])


func _door(g: Glimpse, b: Level118, to: float) -> void:
	if absf(to - b._open_door) < 0.5:
		return
	var rise := Vector2(0, -b.DOOR_LIFT * (to - b._open_door))
	g.shifts([b._door], rise, [Vector2(118, 1290), Vector2(118, 1290) + rise * 0.6])
