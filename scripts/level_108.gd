class_name Level108
extends CaveBoard
## The Raft Comes First. The vault holds one wave. It lifts the raft to the
## ledges when the raft is down and the chain keeps it from drifting away.

## Middle of the first log on the floor of the lock and the step to the next.
const FIRST := 283.0
const STEP := 33.4
const FLOOR := 1424.0
const LOG_RADIUS := 16.5
const LOG_FLOOR := FLOOR - LOG_RADIUS
## How far the raft floats above the floor: the bark is then level with the ledges.
const RISE := 199.0
## Water line above the floor when the lock is full.
const FULL := 224.0
const ANCHOR_REST := FLOOR - 26.0
const CHAIN_TOP := 300.0
const TUNNEL_END := 912.0

var _logs: Array[Sprite2D] = []
var _raft_down := false
var _anchored := false
## Height of the water above the floor of the lock.
var _level := 0.0
## The raft rides this far above the water that carries it, and bobs.
var _afloat := 0.0
var _dip := 0.0
var _dip_speed := 0.0
var _drift := 0.0
var _heel := 0.0

@onready var _raft: Node2D = %Raft
@onready var _strap: Sprite2D = %Strap
@onready var _tank: Sprite2D = %Tank
@onready var _pool: Sprite2D = %Pool
@onready var _outflow: Sprite2D = %Outflow
@onready var _fall: BakedFluid = %Fall
@onready var _surge: BakedFluid = %Surge
@onready var _anchor: Sprite2D = %Anchor
@onready var _chain: Sprite2D = %Chain
@onready var _spill: Sprite2D = %Spill
@onready var _inside: Node2D = %Inside
@onready var _shutters: Array[Sprite2D] = [%ShutterLeft, %ShutterRight]


func _ready() -> void:
	super()
	_tie_the_bundle()


func warm_up() -> void:
	super()
	_fall.play()
	_surge.play()
	_spill.show()


## Ten logs in three layers, the lowest one first.
func _tie_the_bundle() -> void:
	var art: Texture2D = load("res://art/level_108/log.png")
	for layer: Array in [[29.0, 3], [0.0, 4], [-29.0, 3]]:
		for i in int(layer[1]):
			var stem := Sprite2D.new()
			stem.texture = art
			stem.region_enabled = true
			stem.region_rect = Rect2(36 * ((_logs.size() * 2 + i) % 3), 0, 36, 60)
			stem.centered = false
			stem.offset = Vector2(-18.0, -41.0)
			stem.position = Vector2((i - (layer[1] - 1) * 0.5) * 34.0, layer[0])
			stem.material = _strap.material
			_raft.add_child(stem)
			_logs.append(stem)
	_raft.move_child(_strap, -1)


func _process(delta: float) -> void:
	super(delta)
	var swell := 2.2 * sin(_clock * 1.7) * minf(_level / 60.0, 1.0)
	var top := FLOOR - _level + swell
	# The painted waves rise a little above the line of the water.
	_pool.position.y = top - 14.0 - 900.0
	_outflow.position.y = top - 14.0 - 1273.0
	_pool.visible = _level > 0.5
	_outflow.visible = _pool.visible
	if _raft_down:
		var spring := Spring.step(Vector2(_dip, _dip_speed), 130.0, 7.0, delta)
		_dip = spring.x
		_dip_speed = spring.y
		var lift := maxf(_level - (FULL - RISE), 0.0)
		_raft.position = Vector2(_drift, LOG_FLOOR - lift + (swell + _dip) * _afloat)
		_raft.rotation = (_heel + 0.006 * sin(_clock * 1.3)) * _afloat
	if not _anchored:
		var length := maxf(_anchor.position.y - 30.0 - CHAIN_TOP, 0.0)
		_chain.region_rect = Rect2(0, 0, 19, length / 1.15)
		%GearLeft.rotation = 0.2 + _anchor.position.y / 40.0
		%GearRight.rotation = 0.5 - _anchor.position.y / 32.0


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"raft":
			await _drop_the_raft()
		"anchor":
			await _drop_the_anchor()
		"water" when next.status == "lost":
			await _waste_the_wave()
		"water":
			await _fill_the_lock()
		"gate" when next.status == "won":
			await _cross()
		"gate":
			await _step_into_the_lock()
		"drain":
			await _open_the_drain()


## The bundle falls on the floor of the lock, bursts its rope and rolls out flat.
func _drop_the_raft() -> void:
	pin("raft").pull(420.0, 0.26)
	cue([[0.05, func() -> void: _miner.feel(Miner.Mood.ALARM); _miner.jolt(0.4)]])
	var fall := create_tween()
	fall.tween_property(_raft, "position:y", LOG_FLOOR - 29.0, 0.46).set_delay(0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.59)
	knock(8.0)
	Fx.dust(_front, Vector2(430, FLOOR - 6), 14, 0.7)
	# The rope snaps and drops behind the logs.
	glide(_strap, "scale", Vector2(1.5, 0.12), 0.20)
	glide(_strap, "position:y", 40.0, 0.20)
	glide(_strap, "modulate:a", 0.0, 0.22, 0.05)
	# Each log rolls to its own place. The ones on top travel over the others.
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
			stem.position = home
			create_tween().tween_property(stem, "position:y", home.y - 5.0 * layer, 0.06)
			create_tween().tween_property(stem, "position:y", home.y, 0.09).set_delay(0.06)]])
	cue([[0.30, func() -> void:
		Fx.dust(_front, Vector2(310, FLOOR - 5), 6, 0.45)
		Fx.dust(_front, Vector2(560, FLOOR - 5), 6, 0.45)]])
	await wait(0.80)
	# From here the raft is one deck, measured from its own middle.
	var middle := FIRST + STEP * 4.5
	for stem in _logs:
		stem.position = Vector2(stem.position.x + _raft.position.x - middle, 0.0)
	_strap.hide()
	_drift = middle
	_raft_down = true
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.40)


## The stone runs down on its chain and seats itself in the iron socket.
func _drop_the_anchor() -> void:
	pin("anchor").pull(460.0, 0.26)
	cue([[0.05, func() -> void: _miner.feel(Miner.Mood.ALARM); _miner.jolt(0.4)]])
	create_tween().tween_property(_anchor, "position:y", ANCHOR_REST, 0.60).set_delay(0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.73)
	_anchor.position.y = ANCHOR_REST
	_process(0.0)
	_anchored = true
	knock(8.0)
	Fx.sparks(_front, Vector2(626, FLOOR - 22), Vector2(22, 4), 14, 0.08, 0.7)
	Fx.dust(_front, Vector2(626, FLOOR - 4), 7, 0.45)
	# The slack runs out and the chain snaps straight.
	for turn: Array in [[0.030, 0.07, 0.0], [-0.018, 0.10, 0.07], [0.009, 0.10, 0.17], [0.0, 0.12, 0.27]]:
		create_tween().tween_property(_chain, "rotation", turn[0], turn[1]).set_delay(turn[2]).set_trans(Tween.TRANS_SINE)
	await wait(0.55)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.35)


func _empty_the_vault() -> void:
	pin("water").pull(480.0, 0.26)
	_fall.play()
	_surge.play()
	glide(_tank, "modulate:a", 0.0, 0.14)
	cue([
		[0.05, func() -> void: _miner.feel(Miner.Mood.ALARM); _miner.jolt(0.5)],
		[0.66, func() -> void: knock(6.0)],
	])


## Raft and chain are waiting. The wave lifts one against the other.
func _fill_the_lock() -> void:
	_empty_the_vault()
	glide(self, "_afloat", 1.0, 0.4, 0.95)
	create_tween().tween_property(self, "_level", FULL, 1.75).set_delay(0.74).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	cue([
		[0.70, func() -> void: _heel = 0.05; _dip_speed = 90.0],
		[1.20, func() -> void: _surge.fade_out(0.5)],
		[1.75, func() -> void: _fall.fade_out(0.4)],
	])
	glide(self, "_heel", -0.025, 0.6, 1.0)
	glide(self, "_heel", 0.0, 0.7, 1.6)
	# The current takes the raft along until the chain stops it.
	create_tween().tween_property(self, "_drift", 449.0, 0.42).set_delay(1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(1.77)
	knock(4.0)
	Fx.spray(_front, Vector2(618, FLOOR - _level), Vector2(5, 6), 14, 0.7)
	for turn: Array in [[-0.012, 0.09, 0.0], [0.006, 0.14, 0.09], [0.0, 0.18, 0.23]]:
		create_tween().tween_property(_chain, "rotation", turn[0], turn[1]).set_delay(turn[2]).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(self, "_drift", 443.0, 0.22).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(self, "_drift", 446.0, 0.5).set_delay(0.22).set_trans(Tween.TRANS_SINE)
	await wait(0.95)
	_miner.feel(Miner.Mood.RELIEF)
	_miner.jolt(0.6)
	await wait(0.55)
	_miner.feel(Miner.Mood.CALM)


## Nothing to lift, or nothing to hold it. The wave runs out through the tunnel.
func _waste_the_wave() -> void:
	_empty_the_vault()
	if _anchored:
		cue([[0.95, func() -> void:
			for turn: Array in [[-0.014, 0.10, 0.0], [0.010, 0.13, 0.10], [-0.006, 0.13, 0.23], [0.0, 0.16, 0.36]]:
				create_tween().tween_property(_chain, "rotation", turn[0], turn[1]).set_delay(turn[2]).set_trans(Tween.TRANS_SINE)]])
	if _raft_down:
		create_tween().tween_property(self, "_level", 92.0, 0.55).set_delay(0.74).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		create_tween().tween_property(self, "_level", 0.0, 1.15).set_delay(1.55).set_trans(Tween.TRANS_SINE)
		glide(self, "_afloat", 1.0, 0.3, 0.8)
		cue([
			[0.70, func() -> void: _heel = 0.07; _dip_speed = 100.0],
			[1.45, func() -> void: _miner.feel(Miner.Mood.SHOUT)],
		])
		glide(self, "_heel", -0.05, 0.5, 0.95)
		glide(self, "_heel", 0.02, 0.6, 1.45)
		create_tween().tween_property(self, "_drift", 1130.0, 1.15).set_delay(1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		create_tween().tween_property(self, "_level", 44.0, 0.5).set_delay(0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		create_tween().tween_property(self, "_level", 0.0, 1.0).set_delay(1.45).set_trans(Tween.TRANS_SINE)
	cue([[1.9, func() -> void: _fall.fade_out(0.4)], [2.2, func() -> void: _surge.fade_out(0.4)]])
	await wait(2.55)
	_raft.visible = not _raft_down
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.8)
	var missing := "anchor" if _raft_down else "raft"
	if not pin(missing).pulled:
		pin(missing).beckon()
	await wait(0.8)


func _cross() -> void:
	_lift_gate()
	await wait(0.18)
	_miner.feel(Miner.Mood.CALM)
	_miner.hop(1, 30.0)
	await wait(0.42)
	_miner.walk_to(treasure_x)
	var aboard := false
	while _miner.is_walking():
		await wait(0.12)
		var x := _miner.position.x
		if x > 268.0 and x < 612.0:
			if not aboard:
				_dip_speed += 46.0
				Fx.spray(_front, Vector2(290, FLOOR - FULL + 4), Vector2(12, 2), 8, 0.42)
			aboard = true
			# The raft leans to where he stands.
			_heel = lerpf(_heel, (x - 449.0) / 13000.0, 0.5)
			_dip_speed += 7.0
			_miner.position.y = ledge_y + _dip + (x - _drift) * _raft.rotation
		elif aboard:
			aboard = false
			_miner.position.y = ledge_y
			_dip_speed -= 40.0
			glide(self, "_heel", 0.0, 0.5)
	await _find_treasure()


## The gate opens on a drop. He looks down, one boot too far.
func _step_into_the_lock() -> void:
	_lift_gate()
	await wait(0.2)
	_miner.feel(Miner.Mood.CALM)
	await wait(0.2)
	_miner.walk_to(252.0)
	await _miner.arrived
	_miner.feel(Miner.Mood.ALARM)
	glide(_miner, "rotation", 0.16, 0.26)
	await wait(0.34)
	_miner.feel(Miner.Mood.SHOUT)
	var ground := FLOOR + 3.0
	if _raft_down:
		ground = LOG_FLOOR - LOG_RADIUS - 6.0
	var to := Vector2(334.0, ground)
	_throw(_miner, to, 0.46, 20.0, 0.10)
	_miner_shadow.modulate.a = 0.0
	await wait(0.46)
	ledge_y = ground
	knock(8.0)
	_miner.jolt(1.6)
	Fx.dust(_front, to + Vector2(0, -4), 10, 0.6)
	_miner.wear_helmet(false)
	_toss_helmet(to + Vector2(6, -140), 520.0, 70.0)
	if _raft_down:
		for i in _logs.size():
			var near := exp(-absf(_logs[i].position.x + _drift - to.x) / 60.0)
			create_tween().tween_property(_logs[i], "position:y", 5.0 * near, 0.05)
			create_tween().tween_property(_logs[i], "position:y", 0.0, 0.16).set_delay(0.05)
	glide(_miner, "rotation", 0.0, 0.2)
	_miner_shadow.modulate.a = 0.8
	await wait(0.75)
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.7)
	await wait(0.75)


## The shutters fall open. Whatever the lock holds goes down through the floor.
func _open_the_drain() -> void:
	var full := _level > 1.0
	pin("drain").pull(420.0, 0.26)
	_miner.feel(Miner.Mood.ALARM)
	_miner.jolt(0.6)
	await wait(0.16)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		create_tween().tween_property(_shutters[i], "rotation", side * 1.45, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	knock(5.0)
	Fx.dust(_front, Vector2(458, FLOOR + 8), 8, 0.5)
	if full:
		_spill.show()
		_spill.modulate = Color(1, 1, 1, 0.9)
		var splash := Fx.spray(_front, Vector2(458, 1502), Vector2(44, 3), 60, 0.7)
		splash.explosiveness = 0.1
		create_tween().tween_property(self, "_level", 0.0, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		for i in 5:
			cue([[0.2 + i * 0.24, func() -> void: _splash(Vector2(440 + 9 * i, 1503), 0.75)]])
		glide(_spill, "modulate:a", 0.0, 0.3, 1.25)
		await wait(1.40)
		_afloat = 0.0
		knock(3.0)
	if _raft_down:
		# The logs above the hole have nothing left under them.
		var late := 0.0
		for stem in _logs:
			var x := stem.position.x + _drift
			if x > 402.0 and x < 514.0:
				var to := Vector2(458.0 + (x - 458.0) * 0.62 - _drift, 190.0)
				_throw(stem, to, 0.40, 0.0, (458.0 - x) * 0.012, late)
				cue([[late + 0.22, func() -> void: _splash(Vector2(to.x + _drift, 1503), 0.9)], [late + 0.42, stem.hide]])
				late += 0.07
		await wait(0.55)
	await wait(0.45)
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.8)
	await wait(0.8)
