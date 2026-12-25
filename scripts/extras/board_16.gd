extends Extras
## The Mixing Vault: a lump of amber lies on the floor of the bowl. Water alone
## lifts it, and a net can skim it off. Once water and lava have met it is inside
## the slab for good.

const BED := Vector2(470.0, 866.0)
const HIGH := 784.0
const EYE := 662.0

var _net: Sprite2D
var _cords: Array[Cord] = []
var _bag: Sprite2D
var _depth := 0.0
var _free := true


func _build() -> void:
	var front := _layer("Treasure")
	relic = Relic.new(0.68)
	relic.position = BED
	front.add_child(relic)
	for i in 2:
		_cords.append(_cord(front, Vector2(470, EYE), Vector2(470, HIGH), false, 0.6))
	_net = _pic(front, "net", Vector2(470, HIGH), 0.80, Vector2(66, 12))
	_place()


func _place() -> void:
	_net.position = Vector2(470, HIGH + _depth)
	for i in 2:
		var side := (i * 2 - 1) * 45.0
		_cords[i].ends(Vector2(470 + side, EYE), _net.position + Vector2(side, 0))


func _process(_delta: float) -> void:
	if board == null:
		return
	_place()
	if not _free:
		return
	var top := minf((board.get_node("%WaterBowl") as Pool).level, (board.get_node("%LavaBowl") as Pool).level)
	relic.position.y = minf(BED.y, top + 2.0 + 2.5 * sin(board._clock * 1.9))
	relic.rotation = 0.10 * sin(board._clock * 1.3) if top < 870.0 else 0.0


func loads(pin_id: String) -> Array:
	return ["ExtraTreasure"] if pin_id == "skim" else []


func play(_previous: Dictionary, next: Dictionary, _pin_id: String) -> void:
	_unpin("skim", 240.0)
	var caught: bool = next.relic == "held" and _free
	await board.wait(0.14)
	board.glide(self, "_depth", 48.0, 0.40, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await board.wait(0.42)
	if caught:
		_free = false
		Fx.spray(board.get_node("%Front"), Vector2(470, 834), Vector2(34, 3), 16, 0.4)
		relic.reparent(_net)
		_net.move_child(relic, 0)
		relic.rotation = 0.0
		board.glide(relic, "position", Vector2(0, 17), 0.12)
		await board.wait(0.2)
		board.glide(self, "_depth", -58.0, 0.75, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
		await board.wait(0.6)
		_glad(Vector2(470, HIGH - 46.0))
		board._miner.feel(Miner.Mood.RELIEF)
		await board.wait(0.5)
		board._miner.feel(Miner.Mood.CALM)
		return
	# Nothing floats there. Fire takes the net, too.
	if not (board.get_node("%LavaBowl") as Pool).is_empty():
		Fx.sparks(board.get_node("%Front"), Vector2(470, 838), Vector2(30, 3), 14, 0.1, 0.6)
		board.create_tween().tween_property(_net, "modulate", Color(0.35, 0.22, 0.18), 0.4)
	relic.dim()
	board.glide(self, "_depth", 0.0, 0.6, 0.15)
	await board.wait(0.9)


func follow(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "basin" and _free:
		_free = false
		await board.wait(0.12)
		if next.status == "lost":
			_toss(relic, Vector2(470, 1310), 0.5, 0.0, 2.0)
			relic.dim()
		elif not (board.get_node("%Slab") as Sprite2D).visible:
			_toss(relic, Vector2(470, 1310), 0.5, 0.0, 2.0)
			relic.dim()
	elif _free and board.get_node("%Slab").visible == false and "water" in next.open and "water_in" in next.open and "lava" in next.open and "lava_in" in next.open and next.status == "playing":
		# Stone closes over it.
		await board.wait(0.75)
		if not _free:
			return
		_free = false
		board.glide(relic, "modulate", Color(0.4, 0.2, 0.1, 0.0), 0.5)
		relic.dim(0.4)
