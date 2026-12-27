class_name Level114
extends StageBoard
## The Moving Target. Fill the tub, let it down, and let his own weight carry it
## to the hot strip. Only then it may tip.

const PARK := 90.0
const DOCK := 400.0
const TREADLE := 330.0
## The button on the floor: how far its cap stands out, where its picture begins,
## and the eye at its side where the rope is tied.
const RAISED := 24.0
const SUNK := 21.0
const CAP := Vector2(240.0, 1279.0)
const EYE := Vector2(254.0, 1291.0)
const EAR := 55.0
const HIGH := 70.0
const LOW := 160.0
const STRIP := Vector2(622.0, 1326.0)

var _full := false
var _low := false
var _tipped := false
var _swing := 0.0
var _swing_speed := 0.0
var _press := 0.0
var _slack := false
var _last_x := PARK

@onready var _track: Node2D = %Track
@onready var _hanger: Node2D = %Hanger
@onready var _load: Node2D = %Load
@onready var _bucket: Node2D = %Bucket
@onready var _fill: Sprite2D = %Fill
@onready var _haul: Line2D = %Haul
## The iron chain that ties the weight to one ear of the tub. Links are told apart
## by what they are made of, a thick rope and a chain, never by a colour.
var _tie := Cord.new(true, 0.74)
## The ring at the other end of the rope, on the carriage of the tub.
var _knot := Sprite2D.new()
## The dark edge that every painted thing has, under the rope.
var _shade := Line2D.new()
## A faint warm light on the wall around the button, as if a lamp stood by.
var _warmth := Sprite2D.new()

@onready var _treadle: Sprite2D = %Treadle
@onready var _tank: Sprite2D = %Water
@onready var _ropes: Array[Sprite2D] = [%Rope0, %Rope1]


func _ready() -> void:
	super()
	_shade.width = 15.0
	_shade.default_color = Color(0.03, 0.02, 0.02, 0.8)
	_shade.antialiased = true
	_haul.antialiased = true
	_shade.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(_shade)
	move_child(_shade, _haul.get_index())
	_warmth.texture = preload("res://art/shared/glow_soft.png")
	_warmth.material = Fx._add()
	_warmth.position = Vector2(330.0, 1300.0)
	_warmth.scale = Vector2(260.0, 130.0) / _warmth.texture.get_size()
	add_child(_warmth)
	move_child(_warmth, get_node("%ButtonFrame").get_index())
	add_child(_tie)
	move_child(_tie, _track.get_index())
	_treadle.region_enabled = true
	_knot.texture = preload("res://art/level_114/button_knot.png")
	_knot.position = Vector2(69.0, 48.0)
	_hanger.add_child(_knot)
	_stand_on_the_way()


## His way over the button: up onto the cap, wherever it is, and down again.
func _stand_on_the_way() -> void:
	var y := ledge_y
	var top := y - RAISED + _press
	_ways[_miner] = PackedVector2Array([Vector2(-200, y), Vector2(262, y), Vector2(278, top), Vector2(384, top), Vector2(402, y), Vector2(900, y)])


## The rope from the ring of the button over both wheels to the tub.
func rope() -> PackedVector2Array:
	var hand := _track.position + _hanger.position + Vector2(80.0, 48.0)
	return [EYE + Vector2(0.0, _press), Vector2(254, 706), Vector2(258, 690), Vector2(271, 681), Vector2(806, 681), Vector2(821, 688), Vector2(827, 700), Vector2(821, 713), Vector2(806, 718), hand]


## From the wheel above the weight to the far ear of the tub, in board units.
func tether() -> PackedVector2Array:
	var wheel: Vector2 = _track.position + %WeightPulley.position
	return [wheel, _mouth() + Vector2(EAR, 0.0)]


func _process(delta: float) -> void:
	super(delta)
	if not _tipped and not _slack:
		var ends := tether()
		_tie.ends(ends[0], ends[1])
	# The tub lags behind its rollers.
	var push := (_hanger.position.x - _last_x) / maxf(delta, 0.001)
	_last_x = _hanger.position.x
	var spring := Spring.step(Vector2(_swing, _swing_speed), 70.0, 3.4, delta, 0.0, push * 0.0011)
	_swing = spring.x
	_swing_speed = spring.y
	_load.rotation = clampf(_swing, -0.5, 0.5) - _track.rotation
	for i in 2:
		_ropes[i].region_rect.size.y = maxf((_bucket.position.y if not _tipped else _drop()) + 2.0, 4.0)
		(get_node("%Roller" + str(i)) as Sprite2D).rotation = _hanger.position.x / 15.0
	%WeightChain.region_rect.size.y = (%Weight.position.y - 40.0 - %WeightChain.position.y) / 0.9
	_treadle.position.y = CAP.y + _press
	_treadle.region_rect = Rect2(0.0, 0.0, 170.0, 55.0 - _press)
	_knot.modulate.a = _haul.modulate.a
	_shade.modulate.a = _haul.modulate.a
	_warmth.modulate = Color(0.95, 0.55, 0.20) * (0.86 + 0.14 * sin(_clock * 2.1)) * (1.0 - 0.6 * _press / SUNK)
	if _slack:
		return
	_haul.points = rope()
	_shade.points = _haul.points
	%PulleyLeft.rotation = -_hanger.position.x / 19.0
	%PulleyRight.rotation = -_hanger.position.x / 19.0


func _drop() -> float:
	return LOW if _low else HIGH


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"bucket":
			await _let_it_down()
		"water":
			await _fill_the_tub()
		"gate" when next.reason == "locked_bucket":
			await _pull_in_vain()
		"gate" when next.reason == "light_bucket":
			await _fling_the_empty_tub()
		"gate":
			await _haul_it_over()
		"tip" when next.status == "won":
			await _pour_and_cross()
		"tip":
			await _waste_the_water()
		"drain" when next.status == "lost":
			await _empty_the_tank()
		"drain":
			await _only_drops()
		"hook":
			await _lose_the_rail()


func _let_it_down() -> void:
	pin("bucket").pull(560.0, 0.26)
	_startle()
	_low = true
	var fall := create_tween()
	fall.tween_property(_bucket, "position:y", LOW, 0.24).set_delay(0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_bucket, "position:y", LOW - 9.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.tween_property(_bucket, "position:y", LOW, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.38)
	knock(5.0)
	_swing_speed = 0.5
	if _full:
		Fx.spray(_front, _mouth(), Vector2(36, 3), 14, 0.45)
	Fx.dust(_steam, _mouth() + Vector2(0, -90), 5, 0.3)
	await wait(0.5)
	_miner.feel(Miner.Mood.CALM)


## The middle of the tub's rim on the board.
func _mouth() -> Vector2:
	return _track.position + _hanger.position + _load.position + Vector2(0.0, _drop())


func _fill_the_tub() -> void:
	pin("water").pull(460.0, 0.26)
	_startle()
	create_tween().tween_property(_tank.material, "shader_parameter/level", 0.0, 1.35).set_delay(0.12)
	var stream: Stream = %Stream
	stream.reach(_mouth().y - stream.position.y + 4.0)
	cue([[0.20, func() -> void: stream.pour(1.2, 0.12)]])
	await wait(0.34)
	for i in 4:
		cue([[i * 0.26, func() -> void: Fx.spray(_front, _mouth(), Vector2(18, 2), 7, 0.34)]])
	glide(_fill, "modulate:a", 1.0, 0.7, 0.1)
	_full = true
	_swing_speed = 0.12
	# It hangs heavier now.
	var heavy := create_tween()
	heavy.tween_property(_load, "position:y", 46.0, 0.9)
	await wait(1.45)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_miner.feel(Miner.Mood.CALM)


func _step_on_the_treadle() -> void:
	await _set_off()
	_stand_on_the_way()
	_miner.walk_to(TREADLE)
	await _miner.arrived
	_miner.jolt(0.8)


## He sinks with the plate, and at the other end of the rope the tub sets off.
func _sink(depth: float, seconds: float) -> void:
	glide(self, "_press", depth, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_miner, "position:y", ledge_y - RAISED + depth, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	Fx.dust(_steam, Vector2(TREADLE, 1330), 6, 0.35)


func _haul_it_over() -> void:
	await _step_on_the_treadle()
	_sink(SUNK, 0.4)
	glide(_hanger, "position:x", DOCK, 1.35, 0.1, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
	await wait(0.5)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.95)
	knock(4.0)
	Fx.sparks(_front, _track.position + Vector2(DOCK + 50.0, -14.0), Vector2(8, 4), 10, 0.05, 0.5)
	await wait(0.75)
	_miner.feel(Miner.Mood.CALM)


## The weight drops, its line tears one ear loose, and the tub turns over.
func _turn_it_over() -> void:
	pin("tip").pull(360.0, 0.24)
	_startle()
	create_tween().tween_property(%Weight, "position:y", %Weight.position.y + 110.0, 0.24).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.34)
	knock(5.0)
	_tipped = true
	glide(_tie, "modulate:a", 0.0, 0.2)
	Fx.sparks(_front, _mouth() + Vector2(EAR, 0), Vector2(5, 5), 12, 0.05, 0.6)
	glide(_ropes[1], "rotation", -0.5, 0.2)
	glide(_ropes[1], "modulate:a", 0.0, 0.25, 0.1)
	var home := _bucket.position
	var turn := func(a: float) -> void:
		_bucket.rotation = a
		_bucket.position = home + Vector2(-EAR, 0.0) + Vector2(EAR, 0.0).rotated(a)
	var tween := create_tween()
	tween.tween_method(turn, 0.0, 2.05, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_method(turn, 2.05, 1.50, 0.26).set_trans(Tween.TRANS_SINE)
	tween.tween_method(turn, 1.50, 1.80, 0.30).set_trans(Tween.TRANS_SINE)
	await wait(0.24)


## Water out of the overturned tub, down to a height.
func _spill(to: float, seconds: float) -> void:
	var pour: Stream = %Pour
	pour.position = _mouth() + Vector2(-EAR + 32.0, 28.0)
	pour.reach(to - pour.position.y)
	pour.pour(seconds, 0.20)
	glide(_fill, "modulate:a", 0.0, 0.2)
	_full = false


func _pour_and_cross() -> void:
	await _turn_it_over()
	_spill(STRIP.y - 4.0, 1.0)
	await wait(0.20)
	Fx.spray(_front, STRIP + Vector2(0, -6), Vector2(40, 3), 30, 0.7)
	_cool_the_channel(STRIP)
	await wait(1.7)
	_miner.feel(Miner.Mood.RELIEF)
	_miner.hop(1, 26.0)
	await wait(0.45)
	_miner.feel(Miner.Mood.CALM)
	_stand_on_the_way()
	_miner.walk_to(treasure_x)
	while _miner.position.x < TREADLE + 78.0:
		await wait(0.03)
	_slack = true
	glide(self, "_press", 0.0, 0.3)
	await _miner.arrived
	await _find_treasure()


## Too soon: whatever was in it is on the floor now, and none of it is there.
func _waste_the_water() -> void:
	var was_full := _full
	await _turn_it_over()
	if was_full:
		_spill(1318.0, 0.9)
		await wait(0.2)
		Fx.spray(_front, Vector2(310, 1318), Vector2(40, 3), 34, 0.8)
		Fx.steam(_front, Vector2(310, 1316), Vector2(60, 4), 6, 0.3, Color(0.42, 0.72, 0.90, 0.5), 0.5, 0.4)
		_miner.feel(Miner.Mood.SHOUT)
		await wait(0.9)
	else:
		_low = true
		await wait(0.5)
		Fx.dust(_front, _mouth() + Vector2(0, 60), 6, 0.4)
	await wait(0.4)
	pin("gate").beckon()
	await _give_up(1.0)


## A dry or hooked tub does not move the way he needs it.
func _pull_in_vain() -> void:
	await _step_on_the_treadle()
	for i in 3:
		_sink(4.0, 0.08)
		_miner.jolt(0.6)
		_swing_speed = 0.8 if i % 2 else -0.8
		create_tween().tween_property(pin("bucket"), "position:y", pin("bucket").position.y + 3.0, 0.05)
		create_tween().tween_property(pin("bucket"), "position:y", pin("bucket").position.y, 0.10).set_delay(0.05)
		Fx.sparks(_front, Vector2(326, 856), Vector2(40, 2), 6, 0.04, 0.4)
		knock(2.0)
		await wait(0.30)
		_miner.hop(1, 30.0)
		await wait(0.24)
	_miner.feel(Miner.Mood.ALARM)
	await wait(0.4)
	pin("bucket").beckon()
	await _give_up(1.0)


## Nothing in it to hold it back. It shoots to the end and comes all the way home.
func _fling_the_empty_tub() -> void:
	await _step_on_the_treadle()
	_sink(SUNK, 0.12)
	glide(_hanger, "position:x", 470.0, 0.34, 0.05, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.40)
	knock(8.0)
	Fx.sparks(_front, _track.position + Vector2(530.0, -10.0), Vector2(8, 6), 20, 0.05, 0.8)
	_miner.feel(Miner.Mood.ALARM)
	glide(_hanger, "position:x", PARK + 6.0, 0.62, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	glide(self, "_press", 0.0, 0.16)
	_miner.feel(Miner.Mood.SHOUT)
	_throw(_miner, Vector2(150.0, 1326.0), 0.55, 120.0)
	await wait(0.56)
	Fx.dust(_front, Vector2(150, 1326), 8, 0.5)
	_miner.jolt(1.6)
	await wait(0.4)
	pin("water").beckon()
	await _give_up(1.0)


## The side tap. The only water there is goes to waste.
func _empty_the_tank() -> void:
	pin("drain").pull(420.0, 0.26)
	_startle()
	create_tween().tween_property(_tank.material, "shader_parameter/level", 0.0, 1.5).set_delay(0.12)
	(%TapStream as Stream).pour(1.35, 0.14)
	await wait(0.24)
	# It breaks on the rail and rains down on both sides.
	for i in 6:
		cue([[i * 0.22, func() -> void: Fx.spray(_front, Vector2(452, 640), Vector2(20, 3), 14, 0.55)]])
		cue([[0.5 + i * 0.22, func() -> void: Fx.spray(_front, Vector2(452, 1322), Vector2(70, 3), 7, 0.25)]])
	await wait(1.3)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.4)
	await _give_up(1.0)


func _only_drops() -> void:
	pin("drain").pull(420.0, 0.26)
	_startle()
	for i in 3:
		cue([[0.2 + i * 0.16, func() -> void: Fx.spray(_front, Vector2(452, 480), Vector2(4, 2), 3, 0.1)]])
	await wait(0.8)
	_miner.feel(Miner.Mood.CALM)


## The far end of the rail comes down, and everything on it runs that way.
func _lose_the_rail() -> void:
	pin("hook").pull(300.0, 0.22)
	_startle()
	_slack = true
	glide(_haul, "modulate:a", 0.0, 0.2)
	glide(_tie, "modulate:a", 0.0, 0.2)
	var fall := create_tween()
	fall.tween_property(_track, "rotation", 0.42, 0.36).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_track, "rotation", 0.37, 0.10)
	fall.tween_property(_track, "rotation", 0.40, 0.12)
	glide(_hanger, "position:x", 500.0, 0.55, 0.30, Tween.TRANS_QUAD, Tween.EASE_IN)
	if not pin("bucket").pulled:
		cue([[0.30, func() -> void: pin("bucket").pull(560.0, 0.22)]])
	await wait(0.48)
	knock(9.0)
	Fx.dust(_front, Vector2(800, 890), 10, 0.6)
	await wait(0.38)
	knock(6.0)
	var at := _track.position + (_hanger.position + Vector2(0, 54)).rotated(_track.rotation) + Vector2(0, _drop() + 60.0)
	if _full:
		glide(_fill, "modulate:a", 0.0, 0.2)
		Fx.spray(_front, at + Vector2(0, -60), Vector2(40, 4), 36, 0.8)
	Fx.sparks(_front, at + Vector2(0, -80), Vector2(40, 10), 18, 0.06, 0.8)
	await wait(0.8)
	await _give_up(1.0)
