extends RefCounted
## Let Sleeping Giants Lie.

const HITS := [Vector2(346, 690), Vector2(470, 594), Vector2(596, 700)]


func tell(g: Glimpse, b: Level15, pin_id: String) -> void:
	match pin_id:
		"rocks":
			for i in 3:
				g.shifts([b._boulders[i]], HITS[i] - g.place(b._boulders[i]).origin)
		"bridge":
			g.shifts(b._planks, Vector2(0, 170))
		"gate":
			g.walks(b._miner, [b._miner.position, Vector2(238, b.ledge_y)])
		"net":
			g.arrives(b.extras._net, Transform2D(0.0, Vector2.ONE * 0.92, 0.0, b.extras.NET))
