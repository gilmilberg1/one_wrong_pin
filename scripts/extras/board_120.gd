extends Extras
## The Last Crossing: a parcel with the amber can go down the chute after the key.
## The same cable reaches one more thing, a locker behind a carved stone. It cannot
## fetch both.

const SHELF := Vector2(744.0, 792.0)
const FUNNEL := Vector2(820.0, 772.0)
const STONE := Vector2(742.0, 1070.0)
const TOP := Vector2(742.0, 742.0)
const HOISTED := 806.0

var _parcel: Sprite2D
var _stone: Sprite2D
var _hole: Sprite2D
var _locker: Sprite2D
var _cable: Cord
var _second: Relic
var _gem: Sprite2D
var _glint := 0.0
var _riding := false
## Its place on the lift, in the lift's own measure.
var _seat := Vector2.ZERO


func _build() -> void:
	var wall := _layer("Winch")
	_hole = Ui.picture(Fx.SOFT, STONE, 0.34)
	_hole.modulate = Color(0.01, 0.03, 0.06, 0.0)
	wall.add_child(_hole)
	_locker = _pic(wall, "locker", STONE + Vector2(0, -26), 0.60, Vector2(46, 8))
	_locker.modulate.a = 0.0
	_stone = _pic(wall, "sign_cable", STONE, 0.94)
	var near := _layer("Chute")
	_cable = _cord(near, TOP, TOP, false, 0.6)
	_cable.hide()
	_pic(near, "tray", SHELF, 0.62, Vector2(61, 10))
	_parcel = _pic(near, "parcel", SHELF + Vector2(0, -20), 0.66)
	relic = Relic.new(0.5)
	relic.scale = Vector2.ONE * 0.5 / 0.66
	relic.position = Vector2(4, -26)
	relic.show_behind_parent = true
	_parcel.add_child(relic)
	_second = Relic.new(0.6)
	_gem = _pic(near, "res://art/expedition/diamond.png", Vector2.ZERO, 0.6, Vector2.INF, 1.0)
	near.add_child(_second)
	_second.modulate.a = 0.0
	_gem.modulate.a = 0.0
	_badge("parcel", "parcel", 0.56)
	_badge("haul", "sign_cable", 0.56)


## What a ring far from its load is about, on its head.
func _badge(pin_id: String, art: String, size: float) -> void:
	var item := board.pin(pin_id)
	var mark := _pic(item, art, Vector2.ZERO, size, Vector2.INF, 1.0)
	mark.rotation = -item.rotation


func _process(delta: float) -> void:
	if board == null:
		return
	var near: bool = board.state.status == "playing" and Rules.available(board.state, "haul")
	_glint = move_toward(_glint, 1.0 if near else 0.0, delta * 2.0)
	_stone.self_modulate = Color.WHITE.lerp(Color(1.2, 1.25, 1.35), _glint * (0.5 + 0.5 * sin(board._clock * 2.1)))
	if _cable.visible:
		_cable.ends(TOP, _locker.position)
	if _riding:
		var winch: Node2D = board.get_node("%Winch")
		_locker.position = board.to_local(winch.to_global(_seat))


func loads(pin_id: String) -> Array:
	return ["ExtraChute"] if pin_id == "parcel" else []


func play(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "haul":
		await _raise_the_locker()
		return
	_unpin("parcel", 220.0)
	await board.wait(0.12)
	if next.relic != "held":
		# It misses the funnel and is gone through the side drain.
		_toss(_parcel, Vector2(668, 1252), 0.62, 12.0, -3.0)
		relic.dim()
		board.glide(_parcel, "modulate:a", 0.0, 0.12, 0.55)
		await board.wait(0.62)
		board._splash(Vector2(668, 1440), 0.6)
		await board.wait(0.5)
		return
	_toss(_parcel, FUNNEL + Vector2(0, -16), 0.32, 26.0, 0.3)
	await board.wait(0.32)
	board.knock(2.0)
	board.glide(_parcel, "scale", Vector2(0.36, 0.72), 0.12)
	board.glide(_parcel, "position", FUNNEL + Vector2(0, 40), 0.14)
	await board.wait(0.14)
	board.glide(_parcel, "scale", Vector2.ONE * 0.62, 0.1)
	var scout: Miner = board._scout
	_toss(_parcel, scout.position + Vector2(24, -76), 0.34, 0.0, 0.4)
	await board.wait(0.34)
	scout.hop(1, 22.0)
	_parcel.reparent(scout)
	_parcel.rotation = 0.0
	_glad(scout.position + Vector2(24, -76))
	scout.feel(Miner.Mood.HAPPY)
	await board.wait(0.6)
	scout.feel(Miner.Mood.CALM)


## The carved stone rolls away. Behind it stands what the cable was really for.
func _raise_the_locker() -> void:
	_unpin("haul", 200.0)
	var front: Node2D = board.get_node("%Front")
	board.glide(_hole, "modulate:a", 0.95, 0.3, 0.1)
	board.glide(_locker, "modulate:a", 1.0, 0.3, 0.2)
	board.create_tween().tween_property(_stone, "position:x", STONE.x - 62.0, 0.6).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	board.create_tween().tween_property(_stone, "rotation", -1.9, 0.6).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	board.glide(_stone, "modulate", Color(0.55, 0.55, 0.62), 0.6, 0.12)
	Fx.dust(front, STONE + Vector2(0, 26), 9, 0.4)
	relic.dim()
	await board.wait(0.8)
	_cable.show()
	_cable.modulate.a = 0.0
	board.glide(_cable, "modulate:a", 1.0, 0.2)
	await board.wait(0.3)
	_glad(_locker.position)
	board.create_tween().tween_property(_locker, "position:y", HOISTED, 1.2).set_trans(Tween.TRANS_SINE)
	board.glide(_hole, "modulate:a", 0.45, 0.8, 0.4)
	for i in 5:
		board.cue([[i * 0.22, func() -> void: Fx.sparks(front, TOP, Vector2(6, 4), 4, 0.05, 0.35)]])
	await board.wait(1.2)
	board.knock(3.0)
	_sway(_locker, 0.08)
	board._scout.feel(Miner.Mood.RELIEF)
	await board.wait(0.5)
	board._scout.feel(Miner.Mood.CALM)


func follow(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "partner" and next.status != "lost":
		var partner: Miner = board._partner
		if "haul" not in previous.open:
			if next.relic == "missed":
				relic.dim()
			return
		await _until(func() -> bool: return partner in board._riders, 9.0)
		# Her weight on the plate lets the cable down beside her.
		var winch: Node2D = board.get_node("%Winch")
		var seat := winch.position + Vector2(-92.0, -52.0)
		board.glide(_locker, "position", seat, 0.55, 0.1, Tween.TRANS_QUAD, Tween.EASE_IN)
		await board.wait(0.66)
		_cable.hide()
		_seat = winch.to_local(board.to_global(seat))
		_riding = true
		relic = _second
		_second.position = seat + Vector2(0, -8)
		_second.modulate.a = 1.0
		_glad(seat)
		board.knock(2.0)
		_locker.get_parent().move_child(_locker, -1)
	elif pin_id == "winch" and next.status == "won" and next.diamond:
		board.create_tween().tween_method(func(_t: float) -> void: _second.position = _locker.position + Vector2(0, -8), 0.0, 1.0, 2.9)
		await board.wait(3.6)
		_gem.position = _locker.position
		_gem.modulate.a = 1.0
		_toss(_gem, _locker.position + Vector2(38, -92), 0.5, 40.0, 0.0)
		_toss(_second, _locker.position + Vector2(-6, -76), 0.5, 30.0, 0.0)
		_glad(_locker.position + Vector2(10, -70))
