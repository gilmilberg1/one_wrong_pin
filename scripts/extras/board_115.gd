extends Extras
## The Bell and the Beast: a basket on the padded cart, tied to the bars, takes the
## amber that the rock knocks off the wall. The shunt sends the only cart down the
## other track instead, where one bang shuts the pen and rings for the giant.

const CLAW := Vector2(566.0, 782.0)
## The basket on the cart, in the cart's own measure.
const ON_CART := Vector2(-92.0, -76.0)
const TIP := Vector2(806.0, 1010.0)
const POST := Vector2(447.0, 1000.0)
const SPUR := 384.0
const BELL := Vector2(334.0, 440.0)

var _basket: Sprite2D
var _lead: Cord
var _guy: Cord
var _rail: Sprite2D
var _second: Relic
var _gem: Sprite2D
var _in_cart := false


func _build() -> void:
	var wall := _layer("Bridge")
	_pic(wall, "sign_bell", Vector2(472, 1058), 0.60)
	_rail = _pic(wall, "res://art/level_113/rails.png", Vector2(530, 1156), 0.0)
	_rail.scale = Vector2(0.92, 0.55)
	_rail.modulate = Color(1.0, 0.86, 0.55, 0.0)
	_amber(_layer("Rock"), CLAW, true, 0.68)
	var cart: Node2D = board.get_node("%Cart")
	_basket = _pic(cart, "basket", ON_CART + Vector2(22, 20), 0.86, Vector2(48, 22))
	_basket.scale = Vector2(0.50, 0.34)
	cart.move_child(_basket, 0)
	var ropes := _layer("Heroes")
	_lead = _cord(ropes, TIP, TIP, false, 0.55)
	_guy = _cord(ropes, POST, POST, false, 0.6)
	_guy.hide()
	_second = Relic.new(0.62)
	_second.position = BELL
	_second.warmth = 0.0
	_second.modulate.a = 0.0
	ropes.add_child(_second)
	_gem = _pic(ropes, "res://art/expedition/diamond.png", BELL, 0.62, Vector2.INF, 1.0)
	_gem.modulate.a = 0.0


func _process(_delta: float) -> void:
	if board == null:
		return
	var cart: Node2D = board.get_node("%Cart")
	var at := board.to_local(cart.to_global(_basket.position))
	_lead.ends(TIP, at)
	_lead.visible = not board.pin("basket").pulled and board.pin("basket").active
	_guy.ends(POST, at + Vector2(-28, 0))


func loads(pin_id: String) -> Array:
	return ["%Cart"] if pin_id in ["basket", "shunt"] else []


func owns(previous: Dictionary, _next: Dictionary, pin_id: String) -> bool:
	return pin_id in ["basket", "shunt"] or pin_id == "cart" and "shunt" in previous.open or pin_id == "rocks" and "bell_struck" in previous.marks


func play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"basket":
			await _hang_the_basket("basket" in next.marks)
		"shunt":
			await _set_the_points()
		"rocks":
			await _drop_the_rock()
		"cart" when next.reason == "beast_broke_the_trap":
			await _bump_the_beast()
		"cart" when next.status == "lost":
			await _bang_on_the_bars()
		"cart":
			await _wedge_the_pen()


func _hang_the_basket(ready: bool) -> void:
	_unpin("basket", 220.0)
	var cart: Node2D = board.get_node("%Cart")
	board.create_tween().tween_property(_basket, "scale", Vector2.ONE * 0.86, 0.40).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	board.create_tween().tween_property(_basket, "position", ON_CART, 0.40).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await board.wait(0.55)
	if ready:
		_guy.show()
		_guy.modulate.a = 0.0
		board.glide(_guy, "modulate:a", 1.0, 0.15)
		_sway(_basket, 0.10)
		_glad(board.to_local(cart.to_global(ON_CART)))
		await board.wait(0.6)
		return
	# One rope short. It tips over the side.
	board.create_tween().tween_property(_basket, "rotation", -1.9, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toss(_basket, ON_CART + Vector2(-26, 62), 0.34, 6.0)
	relic.dim()
	await board.wait(0.36)
	Fx.dust(board.get_node("%Front"), board.to_local(cart.to_global(ON_CART + Vector2(-26, 70))), 5, 0.3)
	await board.wait(0.4)


func _set_the_points() -> void:
	_unpin("shunt", 260.0)
	board._startle()
	_rail.position.x += 120.0
	board.glide(_rail, "position:x", _rail.position.x - 120.0, 0.42, 0.14, Tween.TRANS_BACK, Tween.EASE_OUT)
	board.glide(_rail, "modulate:a", 1.0, 0.2, 0.14)
	relic.dim()
	await board.wait(0.56)
	board.knock(4.0)
	Fx.sparks(board.get_node("%Front"), Vector2(470, 1150), Vector2(10, 3), 10, 0.05, 0.5)
	await board.wait(0.5)
	board.get_node("%Miner").feel(Miner.Mood.CALM)


## All the way down the brass rail. Returns when it gets there.
func _send_the_cart(to: float, seconds := 0.95) -> void:
	board.pin("cart").pull(300.0, 0.24)
	board._startle()
	var cart: Node2D = board.get_node("%Cart")
	var from := cart.position.x
	board.create_tween().tween_method(func(t: float) -> void:
		cart.position.x = lerpf(from, to, t)
		for wheel: Sprite2D in board._wheels:
			wheel.rotation = (cart.position.x - from) / 15.0, 0.0, 1.0, seconds).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	board.cue([[0.35, func() -> void: board._giant.lunge = Vector2(10, 8); board._giant.feel(Giant.Mood.STARTLED)]])
	await board.wait(seconds + 0.12)


func _wedge_the_pen() -> void:
	await _send_the_cart(SPUR)
	var cart: Node2D = board.get_node("%Cart")
	var front: Node2D = board.get_node("%Front")
	board.knock(10.0)
	Fx.sparks(front, Vector2(330, 1120), Vector2(10, 20), 20, 0.06, 0.8)
	Fx.dust(front, Vector2(360, 1148), 10, 0.5)
	board.create_tween().tween_property(cart, "rotation", 0.05, 0.06)
	board.create_tween().tween_property(cart, "rotation", 0.0, 0.2).set_delay(0.06)
	board.create_tween().tween_property(board._door, "position:y", board._door.position.y + board.DOOR_FALL, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# The blow runs up the rope. This is not the dinner bell.
	board._ringing = 1.7
	board.create_tween().tween_property(board, "_ringing", 0.0, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	board._giant.feel(Giant.Mood.STARTLED)
	board._giant.jolt(1.0)
	for i in 4:
		board.cue([[0.08 + i * 0.27, func() -> void: board.knock(4.0); Fx.sparks(front, Vector2(334, 470), Vector2(44, 6), 9 - i, 0.05, 0.5)]])
	board.cue([[0.45, board._hide_the_giant]])
	await board.wait(0.28)
	board._rattle()
	_shake_out(_second, Vector2(-20, -84), 0.30)
	_shake_out(_gem, Vector2(24, -88), 0.55)
	await board._locked_in()
	relic = _second
	await board.wait(0.3)
	board.get_node("%Miner").feel(Miner.Mood.CALM)


## Something has sat in the old bell for a very long time.
func _shake_out(what: Node2D, place: Vector2, delay: float) -> void:
	await board.wait(delay)
	what.position = BELL + Vector2(place.x, 30)
	what.modulate.a = 1.0
	if what is Relic:
		what.warmth = 1.0
	var cart: Node2D = board.get_node("%Cart")
	var to := board.to_local(cart.to_global(place))
	_toss(what, to, 0.55, 14.0, TAU)
	await board.wait(0.55)
	_glad(to)
	what.rotation = 0.0


func _bump_the_beast() -> void:
	await _send_the_cart(486.0, 0.8)
	var cart: Node2D = board.get_node("%Cart")
	board.knock(6.0)
	board._croc.mood = Crocodile.Mood.STARTLED
	board._croc.head_move = Vector2(0, -18)
	board._croc.jaw = 0.7
	await board.wait(0.25)
	board._turn_to(1.0)
	await board.wait(0.2)
	board._croc.jaw = -0.4
	board.glide(board._beast, "position:x", board._beast.position.x + 34.0, 0.14, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	await board.wait(0.16)
	board._croc.jaw = 1.0
	board.knock(9.0)
	Fx.dust(board.get_node("%Front"), Vector2(470, 1120), 12, 0.6)
	_toss(cart, Vector2(560, 1150), 0.42, 46.0, 0.0)
	board.create_tween().tween_property(cart, "rotation", 0.30, 0.42)
	# The empty trap falls shut by itself, crooked and too late.
	board.create_tween().tween_property(board._door, "position:y", board._door.position.y + 96.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	board.create_tween().tween_property(board._door, "rotation", 0.10, 0.3)
	await board.wait(0.45)
	board.knock(5.0)
	board._croc.mood = Crocodile.Mood.SMUG
	board._turn_to(-1.0)
	board.get_node("%Miner").feel(Miner.Mood.SHOUT)
	await board.wait(0.6)
	board.pin("bait").beckon()
	await board._give_up(1.0)


func _bang_on_the_bars() -> void:
	await _send_the_cart(500.0, 0.8)
	var cart: Node2D = board.get_node("%Cart")
	board.knock(8.0)
	board._rattle()
	Fx.sparks(board.get_node("%Front"), Vector2(446, 1110), Vector2(6, 20), 20, 0.06, 0.8)
	_toss(cart, Vector2(536, 1150), 0.26, 10.0)
	board._snap_at_the_bars()
	await board.wait(0.5)
	board._giant.feel(Giant.Mood.SMUG)
	board._giant.lunge = Vector2.ZERO
	board.get_node("%Miner").feel(Miner.Mood.SHOUT)
	await board.wait(0.7)
	await board._give_up(1.0)


## Nobody stands under it any more, and no cart either.
func _drop_the_rock() -> void:
	var rock: Sprite2D = board.get_node("%Rock")
	var front: Node2D = board.get_node("%Front")
	board.pin("rocks").pull(460.0, 0.26)
	board._startle()
	await board.wait(0.14)
	_toss(rock, Vector2(626, 1106), 0.46, 0.0, 0.6)
	await board.wait(0.46)
	board.knock(8.0)
	Fx.dust(front, Vector2(626, 1148), 12, 0.7)
	_toss(rock, Vector2(498, 1112), 0.42, 40.0, -4.0)
	await board.wait(0.42)
	board.knock(9.0)
	board.pin("bridge").pull(200.0, 0.2)
	board._break_the_planks(26.0)
	_toss(rock, Vector2(498, 1276), 0.36, 0.0, -1.5)
	await board.wait(0.38)
	Fx.dust(front, Vector2(498, 1322), 10, 0.5)
	board.get_node("%Miner").feel(Miner.Mood.SHOUT)
	await board.wait(0.6)
	await board._give_up(1.0)


func follow(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	var miner: Miner = board.get_node("%Miner")
	if pin_id == "rocks" and relic.position == CLAW and next.relic != "waiting" and "shunt" not in next.open:
		await board.wait(0.36)
		if next.relic == "held" and previous.relic == "waiting":
			var cart: Node2D = board.get_node("%Cart")
			_toss(relic, board.to_local(cart.to_global(ON_CART + Vector2(0, -8))), 0.42, 18.0, TAU)
			await board.wait(0.42)
			_glad(relic.position)
			relic.reparent(cart)
			cart.move_child(relic, 0)
			relic.rotation = 0.0
			_sway(_basket, -0.12)
			_in_cart = true
			return
		_toss(relic, Vector2(548, 1142), 0.46, 18.0, 5.0)
		relic.dim()
	elif pin_id == "gate" and next.status == "won" and next.relic == "held":
		var struck: bool = "bell_struck" in next.marks
		await _until(func() -> bool: return miner.position.x > (352.0 if struck else 520.0), 9.0)
		if struck:
			_gem.reparent(board.get_node("%Front"))
			_toss(_gem, Vector2(board.treasure_x + 60.0, 1040), 0.9, 90.0)
		await _take(relic, miner)
