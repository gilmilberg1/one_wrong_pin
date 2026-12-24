class_name DockBoard
extends StageBoard
## Boards 117 and 119: a dry channel that one surge fills, a raft that rides on
## it, a stone on a chain that keeps the raft inside, and a drain in the floor.

const LOG := preload("res://art/level_108/log.png")
const STEP := 33.4
const FLOOR := 1424.0
const LOG_FLOOR := FLOOR - 16.5
## How far the raft floats above the floor: the bark is then level with the banks.
const RISE := 199.0
## Water above the floor when the channel is full.
const FULL := 224.0
## Boots on the raft stand this far above its middle.
const BARK := 28.5
const ANCHOR_REST := FLOOR - 26.0

## Where the raft would leave through the tunnel.
@export var way_out := 1130.0

var _logs: Array[Sprite2D] = []
var _raft_down := false
var _anchored := false
var _level := 0.0
## 1 when the water carries the raft. It bobs then.
var _afloat := 0.0
var _dip := 0.0
var _dip_speed := 0.0
var _drift := 0.0
var _heel := 0.0
## Who stands on the raft, and where, measured from its middle.
var _aboard := {}

@onready var _raft: Node2D = %Raft
@onready var _pool: Pool = %Channel
@onready var _anchor: Sprite2D = %Anchor
@onready var _chain: Sprite2D = %Chain
@onready var _fall: Stream = %Fall
@onready var _shutters: Array[Sprite2D] = [%ShutterLeft, %ShutterRight]


func _ready() -> void:
	super()
	var tank: CanvasItem = %Tank
	tank.material = tank.material.duplicate()


func _add_log(at: Vector2, look: Material) -> void:
	var stem := Sprite2D.new()
	stem.texture = LOG
	stem.region_enabled = true
	stem.region_rect = Rect2(36 * ((_logs.size() * 2) % 3), 0, 36, 60)
	stem.centered = false
	stem.offset = Vector2(-18.0, -41.0)
	stem.position = at
	stem.material = look
	_raft.add_child(stem)
	_logs.append(stem)


func _process(delta: float) -> void:
	super(delta)
	_pool.level = FLOOR - _level if _level > 0.7 else FLOOR
	var swell := 2.2 * sin(_clock * 1.7) * minf(_level / 60.0, 1.0)
	if _raft_down:
		var spring := Spring.step(Vector2(_dip, _dip_speed), 130.0, 7.0, delta)
		_dip = spring.x
		_dip_speed = spring.y
		var lift := maxf(_level - (FULL - RISE), 0.0)
		_raft.position = Vector2(_drift, LOG_FLOOR - lift + (swell + _dip) * _afloat)
		_raft.rotation = (_heel + 0.006 * sin(_clock * 1.3)) * _afloat
	for who: Miner in _aboard:
		var x: float = _aboard[who]
		who.position = Vector2(_drift + x, _raft.position.y - BARK + x * _raft.rotation)
	if not _anchored:
		_chain.region_rect = Rect2(0, 0, 19, maxf(_anchor.position.y - 30.0 - _chain.position.y, 0.0) / _chain.scale.y)


## The stone runs down on its chain and seats itself in the iron socket.
func _drop_the_anchor(id: String) -> void:
	pin(id).pull(460.0, 0.26)
	_startle()
	create_tween().tween_property(_anchor, "position:y", ANCHOR_REST, 0.60).set_delay(0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.73)
	_anchor.position.y = ANCHOR_REST
	_process(0.0)
	_anchored = true
	knock(8.0)
	var foot := Vector2(_anchor.position.x, FLOOR - 4.0)
	Fx.sparks(_front, foot + Vector2(0, -18), Vector2(22, 4), 14, 0.08, 0.7)
	Fx.dust(_front, foot, 7, 0.45)
	_shake_the_chain(0.03)
	await wait(0.5)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.35)
	_miner.feel(Miner.Mood.CALM)


func _shake_the_chain(strength: float) -> void:
	for turn: Array in [[1.0, 0.07, 0.0], [-0.6, 0.10, 0.07], [0.3, 0.10, 0.17], [0.0, 0.12, 0.27]]:
		create_tween().tween_property(_chain, "rotation", turn[0] * strength, turn[1]).set_delay(turn[2]).set_trans(Tween.TRANS_SINE)


## The tank runs out into the channel.
func _open_the_tank(id: String, seconds: float) -> void:
	pin(id).pull(500.0, 0.26)
	create_tween().tween_property(%Tank.material, "shader_parameter/level", 0.0, seconds).set_delay(0.08)
	_fall.reach(FLOOR - _fall.position.y)
	cue([[0.10, _fall.pour.bind(seconds, 0.42)], [0.52, knock.bind(6.0)]])
	for i in int(seconds / 0.18):
		cue([[0.52 + i * 0.18, func() -> void: Fx.spray(_front, Vector2(_fall.position.x, FLOOR - _level), Vector2(26, 3), 9, 0.5)]])


## Raft and chain are waiting. The wave lifts one against the other.
func _lift_the_raft(id: String) -> void:
	_open_the_tank(id, 1.9)
	_startle(0.05)
	glide(self, "_afloat", 1.0, 0.4, 0.8)
	create_tween().tween_property(self, "_level", FULL, 1.85).set_delay(0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	cue([[0.62, func() -> void: _heel = 0.05; _dip_speed = 90.0]])
	glide(self, "_heel", -0.025, 0.6, 0.95)
	glide(self, "_heel", 0.0, 0.7, 1.55)
	await wait(2.5)


## Nothing to lift, or nothing to hold it. The wave leaves through the tunnel.
func _waste_the_wave(id: String) -> void:
	_open_the_tank(id, 1.5)
	_startle(0.05)
	var height := 96.0 if _raft_down else 52.0
	create_tween().tween_property(self, "_level", height, 0.6).set_delay(0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(self, "_level", 0.0, 1.1).set_delay(1.5).set_trans(Tween.TRANS_SINE)
	if _raft_down:
		glide(self, "_afloat", 1.0, 0.3, 0.7)
		cue([[0.62, func() -> void: _heel = 0.07; _dip_speed = 100.0], [1.2, func() -> void: _miner.feel(Miner.Mood.SHOUT)]])
		glide(self, "_heel", -0.05, 0.5, 0.85)
		create_tween().tween_property(self, "_drift", way_out, 1.2).set_delay(0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _anchored:
		cue([[0.9, _shake_the_chain.bind(-0.014)]])
	await wait(2.5)
	_raft.visible = not _raft_down
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.8)


## The shutters fall open. Whatever the channel holds goes down through the floor.
func _open_the_drain() -> void:
	var full := _level > 1.0
	pin("drain").pull(420.0, 0.26)
	_startle(0.0)
	await wait(0.16)
	for i in 2:
		create_tween().tween_property(_shutters[i], "rotation", (1.0 if i == 0 else -1.0) * 1.45, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	knock(5.0)
	Fx.dust(_front, Vector2(458, FLOOR + 8.0), 8, 0.5)
	if full:
		(%Leak as Stream).pour(1.35, 0.12)
		create_tween().tween_property(self, "_level", 0.0, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		for i in 5:
			cue([[0.2 + i * 0.24, _splash.bind(Vector2(440 + 9 * i, 1503), 0.75)]])
		await wait(1.40)
		_afloat = 0.0
		knock(3.0)
	if _raft_down:
		var late := 0.0
		for stem in _logs:
			var x := stem.position.x + _drift
			if x > 402.0 and x < 514.0:
				var to := Vector2(458.0 + (x - 458.0) * 0.62 - _drift, 190.0)
				_throw(stem, to, 0.40, 0.0, (458.0 - x) * 0.012, late)
				cue([[late + 0.22, _splash.bind(Vector2(to.x + _drift, 1503), 0.9)], [late + 0.42, stem.hide]])
				late += 0.07
		await wait(0.55)
	await wait(0.4)


## A gate that opens on nothing. One boot too far, down on the dry floor or into
## the water. side is 1 for a fall to the right.
func _step_off(who: Miner, edge: float, side: float) -> void:
	await _walk(who, edge)
	who.feel(Miner.Mood.ALARM)
	glide(who, "rotation", 0.16 * side, 0.26)
	await wait(0.34)
	who.feel(Miner.Mood.SHOUT)
	_ways.erase(who)
	if _level > 60.0:
		var water := Vector2(edge + 62.0 * side, FLOOR - _level + 10.0)
		_throw(who, water + Vector2(0.0, 120.0), 0.42, 22.0, 0.3 * side)
		await wait(0.30)
		who.wear_helmet(false)
		ledge_y = water.y + 26.0
		_toss_helmet(water + Vector2(0, -40), water.x + 40.0 * side, 90.0, who)
		_splash(water, 1.7)
		who.hide()
		for i in 4:
			cue([[0.5 + i * 0.22, func() -> void: Fx.spray(_front, water + Vector2(6.0 * i, 0), Vector2(8, 2), 4, 0.2)]])
		await wait(1.5)
		return
	var ground := FLOOR + 3.0
	var to := Vector2(edge + 82.0 * side, ground)
	if _raft_down and absf(to.x - _drift) < 80.0:
		to.y = LOG_FLOOR - BARK
	_throw(who, to, 0.46, 20.0, 0.0)
	await wait(0.46)
	ledge_y = to.y
	knock(8.0)
	who.jolt(1.6)
	Fx.dust(_front, to + Vector2(0, -4), 10, 0.6)
	who.wear_helmet(false)
	_toss_helmet(to + Vector2(6.0 * side, -140), to.x + 96.0 * side, 70.0, who)
	glide(who, "rotation", 0.0, 0.2)
	await wait(1.1)
