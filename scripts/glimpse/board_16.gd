extends RefCounted
## The Mixing Vault. Two sides that mirror each other: tank, neck, an inner door to
## the bowl, and an outer pipe that takes what cannot get in.

const NECK := Vector2(318, 560)
const TO_THE_BOWL := [Vector2(340, 622), Vector2(350, 660), Vector2(300, 706), Vector2(372, 766), Vector2(372, 850)]
const OUT := [Vector2(250, 574), Vector2(168, 590), Vector2(168, 760)]


func tell(g: Glimpse, b: Level16, pin_id: String) -> void:
	var open: Array = b.state.open
	var kind := "lava" if pin_id.begins_with("lava") else "water"
	var tint := Glimpse.LAVA if kind == "lava" else Glimpse.WATER
	var there: bool = kind in open
	match pin_id:
		"water", "lava":
			var points := PackedVector2Array([_at(b, kind, Vector2(318, 500))])
			g.spot(g.extent(b._node(kind, "Tank")))
			if kind + "_in" in open:
				points.append_array(_side(b, kind, TO_THE_BOWL))
				_bowl(g)
			elif kind + "_out" in open:
				points.append(_at(b, kind, NECK))
				points.append_array(_side(b, kind, OUT))
				points.append(_at(b, kind, Vector2(168, 1100 if kind == "water" else 1160)))
			else:
				points.append(_at(b, kind, Vector2(318, 624)))
			g.pours(points, tint)
		"water_in", "lava_in":
			var points := _side(b, kind, TO_THE_BOWL)
			_bowl(g)
			if there:
				g.light(_at(b, kind, NECK), _at(b, kind, NECK + Vector2(0, 50)), 50.0)
				g.pours(points, tint)
			else:
				g.way(points)
		"water_out", "lava_out":
			var points := _side(b, kind, OUT)
			points.append(_at(b, kind, Vector2(168, 1100 if kind == "water" else 1160)))
			g.rim([b.get_node("Over/PipeLeft" if kind == "water" else "Over/PipeRight")])
			if there and kind + "_in" not in open:
				g.light(_at(b, kind, NECK), _at(b, kind, NECK + Vector2(0, 50)), 50.0)
				g.pours(points, tint)
			else:
				g.way(points)
		"basin":
			_bowl(g)
			if b._slab.visible:
				g.shifts([b._slab], Vector2(0, b.SLAB_DOWN - b._slab.position.y))
			else:
				var wet: bool = not (b.get_node("%WaterBowl") as Pool).is_empty()
				var hot: bool = not (b.get_node("%LavaBowl") as Pool).is_empty()
				var points := PackedVector2Array([Vector2(b.MIDDLE, 910), Vector2(b.MIDDLE, b.LIFT - 20.0)])
				g.way(points, Glimpse.WATER if wet else (Glimpse.LAVA if hot else Glimpse.LIGHT))
		"drain":
			g.shifts([b._lift] + ([b._slab] if b._slab_down else []), Vector2(0, 90))
		"hero":
			g.walks(b._miner, [b._miner.position, Vector2(340, b.ledge_y)])
		"chest":
			g.spot(g.extent(b.get_node("%Chest")))
			g.way([Vector2(612, b.ledge_y - 30.0), Vector2(716, b.ledge_y - 30.0)])
		"skim":
			g.shifts([b.extras._net], Vector2(0, 48), [Vector2(470, 800), Vector2(470, 862)])
			g.rim([b.extras.relic])
			g.light(b.extras.relic.position, b.extras.relic.position, 40.0)


func _bowl(g: Glimpse) -> void:
	g.light(Vector2(400, 850), Vector2(540, 850), 44.0)


func _at(b: Level16, kind: String, p: Vector2) -> Vector2:
	return Vector2(b._x(kind, p.x), p.y)


func _side(b: Level16, kind: String, points: Array) -> PackedVector2Array:
	var list := PackedVector2Array()
	for p: Vector2 in points:
		list.append(_at(b, kind, p))
	return list
