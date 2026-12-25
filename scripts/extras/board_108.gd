extends FoxRoom
## The Raft Comes First: the fox waits in a sling over the lock. Lowered onto a
## deck it can come along. Without one it goes back to its ledge.

const HUNG := Vector2(545.0, 944.0)
const LEDGE := Vector2(470.0, 1010.0)
const DOOR := Vector2(434.0, 1010.0)
const SEAT := 44.0

var _sling: Sprite2D
var _cords: Array[Cord] = []
var _eye := Vector2(545.0, 896.0)
var _drop := 0.0
var _swing := 0.0
var _aboard := false
var _left := false
var _back: Node2D


func _build() -> void:
	_back = _layer("Treasure")
	_far_lantern(_back, Vector2(285, 664))
	_pic(_back, "burrow", DOOR + Vector2(0, 2), 0.74, Vector2(55, 103))
	_pic(_back, "shelf", Vector2(452, 1018), 0.84, Vector2(75, 14))
	_pic(_back, "straw", Vector2(486, 1012), 0.62, Vector2(48, 20))
	_prints(_back, [[Vector2(418, 1032), 0.5]])
	var front := _layer("Steam")
	front.name = "Sling"
	for i in 2:
		_cords.append(_cord(front, _eye, HUNG, false, 0.72))
	_cub(front, HUNG + Vector2(0, 30))
	relic = Relic.new(0.62)
	fox.add_child(relic)
	relic.scale = Vector2.ONE * 0.46 / fox.size
	relic.position = Vector2(26, -86)
	_sling = _pic(front, "sling", HUNG, 0.76, Vector2(64, 9))
	_stamp("sling")
	fox.nod = 0.3


func loads(pin_id: String) -> Array:
	return ["Sling"] if pin_id == "sling" else []


func _process(_delta: float) -> void:
	if board == null:
		return
	var at := HUNG + Vector2(_swing, _drop)
	_sling.position = at
	for i in 2:
		_cords[i].ends(_eye, at + Vector2((-54.0 if i == 0 else 54.0) * 0.76, 0))
	if fox == null or _riding:
		return
	if _aboard:
		var raft: Node2D = board.get_node("%Raft")
		fox.position = raft.position + Vector2(SEAT, -15.0).rotated(raft.rotation)
	elif not _left:
		fox.position = at + Vector2(0, 30)


func play(previous: Dictionary, _next: Dictionary, _pin_id: String) -> void:
	_unpin("sling", 200.0)
	var deck: float = board.get_node("%Raft").position.y - 15.0
	if "raft" not in previous.open:
		# It looks down. There is only the wet floor.
		board.glide(self, "_drop", 170.0, 0.6, 0.1)
		await board.wait(0.7)
		fox.nod = 0.5
		fox.fear = 0.8
		await board.wait(0.5)
		board.glide(self, "_drop", 0.0, 0.5)
		await board.wait(0.5)
		await _retreat()
		return
	board.glide(self, "_drop", deck - HUNG.y - 38.0, 0.95, 0.1)
	board.create_tween().tween_property(self, "_swing", -12.0, 0.95).set_trans(Tween.TRANS_SINE)
	fox.nod = 0.35
	await board.wait(1.08)
	_left = true
	var raft: Node2D = board.get_node("%Raft")
	await fox.leap(raft.position + Vector2(SEAT, -15.0), 0.30, 16.0)
	fox.nod = 0.0
	fox.joy = 0.7
	fox.facing = -1.0
	_aboard = true
	board._dip_speed += 40.0
	_glad(fox.position + Vector2(0, -30))
	(board.get_node("%Miner") as Miner).feel(Miner.Mood.CALM)
	board.glide(self, "_drop", 0.0, 0.7)
	board.glide(self, "_swing", 0.0, 0.5)
	await board.wait(0.8)
	fox.joy = 0.2


## Back over the ledge into the warm burrow. The clasp stays on the stones.
func _retreat() -> void:
	_left = true
	fox.fear = 0.0
	relic.reparent(_back)
	board.create_tween().tween_property(relic, "position", Vector2(508, 1000), 0.3)
	relic.dim()
	await _go_home(LEDGE, DOOR)


func follow(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "water" and "sling" not in previous.open:
		await board.wait(0.8)
		_sway(_sling, 0.12)
		await _retreat()
	elif _aboard and next.status == "lost" and pin_id in ["water", "drain"]:
		# The raft leaves. It does not wait for that.
		fox.fear = 0.8
		await board.wait(1.15 if pin_id == "water" else 0.35)
		_aboard = false
		await fox.leap(Vector2(704, 1180), 0.52, 150.0 if fox.position.y > 1250.0 else 40.0)
		fox.fear = 0.0
		fox.facing = -1.0
	elif _aboard and next.status == "won":
		var miner: Miner = board.get_node("%Miner")
		await _until(func() -> bool: return miner.position.x > fox.position.x - 34.0)
		_aboard = false
		board._dip_speed -= 20.0
		await _jump_on()
