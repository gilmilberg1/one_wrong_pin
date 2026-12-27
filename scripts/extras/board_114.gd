extends Extras
## The Moving Target: a lump of amber floats in the only water there is. A net under
## the tub takes it out of the pour. The weir sends the same water somewhere else:
## along a timber gutter onto a wheel, which brings a side bridge up from the lake.

const TANK := Vector2(214.0, 366.0)
const SPOUT := Vector2(329.0, 560.0)
const HINGE := Vector2(268.0, 634.0)
const GUTTER := 0.30
const WHEEL := Vector2(476.0, 902.0)
const FOLDED := Vector2(266.0, 782.0)
## The middle of the net below the tub, on the load, and at the mouth of the gutter.
const UNDER_TUB := Vector2(0.0, 302.0)
const AT_MOUTH := Vector2(462.0, 762.0)
const BRIDGE := Vector2(446.0, 1346.0)

var _gutter: Sprite2D
var _wheel: Sprite2D
var _span: Sprite2D
var _net: Node2D
var _web: Sprite2D
var _cords: Array[Cord] = []
var _up := 0.0
var _hung := false
var _afloat := true
var _run := Stream.new()
var _spill := Stream.new()


func _build() -> void:
	var back := _layer("Track")
	_wheel = _pic(back, "wheel", WHEEL, 0.86)
	_gutter = _pic(back, "gutter", HINGE, 0.96, Vector2(12, 14))
	_gutter.rotation = 1.52
	_run.size = Vector2(28.0, 172.0)
	_run.position = Vector2(462.0, 700.0)
	back.add_child(_run)
	_spill.size = Vector2(26.0, 392.0)
	_spill.position = Vector2(444.0, 936.0)
	back.add_child(_spill)
	_net = Node2D.new()
	_net.position = FOLDED
	back.add_child(_net)
	for i in 2:
		_cords.append(_cord(_net, Vector2.ZERO, Vector2.ZERO, false, 0.6))
	_web = _pic(_net, "net", Vector2.ZERO, 0.86, Vector2(66, 12))
	_open_net(0.0)
	relic = Relic.new(0.66)
	relic.position = TANK
	_layer("Pipes/Tap").add_child(relic)
	_span = _pic(_layer("Steam"), "bridge", BRIDGE + Vector2(0, 150), 0.98, Vector2(4, 9))
	_span.modulate = Color(0.3, 0.45, 0.6, 0.0)


func _process(_delta: float) -> void:
	if board != null and _afloat:
		relic.position.y = TANK.y + 3.0 * sin(board._clock * 1.7)
		relic.rotation = 0.08 * sin(board._clock * 1.1)


func loads(pin_id: String) -> Array:
	return ["ExtraTrack"] if pin_id in ["sieve", "weir"] else []


func owns(previous: Dictionary, next: Dictionary, pin_id: String) -> bool:
	return pin_id in ["sieve", "weir"] or "weir" in previous.open and pin_id in ["water", "gate"] and next.reason != "locked_bucket"


func play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"sieve":
			await _hang_the_net(next)
		"weir":
			await _tip_the_outlet()
		"water":
			await _float_the_bridge(next)
		"gate" when next.status == "won":
			await _cross_beside()
		"gate":
			await _find_no_bridge()


## 0 is a bundle at the wall, 1 is spread out below its two cords.
func _open_net(t: float) -> void:
	_up = t
	_web.scale = Vector2(lerpf(0.22, 0.86, t), lerpf(0.5, 0.86, t))
	for i in 2:
		var side := (i * 2 - 1) * 56.0 * _web.scale.x
		_cords[i].ends(Vector2(side * 1.02, -lerpf(16.0, 62.0 if "weir" in board.state.open else 232.0, t)), Vector2(side, 0))


func _hang_the_net(next: Dictionary) -> void:
	_unpin("sieve", 260.0)
	await board.wait(0.14)
	if "sieve" not in next.marks:
		# There is nothing to hang it on yet, or nothing left to catch.
		_toss(_net, Vector2(300, 1306), 0.5, 10.0, -1.3)
		relic.dim()
		await board.wait(0.5)
		Fx.dust(board.get_node("%Front"), Vector2(300, 1318), 6, 0.35)
		await board.wait(0.4)
		return
	if "weir" not in next.open:
		var load_: Node2D = board.get_node("%Load")
		_net.reparent(load_)
		load_.move_child(_net, 0)
		board.glide(_net, "position", UNDER_TUB, 0.4)
	else:
		board.glide(_net, "position", AT_MOUTH, 0.4)
	board.create_tween().tween_method(_open_net, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hung = true
	await board.wait(0.6)
	_sway(_net, 0.05)
	_glad(_net.global_position - board.global_position)
	await board.wait(0.4)


## The selector turns. The trolley rolls away and the gutter swings up under the tap.
func _tip_the_outlet() -> void:
	_unpin("weir", 220.0)
	board._startle()
	board._slack = true
	board.glide(board.get_node("%Haul"), "modulate:a", 0.0, 0.2)
	board.glide(board._tie, "modulate:a", 0.0, 0.2)
	board.glide(board.get_node("%Hanger"), "position:x", 476.0, 0.75, 0.10, Tween.TRANS_CUBIC)
	await board.wait(0.80)
	board.knock(3.0)
	Fx.sparks(board.get_node("%Front"), Vector2(766, 640), Vector2(8, 6), 9, 0.05, 0.5)
	board.create_tween().tween_property(_gutter, "rotation", GUTTER, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await board.wait(0.6)
	board.get_node("%Miner").feel(Miner.Mood.CALM)
	await board.wait(0.2)


func _float_the_bridge(next: Dictionary) -> void:
	board.pin("water").pull(460.0, 0.26)
	board._startle()
	board.create_tween().tween_property(board.get_node("%Water").material, "shader_parameter/level", 0.0, 1.5).set_delay(0.12)
	board.cue([[0.24, _run.pour.bind(1.6, 0.14)], [0.44, _spill.pour.bind(1.7, 0.20)]])
	for i in 6:
		board.cue([[0.62 + i * 0.26, func() -> void: Fx.spray(board.get_node("%Front"), Vector2(444, 1322), Vector2(26, 3), 9, 0.3)]])
	board.create_tween().tween_property(_wheel, "rotation", -TAU * 2.0, 2.5).set_delay(0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_leave_the_tank(next)
	await board.wait(0.9)
	board._splash(Vector2(620, 1452), 0.8)
	board.glide(_span, "modulate", Color.WHITE, 0.6)
	board.create_tween().tween_property(_span, "position:y", BRIDGE.y, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await board.wait(1.0)
	board.knock(4.0)
	board.get_node("%Miner").feel(Miner.Mood.RELIEF)
	await board.wait(0.7)
	board.get_node("%Miner").feel(Miner.Mood.CALM)


## The amber goes where the water goes.
func _leave_the_tank(next: Dictionary) -> void:
	await _down_the_spout()
	relic.reparent(_gutter.get_parent())
	relic.position = Vector2(326, 640)
	relic.show()
	board.glide(relic, "position", Vector2(456, 690), 0.26)
	await board.wait(0.26)
	if next.relic == "held":
		_toss(relic, AT_MOUTH + Vector2(0, 14), 0.18, 0.0)
		await board.wait(0.18)
		relic.reparent(_net)
		_net.move_child(relic, 0)
		_glad(AT_MOUTH + Vector2(0, 20))
		return
	_toss(relic, Vector2(430, 1310), 0.5, 0.0, 4.0)
	relic.dim()
	await board.wait(0.5)
	_toss(relic, Vector2(392, 1318), 0.4, 12.0, -2.0)


func _down_the_spout() -> void:
	_afloat = false
	board.glide(relic, "position", Vector2(316, 470), 0.62, 0.12, Tween.TRANS_QUAD, Tween.EASE_IN)
	await board.wait(0.74)
	board.glide(relic, "position", SPOUT, 0.12)
	await board.wait(0.12)
	relic.hide()


func _cross_beside() -> void:
	var miner: Miner = board.get_node("%Miner")
	await board._set_off()
	board._ways[miner] = PackedVector2Array([Vector2(60, 1326), Vector2(262, 1326), Vector2(278, 1307), Vector2(384, 1307), Vector2(402, 1326), Vector2(430, 1326), Vector2(462, 1348), Vector2(780, 1348), Vector2(800, 1330), Vector2(900, 1326)])
	miner.walk_to(board.treasure_x)
	await miner.arrived
	await board._find_treasure()


## The gutter is dry, and so is the road.
func _find_no_bridge() -> void:
	var miner: Miner = board.get_node("%Miner")
	await board._set_off()
	miner.walk_to(456.0)
	await miner.arrived
	miner.feel(Miner.Mood.ALARM)
	board.glide(miner, "heat", 0.5, 0.4)
	Fx.sparks(board.get_node("%Front"), Vector2(556, 1316), Vector2(18, 4), 14, 0.1, 0.7)
	await board.wait(0.45)
	_toss(miner, Vector2(372, 1326), 0.4, 40.0)
	await board.wait(0.42)
	miner.look_back(true)
	await board.wait(0.4)
	miner.look_back(false)
	board.glide(miner, "heat", 0.0, 0.5)
	board.pin("water").beckon()
	await board._give_up(1.0)


func follow(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"water":
			await _down_the_spout()
			var bucket: Node2D = board.get_node("%Bucket")
			relic.reparent(bucket)
			relic.position = Vector2(4, -60)
			relic.show()
			board.create_tween().tween_property(relic, "position:y", -8.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await board.wait(0.18)
			_sway(relic, 0.3)
		"gate":
			if next.status == "playing" and not _hung:
				relic.dim()
		"tip":
			if "water" not in previous.open:
				return
			await board.wait(0.62)
			var load_: Node2D = board.get_node("%Load")
			if next.relic == "held":
				relic.reparent(load_)
				load_.move_child(relic, 0)
				_toss(relic, UNDER_TUB + Vector2(0, 12), 0.24, 0.0, 1.0)
				await board.wait(0.24)
				_glad(board.to_local(load_.to_global(UNDER_TUB)))
				_sway(_net, 0.08)
				board.glide(relic, "rotation", 0.0, 0.3)
				return
			relic.reparent(_span.get_parent())
			_toss(relic, Vector2(relic.position.x - 10.0, 1330.0), 0.4, 0.0, 3.0)
			relic.dim(0.3)
			await board.wait(0.4)
			if next.status == "won":
				relic.hide()
		"drain" when next.status == "lost":
			_afloat = false
			board.glide(relic, "position", Vector2(366, 462), 0.7, 0.2)
			relic.dim(0.9)
