extends Extras
## Three Teeth: a crystal stands loose on the trolley. When it runs against its stop
## the crystal goes on by itself, unless a pouch hangs from the lowered guard. The
## pouch costs a tooth like everything else once the fuse burns.

const HINGE := Vector2(566.0, 926.0)
const HANG := Vector2(414.0, 1060.0)

var _bag: Sprite2D
var _cords: Array[Cord] = []
## Where the pouch is, 0 at the hinge and 1 out under the guard.
var _out := 0.0


func _build() -> void:
	var back := _layer("Heroes")
	for i in 2:
		_cords.append(_cord(back, HINGE, HINGE, false, 0.7))
	_bag = _pic(back, "bag", HINGE, 0.66, Vector2(44, 12))
	relic = Relic.new(0.62)
	relic.position = Vector2(686, 1250)
	var trolley: Node2D = board.get_node("Treasure")
	trolley.add_child(relic)
	trolley.move_child(relic, 0)
	_place()


func _place() -> void:
	var top := HINGE.lerp(Vector2(HANG.x, HINGE.y - 8.0), _out)
	_bag.position = HINGE.lerp(HANG, _out)
	_bag.scale = Vector2(lerpf(0.44, 0.66, _out), lerpf(0.26, 0.66, _out))
	for i in 2:
		var side := (i * 2 - 1) * 33.0 * _bag.scale.x
		_cords[i].ends(top + Vector2(side * 0.7, -4), _bag.position + Vector2(side, 0))


func _process(_delta: float) -> void:
	if board != null:
		_place()


func loads(pin_id: String) -> Array:
	return ["ExtraHeroes"] if pin_id == "pouch" else []


func play(previous: Dictionary, next: Dictionary, _pin_id: String) -> void:
	_unpin("pouch", 220.0)
	if "fuse" in previous.open:
		board._take_a_tooth(3 - int(previous.teeth))
		if next.status == "lost":
			await board._blow_up()
			return
	if "pouch" in next.marks:
		board.create_tween().tween_property(self, "_out", 1.0, 0.55).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await board.wait(0.75)
		_sway(_bag, 0.12)
		_glad(HANG)
		await board.wait(0.5)
		return
	# Nothing to hang from, or too late. It drops flat against the wall.
	board.create_tween().tween_property(self, "_out", 0.12, 0.3).set_delay(0.12)
	relic.dim()
	await board.wait(0.6)


func follow(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "fuse" and "pouch" not in next.marks:
		relic.dim()
	if pin_id != "trolley" or next.status == "lost":
		return
	await board.wait(1.06)
	var front: Node2D = board.get_node("%Front")
	relic.reparent(front)
	if next.relic == "held":
		_toss(relic, HANG + Vector2(0, -8), 0.34, 52.0, -1.4)
		await board.wait(0.34)
		relic.reparent(_bag)
		relic.show_behind_parent = true
		relic.rotation = 0.0
		_glad(HANG)
		_sway(_bag, -0.22)
		return
	_toss(relic, Vector2(352, 1312), 0.52, 40.0, -5.0)
	await board.wait(0.52)
	Fx.dust(front, Vector2(352, 1320), 5, 0.3)
