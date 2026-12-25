class_name Level119
extends DockBoard
## The Flood Clock. The press wants its stone first. Then raft and chain can be
## made ready in peace, because the clock only counts once the fuse burns. Five
## teeth, four pulls to the chest.

const DECK := 1180.0
const BUNDLE := 942.0
const FIRST := 283.0
const LEDGE := 640.0
const CAR := 727.0
const HUB := Vector2(426.0, 420.0)
const STOP := Vector2(506.0, 418.0)
const POWDER := Vector2(590.0, 540.0)

var _teeth := 5
var _burn := 0.0
var _lit := false
var _car := DECK
var _rides := false
var _path := Curve2D.new()

@onready var _crusher: Crusher = %Crusher
@onready var _drum: Node2D = %Drum
@onready var _tooth: Array[Sprite2D] = [%Tooth0, %Tooth1, %Tooth2, %Tooth3, %Tooth4]
@onready var _cord: Line2D = %Cord
@onready var _flame: CPUParticles2D = %Flame
@onready var _flame_glow: Sprite2D = %FlameGlow
@onready var _lift: Node2D = %Lift
@onready var _strap: Sprite2D = %Strap
@onready var _stuck: Pool = %Stuck


func _ready() -> void:
	super()
	_tie_the_bundle()
	var points := [Vector2(520, 410), Vector2(516, 460), Vector2(498, 520), Vector2(510, 566), Vector2(544, 572), Vector2(560, 536), Vector2(588, 494)]
	for i in points.size():
		var along: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		_path.add_point(points[i], -along, along)
	_draw_cord()
	_flame.emitting = false
	_flame_glow.modulate = Color.BLACK
	_stand(_miner, DECK)


## Ten logs in three layers, the lowest one first.
func _tie_the_bundle() -> void:
	_raft.position = Vector2(430.0, BUNDLE)
	for layer: Array in [[29.0, 3], [0.0, 4], [-29.0, 3]]:
		for i in int(layer[1]):
			_add_log(Vector2((i - (layer[1] - 1) * 0.5) * 34.0, layer[0]), _strap.material)
	_raft.move_child(_strap, -1)


func _process(delta: float) -> void:
	super(delta)
	_lift.position.y = _car
	_reel(%ChainLeft, 482.0)
	_reel(%ChainRight, 482.0)
	for wheel: Sprite2D in [%LiftTurn0, %LiftTurn1]:
		wheel.rotation = _car / 13.0
	if _rides:
		_miner.position.y = _car
		_stand(_miner, _car)
	if _lit:
		_flame_glow.modulate = Color(1.0, 0.62, 0.22) * (0.78 + 0.22 * sin(_clock * 31.0) * sin(_clock * 13.0))


## The unburnt part of the cord, with the flame at its end.
func _draw_cord() -> void:
	var length := _path.get_baked_length()
	var points := PackedVector2Array()
	for i in 41:
		points.append(_path.sample_baked(lerpf(_burn, 1.0, i / 40.0) * length))
	_cord.points = points
	_cord.visible = _burn < 0.985
	_flame.position = points[0]
	_flame_glow.position = points[0]


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if next.reason == "press_came_down":
		await _press_him(pin_id)
		return
	if _lit and pin_id != "fuse":
		_take_a_tooth(5 - int(previous.teeth))
	if next.reason == "flood_clock_ran_out":
		_let_go(pin_id)
		await _blow_up()
		return
	match pin_id:
		"stop":
			pin("stop").pull(420.0, 0.26)
			_startle()
			await _crusher.jam(self)
			await wait(0.4)
			_miner.feel(Miner.Mood.RELIEF)
			await wait(0.4)
			_miner.feel(Miner.Mood.CALM)
		"raft":
			await _drop_the_raft()
		"chain":
			await _drop_the_anchor("chain")
		"fuse":
			await _light_the_fuse()
		"flood" when next.reason == "sealed_flood_gate":
			await _press_on_the_seal()
		"flood" when next.status == "lost":
			await _waste_the_wave("flood")
			pin("chain" if _raft_down else "raft").beckon()
			await _give_up(0.8)
		"flood":
			await _flood_the_dock()
		"gate" when next.status == "lost":
			await _set_off()
			await _step_off(_miner, 254.0, 1.0)
			pin("flood").beckon()
			await _give_up(0.6)
		"gate":
			await _cross_to_the_lift()
		"key" when next.status == "lost":
			await _lose_the_key()
		"key":
			await _catch_the_key()
		"lift" when next.reason == "lift_left_empty":
			await _send_it_empty()
		"lift" when next.status == "lost":
			await _rise(1.4)
			await _rattle_chest()
			_miner.feel(Miner.Mood.ALARM)
			pin("key").beckon()
			await _give_up(1.0)
		"lift":
			await _escape()
		"drain":
			await _open_the_drain()
			await _give_up(0.9)


## A pull that no longer matters still takes its pin out.
func _let_go(id: String) -> void:
	pin(id).pull(420.0, 0.26)
	_startle()


## Any other pull, and the plate comes all the way down.
func _press_him(id: String) -> void:
	_let_go(id)
	if id == "raft":
		create_tween().tween_property(_raft, "position:y", LOG_FLOOR - 29.0, 0.46).set_delay(0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	elif id == "chain":
		create_tween().tween_property(_anchor, "position:y", ANCHOR_REST, 0.6).set_delay(0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_miner.feel(Miner.Mood.SHOUT)
	cue([[0.36, func() -> void:
		_miner.wear_helmet(false)
		_toss_helmet(_miner.position + Vector2(10, -130), 210.0, 40.0)]])
	await _crusher.slam(self, 240.0)
	_miner.hide()
	Fx.dust(_front, Vector2(144, DECK), 18, 0.8)
	Fx.sparks(_front, Vector2(144, DECK - 6.0), Vector2(60, 3), 24, 0.08, 0.8)
	await wait(1.0)
	pin("stop").beckon()
	await wait(0.9)


## The bundle falls, bursts its rope and rolls out flat.
func _drop_the_raft() -> void:
	pin("raft").pull(420.0, 0.26)
	_startle()
	create_tween().tween_property(_raft, "position:y", LOG_FLOOR - 29.0, 0.42).set_delay(0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.55)
	knock(8.0)
	Fx.dust(_front, Vector2(430, FLOOR - 6.0), 14, 0.7)
	glide(_strap, "scale", Vector2(1.5, 0.12), 0.20)
	glide(_strap, "position:y", 40.0, 0.20)
	glide(_strap, "modulate:a", 0.0, 0.22, 0.05)
	var order := range(_logs.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _logs[a].position.x + _logs[a].position.y * 0.01 < _logs[b].position.x + _logs[b].position.y * 0.01)
	for slot in order.size():
		var stem := _logs[order[slot]]
		var home := Vector2(FIRST + slot * STEP - _raft.position.x, 29.0)
		var layer := int(round((29.0 - stem.position.y) / 29.0))
		var seconds := 0.24 + 0.09 * layer
		_throw(stem, home, seconds, 9.0 * layer, 0.0, 0.03 * layer)
		cue([[seconds + 0.03 * layer, func() -> void:
			knock(2.4)
			stem.position = home]])
	await wait(0.75)
	# From here the raft is one deck, measured from its own middle.
	var middle := FIRST + STEP * 4.5
	for stem in _logs:
		stem.position = Vector2(stem.position.x + _raft.position.x - middle, 0.0)
	_strap.hide()
	_drift = middle
	_raft_down = true
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_miner.feel(Miner.Mood.CALM)


## The wheel turns until a tooth meets the stop. The tooth loses.
func _take_a_tooth(which: int) -> void:
	_teeth -= 1
	var from := _drum.rotation
	var turn := create_tween()
	turn.tween_property(_drum, "rotation", from + TAU / 10.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	turn.tween_property(_drum, "rotation", from + TAU / 10.0 - 0.06, 0.05)
	turn.tween_property(_drum, "rotation", from + TAU / 5.0, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_method(func(t: float) -> void: _burn = t; _draw_cord(), _burn, 1.0 - _teeth / 5.0, 0.8)
	cue([[0.20, func() -> void:
		knock(4.0)
		var tooth := _tooth[which]
		var spot := tooth.global_transform
		tooth.reparent(_front, false)
		tooth.transform = _front.global_transform.affine_inverse() * spot
		Fx.sparks(_front, STOP, Vector2(5, 12), 18, 0.05, 0.8)
		_throw(tooth, Vector2(366.0 + which * 26.0, 580.0), 0.42, 40.0, -7.0 - which)
		glide(tooth, "modulate", Color(0.62, 0.58, 0.60), 0.5, 0.5)]])


## Sparks at the stop, and the clasp of the flood gate springs open.
func _light_the_fuse() -> void:
	pin("fuse").pull(420.0, 0.24)
	_startle()
	Fx.sparks(_front, Vector2(520, 408), Vector2(6, 6), 26, 0.12, 0.7)
	await wait(0.14)
	_lit = true
	_flame.emitting = true
	knock(3.0)
	create_tween().tween_property(_drum, "rotation", 0.10, 0.10)
	create_tween().tween_property(_drum, "rotation", 0.0, 0.22).set_delay(0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wait(0.35)
	Fx.sparks(_front, Vector2(296, 572), Vector2(12, 4), 16, 0.06, 0.6)
	create_tween().tween_property(%Seal, "rotation", 1.42, 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await wait(0.55)
	_miner.feel(Miner.Mood.SCARED)
	await wait(0.2)


func _flood_the_dock() -> void:
	await _lift_the_raft("flood")
	create_tween().tween_property(self, "_drift", 442.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.35)
	_shake_the_chain(-0.012)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_miner.feel(Miner.Mood.CALM)


## The clasp holds. The whole tank stands on it until the wall gives way.
func _press_on_the_seal() -> void:
	pin("flood").pull(500.0, 0.26)
	_startle()
	_stuck.move(514.0, 0.5, 0.1)
	create_tween().tween_property(%Tank.material, "shader_parameter/level", 0.82, 0.6)
	await wait(0.5)
	for i in 4:
		create_tween().tween_property(%Seal, "rotation", 0.05 if i % 2 == 0 else 0.0, 0.10)
		knock(2.0 + i)
		Fx.spray(_front, Vector2(296, 576), Vector2(26, 2), 6, 0.3)
		await wait(0.16)
	create_tween().tween_property(%Tank.material, "shader_parameter/level", 0.0, 1.1)
	_stuck.drain(1.0, 0.2)
	knock(8.0)
	for i in 6:
		cue([[i * 0.16, func() -> void: Fx.spray(_front, Vector2(236, 566), Vector2(6, 20), 20, 0.7)], [0.3 + i * 0.16, func() -> void: Fx.spray(_front, Vector2(150, DECK - 130.0), Vector2(50, 4), 12, 0.4)]])
	_miner.feel(Miner.Mood.SHOUT)
	glide(_miner, "modulate", Color(0.62, 0.78, 0.92), 0.5, 0.4)
	await wait(1.3)
	pin("fuse").beckon()
	await _give_up(0.9)


func _cross_to_the_lift() -> void:
	await _set_off()
	_miner.walk_to(CAR)
	var aboard := false
	while _miner.is_walking():
		await wait(0.06)
		var x := _miner.position.x
		if x > 276.0 and x < 612.0:
			if not aboard:
				_dip_speed += 46.0
				Fx.spray(_front, Vector2(296, FLOOR - FULL + 4.0), Vector2(12, 2), 8, 0.42)
			aboard = true
			_heel = lerpf(_heel, (x - _drift) / 13000.0, 0.4)
			_dip_speed += 3.0
			_stand(_miner, DECK + _dip + (x - _drift) * _raft.rotation)
		elif aboard:
			aboard = false
			_stand(_miner, DECK)
			glide(self, "_heel", 0.0, 0.5)
	_rides = true
	_miner.jolt(0.8)
	await wait(0.3)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.3)
	_miner.feel(Miner.Mood.CALM)


func _catch_the_key() -> void:
	_let_go("key")
	_throw(_key, _miner.position + KEY_HAND + Vector2(-20, -40), 0.62, 0.0, 2.2, 0.14)
	glide(_key, "scale", Vector2.ONE * 0.44, 0.4, 0.3)
	await wait(0.66)
	_miner.hop(1, 24.0)
	await wait(0.10)
	_take_key()
	_miner.feel(Miner.Mood.HAPPY)
	await wait(0.6)
	_miner.feel(Miner.Mood.CALM)


## Nobody below. It rings on the bars of the lift and slips over the edge.
func _lose_the_key() -> void:
	_let_go("key")
	glide(_key, "scale", Vector2.ONE * 0.5, 0.4, 0.2)
	_throw(_key, Vector2(728, DECK - 16.0), 0.66, 0.0, 3.0, 0.14)
	await wait(0.80)
	_key_glow.hide()
	Fx.sparks(_front, Vector2(728, DECK - 4.0), Vector2(8, 2), 10, 0.05, 0.6)
	knock(2.0)
	_throw(_key, Vector2(640, FLOOR - 14.0), 0.62, 60.0, -5.0)
	await wait(0.62)
	if _level > 60.0:
		_splash(Vector2(640, FLOOR - _level), 0.8)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.4)
	pin("gate").beckon()
	await _give_up(1.0)


## The collar is free and the lift goes up.
func _rise(seconds: float) -> void:
	pin("lift").pull(300.0, 0.24)
	_startle()
	await wait(0.2)
	glide(self, "_car", LEDGE, seconds)
	await wait(seconds)
	knock(4.0)
	_miner.jolt(0.8)


func _send_it_empty() -> void:
	await _rise(0.9)
	Fx.sparks(_front, Vector2(727, 350), Vector2(50, 4), 16, 0.06, 0.6)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.6)
	pin("gate").beckon()
	await _give_up(1.0)


func _escape() -> void:
	await _rise(1.5)
	ledge_y = LEDGE
	await _unlock_chest()
	glide(_drum, "modulate", Color(0.22, 0.22, 0.28), 0.7, 0.6)
	await _find_treasure()
	_lit = false
	_flame.emitting = false
	_flame_glow.hide()


## Fire: smoke puffs in the colours of the lava, added to the light.
func _jet(at: Vector2, way: Vector2, speed: float, life: float, seconds: float, share := 1.0) -> void:
	for spec: Array in [[Color(1.0, 0.42, 0.08), 0.62, 34], [Color(1.0, 0.86, 0.42), 0.32, 20]]:
		var fire := Fx.steam(_front, at, Vector2(14, 6), int(spec[2] * share), seconds, spec[0], spec[1], 0.0)
		fire.material = _flame.material
		fire.direction = way
		fire.spread = 9.0
		fire.gravity = Vector2(0.0, -60.0)
		fire.initial_velocity_min = speed * 0.7
		fire.initial_velocity_max = speed * 1.15
		fire.lifetime = life


## No teeth, no cord. The powder has the last word, and the lift falls.
func _blow_up() -> void:
	await wait(0.66)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.30)
	_lit = false
	_flame.emitting = false
	%Barrel.hide()
	knock(16.0)
	_flame_glow.position = POWDER
	_flame_glow.modulate = Color(0.9, 0.52, 0.18)
	glide(_flame_glow, "scale", Vector2(6.5, 5.5), 0.16, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(_flame_glow, "modulate", Color.BLACK, 0.9, 0.2)
	for i in 7:
		_jet(POWDER, Vector2.from_angle(TAU * i / 7.0 + 0.2), 420.0, 0.42, 0.10, 0.4)
	Fx.sparks(_front, POWDER, Vector2(50, 30), 60, 0.08, 1.5)
	for spec: Array in [[0.20, Vector2(560, 470)], [0.28, Vector2(420, 500)], [0.34, Vector2(720, 640)], [0.48, Vector2(720, 900)]]:
		cue([[spec[0], func() -> void: Fx.steam(_front, spec[1], Vector2(80, 60), 14, 0.3, Color(0.16, 0.14, 0.14), 1.6, 0.5)]])
	for part: CanvasItem in [_drum, %Anvil]:
		glide(part, "modulate", Color(0.34, 0.30, 0.30), 0.4, 0.2)
	for rope: Sprite2D in [%ChainLeft, %ChainRight]:
		glide(rope, "modulate:a", 0.0, 0.2, 0.1)
	glide(_lift, "rotation", 0.08, 0.12, 0.2)
	await wait(0.4)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(0, -120), _miner.position.x + (60.0 if _miner.position.x < 400.0 else -120.0), 110.0)
	_miner.hop(1, 60.0)
	_miner.jolt(2.2)
	await wait(0.4)
	_miner.feel(Miner.Mood.SOOTY)
	_miner.soot = 0.8
	await wait(1.4)
	await _give_up(0.7)
