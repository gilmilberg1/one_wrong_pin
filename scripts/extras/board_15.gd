extends Extras
## Let Sleeping Giants Lie: a lump of amber lies at his feet. The boulders kick it
## over the edge, and only a net stretched beneath the gutter stops it.

const REST := Vector2(604.0, 1128.0)
const NET := Vector2(598.0, 1386.0)

var _net: Sprite2D
var _cords: Array[Cord] = []


func _build() -> void:
	var low := _layer("Steam")
	for i in 2:
		_cords.append(_cord(low, Vector2(532.0 + i * 134.0, 1372.0 - i * 20.0), NET, false, 0.7))
	_net = _pic(low, "net", NET, 0.92, Vector2(66, 12))
	_net.scale = Vector2(0.30, 0.55)
	_net.position.x = 648.0
	_amber(low, REST, false, 0.66)
	low.move_child(relic, 0)


func _process(_delta: float) -> void:
	if board == null:
		return
	for i in 2:
		_cords[i].ends(Vector2(532.0 + i * 134.0, 1372.0 - i * 20.0), _net.position + Vector2((i * 2 - 1) * 56.0 * _net.scale.x, 0.0))


func loads(pin_id: String) -> Array:
	return ["ExtraSteam"] if pin_id == "net" else []


func play(previous: Dictionary, _next: Dictionary, _pin_id: String) -> void:
	_unpin("net")
	board.create_tween().tween_property(_net, "position:x", NET.x, 0.34).set_delay(0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	board.create_tween().tween_property(_net, "scale", Vector2.ONE * 0.92, 0.40).set_delay(0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await board.wait(0.8)
	if "rocks" in previous.open:
		_sway(_net, 0.06)
		await board.wait(0.3)


func follow(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "bridge":
		await board.wait(0.3)
		_toss(relic, Vector2(520, 1520), 0.62, 8.0, 3.0)
		relic.dim()
		await board.wait(0.6)
		relic.hide()
		return
	if pin_id != "rocks":
		return
	# The third boulder lands beside it.
	await board.wait(1.24)
	_toss(relic, Vector2(622, 1240), 0.34, 60.0, 3.4)
	await board.wait(0.34)
	if next.relic == "held":
		_toss(relic, NET + Vector2(0, 26), 0.26, 0.0, TAU - 3.4)
		await board.wait(0.26)
		_glad(NET + Vector2(0, 20))
		board.create_tween().tween_property(_net, "scale:y", 1.16, 0.08)
		board.create_tween().tween_property(_net, "scale:y", 0.92, 0.7).set_delay(0.08).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		board.create_tween().tween_property(relic, "position:y", NET.y + 38.0, 0.08)
		board.create_tween().tween_property(relic, "position:y", NET.y + 26.0, 0.7).set_delay(0.08).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		return
	_toss(relic, Vector2(588, 1500), 0.42, 0.0, 2.0)
	relic.dim(0.4)
	await board.wait(0.42)
	Fx.spray(board.get_node("%Front"), Vector2(588, 1490), Vector2(10, 3), 12, 0.6)
	relic.hide()
