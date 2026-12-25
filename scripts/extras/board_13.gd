extends Extras
## Crocodile Cistern: hot lava frees a nugget from the lip of the furnace. A pan
## swung under it between the fire and the water catches it.

const LIP := Vector2(388.0, 932.0)
const HINGE := Vector2(604.0, 1010.0)
const AWAY := 1.22
## The bowl from the hinge, in board units, when the pan is out.
const BOWL := Vector2(-104.0, 2.0)

var _pan: Sprite2D
var _claw: Node2D


func _build() -> void:
	var back := _layer("Flow")
	_claw = Node2D.new()
	_claw.position = LIP
	back.add_child(_claw)
	relic = _amber(_claw, Vector2.ZERO, true, 0.72)
	_pan = _pic(_layer("Steam"), "pan", HINGE, 0.91, Vector2(162, 14))
	_pan.rotation = AWAY


func loads(pin_id: String) -> Array:
	return ["ExtraSteam"] if pin_id == "pan" else []


func play(previous: Dictionary, next: Dictionary, _pin_id: String) -> void:
	_unpin("pan")
	_swing(0.0, 0.42, 0.10)
	await board.wait(0.56)
	if next.relic != "held":
		if "lava" not in previous.open:
			# It hangs in the way of the fire, and stays there.
			relic.dim()
			await board.wait(0.3)
			return
		# Nothing comes any more.
		_sway(_pan, 0.05)
		await board.wait(0.5)
		_swing(AWAY, 0.6)
		await board.wait(0.6)
		return
	_loosen()
	await board.wait(0.16)
	relic.reparent(_pan.get_parent())
	_toss(relic, HINGE + BOWL + Vector2(0, -6), 0.30, 4.0)
	await board.wait(0.30)
	_glad(HINGE + BOWL)
	_sway(_pan, -0.07, 0.8)
	relic.reparent(_pan)
	_pan.move_child(relic, 0)
	relic.position.y -= 17.0
	relic.show_behind_parent = true
	(board.get_node("%Miner") as Miner).feel(Miner.Mood.RELIEF)
	await board.wait(0.85)
	# Out of the way of the water.
	_swing(0.62, 0.5)
	await board.wait(0.3)


func follow(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "lava":
		await board.wait(0.42)
		if "pan" in previous.open:
			# Too early: the brass glows and sags under the fire.
			board.create_tween().tween_property(_pan, "modulate", Color(1.9, 0.72, 0.34), 0.35)
			board.create_tween().tween_property(_pan, "rotation", -0.62, 0.8).set_trans(Tween.TRANS_SINE)
			relic.dim()
			await board.wait(1.2)
			board.create_tween().tween_property(_pan, "modulate", Color(0.42, 0.30, 0.26), 2.0)
			return
		await board.wait(1.3)
		_loosen()
	elif pin_id == "water" and "pan" not in previous.open and next.status != "lost":
		# The water takes it along, and the stone closes over it.
		await board.wait(0.35)
		relic.reparent(_claw.get_parent())
		_toss(relic, Vector2(430, 1172), 0.42, 2.0, 2.4)
		relic.dim(0.8)
		await board.wait(0.42)
		relic.get_parent().move_child(relic, 0)
	elif next.status == "lost" and pin_id == "water" and relic.warmth > 0.5 and next.relic == "missed":
		relic.dim()


func _loosen() -> void:
	_sway(relic, 0.5, 1.4)


func _swing(to: float, seconds: float, delay := 0.0) -> void:
	board.create_tween().tween_property(_pan, "rotation", to, seconds).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
