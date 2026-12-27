extends RefCounted
## The Last Wagon.


func tell(g: Glimpse, b: Level106, pin_id: String) -> void:
	match pin_id:
		"brake":
			var rest: Vector2 = b.PIVOT + b.CATCH_REST.rotated(b.LOW)
			g.shifts([b._catch], rest - b._catch.position)
			g.bright([b._chain], [Vector2(745, 600), Vector2(745, 780)])
		"ore":
			g.light(Vector2(240, 400), Vector2(360, 400), 80.0)
			g.way([Vector2(302, 500), Vector2(296, 800)])
			var to: Vector2 = b.TRACK[b.TRACK.size() - 1]
			var points := PackedVector2Array()
			for p: Vector2 in b.TRACK.slice(1):
				points.append(p + Vector2(16, -34))
			g.arrives(b._cart, Transform2D(0.55, to), points)
		"gate":
			g.light(Vector2(260, 1280), Vector2(420, 1280), 44.0)
			g.walks(b._miner, [b._miner.position, Vector2(204, b.ledge_y)])
		"axle":
			g.shifts([b._beam], Vector2(0, 96), [Vector2(465, 1330), Vector2(465, 1430)])
		"bag":
			var to: Vector2 = Vector2(214, 892) if "ore" in b.state.open else b._cart.position + b.extras.ON_CART
			g.arrives(b.extras._bag, Transform2D(0.0, b.extras._bag.scale, 0.0, to))
