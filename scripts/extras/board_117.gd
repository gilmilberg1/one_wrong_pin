extends Extras
## The Return Trip: a pouch with the amber floats in the channel. A hook over the
## empty ferry can lift it aboard while the first of them is on the island and the
## ferry has not left for the second.

const BLOCK := Vector2(318.0, 776.0)
const AFTER := 78.0

var _pouch: Node2D
var _hook: Sprite2D
var _rope: Cord
var _drop := 34.0
## 0 on the bed or the water, 1 on the hook, 2 on the ferry, 3 gone for good.
var _where := 0
var _x := 424.0


func _build() -> void:
	var water := _layer("Cable")
	_pouch = Node2D.new()
	_pouch.position = Vector2(_x, 1404)
	water.add_child(_pouch)
	relic = Relic.new(0.56)
	relic.position = Vector2(0, -24)
	_pouch.add_child(relic)
	_pic(_pouch, "bag", Vector2.ZERO, 0.50, Vector2(44, 46))
	var high := _layer("Heroes")
	_rope = _cord(high, BLOCK, BLOCK, false, 0.7)
	_pic(high, "res://art/shared/pulley.png", BLOCK, 0.44)
	_hook = _pic(high, "hook", BLOCK, 0.66, Vector2(8, 48))
	_hook.scale.y = -0.66


func _process(delta: float) -> void:
	if board == null:
		return
	_hook.position = BLOCK + Vector2(0, _drop)
	_rope.ends(BLOCK, _hook.position + Vector2(0, 2))
	var raft: Node2D = board.get_node("%Raft")
	match _where:
		0:
			var level: float = board._level
			if board._raft_down and level > 60.0:
				_x = lerpf(_x, maxf(424.0, board._drift + AFTER), 1.0 - exp(-delta * 2.0))
			_pouch.position = Vector2(_x + 4.0 * sin(board._clock * 0.8) * minf(level / 60.0, 1.0), minf(1404.0, 1424.0 - level + 3.0 * sin(board._clock * 1.9)))
			_pouch.rotation = (0.10 * sin(board._clock * 1.4)) if level > 24.0 else 0.0
		1:
			_pouch.position = _hook.position + Vector2(10, 46)
		2:
			_pouch.position = raft.position + Vector2(-44, -38).rotated(raft.rotation)
			_pouch.rotation = raft.rotation


func loads(pin_id: String) -> Array:
	return ["ExtraHeroes"] if pin_id == "hook" else []


func play(_previous: Dictionary, next: Dictionary, _pin_id: String) -> void:
	_unpin("hook", 240.0)
	# It stops above the cable, so that the two never cross.
	var deep := 362.0
	await board.wait(0.12)
	if next.relic != "held":
		# It dips into nothing and comes up again.
		board.glide(self, "_drop", deep - 30.0, 0.6, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
		relic.dim()
		await board.wait(0.7)
		_sway(_hook, 0.4)
		await board.wait(0.3)
		board.glide(self, "_drop", 34.0, 0.7)
		await board.wait(0.6)
		return
	board.glide(self, "_drop", deep - 30.0, 0.62, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await board.wait(0.60)
	_where = 3
	_toss(_pouch, BLOCK + Vector2(10, deep + 16.0), 0.26, 40.0)
	Fx.spray(board.get_node("%Front"), _pouch.position, Vector2(16, 3), 14, 0.35)
	await board.wait(0.26)
	_where = 1
	_glad(_pouch.position)
	board.glide(self, "_drop", deep - 96.0, 0.42)
	await board.wait(0.5)
	_where = 3
	var raft: Node2D = board.get_node("%Raft")
	_toss(_pouch, raft.position + Vector2(-44, -38), 0.26, 4.0)
	await board.wait(0.26)
	_where = 2
	board._dip_speed += 40.0
	board.glide(self, "_drop", 34.0, 0.7, 0.1)
	board._miner.feel(Miner.Mood.RELIEF)
	await board.wait(0.6)
	board._miner.feel(Miner.Mood.CALM)


func follow(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "return" and _where == 0 and next.relic == "missed":
		# The ferry goes and the current has it.
		relic.dim()
		_where = 3
		board.glide(_pouch, "position", Vector2(470, 1240), 1.4)
		board.glide(_pouch, "modulate", Color(0.35, 0.5, 0.62), 1.2)
	elif pin_id == "water" and next.status == "lost" and _where == 0:
		relic.dim()
		await board.wait(0.95)
		_where = 3
		board.glide(_pouch, "position", Vector2(1130, 1370), 1.1, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	elif next.status == "won" and _where == 2:
		var explorer: Miner = board.get_node("%Explorer")
		await _until(func() -> bool: return board._moored == 2, 6.0)
		_where = 3
		await _take(relic, explorer, 0.4)
