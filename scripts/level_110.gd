class_name Level110
extends GuardedBoard
## The Fork. The tongue behind the plank points at the troll's deck. The switch
## lets it down to the hot lane. Either way works once it is safe.

const HINGE := Vector2(345.0, 1040.0)
const UP := -0.54
const DOWN := 0.84
const CHANNEL := Vector2(569.0, 1240.0)
const WELL := 1312.0

@onready var _tongue: Sprite2D = %Tongue
@onready var _plank: Node2D = %Plank
@onready var _shield: Sprite2D = %Shield
@onready var _tank: Sprite2D = %Water
@onready var _stream: Stream = %Stream


func _ready() -> void:
	super()
	_tongue.rotation = UP


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"switch":
			await _let_the_tongue_down()
		"cart":
			await _roll_the_cart()
		"rocks" when next.status == "lost":
			await _smash_the_plank()
		"rocks":
			await _rock_into_the_cart()
		"shield":
			await _lower_the_shield()
		"water" when next.status == "lost":
			await _steam_him()
		"water":
			await _water_the_lane()
		"gate" when "switch" in previous.open:
			await _take_the_lane(next.status == "won")
		"gate":
			await _take_the_deck(next.status == "won")
		"bridge":
			await _lose_the_plank()


## The chain that held the tongue up runs out through its ring.
func _let_the_tongue_down() -> void:
	pin("switch").pull(520.0, 0.26)
	_startle()
	create_tween().tween_property(%Chain, "position", Vector2(420.0, 1010.0), 0.40).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	glide(%Chain, "rotation", 0.5, 0.40, 0.12)
	glide(%Chain, "modulate:a", 0.0, 0.16, 0.36)
	var swing := create_tween()
	swing.tween_property(_tongue, "rotation", DOWN, 0.34).set_delay(0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	swing.tween_property(_tongue, "rotation", DOWN - 0.09, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	swing.tween_property(_tongue, "rotation", DOWN, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.52)
	knock(6.0)
	Fx.dust(_front, Vector2(414, 1120), 7, 0.45)
	Fx.sparks(_front, Vector2(414, 1118), Vector2(10, 3), 8, 0.06, 0.5)
	await wait(0.45)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_miner.feel(Miner.Mood.CALM)


func _lower_the_shield() -> void:
	pin("shield").pull(300.0, 0.24)
	_startle()
	var fall := create_tween()
	fall.tween_property(_shield, "position:y", _shield.position.y + 100.0, 0.22).set_delay(0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_shield, "position:y", _shield.position.y + 95.0, 0.06)
	fall.tween_property(_shield, "position:y", _shield.position.y + 100.0, 0.06)
	await wait(0.40)
	knock(7.0)
	Fx.dust(_front, Vector2(468, 1236), 8, 0.45)
	Fx.sparks(_front, Vector2(468, 1234), Vector2(20, 3), 10, 0.06, 0.6)
	await wait(0.45)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_miner.feel(Miner.Mood.CALM)


## The tank empties through the pipe onto the glow.
func _empty_the_tank() -> void:
	pin("water").pull(420.0, 0.26)
	_startle()
	create_tween().tween_property(_tank.material, "shader_parameter/level", 0.0, 1.5).set_delay(0.12)
	# The pipe shudders as the water comes down.
	for i in 6:
		create_tween().tween_property(%Pipe, "position:x", 352.0 + (1.6 if i % 2 else -1.6), 0.07).set_delay(0.12 + i * 0.09)
	create_tween().tween_property(%Pipe, "position:x", 352.0, 0.08).set_delay(0.70)
	cue([[0.42, func() -> void: _stream.pour(1.35, 0.12)]])


func _water_the_lane() -> void:
	_empty_the_tank()
	await wait(0.56)
	Fx.spray(_front, CHANNEL + Vector2(0, -4), Vector2(30, 3), 22, 0.6)
	_cool_the_channel(CHANNEL)
	await wait(0.6)
	# Steam rolls against the plate and up, away from him.
	Fx.steam(_front, Vector2(505, 1180), Vector2(10, 40), 9, 0.8, Color(0.92, 0.95, 1.0), 0.55, 1.4)
	await wait(1.35)
	_miner.feel(Miner.Mood.RELIEF)
	_miner.jolt(0.6)
	await wait(0.55)
	_miner.feel(Miner.Mood.CALM)


## Nothing between the glow and his plank. The steam takes the short way.
func _steam_him() -> void:
	_empty_the_tank()
	await wait(0.56)
	_cool_the_channel(CHANNEL)
	var jet := Fx.steam(_front, Vector2(500, 1196), Vector2(12, 24), 40, 0.9, Color(0.95, 0.97, 1.0), 0.85, 0.0)
	jet.direction = Vector2(-1.0, -0.58)
	jet.spread = 9.0
	jet.gravity = Vector2(0.0, -20.0)
	jet.initial_velocity_min = 520.0
	jet.initial_velocity_max = 860.0
	jet.lifetime = 0.75
	await wait(0.42)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(0, -140), 92.0, 120.0)
	glide(_miner, "heat", 0.75, 0.2)
	_miner.hop(3, 44.0)
	Fx.steam(_front, _miner.position + Vector2(0, -70), Vector2(50, 50), 16, 0.8, Color.WHITE, 0.95, 0.6)
	knock(6.0)
	await wait(1.15)
	glide(_miner, "heat", 0.35, 0.8)
	pin("shield").beckon()
	await _give_up(1.0)


## Over the plank and up the tongue. The troll is gone, or he is not.
func _take_the_deck(safe: bool) -> void:
	_ways[_miner] = PackedVector2Array([Vector2(40, 1040), Vector2(345, 1040), Vector2(437, 985), Vector2(745, 985)])
	await _set_off()
	if not safe:
		_miner.walk_to(446.0)
		await _miner.arrived
		_ways.erase(_miner)
		ledge_y = 1040.0
		await _roar_at_him(Vector2(262, 1040))
		return
	_miner.walk_to(716.0)
	while _miner.is_walking():
		await wait(0.1)
		_step_on_the_plank()
	_ways.erase(_miner)
	ledge_y = 1150.0
	_throw(_miner, Vector2(treasure_x, 1150), 0.40, 24.0)
	await wait(0.40)
	_miner.jolt(1.4)
	knock(2.0)
	await _find_treasure()


func _take_the_lane(cool: bool) -> void:
	_ways[_miner] = PackedVector2Array([Vector2(40, 1040), Vector2(345, 1040), Vector2(412, 1118), Vector2(492, 1240), Vector2(646, 1240), Vector2(716, 1150), Vector2(900, 1150)])
	await _set_off()
	if not cool:
		_miner.walk_to(520.0)
		await _miner.arrived
		_ways.erase(_miner)
		ledge_y = 1240.0
		await _scorch(Vector2(530, 1238), Vector2(430, 1150))
		return
	_miner.walk_to(treasure_x)
	while _miner.is_walking():
		await wait(0.1)
		_step_on_the_plank()
	ledge_y = 1150.0
	await _find_treasure()


func _step_on_the_plank() -> void:
	var x := _miner.position.x
	if x > 220.0 and x < 335.0 and not _plank.has_meta("dipped"):
		_plank.set_meta("dipped", true)
		create_tween().tween_property(_plank, "position:y", _plank.position.y + 4.0, 0.12)
		create_tween().tween_property(_plank, "position:y", _plank.position.y, 0.3).set_delay(0.3)


func _lose_the_plank() -> void:
	pin("bridge").pull(200.0, 0.22)
	_startle(0.02)
	await wait(0.2)
	create_tween().tween_property(_plank, "position:y", WELL - 14.0, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(_plank, "rotation", 0.16, 0.38)
	await wait(0.40)
	knock(7.0)
	Fx.dust(_front, Vector2(280, WELL), 10, 0.6)
	create_tween().tween_property(_plank, "rotation", 0.05, 0.12)
	await wait(0.5)
	await _give_up(0.9)


## No basket. The rock jumps off his head and takes the plank with it.
func _smash_the_plank() -> void:
	await _knock_his_head()
	_throw(_rock, Vector2(286, 1000), 0.62, 70.0, -4.0)
	await wait(0.30)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.32)
	knock(9.0)
	Fx.dust(_front, Vector2(284, 1040), 14, 0.7)
	_plank.hide()
	pin("bridge").pull(200.0, 0.2)
	for i in 2:
		var half: Sprite2D = [%HalfLeft, %HalfRight][i]
		half.show()
		_throw(half, Vector2(250.0 + i * 74.0, WELL - 14.0), 0.46, 26.0, 0.9 if i == 0 else -1.1)
	_throw(_rock, Vector2(290, WELL - 48.0), 0.42, 0.0, -1.5)
	await wait(0.44)
	knock(7.0)
	Fx.dust(_front, Vector2(286, WELL), 12, 0.7)
	_giant.duck = 0.0
	_giant.feel(Giant.Mood.GRUMPY)
	await wait(0.5)
	pin("cart").beckon()
	await _give_up(0.95)
