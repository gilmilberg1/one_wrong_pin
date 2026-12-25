extends Extras
## Stand on the Mark: beside the key lies a lump of amber that is too crumbly for
## his hands. A small net on the lift, opened once he stands under it, holds it.

const PERCH := Vector2(512.0, 505.0)
## The folded net on the left chain, measured from the middle of the lift's floor.
const NET := Vector2(-48.0, -206.0)
const LIFT_X := 452.0
const TIP := Vector2(350.0, 648.0)

var _net: Sprite2D
var _line: Cord
var _rope: Cord


func _build() -> void:
	_amber(_layer("Treasure/ChestShadow"), PERCH, false, 0.66)
	var lift: Node2D = board.get_node("%Lift")
	_rope = _cord(lift, Vector2.ZERO, Vector2.ZERO, false, 0.6)
	_net = _pic(lift, "net", Vector2(-90, NET.y), 0.62, Vector2(10, 12))
	_net.scale = Vector2(0.12, 0.70)
	_line = _cord(_layer("Shaft/PulleyLeft"), TIP, TIP, false, 0.6)


func _process(_delta: float) -> void:
	if board == null:
		return
	var lift: Node2D = board.get_node("%Lift")
	var home := Vector2(LIFT_X - 90.0, lift.position.y + NET.y)
	_line.ends(TIP, home + Vector2(4, 0)) if home.y > TIP.y + 8.0 else _line.ends(TIP, TIP + Vector2(0, 2))
	_rope.ends(Vector2(-101, NET.y - 4.0), Vector2(-88, NET.y))


func loads(pin_id: String) -> Array:
	return ["Lift"] if pin_id == "pocket" else []


func play(_previous: Dictionary, next: Dictionary, _pin_id: String) -> void:
	_unpin("pocket", 260.0)
	var ready: bool = "pocket" in next.marks
	board.create_tween().tween_property(_net, "scale", Vector2(0.62, 0.70), 0.42).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	board._sag_speed = 40.0
	await board.wait(0.6)
	if ready:
		_glad(Vector2(LIFT_X + NET.x, board.get_node("%Lift").position.y + NET.y + 10.0))
		(board.get_node("%Miner") as Miner).feel(Miner.Mood.RELIEF)
		await board.wait(0.6)
		(board.get_node("%Miner") as Miner).feel(Miner.Mood.CALM)
		return
	# Nobody stands there to hold it up. It folds over the edge.
	board.create_tween().tween_property(_net, "rotation", 1.25, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	relic.dim()
	await board.wait(0.5)


func follow(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id != "key":
		return
	var lift: Node2D = board.get_node("%Lift")
	await board.wait(0.14)
	if next.relic == "held":
		var spot := Vector2(NET.x, NET.y + 18.0)
		_toss(relic, lift.position + spot, 0.52, 0.0, 1.2)
		await board.wait(0.52)
		relic.reparent(lift)
		relic.rotation = 0.2
		_glad(lift.position + spot)
		board.create_tween().tween_property(_net, "scale:y", 0.90, 0.08)
		board.create_tween().tween_property(_net, "scale:y", 0.70, 0.7).set_delay(0.08).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		return
	_toss(relic, Vector2(520, lift.position.y - 10.0), 0.5, 0.0, 2.0)
	await board.wait(0.5)
	Fx.dust(board.get_node("%Front"), Vector2(520, lift.position.y - 6.0), 6, 0.3)
	relic.dim(0.3)
	_toss(relic, Vector2(512, 1306), 0.3, 6.0, 2.0)
