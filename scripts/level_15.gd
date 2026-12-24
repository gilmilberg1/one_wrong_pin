class_name Level15
extends CaveBoard
## Let Sleeping Giants Lie. The boulders chase the giant into his doorway and
## roll away down the gutters. The planks he stood on have to stay.

## Left and right edge of every plank at the back and at the front.
const PLANKS := [[315, 261, 290], [333, 291, 317], [358, 319, 350], [399, 351, 390], [434, 395, 429], [465, 430, 466], [498, 466, 505], [533, 513, 546], [560, 547, 579], [599, 587, 625], [630, 625, 661]]
const PLANK_ART := Vector2(256.0, 1128.0)
const PLANK_LIFT := 36.0
const DOORWAY := Vector2(464.0, 1094.0)
const WATER_Y := 1494.0

var _planks: Array[Polygon2D] = []
var _dip: PackedFloat32Array = []
var _dip_speed: PackedFloat32Array = []
var _planks_gone := false

@onready var _giant: Giant = %Giant
@onready var _den: Node2D = %Den
@onready var _bridge: Node2D = %Bridge
@onready var _boulders: Array[Sprite2D] = [%Boulder1, %Boulder2, %Boulder3]


func _ready() -> void:
	super()
	var art: Texture2D = load("res://art/level_15/planks.png")
	for spec: Array in PLANKS:
		var plank := Polygon2D.new()
		var back := func(x: float) -> float: return 462.0 + (x - 462.0) * 170.0 / 201.0
		var points := PackedVector2Array([Vector2(back.call(spec[1]), 1131), Vector2(back.call(spec[2]), 1131), Vector2(spec[2] + 0.5, 1165), Vector2(spec[2] + 0.5, 1183), Vector2(spec[1], 1183), Vector2(spec[1], 1165)])
		var middle := Vector2((spec[1] + spec[2]) * 0.5, 1160.0)
		var local := PackedVector2Array()
		var uv := PackedVector2Array()
		for p in points:
			local.append(p - middle)
			uv.append(p - PLANK_ART)
		plank.polygon = local
		plank.uv = uv
		plank.texture = art
		plank.antialiased = true
		plank.position = middle - Vector2(0.0, PLANK_LIFT)
		plank.set_meta("home", plank.position)
		_bridge.add_child(plank)
		_planks.append(plank)
	_dip.resize(_planks.size())
	_dip_speed.resize(_planks.size())


func _process(delta: float) -> void:
	super(delta)
	if _planks_gone:
		return
	# Boards give under weight and spring back.
	for i in _planks.size():
		var spring := Spring.step(Vector2(_dip[i], _dip_speed[i]), 420.0, 13.0, delta)
		_dip[i] = spring.x
		_dip_speed[i] = spring.y
		_planks[i].position.y = _planks[i].get_meta("home").y + _dip[i]


func _press(x: float, strength: float) -> void:
	for i in _planks.size():
		var far := absf(_planks[i].get_meta("home").x - x) / 95.0
		_dip_speed[i] += strength * exp(-far * far)


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"rocks":
			await _drop_the_boulders()
		"bridge":
			await _lose_the_bridge("rocks" in previous.open)
		"gate" when next.status == "won":
			await _cross()
		"gate":
			await _meet_the_giant()


## Three knocks on a thick skull, then he is gone and so are the stones.
func _drop_the_boulders() -> void:
	pin("rocks").pull(780.0, 0.30)
	cue([[0.04, func() -> void: _miner.feel(Miner.Mood.ALARM); _miner.jolt(0.5)]])
	# Middle, left, right: start, way past the beam, hit, weight, plank, gutter side.
	_send(1, 0.12, Vector2(452, 470), Vector2(470, 594), 1.3, Vector2(486, 1052), 1)
	_send(0, 0.24, Vector2(372, 500), Vector2(346, 690), 0.8, Vector2(306, 1056), -1)
	_send(2, 0.42, Vector2(556, 500), Vector2(596, 700), 0.8, Vector2(622, 1056), 1)
	cue([
		[1.12, func() -> void: _giant.feel(Giant.Mood.STARTLED); _giant.duck = 0.9],
		[1.26, _hide_the_giant],
		[2.9, func() -> void: _miner.feel(Miner.Mood.RELIEF); _miner.jolt(0.6)],
	])
	await wait(3.45)
	_miner.feel(Miner.Mood.CALM)


## One boulder: past the beam, on the giant, on a plank, down a gutter, away.
func _send(n: int, start: float, beam: Vector2, hit: Vector2, weight: float, plank: Vector2, side: int) -> void:
	var rock := _boulders[n]
	var spin := 1.3 * side
	var gutter := Vector2(464.0 + side * 118.0, 1212.0)
	var lip := Vector2(464.0 - side * 4.0, 1322.0)
	var t := start
	_throw(rock, beam, 0.16, 0.0, spin * 0.3, t)
	t += 0.16
	_throw(rock, hit, 0.17, 0.0, spin * 0.3, t)
	t += 0.17
	cue([[t, func() -> void:
		rock.z_index = 3
		_giant.jolt(weight)
		_giant.feel(Giant.Mood.STARTLED)
		knock(5.0 * weight)
		_press(470.0, 260.0 * weight)
		Fx.dust(_front, hit + Vector2(0, 62), 8, 0.6)]])
	_throw(rock, plank, 0.46, 46.0, spin, t)
	t += 0.46
	cue([[t, func() -> void:
		_press(plank.x, 620.0)
		knock(4.0)
		Fx.dust(_front, plank + Vector2(0, 66), 9, 0.6)]])
	_throw(rock, gutter, 0.30, 26.0, spin * 0.8, t)
	t += 0.30
	cue([[t, func() -> void:
		knock(3.0)
		Fx.dust(_front, gutter + Vector2(side * 46.0, 54.0), 7, 0.55)
		Fx.sparks(_front, gutter + Vector2(side * 46.0, 54.0), Vector2(14, 4), 7, 0.1, 0.6)]])
	_throw(rock, lip, 0.26, 0.0, -spin * 1.2, t)
	glide(rock, "modulate", Color(0.62, 0.66, 0.76), 0.26, t)
	t += 0.26
	_throw(rock, Vector2(lip.x - side * 26.0, WATER_Y + 90.0), 0.30, 0.0, -spin * 0.8, t)
	glide(rock, "modulate", Color(0.22, 0.27, 0.36), 0.28, t)
	t += 0.27
	cue([[t, func() -> void: rock.hide(); _splash(Vector2(lip.x - side * 26.0, WATER_Y - 6.0), 1.0)]])


## He backs into the doorway on quick feet and looks out from the dark.
func _hide_the_giant() -> void:
	var seconds := 0.85
	_giant.hurry = 1.0
	glide(_giant, "position", DOORWAY, seconds)
	glide(_giant, "size", 0.66, seconds)
	glide(_giant, "shadow", 0.80, seconds, 0.15)
	cue([
		[seconds * 0.55, func() -> void: _giant.reparent(_den)],
		[seconds, func() -> void: _giant.feel(Giant.Mood.HIDING)],
	])
	glide(_giant, "hurry", 0.0, 0.2, seconds)
	glide(_giant, "duck", 0.55, 0.3, seconds)


func _cross() -> void:
	_lift_gate()
	await wait(0.18)
	_miner.feel(Miner.Mood.CALM)
	_miner.hop(1, 30.0)
	await wait(0.42)
	_miner.walk_to(treasure_x)
	# The boards answer his steps.
	while _miner.is_walking():
		await wait(0.24)
		if _miner.position.x > 262.0:
			_press(_miner.position.x, 70.0)
	await _find_treasure()


## Without the pin nothing holds the planks.
func _lose_the_bridge(empty: bool) -> void:
	pin("bridge").pull(560.0, 0.32)
	_miner.feel(Miner.Mood.ALARM)
	_miner.jolt(0.8)
	await wait(0.26)
	_planks_gone = true
	for i in _planks.size():
		var plank := _planks[i]
		var late := 0.028 * absf(i - 5.0) + 0.03 * (i % 3)
		_throw(plank, plank.position + Vector2((i - 5.0) * -7.0, WATER_Y - 1040.0), 0.62, 5.0, (1.0 if i % 2 else -1.0) * (0.8 + 0.23 * (i % 4)), late)
		glide(plank, "modulate", Color(0.25, 0.30, 0.40), 0.5, late + 0.15)
		cue([[late + 0.62, plank.hide]])
	cue([[0.62, func() -> void: _splash(Vector2(464, WATER_Y - 6.0), 0.8)]])
	if not empty:
		# He notices last.
		_giant.feel(Giant.Mood.STARTLED)
		await wait(0.42)
		_giant.lunge = Vector2(0, 14)
		await wait(0.16)
		glide(_giant, "shadow", 0.7, 0.45, 0.1)
		create_tween().tween_property(_giant, "position:y", WATER_Y + 560.0, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await wait(0.52)
		_splash(Vector2(464, WATER_Y - 6.0), 2.0)
		knock(9.0)
		await wait(0.5)
		_giant.hide()
	else:
		await wait(0.95)
		_giant.feel(Giant.Mood.SMUG)
		_giant.duck = 0.1
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.8)
	await wait(0.75)


## An early walk ends in front of a very large, very annoyed face.
func _meet_the_giant() -> void:
	_lift_gate()
	await wait(0.2)
	_miner.feel(Miner.Mood.CALM)
	await wait(0.2)
	_miner.walk_to(238.0)
	await _miner.arrived
	_miner.feel(Miner.Mood.ALARM)
	glide(_giant, "lunge", Vector2(-34, 34), 0.30)
	await wait(0.42)
	_giant.feel(Giant.Mood.ROAR)
	glide(_giant, "lunge", Vector2(-92, 74), 0.12, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.10)
	knock(8.0)
	var breath := Fx.steam(_front, Vector2(330, 850), Vector2(12, 14), 20, 0.7, Color(0.72, 0.80, 0.70), 0.62, 0.0)
	breath.direction = Vector2(-1.0, 0.42)
	breath.spread = 13.0
	breath.gravity = Vector2.ZERO
	breath.initial_velocity_min = 330.0
	breath.initial_velocity_max = 520.0
	breath.lifetime = 0.55
	_miner.feel(Miner.Mood.SHOUT)
	_miner.hop(1, 40.0)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(-4, -150), 98.0, 90.0)
	create_tween().tween_property(_miner, "position:x", 136.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in 4:
		cue([[0.12 + i * 0.13, func() -> void: knock(5.0)]])
	await wait(0.78)
	_giant.feel(Giant.Mood.SMUG)
	glide(_giant, "lunge", Vector2.ZERO, 0.45)
	_miner.feel(Miner.Mood.SOOTY)
	await wait(0.55)
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.7)
	await wait(0.6)
