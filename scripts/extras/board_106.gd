extends Extras
## The Last Wagon: a leather bag for the cart. The same catch that will stop the
## cart lifts a hook on it. On the hook the bag takes the amber that the cart
## knocks off the wall as it rolls by.

const HANG := Vector2(190.0, 712.0)
const AMBER := Vector2(456.0, 902.0)
const ON_CART := Vector2(-90.0, -88.0)

var _bag: Sprite2D
var _hook: Sprite2D
var _loop: Cord


func _build() -> void:
	var wall := _layer("Track")
	_loop = _cord(wall, Vector2(196, 692), HANG + Vector2(0, 4), false, 0.8)
	_bag = _pic(_layer("Treasure"), "bag", HANG, 0.62, Vector2(44, 12))
	_bag.scale.y = 0.34
	_amber(wall, AMBER)
	_hook = _pic(board.get_node("%Cart"), "hook", Vector2(-60, -58), 0.7, Vector2(8, 48))
	_hook.rotation = 2.5
	board.get_node("%Cart").move_child(_hook, 0)


func loads(pin_id: String) -> Array:
	return ["ExtraTreasure"] if pin_id == "bag" else []


func play(previous: Dictionary, _next: Dictionary, _pin_id: String) -> void:
	_unpin("bag")
	var cart: Node2D = board.get_node("%Cart")
	board.glide(_loop, "modulate:a", 0.0, 0.12, 0.10)
	await board.wait(0.14)
	if "ore" in previous.open:
		# The cart has gone. It lands on the empty rail.
		_fall(_bag, Vector2(214, 892), 0.36)
		await board.wait(0.40)
		Fx.dust(board.get_node("%Front"), Vector2(214, 900), 5, 0.35)
		await board.wait(0.5)
		return
	_fall(_bag, cart.position + ON_CART, 0.22, 2.0)
	await board.wait(0.24)
	if "brake" in previous.open:
		_bag.reparent(cart)
		_bag.position = ON_CART
		board.create_tween().tween_property(_bag, "scale:y", 0.62, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_sway(_bag, 0.12)
		_glad(cart.position + ON_CART)
		await board.wait(0.7)
		return
	# Nothing holds it. It slips off and stays on the stones.
	_sway(_bag, -0.3, 0.3)
	await board.wait(0.16)
	_toss(_bag, Vector2(168, 898), 0.34, 8.0, -1.2)
	await board.wait(0.34)
	Fx.dust(board.get_node("%Front"), Vector2(168, 902), 6, 0.4)
	relic.dim()
	await board.wait(0.6)


func follow(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	var cart: Node2D = board.get_node("%Cart")
	if pin_id == "brake" and "bag" not in previous.open:
		await board.wait(0.7)
		board.create_tween().tween_property(_hook, "rotation", 0.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if pin_id != "ore":
		return
	await _until(func() -> bool: return cart.position.x > 428.0 or cart.get_parent().name == "Beam")
	if "bag" in next.marks:
		relic.reparent(_bag.get_parent())
		_bag.get_parent().move_child(relic, _bag.get_index())
		board.glide(relic, "position", ON_CART + Vector2(2, -26), 0.10)
		await board.wait(0.10)
		board.glide(relic, "position", ON_CART + Vector2(0, 16), 0.14)
		_sway(_bag, 0.2)
	else:
		_sway(relic, 0.5)
		relic.dim()
