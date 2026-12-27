extends RefCounted
## Crocodile Cistern.


func tell(g: Glimpse, b: Level13, pin_id: String) -> void:
	var dry: bool = "lava" in b.state.open
	match pin_id:
		"water":
			g.light(Vector2(320, 540), Vector2(530, 540), 84.0)
			if dry:
				g.light(Vector2(330, 1230), Vector2(560, 1230), 56.0)
				g.pours([Vector2(425, 636), Vector2(425, 900), Vector2(450, 1186)])
			else:
				g.light(Vector2(360, 800), Vector2(500, 800), 50.0)
				g.pours([Vector2(425, 636), Vector2(425, 772)])
		"lava":
			g.light(Vector2(360, 800), Vector2(500, 800), 54.0)
			g.light(Vector2(330, 1250), Vector2(580, 1270), 74.0)
			g.pours([Vector2(425, 896), Vector2(425, 1000), Vector2(440, 1196)], Glimpse.LAVA)
		"gate":
			g.light(Vector2(330, 1220), Vector2(560, 1250), 60.0)
			var points := PackedVector2Array([b._miner.position, Vector2(244, b.LEDGE_Y)])
			if dry:
				g.walks(b._miner, points)
			else:
				g.sets_out(b._miner, [b._miner.position, Vector2(312, b.LEDGE_Y - 10.0)])
		"pan":
			g.swings([b.extras._pan], b.extras.HINGE, -b.extras._pan.rotation)
