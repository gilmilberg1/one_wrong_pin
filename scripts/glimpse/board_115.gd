extends RefCounted
## The Bell and the Beast. The crocodile goes where the fish is.


func tell(g: Glimpse, b: Level115, pin_id: String) -> void:
	var open: Array = b.state.open
	match pin_id:
		"bait":
			g.arrives(b._catch, Transform2D(1.69, Vector2.ONE * 0.8, 0.0, Vector2(394, b.FISH_FLOOR)))
			g.bright([b.get_node("%BellRope")], [Vector2(334, 490), Vector2(334, 780)])
			g.arrives(b._beast, Transform2D(0.0, Vector2(-1, 1) * b.PEN_SIZE, 0.0, b.PEN + Vector2(-16, 0)), [Vector2(420, 1134), Vector2(330, 1130)])
		"cage":
			g.moves([b._door], Transform2D(0.0, Vector2(0, b.DOOR_FALL)), [Vector2(332, 940), Vector2(332, 1080)], true, false)
		"cart":
			g.shifts([b._cart], Vector2((500.0 if "shunt" in open else b.cart_stop) - b._cart.position.x, 0))
		"rocks":
			var hit: Vector2 = b.guard_at + Vector2(6.0, -490.0 * b.guard_size - 20.0)
			g.shifts([b._rock], (Vector2(626, 1106) if "bell_struck" in b.state.marks else hit) - b._rock.position)
		"gate":
			g.walks(b._miner, [b._miner.position, Vector2(214.0 if "bait" in open else 172.0, b.ledge_y)])
		"bridge":
			g.shifts(b._planks, Vector2(0, 120))
		"basket":
			var x := b.extras
			g.arrives(x._basket, g.place(b._cart) * Transform2D(0.0, Vector2.ONE * 0.86, 0.0, x.ON_CART), [x.TIP + Vector2(-10, 10), g.place(b._cart) * (x.ON_CART + Vector2(0, -20))])
			g.rim([b._cart])
			g.spot(g.extent(b._cart))
			g.light(x.TIP, g.place(b._cart) * x.ON_CART, 14.0)
		"shunt":
			var rail: Sprite2D = b.extras._rail
			g.ghost(rail, g.place(rail))
			g.light(Vector2(420, 1150), Vector2(660, 1150), 26.0)
			g.way([Vector2(690, 1158), Vector2(560, 1158)])
			g.rim([b._cart])
			g.spot(g.extent(b._cart))
