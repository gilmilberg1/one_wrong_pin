extends Extras
## The Moving Target: the weir sends the only water there is somewhere else, along a
## timber gutter onto a wheel, which brings a side bridge up from the lake.

const HINGE := Vector2(268.0, 634.0)
const GUTTER := 0.30
const WHEEL := Vector2(476.0, 902.0)
const BRIDGE := Vector2(446.0, 1346.0)

var _gutter: Sprite2D
var _wheel: Sprite2D
var _span: Sprite2D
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
	_span = _pic(_layer("Steam"), "bridge", BRIDGE + Vector2(0, 150), 0.98, Vector2(4, 9))
	_span.modulate = Color(0.3, 0.45, 0.6, 0.0)


func loads(pin_id: String) -> Array:
	return ["ExtraTrack"] if pin_id == "weir" else []


func owns(previous: Dictionary, next: Dictionary, pin_id: String) -> bool:
	return pin_id == "weir" or "weir" in previous.open and pin_id in ["water", "gate"] and next.reason != "locked_bucket"


func play(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"weir":
			await _tip_the_outlet()
		"water":
			await _float_the_bridge()
		"gate" when next.status == "won":
			await _cross_beside()
		"gate":
			await _find_no_bridge()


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


func _float_the_bridge() -> void:
	board.pin("water").pull(460.0, 0.26)
	board._startle()
	board.create_tween().tween_property(board.get_node("%Water").material, "shader_parameter/level", 0.0, 1.5).set_delay(0.12)
	board.cue([[0.24, _run.pour.bind(1.6, 0.14)], [0.44, _spill.pour.bind(1.7, 0.20)]])
	for i in 6:
		board.cue([[0.62 + i * 0.26, func() -> void: Fx.spray(board.get_node("%Front"), Vector2(444, 1322), Vector2(26, 3), 9, 0.3)]])
	board.create_tween().tween_property(_wheel, "rotation", -TAU * 2.0, 2.5).set_delay(0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await board.wait(0.9)
	board._splash(Vector2(620, 1452), 0.8)
	board.glide(_span, "modulate", Color.WHITE, 0.6)
	board.create_tween().tween_property(_span, "position:y", BRIDGE.y, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await board.wait(1.0)
	board.knock(4.0)
	board.get_node("%Miner").feel(Miner.Mood.RELIEF)
	await board.wait(0.7)
	board.get_node("%Miner").feel(Miner.Mood.CALM)


func _cross_beside() -> void:
	var miner: Miner = board.get_node("%Miner")
	await board._set_off()
	board._ways[miner] = PackedVector2Array([Vector2(60, 1326), Vector2(262, 1326), Vector2(278, 1302), Vector2(384, 1302), Vector2(402, 1326), Vector2(430, 1326), Vector2(462, 1348), Vector2(780, 1348), Vector2(800, 1330), Vector2(900, 1326)])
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
