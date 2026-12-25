extends Extras
## The Flood Clock: the amber floats in the tank. When the wave comes a locker on the
## raft can take it in, if it stands on the logs, is tied to the chain, and was put
## there before the fuse burns.

const TANK := Vector2(176.0, 372.0)
const HANG := Vector2(562.0, 1026.0)
const SIZE := 0.74

var _locker: Sprite2D
var _tie: Cord
var _afloat := true
## Its place on the logs, measured from the middle of the raft.
var _seat := INF


func _build() -> void:
	_locker = _pic(_layer("Drop"), "locker", HANG, SIZE, Vector2(46, 8))
	_tie = _cord(_layer("Steam"), HANG, HANG, false, 0.6)
	_tie.hide()
	relic = Relic.new(0.62)
	relic.position = TANK
	_layer("Light").add_child(relic)


func _process(_delta: float) -> void:
	if board == null:
		return
	if _afloat:
		relic.position.y = TANK.y + 3.0 * sin(board._clock * 1.7)
		relic.rotation = 0.08 * sin(board._clock * 1.1)
	if _seat == INF:
		return
	var raft: Node2D = board.get_node("%Raft")
	_locker.position = raft.position + Vector2(_seat, -84.0).rotated(raft.rotation)
	_locker.rotation = raft.rotation
	_tie.ends(_locker.position + Vector2(6, 0), Vector2(619.0, _locker.position.y - 16.0))


func loads(pin_id: String) -> Array:
	return ["ExtraDrop"] if pin_id == "locker" else []


func play(previous: Dictionary, next: Dictionary, _pin_id: String) -> void:
	if next.reason == "press_came_down":
		_toss(_locker, Vector2(562, 1366), 0.42, 0.0, 1.2)
		await board._press_him("locker")
		return
	_unpin("locker", 220.0)
	if "fuse" in previous.open:
		board._take_a_tooth(5 - int(previous.teeth))
	var front: Node2D = board.get_node("%Front")
	var on_logs: bool = "raft" in previous.open and board._drift < 700.0
	var floor_: float = board.get_node("%Raft").position.y - 84.0 if on_logs else 1424.0 - 60.0
	_toss(_locker, Vector2(HANG.x, floor_), 0.44, 0.0)
	await board.wait(0.44)
	board.knock(5.0)
	if "locker" in next.marks:
		_seat = HANG.x - board._drift
		_tie.show()
		_tie.modulate.a = 0.0
		board.glide(_tie, "modulate:a", 1.0, 0.2)
		Fx.dust(front, Vector2(HANG.x, floor_ + 60.0), 7, 0.4)
		_glad(Vector2(612, floor_ - 10.0))
		board._miner.feel(Miner.Mood.RELIEF)
		await board.wait(0.7)
		board._miner.feel(Miner.Mood.CALM)
		return
	# Nothing to stand on or nothing to hold it. Over it goes.
	if board._level > 60.0:
		board._splash(Vector2(HANG.x, 1424.0 - board._level), 1.0)
	else:
		Fx.dust(front, Vector2(HANG.x, floor_ + 60.0), 9, 0.5)
	relic.dim()
	_toss(_locker, Vector2(HANG.x + 34.0, 1392.0), 0.36, 14.0, 1.7)
	board.glide(_locker, "modulate", Color(0.4, 0.5, 0.6, 0.0), 0.3, 0.35)
	if next.status == "lost":
		await board._blow_up()
		return
	await board.wait(0.8)


func follow(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "fuse" and next.relic == "missed":
		relic.dim()
	if pin_id != "flood" or next.reason == "flood_clock_ran_out" or next.reason == "sealed_flood_gate":
		return
	_afloat = false
	var fall: Node2D = board.get_node("%Fall")
	board.glide(relic, "position", Vector2(fall.position.x - 30.0, 486.0), 0.5, 0.1, Tween.TRANS_QUAD, Tween.EASE_IN)
	await board.wait(0.6)
	relic.hide()
	await board.wait(0.1)
	relic.reparent(_locker.get_parent())
	relic.position = Vector2(fall.position.x, 640)
	relic.show()
	_toss(relic, Vector2(fall.position.x, 1380), 0.42, 0.0, 6.0)
	await board.wait(0.42)
	if next.relic == "held":
		# Up with the water, along the logs and in.
		_locker.get_parent().move_child(relic, 0)
		var from := relic.position
		board.create_tween().tween_method(func(t: float) -> void:
			var y: float = board.get_node("%Raft").position.y - 40.0
			var over := _locker.position + Vector2(0, -4)
			relic.position = Vector2(lerpf(from.x, over.x, t), lerpf(minf(from.y, y), over.y, smoothstep(0.55, 1.0, t)) - 34.0 * sin(PI * smoothstep(0.6, 1.0, t)))
			relic.rotation = TAU * (1.0 - t), 0.0, 1.0, 1.7).set_trans(Tween.TRANS_SINE)
		await board.wait(1.72)
		relic.reparent(_locker)
		relic.show_behind_parent = true
		relic.position = Vector2(0, 6)
		relic.rotation = 0.0
		_glad(_locker.position)
		return
	board.glide(relic, "position", Vector2(700, 1396), 1.2)
	board.glide(relic, "modulate:a", 0.0, 0.4, 0.9)
