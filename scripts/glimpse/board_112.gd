extends RefCounted
## Equal Weight. Everything that lands on a pan turns the scale.


func tell(g: Glimpse, b: Level112, pin_id: String) -> void:
	match pin_id:
		"catch":
			g.swings([b._pawl], b._pawl.position, -b._pawl.rotation)
			g.spot(g.extent(b._wheel))
		"left", "right":
			var who: Miner = b._miner if pin_id == "left" else b._explorer
			var to: Vector2 = b.pan_top(0) + Vector2(-36.0 if pin_id == "left" else 34.0, 0)
			g.walks(who, [who.position + Vector2(0, 40), to])
			_lean(g, b, pin_id)
		"sand":
			g.shifts([b._sand], b.pan_top(1) + Vector2(0, -56) - b._sand.position)
			_lean(g, b, pin_id)
		"bell":
			g.rim([b._bell])
			g.spot(g.extent(b._bell))
			g.bright([b.get_node("Scenery/FlapChain")], [Vector2(177, 740), Vector2(177, 1000)])
			g.swings([b._flap], b._flap.position, -b._flap.rotation)
		"axle":
			g.shifts([b._scale, b._wheel], Vector2(0, 120))
		"scoop":
			var x := b.extras
			g.swings([x._chute], g.place(x._chute).origin, -0.80 - x._chute.rotation)
			g.rim([x.relic])
			g.spot(g.extent(b.get_node("%Scale")))


## Where the beam turns to. Without the pawl it does not stop there.
func _lean(g: Glimpse, b: Level112, pin_id: String) -> void:
	var tilt: int = b.Rules.Old.scale_tilt(b.state.open + [pin_id])
	var free: bool = "catch" not in b.state.open
	var to: float = b.MARK * (tilt if absi(tilt) < 2 else -1.6) if not free else (0.42 if pin_id == "sand" else -0.42)
	if tilt == 1 and not free:
		to = 0.42
	# Only the pans get a copy: two beams through one hub would be a crossed shape.
	for i in 2:
		var arm := Vector2(-b.ARM if i == 0 else b.ARM, 0.0)
		var move: Vector2 = arm.rotated(to) - arm.rotated(b._scale.rotation)
		var side := g.extent(b._pans[i]).get_center() + Vector2(-74.0 if i == 0 else 74.0, 0.0)
		g.shifts([b._pans[i]], move, [side - move.normalized() * 6.0, side + move])
	g.rim([b._scale])
	g.light(b.HUB + Vector2(-b.ARM, 0), b.HUB + Vector2(b.ARM, 0), 30.0)
