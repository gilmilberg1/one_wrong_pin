class_name Level117
extends DockBoard
## The Return Trip. A ferry for one runs on a cable between two banks and an
## island. Loaded it stops at the island, because only an empty deck fits below.

const LEFT_BANK := 236.0
const ISLE_LEFT := 326.0
const ISLE_RIGHT := 614.0
const RIGHT_BANK := 706.0
const ISLE := 1076.0
const DECK := 1180.0
const HANG := 824.0
const MINER_AT := 398.0
const EXPLORER_AT := 546.0

## Which cleat holds the ferry: 0 left bank, 1 and 2 the island, 3 right bank.
var _moored := -1
var _sag := 0.0
var _spin := 0.0

@onready var _explorer: Explorer = %Explorer
@onready var _explorer_glow: Sprite2D = %ExplorerGlow
@onready var _explorer_shadow: Sprite2D = %ExplorerShadow
@onready var _loop: Line2D = %Loop
@onready var _tether: Line2D = %Tether
@onready var _clamp: Sprite2D = %Clamp
@onready var _glows: Array[Sprite2D] = [%CleatGlow0, %CleatGlow1, %CleatGlow2, %CleatGlow3]


func _ready() -> void:
	super()
	for i in 4:
		_add_log(Vector2((i - 1.5) * STEP, 0.0), _clamp.material)
		_glows[i].modulate = Color.BLACK
	_drift = LEFT_BANK
	_raft.position = Vector2(LEFT_BANK, HANG)
	_explorer.facing = -1.0
	var bank := PackedVector2Array([Vector2(0, DECK), Vector2(941, DECK)])
	_ways[_miner] = bank
	_ways[_explorer] = bank


func _process(delta: float) -> void:
	super(delta)
	var flicker := 0.94 + 0.06 * sin(_clock * 5.1 + 2.0) * sin(_clock * 3.7)
	_accompany(_explorer, _explorer_glow, _explorer_shadow, _explorer.lamp * flicker if _explorer.visible else 0.0)
	for i in 4:
		var target := Color(0.95, 0.60, 0.18) * (0.85 + 0.15 * sin(_clock * 3.0)) if i == _moored else Color.BLACK
		_glows[i].modulate = _glows[i].modulate.lerp(target, 1.0 - exp(-delta * 9.0))
	# The cable runs around both wheels, and a clamp on its lower run holds the ferry.
	var points := PackedVector2Array([Vector2(170, 1160), Vector2(174, 1150), Vector2(184, 1146), Vector2(756, 1146), Vector2(766, 1150), Vector2(770, 1160), Vector2(766, 1170), Vector2(756, 1174)])
	for i in range(1, 10):
		var t := i / 10.0
		points.append(Vector2(lerpf(756.0, 184.0, t), 1174.0 + sin(t * PI) * _sag))
	points.append_array([Vector2(184, 1174), Vector2(174, 1170), Vector2(170, 1160)])
	_loop.points = points
	var at := clampf(_drift, 196.0, 744.0) if _raft_down else LEFT_BANK
	_clamp.position = Vector2(at, 1174.0 + sin(inverse_lerp(184.0, 756.0, at) * PI) * _sag)
	var turn := (at - LEFT_BANK) / 27.0 + _spin
	for wheel: Sprite2D in [%Wheel0, %Wheel1, %Capstan]:
		wheel.rotation = turn
	_tether.visible = _raft_down and _raft.visible and not _tether.has_meta("cut")
	_tether.points = PackedVector2Array([_clamp.position, _raft.position + Vector2(0.0, -26.0)])


func _play(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"raft":
			await _drop_the_ferry()
		"anchor":
			await _drop_the_anchor("anchor")
			_both(Miner.Mood.CALM)
		"water" when next.status == "lost":
			_tether.set_meta("cut", true)
			await _waste_the_wave("water")
			pin("raft" if next.reason == "surge_without_ferry" else "anchor").beckon()
			_explorer.feel(Miner.Mood.SAD)
			await wait(0.8)
		"water":
			await _lift_the_raft("water")
			_both(Miner.Mood.RELIEF)
			await wait(0.45)
			_both(Miner.Mood.CALM)
		"left" when next.status == "lost":
			await _set_off("left")
			await _step_off(_miner, 152.0, 1.0)
			await _all_sad()
		"left":
			await _first_ride()
		"return" when next.status == "lost":
			await _wind_it_away()
		"return":
			await _wind_it_over()
		"right" when next.status == "lost":
			await _set_off("right", _explorer)
			await _step_off(_explorer, 789.0, -1.0)
			await _all_sad()
		"right":
			await _board_on_the_right()
		"dock" when next.status == "won":
			await _last_ride()
		"dock":
			await _cast_off_empty()
		"drain":
			await _open_the_drain()
			await _all_sad()


func _both(mood: Miner.Mood) -> void:
	_miner.feel(mood)
	_explorer.feel(mood)


func _all_sad() -> void:
	_explorer.feel(Miner.Mood.SAD)
	await _give_up(1.0)


## Flat on the floor of the channel, with its line to the cable.
func _drop_the_ferry() -> void:
	pin("raft").pull(420.0, 0.26)
	_startle()
	_startle(0.05, _explorer)
	for rope: Sprite2D in [%HangLeft, %HangRight]:
		glide(rope, "position:y", rope.position.y + 300.0, 0.30, 0.12, Tween.TRANS_QUAD, Tween.EASE_IN)
		glide(rope, "modulate:a", 0.0, 0.18, 0.20)
	var fall := create_tween()
	fall.tween_property(_raft, "position:y", LOG_FLOOR, 0.48).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(_raft, "rotation", 0.05, 0.4).set_delay(0.12)
	await wait(0.60)
	_raft_down = true
	knock(8.0)
	Fx.dust(_front, Vector2(LEFT_BANK, FLOOR - 6.0), 14, 0.7)
	for i in _logs.size():
		var stem := _logs[i]
		create_tween().tween_property(stem, "position:y", -9.0 + 3.0 * (i % 2), 0.07)
		create_tween().tween_property(stem, "position:y", 0.0, 0.12).set_delay(0.07)
	await wait(0.4)
	_moored = 0
	Fx.sparks(_front, _clamp.position, Vector2(6, 4), 8, 0.06, 0.5)
	_both(Miner.Mood.RELIEF)
	await wait(0.4)
	_both(Miner.Mood.CALM)


## From the bank onto the logs.
func _step_aboard(who: Miner, x: float) -> void:
	await _walk(who, x)
	_aboard[who] = x - _drift
	_dip_speed += 60.0
	Fx.spray(_front, Vector2(x, FLOOR - FULL + 6.0), Vector2(40, 2), 9, 0.4)
	await wait(0.35)


func _sail(to: float, seconds: float) -> void:
	_moored = -1
	_heel = 0.02 * signf(_drift - to)
	glide(self, "_heel", 0.0, 0.5, seconds * 0.8)
	glide(self, "_drift", to, seconds)
	await wait(seconds)
	knock(2.5)


## A jump from the logs up to the island.
func _climb_out(who: Miner, x: float) -> void:
	who.feel(Miner.Mood.CALM)
	_aboard.erase(who)
	_ways[who] = PackedVector2Array([Vector2(0, ISLE), Vector2(941, ISLE)])
	who.jolt(1.0)
	_dip_speed -= 60.0
	_throw(who, Vector2(x, ISLE), 0.52, 138.0)
	await wait(0.52)
	who.jolt(1.2)
	Fx.dust(_front, Vector2(x, ISLE), 6, 0.4)


func _first_ride() -> void:
	await _set_off("left")
	await _step_aboard(_miner, LEFT_BANK - 4.0)
	await _sail(ISLE_LEFT, 1.15)
	_moored = 1
	await wait(0.2)
	await _climb_out(_miner, MINER_AT)
	await wait(0.2)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.35)
	_miner.feel(Miner.Mood.CALM)


## The capstan is free, and nobody stands in the way of the corbel.
func _wind_it_over() -> void:
	pin("return").pull(260.0, 0.24)
	_startle(0.05, _explorer)
	await wait(0.2)
	await _sail(RIGHT_BANK, 1.7)
	_moored = 3
	Fx.sparks(_front, _clamp.position, Vector2(6, 4), 8, 0.06, 0.5)
	_explorer.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_explorer.feel(Miner.Mood.CALM)


func _board_on_the_right() -> void:
	await _set_off("right", _explorer)
	await _step_aboard(_explorer, RIGHT_BANK + 4.0)
	await wait(0.2)


func _last_ride() -> void:
	pin("dock").pull(300.0, 0.24)
	await wait(0.16)
	await _sail(ISLE_RIGHT, 1.15)
	_moored = 2
	await wait(0.2)
	await _climb_out(_explorer, EXPLORER_AT)
	await wait(0.2)
	var pair: Array[Miner] = [_miner, _explorer]
	await _celebrate(pair)


## The capstan winds what is there: an empty deck, or nothing at all.
func _wind_it_away() -> void:
	pin("return").pull(260.0, 0.24)
	_startle()
	_startle(0.05, _explorer)
	await wait(0.18)
	if _afloat > 0.5:
		await _sail(RIGHT_BANK, 1.5)
		_miner.feel(Miner.Mood.SHOUT)
	else:
		glide(self, "_spin", 26.0, 1.1, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
		for i in 5:
			cue([[0.2 + i * 0.18, func() -> void: Fx.sparks(_front, Vector2(470, 1140), Vector2(16, 10), 8, 0.05, 0.6)]])
		await wait(1.0)
		knock(6.0)
		_tether.set_meta("cut", true)
		glide(self, "_sag", 120.0, 0.5, 0.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
		_miner.feel(Miner.Mood.SHOUT)
	await wait(0.6)
	pin("left").beckon()
	await _all_sad()


## The rod that held the cable is gone, and nobody was on the deck.
func _cast_off_empty() -> void:
	pin("dock").pull(300.0, 0.24)
	_startle()
	_startle(0.05, _explorer)
	await wait(0.2)
	Fx.sparks(_front, Vector2(764, 1190), Vector2(6, 10), 14, 0.06, 0.7)
	knock(4.0)
	_moored = -1
	glide(self, "_sag", 46.0, 0.6, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	if _afloat > 0.5:
		await _sail(ISLE_RIGHT if _drift > 600.0 else 690.0, 1.5)
		if _anchored:
			_shake_the_chain(0.012)
	else:
		await wait(0.8)
	(_miner if not pin("left").pulled else _explorer).feel(Miner.Mood.SHOUT)
	await wait(0.5)
	pin("right" if pin("return").pulled else ("left" if not pin("left").pulled else "return")).beckon()
	await _all_sad()
