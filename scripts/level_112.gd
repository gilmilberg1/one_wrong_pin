class_name Level112
extends StageBoard
## Equal Weight. The pawl allows one mark either way. The two explorers and the
## sand have to take turns, and the gantry fits only the lower left mark.

const HUB := Vector2(500.0, 1131.0)
const ARM := 242.0
## Angle of one mark. The left end sinks when it is negative.
const MARK := 0.30
const STEM := 48.0

var _angle := 0.0
var _speed := 0.0
var _target := 0.0
var _stiff := 90.0
var _damp := 7.5
var _spin := 0.0
var _gone := false
## Who stands on the left pan, with his place on it.
var _riders := {}
var _sand_down := false
var _ringing := 0.0

@onready var _scale: Node2D = %Scale
@onready var _wheel: Sprite2D = %Wheel
@onready var _pans: Array[Sprite2D] = [%PanLeft, %PanRight]
@onready var _pawl: Sprite2D = %Pawl
@onready var _sand: Sprite2D = %Sand
@onready var _flap: Sprite2D = %Flap
@onready var _bell: Sprite2D = %Bell
@onready var _explorer: Explorer = %Explorer


func _process(delta: float) -> void:
	super(delta)
	if not _gone:
		if _spin == 0.0:
			var spring := Spring.step(Vector2(_angle, _speed), _stiff, _damp, delta, 0.0, _target)
			_angle = spring.x
			_speed = spring.y
		else:
			_angle += _spin * delta
		_scale.rotation = _angle
	_wheel.rotation = _angle * 1.0
	for i in 2:
		_pans[i].position = pan_top(i)
	for who: Miner in _riders:
		who.position = pan_top(0) + Vector2(_riders[who], 0.0)
	if _sand_down:
		_sand.position = pan_top(1) + Vector2(0.0, -56.0)
	_bell.rotation = 0.30 * _ringing * sin(_clock * 11.0)
	_accompany(_explorer, %ExplorerGlow, %ExplorerShadow, _explorer.lamp * 0.95 if _explorer.visible else 0.0)
	for pair: Array in [[_miner, _miner_shadow], [_explorer, %ExplorerShadow]]:
		(pair[1] as Sprite2D).position.y = (pair[0] as Miner).position.y - 8.0


## Where the boots stand on a pan, 0 left and 1 right.
func pan_top(side: int) -> Vector2:
	var end := HUB + Vector2(-ARM if side == 0 else ARM, 0.0).rotated(_scale.rotation)
	if _gone:
		end = _scale.position + Vector2(-ARM if side == 0 else ARM, 0.0).rotated(_scale.rotation)
	return end - Vector2(0.0, STEM + 4.0)


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"catch":
			await _drop_the_pawl()
		"left", "right":
			var who: Miner = _miner if pin_id == "left" else _explorer
			if next.reason == "spinning_scale":
				await _drop_him(pin_id, who)
				await _spin_it(-1.0)
			elif next.status == "lost":
				await _drop_him(pin_id, who)
				await _overload()
			else:
				await _drop_him(pin_id, who)
				await _settle(next.open, who)
		"sand":
			await _drop_the_sand()
			if next.reason == "spinning_scale":
				await _spin_it(1.0)
			elif next.status == "lost":
				await _spill_the_sand()
			else:
				await _settle(next.open, null)
		"bell" when next.status == "won":
			await _walk_off()
		"bell":
			await _lock_too_soon()
		"axle":
			await _break_it(previous.open)


func _drop_the_pawl() -> void:
	pin("catch").pull(360.0, 0.24)
	_startle()
	var fall := create_tween()
	fall.tween_property(_pawl, "rotation", 0.0, 0.20).set_delay(0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_pawl, "rotation", 0.10, 0.06)
	fall.tween_property(_pawl, "rotation", 0.0, 0.06)
	await wait(0.36)
	knock(5.0)
	_speed += 0.5
	Fx.sparks(_front, Vector2(562, 1168), Vector2(6, 6), 10, 0.06, 0.55)
	await wait(0.55)
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.RELIEF)
	await wait(0.35)


## The floor of the niche is a pin. He drops onto the pan.
func _drop_him(pin_id: String, who: Miner) -> void:
	pin(pin_id).pull(330.0, 0.22)
	who.feel(Miner.Mood.SHOUT)
	await wait(0.12)
	var place := 34.0 if who == _explorer else -36.0
	var to := pan_top(0) + Vector2(place, 0.0)
	create_tween().tween_property(who, "position:y", to.y, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	glide(who, "position:x", to.x, 0.40)
	await wait(0.46)
	_riders[who] = place
	who.jolt(2.0)
	knock(5.0)
	_speed -= 1.6
	Fx.dust(_front, to, 7, 0.45)


## The beam looks for its new balance, one mark at a time.
func _settle(open: Array, who: Miner) -> void:
	_target = MARK * Rules.Old.scale_tilt(open)
	cue([[0.24, func() -> void:
		knock(3.0)
		_pawl.rotation = 0.12
		create_tween().tween_property(_pawl, "rotation", 0.0, 0.10)
		Fx.sparks(_front, Vector2(562, 1168), Vector2(6, 6), 7, 0.05, 0.4)]])
	await wait(0.95)
	for someone: Miner in ([who] if who != null else _riders.keys()):
		someone.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	for someone: Miner in _riders:
		someone.feel(Miner.Mood.CALM)


func _drop_the_sand() -> void:
	pin("sand").pull(420.0, 0.24)
	_startle()
	create_tween().tween_property(_sand, "position:y", pan_top(1).y - 56.0, 0.42).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.54)
	_sand_down = true
	_speed += 2.0
	knock(7.0)
	Fx.dust(_front, pan_top(1), 12, 0.6)
	var squash := create_tween()
	squash.tween_property(_sand, "scale", Vector2(0.98, 0.72), 0.06)
	squash.tween_property(_sand, "scale", Vector2(0.86, 0.86), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The bell swings, and its rope lets the gantry down.
func _ring() -> void:
	pin("bell").pull(520.0, 0.26)
	_ringing = 1.0
	create_tween().tween_property(self, "_ringing", 0.0, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in 3:
		cue([[0.10 + i * 0.29, func() -> void: Fx.sparks(_front, Vector2(510, 470), Vector2(40, 6), 6 - i, 0.05, 0.35)]])
	await wait(0.34)
	var fall := create_tween()
	fall.tween_property(_flap, "rotation", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_flap, "rotation", -0.12, 0.07)
	fall.tween_property(_flap, "rotation", 0.0, 0.07)
	await wait(0.26)
	knock(6.0)
	Fx.sparks(_front, Vector2(232, 1160), Vector2(8, 3), 10, 0.06, 0.6)


## The plate lies level between the pan and the ledge. Both walk over.
func _walk_off() -> void:
	await _ring()
	_target = _angle
	await wait(0.4)
	_riders.clear()
	for spec: Array in [[_miner, 134.0, 0.0], [_explorer, 178.0, 0.25]]:
		var who: Miner = spec[0]
		cue([[spec[2], func() -> void:
			who.feel(Miner.Mood.CALM)
			who.turn(false)
			_ways[who] = PackedVector2Array([Vector2(60, 1150), Vector2(230, 1150), Vector2(260, pan_top(0).y), Vector2(400, pan_top(0).y)])
			who.walk_to(spec[1])]])
	await wait(0.4)
	while _miner.is_walking() or _explorer.is_walking():
		await wait(0.05)
	ledge_y = 1150.0
	await wait(0.2)
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.HAPPY)
		who.hop(3, 50.0 if who == _miner else 60.0)
	Fx.coins(_front, coins_at, 24)
	# The bell steps back so that the golden words can be read.
	glide(_bell, "modulate", Color(0.16, 0.19, 0.27), 0.7, 0.2)
	glide(self, "_rays_gain", 1.9, 0.25)
	create_tween().tween_property(self, "_rays_gain", 1.25, 1.2).set_delay(0.5)
	await wait(0.65)


## The plate falls at its own height, and the pan is somewhere else.
func _lock_too_soon() -> void:
	await _ring()
	await wait(0.35)
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.ALARM)
	%Dial.modulate = Color(1.5, 1.3, 1.2)
	glide(%Dial, "modulate", Color.WHITE, 0.6)
	await wait(0.45)
	_explorer.feel(Miner.Mood.SAD)
	await _give_up(0.9)


## Nothing in the teeth. Round and round it goes, and off they fly.
func _spin_it(side: float) -> void:
	_spin = side * 2.0
	create_tween().tween_property(self, "_spin", side * 13.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.34)
	for who: Miner in _riders.keys():
		_fling(who)
	_riders.clear()
	if _sand_down:
		_sand_down = false
		_throw(_sand, Vector2(816, 1290), 0.5, 60.0, 2.5)
	await wait(0.55)
	Fx.sparks(_front, Vector2(560, 1200), Vector2(10, 10), 16, 0.5, 0.7)
	# One more turn and it comes to rest aslant, never upright.
	var rest := (ceilf(_angle * side / PI) + 1.0) * PI + 0.45
	_spin = 0.000001
	create_tween().tween_property(self, "_angle", rest * side, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pin("catch").beckon()
	await wait(0.8)
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.SAD)
	await wait(0.9)


## Off the pan in a high arc, down on the floor, helmet first.
func _fling(who: Miner) -> void:
	var at := Vector2(286.0 if who == _miner else 356.0, 1318.0)
	who.feel(Miner.Mood.SHOUT)
	who.wear_helmet(false)
	ledge_y = 1318.0
	_toss_helmet(who.position + Vector2(0, -110), at.x + 90.0, 150.0, who)
	_throw(who, at, 0.72, 130.0, TAU if who == _miner else -TAU)
	cue([[0.74, func() -> void:
		who.rotation = 0.0
		who.jolt(2.2)
		knock(7.0)
		Fx.dust(_front, at, 10, 0.6)]])


## One mark is all the teeth allow. Two on one side are more than that.
func _overload() -> void:
	_target = -MARK * 1.4
	await wait(0.30)
	knock(6.0)
	Fx.sparks(_front, Vector2(562, 1168), Vector2(8, 8), 16, 0.1, 0.8)
	_throw(_pawl, Vector2(690, 1306), 0.45, 70.0, 5.0)
	_target = -0.62
	_stiff = 60.0
	await wait(0.24)
	for who: Miner in _riders.keys():
		_fling(who)
	_riders.clear()
	_target = 0.3
	await wait(1.1)
	pin("sand").beckon()
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.SAD)
	await wait(1.0)


## An empty pan opposite. The sack slides off into the chute.
func _spill_the_sand() -> void:
	_target = MARK * 1.7
	_stiff = 60.0
	await wait(0.42)
	_sand_down = false
	glide(_sand, "rotation", 0.5, 0.25)
	_throw(_sand, Vector2(800, 1244), 0.34, 14.0, 0.6)
	await wait(0.34)
	knock(5.0)
	Fx.dust(_front, Vector2(806, 1290), 12, 0.6)
	glide(_sand, "position", Vector2(822, 1296), 0.24)
	glide(_sand, "modulate", Color(0.10, 0.10, 0.14, 0.0), 0.24)
	_target = 0.0
	await wait(0.5)
	pin("left").beckon()
	pin("right").beckon()
	_explorer.feel(Miner.Mood.SAD)
	await _give_up(0.95)


## The hub was all that carried it. Beam, pans and passengers come down.
func _break_it(_open: Array) -> void:
	pin("axle").pull(420.0, 0.24)
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.ALARM)
		who.jolt(0.6)
	await wait(0.22)
	_gone = true
	knock(5.0)
	create_tween().tween_property(_scale, "position:y", 1262.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	glide(_scale, "rotation", -0.05, 0.26)
	create_tween().tween_property(_wheel, "position", Vector2(570, 1256), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	glide(_wheel, "position:x", 640.0, 0.9, 0.3, Tween.TRANS_SINE, Tween.EASE_OUT)
	await wait(0.27)
	knock(9.0)
	for x: float in [270.0, 500.0, 740.0]:
		Fx.dust(_front, Vector2(x, 1318), 10, 0.6)
	for who: Miner in _riders:
		who.jolt(2.0)
	await wait(0.7)
	_explorer.feel(Miner.Mood.SAD)
	await _give_up(0.95)
