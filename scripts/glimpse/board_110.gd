extends RefCounted
## The Fork. One plank, and a tongue that decides where it leads.

const DOWN_THE_PIPE := [Vector2(330, 480), Vector2(371, 530)]


func tell(g: Glimpse, b: Level110, pin_id: String) -> void:
	var x := b.extras
	var open: Array = b.state.open
	match pin_id:
		"switch":
			g.swings([b._tongue], b._tongue.position, b.DOWN - b._tongue.rotation)
			g.bright([b.get_node("%Chain")], [Vector2(352, 720), Vector2(420, 1000)])
		"cart":
			g.shifts([b._cart], Vector2(b.cart_stop - b._cart.position.x, 0))
		"rocks":
			g.shifts([b._rock], b.guard_at + Vector2(6.0, -490.0 * b.guard_size - 20.0) - b._rock.position)
		"shield":
			g.shifts([b._shield], Vector2(0, 100))
		"water":
			g.spot(g.extent(b._tank))
			if "mill" in open:
				g.pours([Vector2(236, 506), Vector2(236, 576)])
				g.rim([x._wheel])
				g.light(x.WHEEL, x.WHEEL, 58.0)
				g.ghost(x._span, Transform2D(0.293, x._span.scale, 0.0, Vector2(351, 1048)))
				g.light(Vector2(351, 1048), Vector2(690, 1149), 40.0)
				g.way([Vector2(520, 1240), Vector2(520, 1130)])
			elif "wash" in open:
				g.pours([Vector2(330, 480), Vector2(371, 530), Vector2(376, 690), Vector2(466, 716), Vector2(466, 962)])
			else:
				g.pours([Vector2(330, 480), Vector2(371, 530), Vector2(371, 1046), Vector2(420, 1066), Vector2(560, 1066), Vector2(570, 1100), Vector2(570, 1226)])
		"gate":
			var points := PackedVector2Array([b._miner.position, Vector2(330, 1040)])
			if "switch" in open:
				points.append(Vector2(400, 1104))
				g.spot(g.extent(b._tongue))
			elif "mill" not in open:
				points.append(Vector2(430, 989))
				g.spot(g.extent(b._tongue))
			g.walks(b._miner, points)
		"bridge":
			g.shifts([b._plank], Vector2(0, 170))
		"wash":
			g.swings([x._trough], x.SPOUT, 0.18 - x._trough.rotation)
		"mill":
			g.shifts([x._rosette], Vector2(-104, 0))
			g.rim([x._wheel])
			g.swings([b._tongue], b._tongue.position, -1.42 - b._tongue.rotation)
