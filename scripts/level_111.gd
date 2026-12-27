class_name Level111
extends StageBoard
## Stand on the Mark. The lift has to be up before he steps out, and he has to
## stand on it before the key falls, or it goes straight through the grate.

const LIFT_X := 452.0
const LOW := 1240.0
const DOCKED := 1010.0
const TOP := 650.0
const PIT := 1318.0
const PULLEY := 588.0

## Height of the lift's floor. The counterweight runs half as far the other way.
var _floor := LOW
var _sag := 0.0
var _sag_speed := 0.0
var _aboard := false
var _broken := false
var _weight_home := 0.0

@onready var _lift: Node2D = %Lift
@onready var _weight: Sprite2D = %Weight
@onready var _weight_chain: Sprite2D = %WeightChain
@onready var _leaves: Array[Sprite2D] = [%LeafLeft, %LeafRight]


func _ready() -> void:
	super()
	_weight_home = _weight.position.y


func _process(delta: float) -> void:
	super(delta)
	var spring := Spring.step(Vector2(_sag, _sag_speed), 260.0, 14.0, delta)
	_sag = spring.x
	_sag_speed = spring.y
	var before := _lift.position.y
	_lift.position.y = _floor + _sag
	if not _broken:
		pin("floor").carry(Vector2(0.0, _lift.position.y - before))
	if _aboard:
		_miner.position.y = _lift.position.y
	_weight.position.y = _weight_home + (LOW - _floor) * 0.5
	%PulleyWeight.rotation = (LOW - _floor) / 19.0
	_weight_chain.region_rect = Rect2(0, 0, 19, _weight.position.y - 60.0 - _weight_chain.position.y)
	for chain: Sprite2D in [%ChainLeft, %ChainRight]:
		chain.region_rect = Rect2(0, 0, 19, _lift.position.y - PULLEY)
	_miner_shadow.visible = _miner.visible and _miner.position.y <= DOCKED + 1.0
	if _aboard or _miner.position.y < DOCKED - 20.0:
		_miner_shadow.position.y = _miner.position.y - 10.0


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"dock":
			await _raise_the_lift()
		"gate" when next.status == "lost":
			await _step_into_nothing()
		"gate":
			await _step_on_the_mark()
		"key" when next.status == "lost":
			await _lose_the_key("dock" in previous.open)
		"key":
			await _catch_the_key()
		"latch" when next.status == "won":
			await _ride_to_the_treasure()
		"latch" when "gate" in previous.open:
			await _ride_without_the_key()
		"latch":
			await _send_it_away()
		"floor":
			await _drop_the_floor("gate" in previous.open)


## Run the lift to a height. The chains rattle and the weight goes the other way.
func _travel(to: float, seconds: float) -> void:
	create_tween().tween_property(self, "_floor", to, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _raise_the_lift() -> void:
	pin("dock").pull(380.0, 0.24)
	_startle()
	await wait(0.16)
	Fx.dust(_steam, Vector2(716, 906), 6, 0.4)
	_travel(DOCKED, 0.95)
	await wait(0.92)
	# The golden stop runs against the latch.
	knock(7.0)
	_sag_speed = 150.0
	Fx.sparks(_front, Vector2(358, 742), Vector2(10, 4), 14, 0.08, 0.7)
	await wait(0.55)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.45)
	_miner.feel(Miner.Mood.CALM)


func _step_on_the_mark() -> void:
	await _set_off()
	_miner.walk_to(LIFT_X)
	while _miner.position.x < 372.0:
		await wait(0.03)
	_aboard = true
	_sag_speed = 70.0
	await _miner.arrived
	_sag_speed = 60.0
	_miner.jolt(0.8)
	await wait(0.2)
	# He looks up at what hangs over him and opens his arms.
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.55)
	_miner.feel(Miner.Mood.CALM)


func _catch_the_key() -> void:
	pin("key").pull(560.0, 0.28)
	_miner.feel(Miner.Mood.SHOUT)
	_throw(_key, _miner.position + KEY_HAND + Vector2(-10, -20), 0.62, 0.0, 2.2, 0.16)
	glide(_key, "scale", Vector2.ONE * 0.46, 0.4, 0.3)
	await wait(0.66)
	_miner.hop(1, 26.0)
	await wait(0.12)
	_take_key()
	_sag_speed = 90.0
	_miner.feel(Miner.Mood.HAPPY)
	await wait(0.8)
	_miner.feel(Miner.Mood.CALM)


func _let_go_of_the_latch() -> void:
	pin("latch").pull(420.0, 0.22)
	Fx.sparks(_front, Vector2(352, 738), Vector2(8, 4), 10, 0.06, 0.5)


## Up to the balcony, one step, and he is there.
func _ride_up(seconds := 1.05) -> void:
	_let_go_of_the_latch()
	await wait(0.14)
	_miner.feel(Miner.Mood.RELIEF)
	_travel(TOP, seconds)
	await wait(seconds)
	knock(4.0)
	_sag_speed = 60.0
	await wait(0.2)
	_miner.feel(Miner.Mood.CALM)
	_miner.walk_to(treasure_x)
	while _miner.position.x < 560.0:
		await wait(0.03)
	_aboard = false
	_miner.position.y = TOP
	await _miner.arrived


func _ride_to_the_treasure() -> void:
	ledge_y = TOP
	await _ride_up()
	await _unlock_chest()
	await _find_treasure()


func _ride_without_the_key() -> void:
	await _ride_up()
	await _rattle_chest()
	_miner.feel(Miner.Mood.ALARM)
	await wait(0.3)
	_miner.look_back(true)
	pin("key").beckon()
	await _give_up(1.0)


## Nobody aboard. The only lift there is goes up and stays there.
func _send_it_away() -> void:
	_let_go_of_the_latch()
	if not pin("dock").pulled:
		cue([[0.10, func() -> void:
			pin("dock").pull(380.0, 0.22)
			Fx.sparks(_front, Vector2(716, 900), Vector2(40, 4), 10, 0.05, 0.6)]])
	_startle()
	await wait(0.24)
	_travel(TOP - 10.0, 0.85)
	await wait(0.4)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.hop(1, 40.0)
	await wait(0.45)
	knock(8.0)
	_sag_speed = -140.0
	Fx.dust(_front, Vector2(716, 1170), 8, 0.5)
	await wait(0.6)
	pin("gate").beckon()
	await _give_up()


## There is nothing under his boot. He notices, and then he falls.
func _step_into_nothing() -> void:
	await _set_off()
	_miner.walk_to(410.0)
	await _miner.arrived
	_miner.feel(Miner.Mood.ALARM)
	_miner.jolt(1.0)
	await wait(0.38)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.wear_helmet(false)
	ledge_y = LOW
	_toss_helmet(_miner.position + Vector2(0, -130), 500.0, 90.0)
	create_tween().tween_property(_miner, "position", Vector2(438.0, LOW), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.36)
	_aboard = true
	_sag_speed = 240.0
	_miner.jolt(2.4)
	knock(9.0)
	Fx.dust(_front, Vector2(440, LOW), 12, 0.7)
	await wait(0.45)
	pin("dock").beckon()
	await _give_up(0.95)


## Straight through the bars.
func _lose_the_key(docked: bool) -> void:
	pin("key").pull(560.0, 0.28)
	_startle()
	var deck := _floor
	_throw(_key, Vector2(LIFT_X + 4.0, deck - 34.0), 0.50 if docked else 0.60, 0.0, 2.6, 0.16)
	await wait(0.66 if docked else 0.76)
	Fx.sparks(_front, Vector2(LIFT_X, deck), Vector2(20, 3), 12, 0.06, 0.6)
	_sag_speed = 60.0
	_throw(_key, Vector2(LIFT_X - 18.0, deck - 30.0), 0.24, 26.0, 1.0)
	await wait(0.24)
	# It tips on its edge, slips between two bars and is gone.
	_key.reparent(_lift)
	_lift.move_child(_key, 0)
	glide(_key, "scale", Vector2(0.24, 0.6), 0.14)
	glide(_key, "rotation", 3.14, 0.14)
	await wait(0.14)
	_key.reparent(%Shaft)
	create_tween().tween_property(_key, "position:y", PIT + 30.0, 0.30 if docked else 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	glide(_key, "modulate:a", 0.0, 0.10, 0.22 if docked else 0.08)
	_key_glow.hide()
	await wait(0.36)
	Fx.dust(_steam, Vector2(LIFT_X - 18.0, PIT), 5, 0.36)
	await wait(0.3)
	await _give_up()


## The bolt under the grate was all that held its two halves.
func _drop_the_floor(aboard: bool) -> void:
	_broken = true
	pin("floor").pull(150.0, 0.20)
	_startle(0.02)
	await wait(0.18)
	knock(5.0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var swing := create_tween()
		swing.tween_property(_leaves[i], "rotation", side * 1.42, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		swing.tween_property(_leaves[i], "rotation", side * 1.16, 0.16).set_trans(Tween.TRANS_SINE)
		swing.tween_property(_leaves[i], "rotation", side * 1.32, 0.20).set_trans(Tween.TRANS_SINE)
	if aboard:
		_aboard = false
		_miner.feel(Miner.Mood.SHOUT)
		_miner.wear_helmet(false)
		ledge_y = PIT
		_toss_helmet(_miner.position + Vector2(0, -130), 520.0, 110.0)
		create_tween().tween_property(_miner, "position:y", PIT, 0.42).set_delay(0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await wait(0.52)
		_miner.jolt(2.4)
		knock(9.0)
		Fx.dust(_front, Vector2(LIFT_X, PIT), 12, 0.7)
		await wait(0.5)
	else:
		await wait(0.75)
	await _give_up(0.9)
