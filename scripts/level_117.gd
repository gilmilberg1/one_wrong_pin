class_name Level117
extends DockBoard
## The Return Trip. A ferry for one on the water between two banks and an island.
## A rope leads from it over a wheel to a bag of sand on either side, and a pin holds
## each bag up. The bag that falls brings the ferry to its own side, the left one is
## the heavier. Loaded the ferry stops at the island, only an empty deck fits below.

const LEFT_BANK := 246.0
const ISLE_LEFT := 326.0
const ISLE_RIGHT := 614.0
const RIGHT_BANK := 698.0
const ISLE := 1076.0
const DECK := 1180.0
const HANG := 824.0
const MINER_AT := 392.0
const EXPLORER_AT := 552.0
## How far a bag falls to the floor, and where it hangs before.
const BAG_FALL := 74.0
const BAGS: Array[Vector2] = [Vector2(116, 1346), Vector2(824, 1346)]
const HALF := 66.0
const COLD := Color(0.46, 0.46, 0.50)

## Who has reached the island: a lamp waits there for each of them.
var _home: Array[float] = [0.0, 0.0]
## The bags, 0 on the pin and 1 on the floor, and how much of its rope lies slack.
var _bag_down: Array[float] = [0.0, 0.0]
var _slack := 1.0
var _torn := false
var _moored := -1

@onready var _explorer: Explorer = %Explorer
@onready var _explorer_glow: Sprite2D = %ExplorerGlow
@onready var _explorer_shadow: Sprite2D = %ExplorerShadow
@onready var _ropes: Array[Line2D] = [%RopeLeft, %RopeRight]
@onready var _wheels: Array[Sprite2D] = [%WheelLeft, %WheelRight]
@onready var _bags: Array[Sprite2D] = [%BagLeft, %BagRight]
@onready var _lamps: Array[Sprite2D] = [%IsleLamp0, %IsleLamp1]
@onready var _lamp_glows: Array[Sprite2D] = [%IsleGlow0, %IsleGlow1]


func _ready() -> void:
	super()
	for i in 4:
		_add_log(Vector2((i - 1.5) * STEP, 0.0), _wheels[0].material)
	for rope in _ropes:
		rope.add_child(Edge.new(2.0))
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
	for i in 2:
		_lamps[i].modulate = COLD.lerp(Color.WHITE, _home[i])
		_lamp_glows[i].modulate = Color(0.95, 0.60, 0.18) * _home[i] * flicker
		var side := i * 2 - 1
		var bag := _bags[i]
		bag.position = BAGS[i] + Vector2(0, BAG_FALL * _bag_down[i] - bag.texture.get_height() * bag.scale.y * 0.5)
		_wheels[i].rotation = side * (BAG_FALL * _bag_down[i] + (_drift - LEFT_BANK) * 0.3) / 21.0
		_ropes[i].points = _rope_way(i)


## From the ferry to the wheel of this side and down to the bag.
func _rope_way(i: int) -> PackedVector2Array:
	var side := i * 2 - 1
	var wheel := _wheels[i].position
	# Until the ferry falls on them, the ends lie ready on the floor.
	var hooked := not _torn and (_raft_down or _raft.position.y > LOG_FLOOR - 40.0)
	var loose := BAG_FALL * _bag_down[i] * side
	var from := _raft.position + Vector2(side * HALF, -14.0).rotated(_raft.rotation) if hooked else Vector2(LEFT_BANK + side * HALF, FLOOR - 9.0) + (Vector2(loose, 0) if i == 1 else Vector2(loose * 0.3, loose))
	var over := wheel + Vector2(-side * 10.0, -21.0)
	var points := PackedVector2Array([from])
	if i == 0:
		if from.x > 200.0:
			var sag := 26.0 * (1.0 - _bag_down[0])
			for k in range(1, 10):
				points.append(from.lerp(over, k / 10.0) + Vector2(0, sag * 4.0 * k / 10.0 * (1.0 - k / 10.0)))
	else:
		# The spare rope lies on the floor. The falling bag takes it up.
		var low := FLOOR - 8.0
		var lying := PackedVector2Array([Vector2(from.x + 4.0, minf(from.y + 40.0, low)), Vector2(from.x + 10.0, low - 16.0), Vector2(from.x + 26.0, low), Vector2(740, low), Vector2(772, low - 18.0), Vector2(788, 1300)])
		for k in lying.size():
			var t := (k + 1.0) / (lying.size() + 1.0)
			var straight := from.lerp(over, t) + Vector2(0, 90.0 * _slack * 4.0 * t * (1.0 - t))
			points.append(straight if hooked and _afloat >= 1.0 else straight.lerp(lying[k], 1.0 - _afloat if hooked else 1.0))
	points.append_array([over, wheel + Vector2(side * 8.0, -20.0), wheel + Vector2(side * 18.0, -11.0), Vector2(BAGS[i].x, wheel.y + 6.0), _bags[i].position - Vector2(0, _bags[i].texture.get_height() * _bags[i].scale.y * 0.5 - 8.0)])
	return points


func _play(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"raft":
			await _drop_the_ferry()
		"anchor":
			await _drop_the_anchor("anchor")
			_both(Miner.Mood.CALM)
		"water" when next.status == "lost":
			if _raft_down:
				cue([[1.05, _tear_off]])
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
	_light_up(0)
	await wait(0.4)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.35)
	_miner.feel(Miner.Mood.CALM)


## The bag of one side falls and pulls its rope tight. This returns when the ferry
## feels it, and the bag then goes on down for as long as the ferry moves.
func _drop_the_bag(i: int, ride: float) -> void:
	pin("return" if i == 1 else "dock").pull(300.0, 0.24)
	_startle(0.05)
	_startle(0.05, _explorer)
	await wait(0.16)
	_lower(i, 0.45, 0.5, Tween.EASE_IN)
	if i == 1:
		glide(self, "_slack", 0.0, 0.5, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.5)
	_raft_rocks(i * 2 - 1)
	_lower(i, 1.0, ride, Tween.EASE_IN_OUT)
	if i == 0 and _bag_down[1] > 0.5:
		# The left one is the heavier and lifts the other.
		_lower(1, 0.25, ride, Tween.EASE_IN_OUT)
	cue([[ride, func() -> void:
		knock(4.0)
		Fx.dust(_front, Vector2(BAGS[i].x, FLOOR - 4.0), 8, 0.5)]])


func _lower(i: int, to: float, seconds: float, ease_type: Tween.EaseType) -> void:
	create_tween().tween_method(func(t: float) -> void: _bag_down[i] = t, _bag_down[i], to, seconds).set_trans(Tween.TRANS_QUAD if ease_type == Tween.EASE_IN else Tween.TRANS_SINE).set_ease(ease_type)


## The rope is tight and gives the ferry a tug.
func _raft_rocks(side: float) -> void:
	knock(2.5)
	if _afloat > 0.5:
		_heel = 0.035 * side
		_dip_speed += 40.0


func _light_up(i: int) -> void:
	create_tween().tween_method(func(t: float) -> void: _home[i] = t, 0.0, 1.0, 0.4)
	Fx.sparks(_front, _lamps[i].position, Vector2(8, 8), 10, 0.05, 0.5)


## The wave tears the ferry off, and the ends fall back to the floor.
func _tear_off() -> void:
	_torn = true
	for i in 2:
		Fx.dust(_front, _raft.position + Vector2((i * 2 - 1) * HALF, -14.0), 6, 0.4)
	knock(5.0)


## Nobody is on the deck, so it passes below the island.
func _wind_it_over() -> void:
	await _drop_the_bag(1, 1.7)
	await _sail(RIGHT_BANK, 1.7)
	_moored = 3
	_explorer.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_explorer.feel(Miner.Mood.CALM)


func _board_on_the_right() -> void:
	await _set_off("right", _explorer)
	await _step_aboard(_explorer, RIGHT_BANK + 4.0)
	await wait(0.2)


func _last_ride() -> void:
	await _drop_the_bag(0, 1.25)
	await _sail(ISLE_RIGHT, 1.25)
	_moored = 2
	await wait(0.2)
	await _climb_out(_explorer, EXPLORER_AT)
	_light_up(1)
	await wait(0.4)
	var pair: Array[Miner] = [_miner, _explorer]
	await _celebrate(pair)


## The right bag is down too soon: the ferry leaves the miner behind, afloat or along
## the dry floor. While it still hangs on its pin, the bag falls for nothing.
func _wind_it_away() -> void:
	await _drop_the_bag(1, 1.5 if _raft_down else 0.5)
	if _raft_down:
		if _afloat < 0.5:
			for i in 6:
				cue([[i * 0.2, func() -> void: Fx.dust(_front, Vector2(_drift, FLOOR - 4.0), 4, 0.4)]])
		await _sail(RIGHT_BANK, 1.5)
	else:
		await wait(0.9)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.6)
	pin("left").beckon()
	await _all_sad()


## The left bag is down with nobody aboard. It takes the empty ferry back below the
## island and holds it on the left for good.
func _cast_off_empty() -> void:
	await _drop_the_bag(0, 1.7 if _raft_down else 0.5)
	if _raft_down and _drift > LEFT_BANK + 20.0:
		await _sail(LEFT_BANK, 1.7)
	else:
		await wait(0.9)
	(_miner if not pin("left").pulled else _explorer).feel(Miner.Mood.SHOUT)
	await wait(0.5)
	pin("right" if pin("return").pulled else ("left" if not pin("left").pulled else "return")).beckon()
	await _all_sad()
