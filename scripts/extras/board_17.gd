extends Extras
## Two Lamps: under the tank a short brass trough leads the cold drops onto a
## little wheel, and the wheel lets go of the amber over the chest.

const HINGE := Vector2(507.0, 958.0)
const SHUT := -1.45
const OPEN := -0.22
const WHEEL := Vector2(456.0, 1062.0)
const AMBER := Vector2(456.0, 1126.0)

var _trough: Sprite2D
var _wheel: Sprite2D
var _claw: Node2D
var _drip := Stream.new()


func _build() -> void:
	var back := _layer("Treasure")
	_claw = Node2D.new()
	_claw.position = AMBER
	back.add_child(_claw)
	relic = _amber(_claw, Vector2.ZERO, true, 0.7)
	_wheel = _pic(back, "wheel", WHEEL, 0.66)
	_trough = _pic(back, "trough", HINGE, 0.62, Vector2(12, 18))
	_trough.flip_h = true
	_trough.offset = Vector2(-120, -18)
	_trough.rotation = SHUT
	_drip.size = Vector2(13.0, 46.0)
	_drip.position = Vector2(446.0, 976.0)
	back.add_child(_drip)


func loads(pin_id: String) -> Array:
	return ["ExtraTreasure"] if pin_id == "chute" else []


func play(previous: Dictionary, next: Dictionary, _pin_id: String) -> void:
	_unpin("chute")
	board.create_tween().tween_property(_trough, "rotation", OPEN, 0.32).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await board.wait(0.42)
	if "water" not in previous.open:
		# The first drops are fire. The brass glows, bends and stays that way.
		board.create_tween().tween_property(_trough, "modulate", Color(1.7, 0.72, 0.36), 0.30)
		board.create_tween().tween_property(_trough, "rotation", OPEN - 0.62, 0.7).set_delay(0.25).set_trans(Tween.TRANS_SINE)
		Fx.sparks(board.get_node("%Front"), Vector2(450, 974), Vector2(20, 4), 10, 0.1, 0.5)
		relic.dim()
		await board.wait(0.95)
		board.create_tween().tween_property(_trough, "modulate", Color(0.5, 0.36, 0.30), 2.0)
		return
	if next.relic != "held":
		await board.wait(0.4)
		return
	_drip.pour(1.5, 0.14)
	board.create_tween().tween_property(_wheel, "rotation", -TAU * 1.6, 1.9).set_delay(0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await board.wait(0.85)
	board.create_tween().tween_property(_claw.get_child(0), "rotation", 0.7, 0.16)
	relic.reparent(board.get_node("%Chest").get_parent())
	_fall(relic, Vector2(462, 1216), 0.30, 9.0)
	await board.wait(0.32)
	_glad(Vector2(462, 1210))
	await board.wait(0.7)


func follow(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id in ["left", "right"] and previous.relic == "waiting" and next.status != "lost":
		# The landing closes the floor under the wheel.
		await board.wait(1.2)
		_sway(_wheel, 0.4)
		relic.dim()
