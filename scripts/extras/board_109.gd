extends FoxRoom
## Dinner Bell: a basket on a line high over the den. The awning at its far end is
## tied to the bars. Whoever travels in it needs a quiet road and an open awning.
## A miner who came alone finds a parcel in the basket.

const FROM := Vector2(556.0, 700.0)
const TO := Vector2(790.0, 748.0)
const NEAR := Vector2(530.0, 802.0)
const DOOR := Vector2(494.0, 802.0)
const FAR := Vector2(806.0, 816.0)

## Where the pulley runs on the line, 0 to 1.
var _run := 0.0
var _tip := 0.0
var _basket: Node2D
var _awning: Sprite2D
var _tie: Cord
var _parcel: Sprite2D
var _cords: Array[Cord] = []
var _wheel: Sprite2D
var _in_basket := true
var _back: Node2D


func _build() -> void:
	_back = _layer("Light")
	_far_lantern(_back, Vector2(278, 772))
	_pic(_back, "burrow", DOOR + Vector2(0, 2), 0.66, Vector2(55, 103))
	_pic(_back, "shelf", Vector2(520, 810), 0.80, Vector2(75, 14))
	_pic(_back, "shelf", Vector2(812, 824), 0.62, Vector2(75, 14))
	_awning = _pic(_back, "awning", Vector2(772, 806), 0.68, Vector2(148, 20))
	_tie = _cord(_back, Vector2(742, 822), Vector2(742, 892), true, 0.5)
	_cord(_back, FROM + Vector2(-40, -9), TO, false, 0.8)
	var front := _layer("Steam")
	front.name = "Travel"
	for i in 2:
		_cords.append(_cord(front, FROM, FROM, false, 0.6))
	_wheel = _pic(front, "res://art/shared/pulley.png", FROM, 0.5)
	_basket = Node2D.new()
	front.add_child(_basket)
	relic = Relic.new(0.56)
	if board.passenger == "riding":
		fox = Fox.new()
		_basket.add_child(fox)
		fox.position = Vector2(2, -4)
		fox.take(Fox.Pose.RIDE)
		fox.add_child(relic)
		relic.scale = Vector2.ONE * 0.44 / fox.size
		relic.position = Vector2(4, 40)
	else:
		_parcel = _pic(_basket, "parcel", Vector2(-10, -4), 0.62)
		_basket.add_child(relic)
		relic.position = Vector2(14, -6)
	_pic(_basket, "basket", Vector2.ZERO, 0.66, Vector2(48, 18))
	if fox != null:
		_stamp("basket")


func loads(pin_id: String) -> Array:
	return ["Travel"] if pin_id == "basket" else (["ExtraLight"] if pin_id == "cage" else [])


func _process(_delta: float) -> void:
	if board == null:
		return
	var at := FROM.lerp(TO, _run)
	_wheel.position = at
	_wheel.rotation = _run * 12.0
	_basket.position = at + Vector2(0, 62).rotated(_tip)
	_basket.rotation = _tip
	for i in 2:
		_cords[i].ends(at + Vector2(0, 4), _basket.position + Vector2((-24.0 if i == 0 else 24.0), -3).rotated(_tip))


func play(previous: Dictionary, next: Dictionary, _pin_id: String) -> void:
	_unpin("basket", 200.0)
	var croc: Crocodile = board.get_node("%Crocodile")
	board.glide(self, "_tip", -0.12, 0.3)
	if "basket" not in next.marks:
		# He is still on the road, and he looks up.
		board.glide(self, "_run", 0.34, 0.7, 0.1)
		await board.wait(0.6)
		if fox != null:
			fox.fear = 1.0
			fox.nod = 0.6
		croc.mood = Crocodile.Mood.HUNGRY
		croc.jaw = 0.9
		board.glide(croc, "head_move", Vector2(6, -34), 0.16)
		await board.wait(0.30)
		croc.jaw = -0.1
		board.knock(3.0)
		board.glide(self, "_run", 0.0, 0.45)
		board.glide(self, "_tip", 0.16, 0.2)
		board.glide(self, "_tip", 0.0, 0.4, 0.3)
		board.glide(croc, "head_move", Vector2.ZERO, 0.4, 0.2)
		await board.wait(0.5)
		croc.jaw = 0.0
		await _retreat()
		return
	board.glide(self, "_run", 0.80, 1.25, 0.1)
	board.glide(self, "_tip", 0.05, 0.4, 0.6)
	board.glide(self, "_tip", 0.0, 0.4, 1.3)
	if fox != null:
		fox.nod = 0.4
	await board.wait(1.40)
	board.create_tween().tween_property(_awning, "scale:y", 0.60, 0.08)
	board.create_tween().tween_property(_awning, "scale:y", 0.68, 0.4).set_delay(0.08).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if fox == null:
		for item: Node2D in [_parcel, relic]:
			item.reparent(_back)
			_toss(item, FAR + Vector2(-14 if item == _parcel else 16, -16), 0.34, 26.0)
		await board.wait(0.36)
		_glad(FAR + Vector2(0, -20))
		await board.wait(0.5)
		return
	var from := _back.to_local(fox.global_position)
	fox.reparent(_back, false)
	fox.position = from + Vector2(0, 36)
	fox._last = fox.position
	fox.nod = 0.0
	await fox.leap(Vector2(742, 806), 0.28, 22.0)
	await fox.trot(FAR, 0.36)
	fox.facing = -1.0
	fox.joy = 0.8
	_glad(FAR + Vector2(0, -40))
	(board.get_node("%Miner") as Miner).feel(Miner.Mood.CALM)
	await board.wait(0.7)
	fox.joy = 0.15


## Out of the basket, back to the burrow. The amber stays behind.
func _retreat() -> void:
	relic.dim()
	if fox == null:
		return
	var at := _back.to_local(fox.global_position)
	var stone := _back.to_local(relic.global_position)
	relic.reparent(_back)
	relic.position = stone
	board.create_tween().tween_property(relic, "position", Vector2(566, 792), 0.3)
	fox.reparent(_back, false)
	fox.position = at + Vector2(0, 30)
	fox._last = fox.position
	await _go_home(NEAR, DOOR)


func follow(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "cage":
		# The bars pull the awning in on their way down.
		await board.wait(0.16)
		board.create_tween().tween_property(_awning, "scale:x", 0.10, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		board.glide(_tie, "modulate:a", 0.0, 0.3)
		Fx.dust(board.get_node("%Front"), Vector2(764, 820), 5, 0.3)
		if "basket" not in previous.open:
			if fox != null:
				fox.fear = 0.6
			await board.wait(0.9)
			await _retreat()
	elif next.status == "won" and "basket" in next.marks:
		var miner: Miner = board.get_node("%Miner")
		await _until(func() -> bool: return miner.position.x > 640.0)
		if fox != null:
			await _jump_on(0.52)
		else:
			relic.ride(miner._pack)
			board.glide(relic, "position", Vector2(-70, -110), 0.4)
	elif next.status == "lost" and fox != null and fox.visible:
		fox.fear = 0.8
