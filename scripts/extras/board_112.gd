extends Extras
## Equal Weight: over the pointer a lump of amber waits in a small chute. There is a
## dish on the tip of the pointer, and it stands under the chute only while the
## pans balance.

const PERCH := Vector2(470.0, 872.0)
const HINGE := Vector2(556.0, 902.0)
## The dish on the pointer, measured from the hub.
const DISH := Vector2(0.0, -150.0)

var _chute: Sprite2D


func _build() -> void:
	var back := _layer("Machine/Wheel")
	back.position = Vector2.ZERO
	_chute = _pic(back, "tray", HINGE, 0.86, Vector2(10, 14))
	_chute.flip_h = true
	_chute.offset = Vector2(-112, -14)
	_chute.rotation = 0.16
	_amber(back, PERCH + Vector2(28, 4), false, 0.66)
	_pic(board.get_node("%Scale"), "claw", DISH, 0.80, Vector2(28, 14))


func loads(pin_id: String) -> Array:
	return ["Machine/ExtraMachineWheel"] if pin_id == "scoop" else []


func play(_previous: Dictionary, next: Dictionary, _pin_id: String) -> void:
	_unpin("scoop", 240.0)
	board.create_tween().tween_property(_chute, "rotation", -0.80, 0.34).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	board.glide(relic, "position", Vector2(504, 936), 0.26, 0.20, Tween.TRANS_QUAD, Tween.EASE_IN)
	await board.wait(0.46)
	var scale: Node2D = board.get_node("%Scale")
	if next.status == "lost":
		# The slightest push is enough while nothing holds the wheel.
		_toss(relic, Vector2(640, 1306), 0.55, 10.0, 3.0)
		relic.dim()
		await board._spin_it(1.0)
		return
	if next.relic == "held":
		_toss(relic, board.to_local(scale.to_global(DISH + Vector2(0, -6))), 0.20, 0.0)
		await board.wait(0.20)
		relic.reparent(scale)
		relic.position = DISH + Vector2(0, -6)
		relic.rotation = 0.0
		_glad(board.HUB + DISH)
		board._speed += 0.35
		await board.wait(0.8)
		return
	# The pointer leans the other way. Past it, and down among the stones.
	var side := 1.0 if scale.rotation < 0.0 else -1.0
	_toss(relic, Vector2(500.0 + side * 40.0, 1060.0), 0.28, 0.0, side * 2.0)
	await board.wait(0.28)
	relic.reparent(board.get_node("%Front"))
	_toss(relic, Vector2(500.0 + side * 150.0, 1306.0), 0.42, 12.0, side * 3.0)
	relic.dim()
	await board.wait(0.42)
	Fx.dust(board.get_node("%Front"), Vector2(500.0 + side * 150.0, 1316.0), 5, 0.3)
	await board.wait(0.4)
