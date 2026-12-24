class_name Level106
extends CaveBoard
## The Last Wagon. The catch has to stand at the end of the seesaw before the
## ore sends the cart down. Its weight then holds the walkway level.

## Rest angle without the cart: his end hangs low.
const LOW := -0.227
const PIVOT := Vector2(465.0, 1289.0)
## The surface of the seesaw above its hub, and where cart and catch stand on it.
const DECK := -44.0
const CART_REST := 202.0
const CATCH_REST := Vector2(300.0, DECK - 32.0)
const TRACK := [Vector2(290, 905), Vector2(335, 907), Vector2(375, 928), Vector2(412, 968), Vector2(450, 1020), Vector2(488, 1075), Vector2(525, 1124), Vector2(560, 1163), Vector2(594, 1190)]
const WHEEL := 18.0
const WATER_Y := 1490.0
const ORE_SIZE := 0.56

## The seesaw is a spring that looks for its target angle.
var _tilt := LOW
var _tilt_speed := 0.0
var _tilt_target := LOW
var _stiff := 60.0
var _damp := 7.0
var _beam_gone := false
var _caught := false
var _stones: Array[Sprite2D] = []
var _way := Curve2D.new()
## The miner on the seesaw: distance from the hub, or INF while he is elsewhere.
var _rider := INF
var _chain_paid := 0.0

@onready var _beam: Node2D = %Beam
@onready var _cart: Node2D = %Cart
@onready var _load: Node2D = %Load
@onready var _wheels: Array[Sprite2D] = [%WheelBack, %WheelFront]
@onready var _latch: Sprite2D = %Latch
@onready var _catch: Sprite2D = %Catch
@onready var _chain: Sprite2D = %Chain
@onready var _gears: Array[Sprite2D] = [%GearLeft, %GearRight]
@onready var _inside: Node2D = %Inside


func _ready() -> void:
	super()
	for i in TRACK.size():
		var pull_: Vector2 = (TRACK[mini(i + 1, TRACK.size() - 1)] - TRACK[maxi(i - 1, 0)]) / 6.0
		_way.add_point(TRACK[i], -pull_, pull_)
	_fill_the_hopper()


## A heap of ore on the rod, always the same.
func _fill_the_hopper() -> void:
	var art: Texture2D = load("res://art/level_106/ore.png")
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/smooth_art.gdshader")
	var rows := [[182, 449, 6, 43], [204, 414, 5, 43], [190, 380, 5, 48], [226, 348, 4, 42], [262, 320, 2, 46]]
	for r in rows.size():
		for i in rows[r][2]:
			var stone := Sprite2D.new()
			stone.texture = art
			stone.region_enabled = true
			stone.region_rect = Rect2(96 * ((r * 2 + i) % 3), 0, 96, 96)
			stone.scale = Vector2.ONE * (ORE_SIZE + 0.05 * sin(i * 2.7 + r * 5.1))
			stone.rotation = i * 2.1 + r * 1.3
			stone.position = Vector2(rows[r][0] + i * rows[r][3] + 4.0 * sin(i * 4.0 + r), rows[r][1] + 3.0 * cos(i * 3.0 + r))
			stone.material = look
			%Ore.add_child(stone)
			_stones.append(stone)


func _process(delta: float) -> void:
	super(delta)
	if not _beam_gone:
		var spring := Spring.step(Vector2(_tilt, _tilt_speed), _stiff, _damp, delta, 0.0, _tilt_target)
		_tilt = spring.x
		_tilt_speed = spring.y
		_beam.rotation = _tilt
	if _rider != INF:
		_miner.position = PIVOT + Vector2(_rider, DECK).rotated(_tilt)
	if not _caught:
		var top := _catch.position.y - 38.0
		_chain.region_rect = Rect2(0, 0, 19, maxf(top - _chain.position.y, 0.0))
		var turn := (_catch.position.y - 810.0) / 34.0
		_gears[0].rotation = 0.2 + turn
		_gears[1].rotation = 0.55 - turn * 1.34


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"brake":
			await _lower_the_catch()
		"ore":
			await _load_the_cart(next.status == "lost")
		"gate" when next.status == "won":
			await _cross()
		"gate":
			await _tip_over()
		"axle":
			await _lose_the_span("ore" in previous.open)


## The stone runs down its chain and lands on the far end of the seesaw.
func _lower_the_catch() -> void:
	pin("brake").pull(360.0, 0.26)
	cue([[0.05, func() -> void: _miner.feel(Miner.Mood.ALARM); _miner.jolt(0.4)]])
	var rest := PIVOT + CATCH_REST.rotated(LOW)
	var fall := create_tween()
	fall.tween_property(_catch, "position", rest, 0.42).set_delay(0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.56)
	_catch.position = rest
	_stand_on_the_beam()
	_tilt_speed += 1.5
	knock(7.0)
	Fx.dust(_front, rest + Vector2(-20, 34), 7, 0.5)
	Fx.sparks(_front, rest + Vector2(0, 34), Vector2(26, 4), 9, 0.08, 0.6)
	# The slack chain swings out.
	create_tween().tween_property(_chain, "rotation", 0.09, 0.22).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_chain, "rotation", 0.0, 0.9).set_delay(0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await wait(0.75)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.45)


func _stand_on_the_beam() -> void:
	_caught = true
	_catch.reparent(_beam)
	create_tween().tween_property(_catch, "rotation", 0.0, 0.08)
	create_tween().tween_property(_catch, "position", CATCH_REST, 0.08)


## The heap falls into the cart, the latch gives way, and off it goes.
func _load_the_cart(lost: bool) -> void:
	pin("ore").pull(420.0, 0.28)
	_miner.feel(Miner.Mood.ALARM)
	for i in _stones.size():
		var stone := _stones[i]
		var late := 0.08 + 0.035 * (450.0 - stone.position.y) / 10.0 + 0.02 * absf(stone.position.x - 302.0) / 10.0
		var neck := Vector2(clampf(302.0 + (stone.position.x - 302.0) * 0.42, 258.0, 346.0), 512.0)
		_throw(stone, neck, 0.20, 0.0, (302.0 - stone.position.x) * 0.012, late)
		# The first ones sink into the cart, the last ones make the heap.
		var shown := i - (_stones.size() - 9)
		var spot := Vector2(-38.0 + (i % 5) * 19.0, -58.0)
		if shown >= 0:
			spot = [Vector2(-42, -80), Vector2(-20, -83), Vector2(3, -82), Vector2(26, -83), Vector2(45, -79), Vector2(-28, -98), Vector2(-4, -101), Vector2(20, -98), Vector2(-3, -114)][shown]
		_throw(stone, _cart.position + spot, 0.30, 0.0, 1.4, late + 0.20)
		cue([[late + 0.50, func() -> void:
			stone.reparent(_load)
			if shown >= 0:
				_load.move_child(stone, 0)
			knock(2.2)
			_cart.position.y = 907.5
			glide(_cart, "position:y", 905.0, 0.08)]])
	cue([[0.55, func() -> void: Fx.dust(_front, Vector2(292, 826), 8, 0.5)], [0.95, func() -> void: Fx.dust(_front, Vector2(292, 820), 8, 0.5)]])
	await wait(1.42)
	# The load presses the latch flat.
	glide(_latch, "rotation", 1.75, 0.14, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	Fx.sparks(_front, _latch.position, Vector2(6, 4), 8, 0.08, 0.5)
	await wait(0.10)
	await _roll_down()
	if lost:
		await _run_away()
	else:
		await _run_into_the_catch()


func _roll_down() -> void:
	var length := _way.get_baked_length()
	var sparks := Fx.sparks(_steam, _cart.position, Vector2(20, 2), 16, 0.75, 0.42)
	create_tween().tween_method(func(t: float) -> void:
		var at := t * length
		var back := _way.sample_baked(maxf(at - 32.0, 0.0), true)
		var front := _way.sample_baked(minf(at + 30.0, length), true)
		if at < 32.0:
			back.x -= 32.0 - at
		_cart.position = _way.sample_baked(at, true)
		_cart.rotation = (front - back).angle()
		sparks.position = _cart.position
		for wheel in _wheels:
			wheel.rotation = at / WHEEL, 0.0, 1.0, 0.92).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for moment: float in [0.5, 0.64, 0.76, 0.86]:
		cue([[moment, func() -> void: knock(2.6)]])
	await wait(0.92)
	# From here the cart belongs to the seesaw.
	_cart.reparent(_beam)
	knock(5.0)


## Clank. The cart stands, the far end sinks, and the walkway comes up level.
func _run_into_the_catch() -> void:
	create_tween().tween_property(_cart, "rotation", 0.0, 0.09)
	create_tween().tween_property(_cart, "position", Vector2(CART_REST, DECK), 0.12)
	_spin(66.0, 0.12)
	await wait(0.12)
	knock(9.0)
	Fx.sparks(_front, _on_beam(Vector2(270, -76)), Vector2(5, 18), 16, 0.08, 0.8)
	create_tween().tween_property(_cart, "position:x", CART_REST - 7.0, 0.06)
	create_tween().tween_property(_cart, "position:x", CART_REST, 0.10).set_delay(0.06)
	create_tween().tween_property(_catch, "position:x", CATCH_REST.x + 5.0, 0.05)
	create_tween().tween_property(_catch, "position:x", CATCH_REST.x, 0.10).set_delay(0.05)
	for stone: Node2D in _load.get_children():
		var home := stone.position
		create_tween().tween_property(stone, "position", home + Vector2(4, -5), 0.06)
		create_tween().tween_property(stone, "position", home, 0.14).set_delay(0.06)
	_tilt_target = 0.0
	_stiff = 95.0
	cue([[0.20, func() -> void: knock(5.0); Fx.dust(_front, Vector2(220, 1252), 7, 0.45)]])
	await wait(0.95)
	_miner.feel(Miner.Mood.RELIEF)
	_miner.jolt(0.6)
	await wait(0.55)
	_miner.feel(Miner.Mood.CALM)


func _on_beam(p: Vector2) -> Vector2:
	return PIVOT + p.rotated(_tilt)


func _spin(distance: float, seconds: float) -> void:
	for wheel in _wheels:
		glide(wheel, "rotation", wheel.rotation + distance / WHEEL, seconds, 0.0, Tween.TRANS_LINEAR)


## Nothing at the end of the seesaw. It dips, and the cart slides off.
func _run_away() -> void:
	create_tween().tween_property(_cart, "rotation", 0.0, 0.10)
	create_tween().tween_property(_cart, "position", Vector2(236.0, DECK), 0.20)
	_spin(110.0, 0.2)
	_tilt_target = 0.62
	_stiff = 70.0
	await wait(0.20)
	create_tween().tween_property(_cart, "position:x", 322.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_spin(90.0, 0.26)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.26)
	_cart.reparent(_inside)
	var from := _cart.position
	_throw(_cart, Vector2(minf(from.x + 26.0, 742.0), WATER_Y + 120.0), 0.36, 6.0, 0.9)
	_tilt_target = LOW
	_stiff = 60.0
	_damp = 4.5
	# Some of the ore jumps out on the way down.
	var loose := _load.get_children()
	for i in mini(loose.size(), 5):
		var stone: Node2D = loose[loose.size() - 1 - i]
		stone.reparent(_inside)
		_throw(stone, Vector2(690.0 + i * 18.0, WATER_Y + 60.0), 0.40 + 0.05 * i, 40.0 + 14.0 * i, 3.0)
		cue([[0.42 + 0.05 * i, stone.hide]])
	await wait(0.30)
	_splash(Vector2(700, WATER_Y), 1.9)
	knock(8.0)
	await wait(0.10)
	_cart.hide()
	await wait(0.55)
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.8)
	pin("brake").beckon()
	await wait(0.75)


func _cross() -> void:
	_lift_gate()
	await wait(0.18)
	_miner.feel(Miner.Mood.CALM)
	_miner.hop(1, 30.0)
	await wait(0.42)
	_miner.walk_to(treasure_x)
	# The loaded end stays down, but the boards answer his steps.
	while _miner.is_walking():
		await wait(0.24)
		if _miner.position.x > 215.0:
			_tilt_speed -= 0.05
	await _find_treasure()


## No weight on the other side: his end drops away under him.
func _tip_over() -> void:
	_lift_gate()
	await wait(0.2)
	_miner.feel(Miner.Mood.CALM)
	await wait(0.2)
	_miner.walk_to(196.0)
	await _miner.arrived
	# One step down to the hanging end.
	var step := _on_beam(Vector2(-204.0, DECK))
	_throw(_miner, step, 0.24, 14.0)
	await wait(0.24)
	_rider = -204.0
	_miner.jolt(1.2)
	_miner.feel(Miner.Mood.ALARM)
	knock(3.0)
	_tilt_target = -0.92
	_stiff = 34.0
	_damp = 3.0
	glide(_miner, "rotation", -0.30, 0.40)
	await wait(0.26)
	_miner.feel(Miner.Mood.SHOUT)
	create_tween().tween_property(self, "_rider", -262.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.24)
	_rider = INF
	_miner.reparent(_inside)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(0, -130), 128.0, 210.0)
	_throw(_miner, Vector2(306.0, WATER_Y + 190.0), 0.34, 4.0, -0.5)
	_tilt_target = LOW
	_stiff = 60.0
	await wait(0.24)
	_splash(Vector2(304, WATER_Y), 1.5)
	await wait(0.65)
	# He comes up again, wet and without his helmet.
	_miner.rotation = 0.0
	_miner.position = Vector2(300.0, WATER_Y + 190.0)
	_miner.feel(Miner.Mood.SAD)
	create_tween().tween_property(_miner, "position:y", WATER_Y + 82.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.steam(_front, Vector2(302, WATER_Y), Vector2(40, 2), 5, 0.06, Color(0.42, 0.72, 0.90, 0.5), 0.4, 0.4)
	create_tween().set_loops(20).tween_method(func(t: float) -> void: _miner.position.y = WATER_Y + 82.0 + 4.0 * sin(t * TAU), 0.0, 1.0, 1.7).set_delay(0.5)
	await wait(1.15)


## Without its axle the whole seesaw goes down, with whatever stands on it.
func _lose_the_span(loaded: bool) -> void:
	pin("axle").pull(240.0, 0.26)
	_miner.feel(Miner.Mood.ALARM)
	_miner.jolt(0.7)
	await wait(0.22)
	_beam_gone = true
	knock(5.0)
	var seconds := 0.46
	create_tween().tween_property(_beam, "position:y", WATER_Y + 190.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(_beam, "rotation", 0.10 if loaded else -0.36, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.30)
	for x: float in [290.0, 668.0]:
		_splash(Vector2(x, WATER_Y), 1.5 if x < 400.0 or not loaded else 2.0)
	await wait(0.30)
	_beam.hide()
	await wait(0.45)
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.8)
	await wait(0.75)
