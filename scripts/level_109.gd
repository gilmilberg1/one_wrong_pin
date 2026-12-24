class_name Level109
extends CaveBoard
## Dinner Bell. The fish draws the crocodile off the road into the recess. Only
## the bars keep it there once somebody walks past.

const ROAD_Y := 1184.0
const DEN := Vector2(604.0, 1160.0)
const ROAD_SIZE := 0.56
const DEN_SIZE := 0.49
const DOOR_FALL := 270.0
const WATER_Y := 1494.0
## Planks of the hatch: left and right edge at the back and at the front in the
## giant's bridge, whose picture they share.
const PLANKS := [[319, 350], [351, 390], [395, 429], [430, 466], [466, 505], [513, 546], [547, 579]]
const PLANK_ART := Vector2(256.0, 1128.0)
const PLANK_LIFT := 31.0
const HATCH_X := 332.0

var _planks: Array[Polygon2D] = []
var _dip: PackedFloat32Array = []
var _dip_speed: PackedFloat32Array = []
var _planks_gone := false
## Where the crocodile looks: -1 left as painted, 1 right.
var _side := -1.0
var _size := ROAD_SIZE
var _ringing := 0.0
var _in_den := false
var _turning: Tween

@onready var _den: Node2D = %Den
@onready var _stage: Node2D = %Stage
@onready var _catch: Node2D = %Catch
@onready var _fish: Sprite2D = %Fish
@onready var _line: Sprite2D = %Line
@onready var _door: Sprite2D = %Door
@onready var _bell: Sprite2D = %Bell
@onready var _bell_rope: Sprite2D = %BellRope
@onready var _inside: Node2D = %Inside
@onready var _beast: Node2D = %Beast
@onready var _croc: Crocodile = %Crocodile
@onready var _tail: Sprite2D = %Tail


func _ready() -> void:
	super()
	var art: Texture2D = load("res://art/level_15/planks.png")
	for spec: Array in PLANKS:
		var plank := Polygon2D.new()
		var back := func(x: float) -> float: return 462.0 + (x - 462.0) * 170.0 / 201.0
		var points := PackedVector2Array([Vector2(back.call(spec[0]), 1131), Vector2(back.call(spec[1]), 1131), Vector2(spec[1] + 0.5, 1165), Vector2(spec[1] + 0.5, 1183), Vector2(spec[0], 1183), Vector2(spec[0], 1165)])
		var middle := Vector2((spec[0] + spec[1]) * 0.5, 1160.0)
		var local := PackedVector2Array()
		var uv := PackedVector2Array()
		for p in points:
			local.append(p - middle)
			uv.append(p - PLANK_ART)
		plank.polygon = local
		plank.uv = uv
		plank.texture = art
		plank.antialiased = true
		plank.scale.x = 0.90
		plank.position = Vector2(HATCH_X + (middle.x - 449.0) * 0.90, middle.y + PLANK_LIFT)
		plank.set_meta("home", plank.position)
		%Planks.add_child(plank)
		_planks.append(plank)
	_dip.resize(_planks.size())
	_dip_speed.resize(_planks.size())


func _process(delta: float) -> void:
	super(delta)
	_beast.scale = Vector2(-_side, 1.0) * _size
	_tail.rotation = 0.03 * sin(_clock * 1.9) + 0.10 * _croc.scramble * sin(_clock * 21.0)
	_tail.position = Vector2(302.0, -22.0)
	var dark := 1.0 - _croc.shadow
	_tail.modulate = Color(dark, dark, dark)
	_bell.rotation = 0.34 * _ringing * sin(_clock * 11.0)
	if _planks_gone:
		return
	for i in _planks.size():
		var spring := Spring.step(Vector2(_dip[i], _dip_speed[i]), 420.0, 13.0, delta)
		_dip[i] = spring.x
		_dip_speed[i] = spring.y
		_planks[i].position.y = _planks[i].get_meta("home").y + _dip[i]


func _press(x: float, strength: float) -> void:
	for i in _planks.size():
		var far := absf(_planks[i].get_meta("home").x - x) / 60.0
		_dip_speed[i] += strength * exp(-far * far)


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"bait":
			await _ring_for_dinner()
		"cage":
			await _drop_the_door()
			if next.status == "lost":
				await _shut_out()
			else:
				await _locked_in()
		"gate" when next.status == "won":
			await _walk_past()
		"gate" when "bait" in previous.open:
			await _spoil_the_dinner()
		"gate":
			await _meet_on_the_road()
		"hatch":
			await _open_the_hatch()


## Turn around on the spot, with a small hop of the body.
func _turn_to(side: float, seconds := 0.16) -> void:
	if side == _side:
		return
	if _turning:
		_turning.kill()
	_turning = create_tween()
	_turning.tween_property(self, "_side", side, seconds).set_trans(Tween.TRANS_SINE)


func _swing_the_bell() -> void:
	_ringing = 1.0
	create_tween().tween_property(self, "_ringing", 0.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in 3:
		cue([[0.10 + i * 0.29, func() -> void: Fx.sparks(_front, Vector2(458, 560), Vector2(44, 6), 5 - i, 0.05, 0.35)]])


## The rod slips out of the hook and tugs the rope on its way.
func _ring_for_dinner() -> void:
	pin("bait").pull(560.0, 0.28)
	_release_the_fish()
	cue([[0.05, func() -> void: _miner.feel(Miner.Mood.ALARM); _miner.jolt(0.4)]])
	cue([[0.20, func() -> void:
		_croc.mood = Crocodile.Mood.STARTLED
		_croc.jaw = 0.7
		_croc.head_move = Vector2(4, -16)]])
	await wait(0.62)
	_turn_to(1.0)
	await wait(0.22)
	_croc.mood = Crocodile.Mood.HUNGRY
	_croc.jaw = -0.12
	await wait(0.16)
	await _go_to(DEN, DEN_SIZE, 0.72)
	_enter(true)
	# Two bites and he forgets the road.
	_croc.jaw = -0.25
	glide(_croc, "head_move", Vector2(-26, 14), 0.14)
	await wait(0.16)
	_croc.jaw = 0.55
	_flip_the_fish(4.0, 0.2)
	await wait(0.16)
	for i in 2:
		_croc.jaw = 0.10
		await wait(0.13)
		_croc.jaw = 0.55
		_catch.position.x -= 3.0
		_flip_the_fish(3.0, -0.15 if i else 0.15)
		await wait(0.17)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.45)


## The fish drops, slaps on the stone and flips. The rope pulls the bell along.
func _release_the_fish() -> void:
	_swing_the_bell()
	create_tween().tween_property(_bell_rope, "rotation", 0.16, 0.16).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_bell_rope, "rotation", 0.0, 1.6).set_delay(0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var path := create_tween()
	path.tween_property(_catch, "position", Vector2(688.0, 1142.0), 0.32).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(_fish, "position", Vector2.ZERO, 0.32).set_delay(0.12)
	create_tween().tween_property(_fish, "rotation", 0.12, 0.30).set_delay(0.14)
	create_tween().tween_property(_line, "modulate:a", 0.0, 0.2).set_delay(0.12)
	cue([[0.44, func() -> void: knock(4.0); _splat()]])
	for hop: Array in [[0.44, 30.0, -0.5], [0.80, 18.0, 0.35], [1.10, 9.0, -0.2]]:
		cue([[hop[0], func() -> void: _flip_the_fish(hop[1], hop[2])]])


func _splat() -> void:
	Fx.spray(_den, _catch.position + Vector2(0, 14), Vector2(30, 2), 12, 0.45)


func _flip_the_fish(height: float, angle: float) -> void:
	var rest := 1142.0
	var tween := create_tween()
	tween.tween_property(_catch, "position:y", rest - height, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_catch, "position:y", rest, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(_fish, "rotation", angle, 0.11)
	create_tween().tween_property(_fish, "rotation", 0.05, 0.13).set_delay(0.11)


## Run to a place on quick feet.
func _go_to(place: Vector2, size: float, seconds: float) -> void:
	glide(_croc, "scramble", 1.0, 0.06)
	glide(_croc, "head_move", Vector2(-10, 4), 0.15)
	glide(_beast, "position", place, seconds)
	glide(self, "_size", size, seconds)
	glide(_croc, "shadow", 0.06 if place == DEN else 0.0, seconds)
	for i in 3:
		cue([[0.05 + i * 0.12, func() -> void: _press(_beast.position.x, 160.0)]])
	Fx.dust(_steam, _beast.position + Vector2(-60.0 * _side, 0), 6, 0.45)
	await wait(seconds)
	glide(_croc, "scramble", 0.0, 0.10)


## Behind the arch or in front of it.
func _enter(inside: bool) -> void:
	_in_den = inside
	_move_to_layer(_stage if inside else _inside)


## All layers share the coordinates of the board. A mirrored node must not have
## its transform kept by the engine, which would turn it on its back.
func _move_to_layer(layer: Node2D) -> void:
	_beast.reparent(layer, false)


## The bars run down behind the arch and bite into the floor.
func _drop_the_door() -> void:
	pin("cage").pull(420.0, 0.26)
	_miner.feel(Miner.Mood.ALARM)
	_miner.jolt(0.4)
	create_tween().tween_property(_door, "position:y", 520.0 + DOOR_FALL, 0.34).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not pin("bait").pulled:
		# On its way down the door knocks the other rod out of the wall.
		cue([[0.30, func() -> void:
			pin("bait").pull(560.0, 0.28)
			Fx.sparks(_front, Vector2(640, 1000), Vector2(60, 4), 12, 0.05, 0.6)
			_release_the_fish()]])
	await wait(0.46)
	knock(9.0)
	Fx.dust(_front, Vector2(612, 1162), 16, 0.6)
	Fx.sparks(_front, Vector2(612, 1158), Vector2(110, 3), 14, 0.08, 0.6)
	_rattle(1.0)


func _rattle(strength: float) -> void:
	var home := 470.0
	for step: Array in [[3.0, 0.04, 0.0], [-2.4, 0.06, 0.04], [1.4, 0.06, 0.10], [0.0, 0.08, 0.16]]:
		create_tween().tween_property(_door, "position:x", home + step[0] * strength, step[1]).set_delay(step[2])


## The noise behind his tail. He turns, and there are bars in front of his nose.
func _locked_in() -> void:
	_croc.mood = Crocodile.Mood.STARTLED
	_croc.jaw = 0.5
	_croc.head_move = Vector2(0, -14)
	_catch.hide()
	await wait(0.34)
	_turn_to(-1.0)
	await wait(0.26)
	_croc.mood = Crocodile.Mood.HUNGRY
	await _snap_at_the_bars()
	_miner.feel(Miner.Mood.RELIEF)
	_miner.jolt(0.6)
	_croc.head_move = Vector2.ZERO
	_croc.jaw = 0.0
	await wait(0.55)
	_miner.feel(Miner.Mood.CALM)


func _snap_at_the_bars() -> void:
	_croc.jaw = -0.25
	glide(_croc, "head_move", Vector2(-10, -4), 0.10)
	await wait(0.12)
	_croc.jaw = 0.95
	glide(_croc, "head_move", Vector2(-24, 2), 0.06)
	await wait(0.07)
	knock(3.0)
	_rattle(1.0)
	await wait(0.16)


## The door is down and the fish lies behind it. The road is his again.
func _shut_out() -> void:
	_croc.mood = Crocodile.Mood.STARTLED
	_croc.jaw = 0.6
	_croc.head_move = Vector2(0, -16)
	await wait(0.40)
	_turn_to(1.0)
	await wait(0.45)
	_croc.mood = Crocodile.Mood.SMUG
	_croc.head_move = Vector2.ZERO
	await wait(0.40)
	_turn_to(-1.0)
	await wait(0.28)
	_croc.mood = Crocodile.Mood.HUNGRY
	_croc.jaw = 0.0
	_miner.feel(Miner.Mood.SHOUT)
	_miner.jolt(0.8)
	await wait(0.45)
	_miner.feel(Miner.Mood.SAD)
	await wait(0.75)


func _walk_past() -> void:
	_lift_gate()
	await wait(0.18)
	_miner.feel(Miner.Mood.CALM)
	_miner.hop(1, 30.0)
	await wait(0.42)
	_miner.walk_to(treasure_x)
	var tried := false
	while _miner.is_walking():
		await wait(0.12)
		var x := _miner.position.x
		if x > 206.0 and x < 460.0:
			_press(x, 34.0)
		# The head follows him from one side to the other.
		if x > 400.0 and not tried:
			tried = true
			_miner.feel(Miner.Mood.ALARM)
			_snap_at_the_bars()
		if x > 600.0 and _side < 0.0:
			_turn_to(1.0)
			_miner.feel(Miner.Mood.CALM)
			cue([[0.2, func() -> void: _snap_at_the_bars()]])
	cue([[0.9, func() -> void: _croc.mood = Crocodile.Mood.SMUG; _croc.jaw = 0.8; _croc.head_move = Vector2(4, 10)]])
	# The bell steps back into the dark, the golden words appear in front of it.
	glide(_bell, "modulate", Color(0.16, 0.19, 0.27), 0.7, 0.9)
	await _find_treasure()


## Nobody lured it away. It only has to wait for him.
func _meet_on_the_road() -> void:
	_lift_gate()
	await wait(0.2)
	_miner.feel(Miner.Mood.CALM)
	await wait(0.25)
	_miner.walk_to(168.0)
	await _miner.arrived
	await _gobble()


## Footsteps beat fish. It leaves the open recess before he is past.
func _spoil_the_dinner() -> void:
	_lift_gate()
	await wait(0.2)
	_miner.feel(Miner.Mood.CALM)
	await wait(0.25)
	_miner.walk_to(372.0)
	await wait(0.55)
	_croc.mood = Crocodile.Mood.STARTLED
	_croc.head_move = Vector2(0, -16)
	_croc.jaw = 0.4
	await wait(0.22)
	_turn_to(-1.0)
	await wait(0.24)
	_miner.feel(Miner.Mood.ALARM)
	_enter(false)
	_croc.jaw = -0.2
	await _go_to(Vector2(536.0, ROAD_Y - 6.0), ROAD_SIZE, 0.36)
	if _miner.is_walking():
		await _miner.arrived
	await _gobble()


## The mouth closes on him, and only the helmet comes back.
func _gobble() -> void:
	var from := _beast.position
	_croc.mood = Crocodile.Mood.SMUG
	_croc.jaw = 0.55
	glide(_beast, "position:x", from.x + 16.0, 0.20)
	glide(_croc, "head_move", Vector2(10, 18), 0.20)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.hop(1, 26.0)
	await wait(0.30)
	_move_to_layer($Heroes)
	_croc.jaw = -0.45
	glide(_beast, "position:x", _miner.position.x + 74.0, 0.13, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(_croc, "head_move", Vector2(-30, -26), 0.13, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	await wait(0.13)
	_croc.jaw = 1.0
	await wait(0.05)
	knock(9.0)
	_miner.hide()
	Fx.dust(_front, _miner.position + Vector2(10, -50), 10, 0.75)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(-6, -120), maxf(_miner.position.x - 130.0, 96.0), 90.0)
	await wait(0.14)
	_croc.mood = Crocodile.Mood.FULL
	glide(_croc, "bulge", 1.0, 0.1)
	glide(_beast, "position:x", from.x, 0.36, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(_croc, "head_move", Vector2(0, 6), 0.34, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.40)
	for i in 3:
		_croc.jaw = 0.80
		await wait(0.11)
		_croc.jaw = 1.0
		await wait(0.13)
	glide(_croc, "bulge", 0.0, 0.2)
	await wait(0.18)
	_croc.jaw = 0.62
	Fx.steam(_front, _beast.position + Vector2(-84, -62), Vector2(5, 5), 4, 0.2, Color(0.72, 0.80, 0.62), 0.32, 0.5)
	await wait(0.30)
	_croc.jaw = 0.95
	_croc.mood = Crocodile.Mood.SMUG
	await wait(0.35)


## The boards go down, with the crocodile if it still lies on them. So does the road.
func _open_the_hatch() -> void:
	pin("hatch").pull(560.0, 0.30)
	_miner.feel(Miner.Mood.ALARM)
	_miner.jolt(0.8)
	await wait(0.24)
	_planks_gone = true
	knock(5.0)
	for i in _planks.size():
		var plank := _planks[i]
		var late := 0.03 * absf(i - 3.0) + 0.03 * (i % 3)
		_throw(plank, plank.position + Vector2((i - 3.0) * -7.0, WATER_Y - 1120.0), 0.52, 4.0, (1.0 if i % 2 else -1.0) * (0.7 + 0.23 * (i % 4)), late)
		glide(plank, "modulate", Color(0.25, 0.30, 0.40), 0.4, late + 0.12)
		cue([[late + 0.54, plank.hide]])
	cue([[0.52, func() -> void: _splash(Vector2(332, WATER_Y - 4.0), 0.8)]])
	if not _in_den:
		# He hangs in the air for as long as it takes to notice.
		_croc.mood = Crocodile.Mood.STARTLED
		_croc.jaw = -0.2
		_croc.head_move = Vector2(0, -18)
		glide(_croc, "scramble", 1.0, 0.05)
		await wait(0.34)
		# Nose first, so the whole length fits the shaft.
		create_tween().tween_property(_beast, "rotation", -1.35, 0.30).set_trans(Tween.TRANS_SINE)
		create_tween().tween_property(_beast, "position:x", 372.0, 0.28).set_trans(Tween.TRANS_SINE)
		create_tween().tween_property(_beast, "position:y", WATER_Y + 250.0, 0.56).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		glide(_croc, "shadow", 0.6, 0.4, 0.08)
		await wait(0.40)
		_splash(Vector2(332, WATER_Y - 4.0), 2.0)
		knock(9.0)
		await wait(0.5)
		_beast.hide()
	else:
		await wait(0.9)
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.8)
	await wait(0.9)
