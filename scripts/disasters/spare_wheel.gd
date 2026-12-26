class_name SpareWheel
extends Disaster
## Board 106, the cart that nobody stopped. It goes over the end with a great splash.
## Silence. Then one wheel comes back, all by itself, and lies down at his boots.

func _play() -> void:
	var cart: Node2D = board._cart
	board.create_tween().tween_property(cart, "rotation", 0.0, 0.10)
	board.create_tween().tween_property(cart, "position", Vector2(236.0, Level106.DECK), 0.20)
	board._spin(110.0, 0.2)
	board._tilt_target = 0.62
	board._stiff = 70.0
	sound("creak")
	miner.lids = 0.0
	miner.stare = Vector2(9, -2)
	await wait(0.20)
	board.create_tween().tween_property(cart, "position:x", 322.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	board._spin(90.0, 0.26)
	miner.feel(Miner.Mood.SHOUT)
	sound("yell", -3.0)
	await wait(0.26)
	board.slow(0.35, 0.30)
	cart.reparent(board._inside)
	var from := cart.position
	board._throw(cart, Vector2(minf(from.x + 26.0, 742.0), Level106.WATER_Y + 120.0), 0.36, 6.0, 0.9)
	sound("fall", -3.0)
	board._tilt_target = Level106.LOW
	board._stiff = 60.0
	board._damp = 4.5
	var loose: Array = board._load.get_children()
	for i in mini(loose.size(), 5):
		var stone: Node2D = loose[loose.size() - 1 - i]
		stone.reparent(board._inside)
		board._throw(stone, Vector2(690.0 + i * 18.0, Level106.WATER_Y + 60.0), 0.40 + 0.05 * i, 40.0 + 14.0 * i, 3.0)
		board.cue([[0.42 + 0.05 * i, stone.hide]])
	await wait(0.30)
	board._splash(Vector2(700, Level106.WATER_Y), 2.4)
	sound("flood", -2.0, 1.2)
	hit(80, 10.0)
	await wait(0.10)
	cart.hide()
	Sound.music(false, 0.05)
	miner.feel(Miner.Mood.SAD)
	miner.lids = 0.0
	miner.stare = Vector2(9, 6)
	look(1.5, Vector2(290, 1170), 0.36)
	await wait(0.16)
	await _the_wheel()


func _the_wheel() -> void:
	var wheel := Sprite2D.new()
	wheel.texture = (board._wheels[0] as Sprite2D).texture
	wheel.material = (board._wheels[0] as Sprite2D).material
	wheel.scale = Vector2.ONE * 0.56
	wheel.position = Vector2(700, Level106.WATER_Y - 10.0)
	wheel.z_index = 5
	front.add_child(wheel)
	var reach := 35.0
	# Up out of the water and down on the beam.
	sound("cork", -3.0)
	var landing: Vector2 = Level106.PIVOT + Vector2(-60.0, Level106.DECK - reach).rotated(Level106.LOW)
	throw(wheel, landing, 0.62, 300.0, -2.0)
	await wait(0.62)
	sound("tok", 0.0, 0.8)
	board._tilt_speed -= 0.6
	Fx.dust(front, landing + Vector2(0, reach), 4, 0.3)
	# His end hangs low, so it rolls to him.
	var turned := wheel.rotation
	sound("slide_down", -9.0, 1.2)
	board.create_tween().tween_method(func(t: float) -> void:
		var along := lerpf(-60.0, -236.0, t * t * 0.6 + t * 0.4)
		wheel.position = Level106.PIVOT + Vector2(along, Level106.DECK - reach).rotated(board._tilt)
		wheel.rotation = turned + (along + 60.0) / reach, 0.0, 1.0, 0.40)
	glide(miner, "stare", Vector2(7, 8), 0.4)
	await wait(0.40)
	throw(wheel, Vector2(172.0, 1246.0 - reach), 0.22, 30.0, -0.4)
	await wait(0.20)
	sound("tok", 0.0, 1.1)
	miner.jolt(0.4)
	miner.stare = Vector2(4, 10)
	# It goes round on its rim, faster and faster, and lies down.
	var stand := wheel.scale.y
	board.create_tween().tween_method(func(t: float) -> void:
		var flat := lerpf(0.95, 0.30, t)
		wheel.scale.y = stand * (flat + 0.10 * (1.0 - t) * sin(t * t * 60.0))
		wheel.rotation = 0.24 * (1.0 - t) * cos(t * t * 60.0)
		wheel.position.y = 1246.0 - reach * absf(wheel.scale.y / stand), 0.0, 1.0, 0.52)
	for i in 6:
		sound("clink", -5.0 - i * 1.2, 1.0 + 0.05 * i, 0.50 * sqrt(i / 6.0))
	await wait(0.52)
	hit(20, 0.5)
	punchline()
	await wait(0.16)
	miner.lids = 0.42
	miner.stare = Vector2.ZERO
	miner.says = "sad"
	sound("sigh", -4.0)
	await wait(0.44)
	look(1.0, Vector2(290, 1170), 0.24)
	await wait(0.14)
