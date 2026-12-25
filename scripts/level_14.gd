class_name Level14
extends CaveBoard
## One Tooth Left. The first pull lets the press take its last tooth. Only the
## hanging stone, dropped into the gap, can stop it.

## How far the press stands from the falling stone, and from the miner's pack.
const TOOTH := 27.0
const REACH := 212.0
const STONE_DROP := 423.0
## The key's way: on the rod, on the sloping stone, over the edge, in his hands.
const KEY_REST := Vector2(634.0, 540.0)
const KEY_RAMP := Vector2(664.0, 744.0)
const KEY_EDGE := Vector2(592.0, 800.0)
const KEY_HAND := Vector2(26.0, -62.0)

## Travel of the press to the right, in painted pixels. Drives rod and gears.
var _travel := 0.0
var _shudder := 0.0
var _strain := 0.0
var _has_key := false

@onready var _press: Node2D = %Press
@onready var _rod: Sprite2D = %Rod
@onready var _gears: Array[Sprite2D] = [%GearTop, %GearMiddle, %GearLow]
@onready var _stone: Sprite2D = %Stone
@onready var _key: Sprite2D = %Key
@onready var _key_glow: Sprite2D = %KeyGlow
@onready var _door: Sprite2D = %Door
@onready var _shut: Sprite2D = %ChestShut
@onready var _open: Sprite2D = %Chest


func _ready() -> void:
	super()
	_rays_gain = 0.0


func _process(delta: float) -> void:
	super(delta)
	_shudder = move_toward(_shudder, 0.0, delta * 9.0)
	var shake := sin(_clock * 71.0) * _shudder
	# A press that waits still breathes against its last tooth.
	var idle := sin(_clock * 2.3) * 0.8 if _travel == 0.0 else 0.0
	var at := _travel + shake + idle
	_press.position.x = at
	_rod.scale.x = maxf(at + 40.0, 1.0) / 300.0
	var turn := (at + sin(_clock * 23.0) * _strain * 2.2) / 34.0
	_gears[0].rotation = 0.2 - turn * 1.1
	_gears[1].rotation = turn
	_gears[2].rotation = 0.4 + turn
	if not _has_key and is_instance_valid(_key_glow):
		_key_glow.position = _key.position - _key_glow.texture.get_size() * _key_glow.scale * 0.5
	_key_glow.modulate = Color(0.55, 0.34, 0.10) * (0.75 + 0.25 * sin(_clock * 2.0))


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"stop":
			await _drop_the_stone()
		"key" when next.status == "playing":
			pin("key").pull(560.0, 0.30)
			await _drop_the_key()
		"gate" when next.status == "won":
			await _unlock()
		"gate" when "stop" in previous.open:
			await _locked_out()
		_:
			await _caught(pin_id)


func _push(to: float, seconds: float, delay := 0.0, curve := Tween.TRANS_QUAD, easing := Tween.EASE_IN) -> void:
	glide(self, "_travel", to, seconds, delay, curve, easing)


## The stone lands in the gap an instant before the spikes do.
func _drop_the_stone() -> void:
	pin("stop").pull(420.0, 0.26)
	_miner.feel(Miner.Mood.ALARM)
	_miner.jolt(0.5)
	var home := _stone.position
	var fall := create_tween()
	fall.tween_property(_stone, "position:y", home.y + STONE_DROP, 0.34).set_delay(0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_stone, "position:y", home.y + STONE_DROP - 9.0, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.tween_property(_stone, "position:y", home.y + STONE_DROP, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var middle := home.x + 97.0
	_push(TOOTH, 0.22, 0.46)
	cue([
		[0.50, func() -> void:
			knock(9.0)
			_miner.hop(1, 26.0)
			Fx.dust(_front, Vector2(middle - 60, ledge_y), 9, 0.6)
			Fx.dust(_front, Vector2(middle + 60, ledge_y), 9, 0.6)],
		[0.68, func() -> void:
			knock(7.0)
			_shudder = 3.4
			_strain = 1.0
			for y: float in [1103.0, 1171.0, 1240.0]:
				Fx.sparks(_front, Vector2(307, y), Vector2(3, 5), 8, 0.08, 0.7)
			create_tween().tween_property(_stone, "position:x", home.x + 4.0, 0.06)],
		[1.05, func() -> void: _shudder = 2.0; Fx.sparks(_front, Vector2(150, 960), Vector2(12, 12), 7, 0.1, 0.5)],
		[1.35, func() -> void: _shudder = 1.4; Fx.steam(_front, Vector2(128, 1100), Vector2(16, 6), 8, 0.4, Color(0.72, 0.70, 0.68), 0.5)],
		[1.55, func() -> void: _miner.look_back(true)],
		[2.05, func() -> void: _miner.look_back(false); _miner.feel(Miner.Mood.RELIEF)],
	])
	glide(self, "_strain", 0.0, 0.8, 1.2)
	await wait(2.35)


## Rod out, key down: a clink on the slope, a slide, and into his hands.
func _drop_the_key() -> void:
	_miner.feel(Miner.Mood.ALARM)
	_throw(_key, KEY_RAMP, 0.34, 0.0, 0.62, 0.16)
	cue([[0.50, func() -> void:
		Fx.sparks(_front, KEY_RAMP + Vector2(-8, 34), Vector2(6, 3), 6, 0.06, 0.45)
		knock(1.5)]])
	_throw(_key, KEY_RAMP + Vector2(-16, 11), 0.14, 9.0, 0.10, 0.50)
	glide(_key, "position", KEY_EDGE, 0.30, 0.64, Tween.TRANS_QUAD, Tween.EASE_IN)
	_miner.walk_to(566.0)
	await wait(0.94)
	_miner.feel(Miner.Mood.CALM)
	var hand := _miner.position + KEY_HAND
	_throw(_key, Vector2(570.0, 852.0), 0.12, 0.0, -0.3)
	await wait(0.12)
	_throw(_key, hand + Vector2(-4, -26), 0.30, 0.0, -0.9)
	glide(_key, "scale", Vector2.ONE * 0.46, 0.30)
	await wait(0.17)
	_miner.hop(1, 34.0)
	await wait(0.13)
	_take_key()
	Fx.sparks(_front, hand, Vector2(10, 10), 9, 0.08, 0.5)
	_miner.feel(Miner.Mood.HAPPY)
	await wait(0.85)
	_miner.feel(Miner.Mood.CALM)


func _take_key() -> void:
	_has_key = true
	_key.reparent(_miner)
	_key.position = KEY_HAND / _miner.scale
	_key.rotation = 0.5
	_key_glow.reparent(_miner)
	_key_glow.position = _key.position - _key_glow.texture.get_size() * _key_glow.scale * 0.5


func _drop_the_door() -> void:
	var down := create_tween()
	down.tween_property(_door, "position:y", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	down.tween_property(_door, "position:y", -7.0, 0.06)
	down.tween_property(_door, "position:y", 0.0, 0.06)
	cue([[0.24, func() -> void:
		knock(6.0)
		Fx.dust(_front, Vector2(622, ledge_y), 7, 0.45)
		Fx.sparks(_front, Vector2(622, ledge_y - 4.0), Vector2(8, 2), 5, 0.05, 0.4)]])


func _walk_through() -> void:
	_lift_gate()
	await wait(0.3)
	_miner.feel(Miner.Mood.CALM)
	_miner.walk_to(treasure_x)
	await _miner.arrived
	_drop_the_door()


func _unlock() -> void:
	await _walk_through()
	await wait(0.34)
	# The key finds the blue lock.
	_key.reparent(_front)
	_key_glow.reparent(_front)
	_has_key = false
	var lock := _shut.position + Vector2(81.0, 146.0) * _shut.scale
	glide(_key, "rotation", -0.35, 0.34)
	glide(_key, "position", lock + Vector2(3, -22), 0.36)
	await wait(0.38)
	glide(_key, "rotation", 0.75, 0.20, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	Fx.sparks(_front, lock, Vector2(5, 5), 9, 0.08, 0.5)
	await wait(0.24)
	_key.hide()
	_key_glow.hide()
	_shut.hide()
	_open.show()
	var feet := _open.position + Vector2(0.0, 221.0 * _open.scale.y)
	var full := _open.scale
	create_tween().tween_method(func(t: float) -> void:
		_open.scale = full * Vector2(1.0 + (1.0 - t) * 0.05, t)
		_open.position.y = feet.y - 221.0 * _open.scale.y, 0.80, 1.0, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Fx.dust(_front, coins_at, 6, 0.4)
	glide(self, "_rays_gain", 1.0, 0.25)
	await wait(0.1)
	await _find_treasure()


## The door falls shut behind him and the key still hangs on the other side.
func _locked_out() -> void:
	await _walk_through()
	await wait(0.42)
	for i in 3:
		create_tween().tween_property(_shut, "rotation", 0.028 if i % 2 else -0.022, 0.05)
		_miner.jolt(0.35)
		await wait(0.10)
	create_tween().tween_property(_shut, "rotation", 0.0, 0.06)
	_miner.feel(Miner.Mood.ALARM)
	await wait(0.35)
	_miner.look_back(true)
	_miner.feel(Miner.Mood.SAD)
	pin("key").beckon()
	await wait(1.0)


## Nothing in the gap: the press takes its tooth and picks him up by the pack.
func _caught(pin_id: String) -> void:
	if pin_id == "gate":
		_lift_gate()
	elif pin_id == "key":
		pin("key").pull(560.0, 0.30)
		_throw(_key, KEY_RAMP, 0.34, 0.0, 0.62, 0.16)
		glide(_key, "position", KEY_EDGE + Vector2(22, -14), 0.5, 0.5, Tween.TRANS_QUAD, Tween.EASE_OUT)
	_miner.feel(Miner.Mood.ALARM)
	_miner.look_back(true)
	_shudder = 2.0
	_push(TOOTH, 0.16, 0.12)
	cue([[0.28, func() -> void: knock(3.0); _shudder = 2.0; Fx.sparks(_front, Vector2(150, 960), Vector2(12, 12), 6, 0.06, 0.5)]])
	_push(REACH, 0.42, 0.52, Tween.TRANS_CUBIC, Tween.EASE_IN)
	await wait(0.62)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.look_back(false)
	# He jumps, and that is how the spike gets the pack and not the miner.
	create_tween().tween_property(_miner, "position:y", ledge_y - 66.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await wait(0.32)
	knock(8.0)
	_shudder = 4.0
	Fx.dust(_front, _miner.position + Vector2(-40, -40), 7, 0.4)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(4, -120), 612.0, 40.0)
	var hook := _miner.position - Vector2(_travel, 0.0)
	_push(REACH - 92.0, 1.0, 0.30, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	# He hangs from the pack and swings below it.
	create_tween().tween_method(func(t: float) -> void:
		var swing := 0.42 * exp(-t * 1.1) * sin(t * 6.4) + 0.10
		var pack := hook + Vector2(_travel - 34.0, -58.0)
		_miner.rotation = -swing
		_miner.position = pack + Vector2(34.0, 58.0).rotated(-swing), 0.0, 6.0, 6.0)
	await wait(0.6)
	_miner.feel(Miner.Mood.SAD)
	await wait(1.1)
