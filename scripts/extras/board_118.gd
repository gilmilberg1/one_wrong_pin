extends Extras
## Choose Your Crew: the amber lies in the ore cart on her side. He can have it too,
## with a rope: the key then swings across to the far wall, and only the catch over
## there stops it.

const PULLEY := Vector2(350.0, 452.0)
const KEY := Vector2(205.0, 392.0)
## Where the key swings to, and the lowest point of its way.
const FAR := Vector2(836.0, 936.0)
const DIP := Vector2(430.0, 1060.0)

var _rope: Cord
var _coil: Cord
var _swinging := false


func _build() -> void:
	var cart: Node2D = board.get_node("%Cart")
	relic = Relic.new(0.62)
	relic.scale = Vector2.ONE * 0.62 / cart.scale.x
	relic.position = Vector2(20, -138)
	cart.add_child(relic)
	cart.move_child(relic, cart.get_node("%Pads").get_index())
	if asleep:
		return
	var high := _layer("Heroes")
	_coil = _cord(high, PULLEY, PULLEY + Vector2(0, 46), false, 0.7)
	_rope = _cord(high, PULLEY, PULLEY, false, 0.7)
	_rope.hide()
	_pic(high, "res://art/shared/pulley.png", PULLEY, 0.42)


func _process(_delta: float) -> void:
	if board != null and _rope != null and _rope.visible:
		_rope.ends(PULLEY, (board.get_node("%Key") as Node2D).position if not board._has_key else PULLEY)


func loads(pin_id: String) -> Array:
	return ["Treasure/Key"] if pin_id == "rope" else []


func owns(previous: Dictionary, _next: Dictionary, pin_id: String) -> bool:
	return pin_id == "rope" or pin_id == "key" and "rope" in previous.open


func play(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "rope":
		await _tie_the_key()
	elif next.status == "lost":
		await _lose_the_key()
	else:
		await _reel_it_in()


func _tie_the_key() -> void:
	_unpin("rope", 200.0)
	var miner: Miner = board._miner
	miner.look_back(false)
	await board.wait(0.15)
	board.glide(_coil, "modulate:a", 0.0, 0.2)
	_rope.show()
	_rope.modulate.a = 0.0
	board.glide(_rope, "modulate:a", 1.0, 0.2)
	await board.wait(0.25)
	_sway(board.get_node("%Key"), 0.25, 1.0)
	Fx.sparks(board.get_node("%Front"), KEY, Vector2(8, 6), 8, 0.05, 0.4)
	miner.feel(Miner.Mood.RELIEF)
	await board.wait(0.6)
	miner.feel(Miner.Mood.CALM)


## Along the arc between the two walls, 0 at the beam of light and 1 at the far end.
func _arc_at(t: float) -> Vector2:
	return KEY.lerp(DIP, t).lerp(DIP.lerp(FAR, t), t)


func _swing_over() -> void:
	board.pin("key").pull(480.0, 0.26)
	board._startle()
	var key: Node2D = board.get_node("%Key")
	board.glide(key, "scale", Vector2.ONE * 0.5, 0.3, 0.2)
	board.create_tween().tween_method(func(t: float) -> void: key.position = _arc_at(t); key.rotation = -0.9 * t, 0.0, 1.0, 0.85).set_delay(0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await board.wait(1.0)
	Fx.sparks(board.get_node("%Front"), FAR, Vector2(6, 10), 16, 0.06, 0.7)
	board.knock(4.0)


func _reel_it_in() -> void:
	await _swing_over()
	var key: Node2D = board.get_node("%Key")
	var miner: Miner = board._miner
	_sway(board.get_node("%Hook"), 0.14, 0.8)
	miner.feel(Miner.Mood.RELIEF)
	# The end of the rope has the amber on it as well now.
	relic.reparent(board.get_node("%Front"))
	_toss(relic, FAR + Vector2(-26, 16), 0.36, 60.0, TAU)
	await board.wait(0.40)
	relic.rotation = 0.0
	_glad(relic.position)
	await board.wait(0.25)
	board.create_tween().tween_method(func(t: float) -> void:
		key.position = _arc_at(t).lerp(miner.position + Vector2(16, -92), pow(1.0 - t, 2.0))
		key.rotation = -0.9 * t
		relic.position = key.position + Vector2(-26, 20), 1.0, 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await board.wait(1.02)
	_rope.hide()
	board._take_key()
	await _take(relic, miner, 0.12)
	await board._use_the_key()


func _lose_the_key() -> void:
	await _swing_over()
	var key: Node2D = board.get_node("%Key")
	_rope.hide()
	board.get_node("%KeyGlow").hide()
	_toss(key, Vector2(470, 1312), 0.75, 30.0, -8.0)
	board._startle()
	board._startle(0.05, board._explorer)
	await board.wait(0.75)
	board.knock(3.0)
	Fx.sparks(board.get_node("%Front"), Vector2(470, 1320), Vector2(8, 4), 12, 0.05, 0.6)
	await board.wait(0.4)
	board.pin("catch").beckon()
	await board._all_sad()


func follow(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "key" and next.status != "lost":
		relic.dim()
	elif pin_id == "rocks" and next.relic == "held":
		await board.wait(0.6)
		var explorer: Miner = board._explorer
		relic.reparent(board.get_node("%Front"))
		_toss(relic, explorer.position + Vector2(24, -74), 0.52, 150.0, TAU)
		await board.wait(0.52)
		explorer.hop(1, 20.0)
		relic.rotation = 0.0
		relic.reparent(explorer)
		_glad(explorer.position + Vector2(24, -74))
