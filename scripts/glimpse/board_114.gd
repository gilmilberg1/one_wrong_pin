extends RefCounted
## The Moving Target: what each pin sets in motion, from where things are now.

const DROP := 110.0


func tell(g: Glimpse, b: Level114, pin_id: String) -> void:
	var mouth := b._mouth()
	match pin_id:
		"bucket":
			g.rim([b._bucket])
			var down := Vector2(0.0, b.LOW - b.HIGH)
			g.ghost(b._bucket, g.place(b._bucket).translated(down))
			g.light(mouth + Vector2(0, 10), mouth + down + Vector2(0, 90), 84.0)
			g.way([mouth + Vector2(0, 118), mouth + down + Vector2(0, 80)])
		"water":
			g.light(Vector2(160, 432), Vector2(330, 432), 96.0)
			if "weir" in b.state.open:
				g.way([Vector2(220, 440), Vector2(330, 500), Vector2(330, 636), Vector2(462, 692), Vector2(462, 866)], Glimpse.WATER)
				g.light(Vector2(476, 902), Vector2(476, 902), 74.0)
				_lift_the_bridge(g, b)
			else:
				g.way([Vector2(220, 440), Vector2(330, 500), mouth + Vector2(0, 26)], Glimpse.WATER)
				g.light(mouth + Vector2(0, 20), mouth + Vector2(0, 70), 84.0)
				g.ghost(b._fill, g.place(b._fill), Glimpse.WATER)
		"gate":
			_walk(g, b, mouth)
		"tip":
			_tip(g, b, mouth)
		"drain":
			g.rim([b.get_node("%Tap")])
			g.light(Vector2(160, 432), Vector2(300, 432), 96.0)
			# It breaks on the rail, the tub is somewhere else.
			g.way([Vector2(446, 474), Vector2(446, 632)], Glimpse.WATER)
		"hook":
			var rail: Node2D = b.get_node("%Rail")
			g.rim([rail])
			g.light(Vector2(236, 650), Vector2(850, 650), 34.0)
			var hinge := b._track.position
			var turn := Transform2D(0.0, hinge) * Transform2D(0.40, Vector2.ZERO) * Transform2D(0.0, -hinge)
			g.ghost(rail, turn * g.place(rail))
			g.light(turn * Vector2(260, 650), turn * Vector2(840, 650), 34.0)
			g.way(_arc(hinge, 560.0, 0.05, 0.38))
		"sieve":
			_net(g, b)
		"weir":
			var hanger: Node2D = b._hanger
			var away := Vector2(476.0 - hanger.position.x, 0.0)
			g.rim([b.get_node("%Yoke"), b._bucket])
			g.ghost(b._bucket, g.place(b._bucket).translated(away))
			g.light(mouth + Vector2(0, 40), mouth + Vector2(0, 40), 88.0)
			g.light(mouth + away + Vector2(0, 40), mouth + away + Vector2(0, 40), 88.0)
			g.way([mouth + Vector2(70, 40), mouth + away + Vector2(-20, 40)])
			var gutter: Node2D = b.extras._gutter
			g.ghost(gutter, Transform2D(0.30, gutter.scale, 0.0, gutter.position))
			g.light(Vector2(280, 640), Vector2(460, 694), 40.0)


## He walks as far as the first thing he steps on. The plate pulls the rope, and
## the rope pulls the tub, unless its pin still holds it.
func _walk(g: Glimpse, b: Level114, mouth: Vector2) -> void:
	var feet := b._miner.position + Vector2(0, -26)
	g.light(b._miner.position + Vector2(0, -50), b._miner.position + Vector2(0, -110), 66.0)
	if "weir" in b.state.open:
		var end := 440.0
		g.figure(b._miner, Vector2(end, b.ledge_y))
		g.way([feet + Vector2(40, 0), Vector2(end - 6.0, feet.y)])
		return
	g.rim([b._treadle])
	g.figure(b._miner, Vector2(b.TREADLE, b.ledge_y - b.RAISED))
	g.light(Vector2(280, 1316), Vector2(380, 1316), 34.0)
	g.way([feet + Vector2(40, 0), Vector2(b.TREADLE - 10.0, feet.y - 14.0)])
	g.bright([b._haul, b._knot], b.rope())
	g.light(mouth + Vector2(0, 20), mouth + Vector2(0, 60), 82.0)
	if "bucket" in b.state.open:
		var away := Vector2(b.DOCK - b._hanger.position.x, 0.0)
		g.ghost(b._bucket, g.place(b._bucket).translated(away))
		g.light(mouth + away + Vector2(0, 20), mouth + away + Vector2(0, 60), 82.0)
		g.way([mouth + Vector2(74, 40), mouth + away + Vector2(-20, 40)])


## The weight falls, its chain pulls one ear of the tub down.
func _tip(g: Glimpse, b: Level114, mouth: Vector2) -> void:
	var weight: Node2D = b.get_node("%Weight")
	var at := g.place(weight).origin
	g.rim([weight])
	g.light(at, at + Vector2(0, DROP), 62.0)
	g.ghost(weight, g.place(weight).translated(Vector2(0, DROP)))
	g.way([at + Vector2(0, 66), at + Vector2(0, DROP + 14)])
	g.bright([b._tie], b.tether())
	var ear := Vector2(-b.EAR, 0.0)
	var home := g.place(b._bucket)
	g.ghost(b._bucket, Transform2D(1.8, home.origin + ear + Vector2(b.EAR, 0.0).rotated(1.8)))
	g.light(mouth + ear, mouth + Vector2(-10, 80), 104.0)
	g.way(_arc(mouth + ear, 112.0, 0.10, 1.35))
	if b._full:
		var out := mouth + ear + Vector2(32, 40)
		g.way([out + Vector2(0, 90), Vector2(out.x, b.ledge_y - 14.0)], Glimpse.WATER)


## Where the net goes depends on whether there is something to hang it on.
func _net(g: Glimpse, b: Level114) -> void:
	var extras := b.extras
	var from: Vector2 = extras.FOLDED
	g.light(from, from, 44.0)
	if "sieve" not in b.Rules.apply_pin(b.state, "sieve").marks:
		g.way([from, Vector2(300, 900), Vector2(300, 1300)])
		return
	var to: Vector2 = extras.AT_MOUTH
	if "weir" not in b.state.open:
		to = g.place(b._load) * extras.UNDER_TUB
	var web: Node2D = extras._web
	g.ghost(web, Transform2D(0.0, Vector2.ONE * 0.86, 0.0, to))
	g.light(to + Vector2(-40, 14), to + Vector2(40, 14), 46.0)
	g.way([from, to + Vector2(-20, 10)])


func _lift_the_bridge(g: Glimpse, b: Level114) -> void:
	var to: Vector2 = b.extras.BRIDGE
	var span: Node2D = b.extras._span
	g.ghost(span, Transform2D(0.0, span.scale, 0.0, to))
	g.light(to, to + Vector2(340, 10), 44.0)
	g.way([Vector2(622, 1450), Vector2(622, 1372)])


static func _arc(middle: Vector2, radius: float, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 13:
		points.append(middle + Vector2(radius, 0.0).rotated(lerpf(from, to, i / 12.0)))
	return points
