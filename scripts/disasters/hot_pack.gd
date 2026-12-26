class_name HotPack
extends Disaster
## Lava, then the gate. It is nice and warm there, he turns round to look at us, and
## the pack on his back catches fire. It takes him along like a rocket through the
## whole room and he ends flat on the inside of the phone's glass. Only the pack comes
## back, well done, and the crocodile has been waiting for exactly that.

const EDGE := 214.0

var _smoke: CPUParticles2D
var _smears: Array[Line2D] = []
## Outside, in front of the tower.
var _guest: Diner


func rehearse(on: Board) -> void:
	super(on)
	miner.burn = 1.0
	_visitor(Vector2(700, 1480))
	for line in _smear():
		line.points = PackedVector2Array([Vector2(300, 700), Vector2(320, 800)])


func _play() -> void:
	board._lift_gate()
	sound("gate")
	await wait(0.18)
	miner.feel(Miner.Mood.CALM)
	glide(miner, "tall", 0.8, 0.3)
	await wait(0.12)
	miner.pace = 220.0
	miner.walk_to(EDGE)
	await miner.arrived
	glide(miner, "heat", 0.7, 0.4)
	# Oh, that is warm. He turns his back to it and dozes off.
	miner.lids = 0.0
	miner.stare = Vector2(5, 6)
	sound("ooh", -2.0)
	await wait(0.38)
	miner.turn(false)
	look(1.75, Vector2(225, 1085), 0.7)
	await wait(0.16)
	miner.lids = 1.0
	miner.says = "grin"
	miner.stare = Vector2.INF
	glide(miner, "bow", 0.04, 0.25)
	glide(miner, "nod", 0.06, 0.25)
	sound("hum", -2.0)
	var sway: Tween = board.create_tween()
	for i in 4:
		sway.tween_property(miner, "spin", 0.055 if i % 2 == 0 else -0.045, 0.22).set_trans(Tween.TRANS_SINE)
	_smoke = Fx.steam(front, Vector2(262, 1062), Vector2(6, 6), 9, 30.0, Color(0.45, 0.43, 0.42), 0.34, 0.5)
	_smoke.local_coords = true
	_smoke.lifetime = 1.0
	await wait(0.52)
	sound("ignite", -6.0)
	glide(miner, "burn", 0.42, 0.35)
	await wait(0.40)
	# Something smells of barbecue.
	miner.spin = 0.0
	glide(miner, "burn", 0.75, 0.4)
	for i in 2:
		miner.lids = 0.75
		glide(miner, "nod", -0.12, 0.07)
		sound("sniff", -1.0, 1.0 + i * 0.1)
		await wait(0.12)
		glide(miner, "nod", 0.02, 0.07)
		await wait(0.11)
	Sound.music(false, 0.04)
	miner.says = "oh"
	miner.lids = 0.0
	glide(miner, "bow", 0.05, 0.12)
	glide(miner, "nod", 0.0, 0.12)
	miner.look_back(true)
	miner.stare = Vector2(4, 7)
	sound("turn", -8.0)
	await wait(0.40)
	# One long look at the player.
	miner.look_back(false)
	miner.stare = Vector2.ZERO
	glide(miner, "eyes", 1.7, 0.09)
	glide(miner, "pupils", 0.42, 0.09)
	look(2.7, Vector2(205, 1030), 0.10, Tween.TRANS_EXPO)
	sound("boing_eyes", -4.0)
	await wait(0.62)
	await _rocket()
	await _splat()
	await _well_done()


func _rocket() -> void:
	look(1.0, Vector2(205, 1030), 0.14)
	miner.feel(Miner.Mood.SHOUT)
	miner.says = ""
	miner.gape = 2.1
	miner.sprint = 4.5
	miner.lamp = 1.0
	glide(miner, "burn", 1.35, 0.1)
	glide(miner, "press", Vector2(1.22, 0.70), 0.10)
	sound("scream", 1.0)
	sound("fuse", -4.0)
	board._miner_shadow.hide()
	hand_over(miner, front)
	await wait(0.13)
	glide(miner, "press", Vector2(0.86, 1.18), 0.08)
	sound("rocket", 0.0)
	if _smoke != null:
		_smoke.emitting = false
	_smoke = Fx.steam(front, miner.position, Vector2(8, 8), 34, 30.0, Color(0.34, 0.31, 0.30), 0.60, 0.25)
	_smoke.lifetime = 0.8
	var ride: Tween = board.create_tween().set_loops()
	ride.tween_callback(func() -> void:
		if is_instance_valid(_smoke):
			_smoke.position = miner.position + Vector2(0, -70)).set_delay(0.016)
	# Off every wall there is. The ring of a pin sounds like a bell.
	var stops := [
		[Vector2(566, 1010), 0.20, "boing", 0.9], [Vector2(372, 1070), 0.13, "boing", 1.1], [Vector2(560, 900), 0.13, "boing", 1.3],
		[Vector2(432, 762), 0.12, "clang", 1.0], [Vector2(600, 690), 0.11, "boing", 1.5], [Vector2(330, 660), 0.12, "clang", 1.25],
	]
	var turned := miner.spin
	for i in stops.size():
		var stop: Array = stops[i]
		var way: Vector2 = stop[0] - miner.position
		turned += TAU * (0.8 if way.x > 0.0 else -0.8)
		glide(miner, "position", stop[0], stop[1], 0.0, Tween.TRANS_LINEAR)
		glide(miner, "spin", turned, stop[1], 0.0, Tween.TRANS_LINEAR)
		await wait(stop[1])
		sound(stop[2], -2.0, stop[3])
		board.knock(6.0)
		_star(stop[0] + Vector2(signf(way.x) * 40.0, -90))
		miner.press = Vector2(0.72, 1.25)
		glide(miner, "press", Vector2.ONE, 0.10)
	ride.kill()


## A flash where he bounced.
func _star(at: Vector2) -> void:
	var p := Fx.sparks(front, at, Vector2(6, 6), 12, 0.05, 0.9)
	p.local_coords = true
	p.spread = 180.0


## The room was too small. He flies out of it, straight at the player.
func _splat() -> void:
	var screen := pane()
	hand_over(miner, screen)
	_smoke.emitting = false
	miner.sprint = 5.0
	sound("whoosh_near", 0.0)
	var from := miner.position
	var fly: Tween = board.create_tween()
	fly.tween_method(func(t: float) -> void:
		miner.position = from.lerp(Vector2(470, 1190), t)
		miner.scale = Vector2.ONE * lerpf(miner.size, 2.05, t * t), 0.0, 1.0, 0.30)
	glide(miner, "spin", TAU * roundf(miner.spin / TAU), 0.30, 0.0, Tween.TRANS_LINEAR)
	await wait(0.30)
	miner.position = Vector2(470, 1190)
	miner.scale = Vector2.ONE * 2.05
	miner.spin = -0.05
	miner.freeze_legs()
	miner.burn = 0.0
	miner._pack.hide()
	miner.facing = 1.0
	miner.look = 1.0
	miner.feel(Miner.Mood.SHOUT)
	miner.still = true
	miner.spread = 1.0
	miner.straddle = 0.35
	miner.lids = 0.0
	miner.stare = Vector2(0, 1)
	miner.cross = 4.6
	miner.eyes = 1.7
	miner.pupils = 0.6
	miner.gape = 1.5
	miner.heat = 0.0
	miner.tall = 0.0
	miner.soot = 0.32
	miner.press = Vector2(1.34, 0.80)
	glide(miner, "press", Vector2(1.13, 0.96), 0.40, 0.0, Tween.TRANS_ELASTIC, Tween.EASE_OUT)
	sound("splat", 2.0)
	hit(160, 16.0)
	shout("SPLAT!", Vector2(500, 420), 1.7, -0.08, 0.75, screen)
	_smear()
	var fog := Ui.picture(preload("res://art/shared/glow_soft.png"), Vector2(600, 700), 0.1)
	fog.modulate = Color(0.85, 0.95, 1.0, 0.0)
	screen.add_child(fog)
	await wait(0.72)
	# Breath on the glass, and a blink.
	sound("breath", -6.0)
	glide(fog, "scale", Vector2(1.0, 0.7), 0.5)
	glide(fog, "modulate:a", 0.5, 0.4)
	miner.lids = 1.0
	sound("blink", -8.0)
	await wait(0.10)
	miner.lids = 0.0
	miner.cross = -3.4
	await wait(0.34)
	glide(fog, "modulate:a", 0.0, 1.2, 0.3)
	miner.says = "sad"
	miner.stare = Vector2(0, -4)
	miner.cross = 0.0
	# Down he squeaks, in three jerks.
	var at := miner.position.y
	for step: Array in [[70.0, 0.22, 1.0], [130.0, 0.26, 0.92], [330.0, 0.42, 0.84]]:
		at += step[0]
		sound("squeak", -2.0, step[2])
		glide(miner, "position:y", at, step[1], 0.0, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
		await wait(step[1] + 0.10)
	sound("slide_down", -2.0)
	glide(miner, "position:y", at + 1900.0, 0.42, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.44)
	miner.hide()
	sound("thud_far", -2.0)
	board.knock(5.0)


## Soot on the glass behind his boots and his fists.
func _smear() -> Array[Line2D]:
	_smears.clear()
	for spec: Array in [[-215, -96, 70], [215, -90, 66], [-330, -420, 44], [330, -470, 44]]:
		var line := Line2D.new()
		line.width = spec[2]
		line.texture = preload("res://art/shared/steam.png")
		line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		line.default_color = Color(0.05, 0.04, 0.035, 0.42)
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.set_meta("at", Vector2(spec[0], spec[1]))
		pane().add_child(line)
		pane().move_child(line, 0)
		_smears.append(line)
	return _smears


func _process(delta: float) -> void:
	super(delta)
	if _smears.is_empty() or miner == null or miner.get_parent() != _pane or not miner.visible:
		return
	for line in _smears:
		var top: Vector2 = Vector2(470, 1190) + line.get_meta("at")
		var foot := Vector2(top.x, maxf(top.y + 1.0, miner.position.y + line.get_meta("at").y))
		line.points = PackedVector2Array([top, top.lerp(foot, 0.33), top.lerp(foot, 0.67), foot])


## A crocodile out of his cave, for the space in front of the tower.
func _visitor(at: Vector2) -> Diner:
	_guest = Diner.new()
	var dark := Ui.picture(preload("res://art/shared/glow_soft.png"), Vector2(30, 0))
	dark.scale = Vector2(1.9, 0.20)
	dark.modulate = Color(0.0, 0.01, 0.03, 0.9)
	_guest.add_child(dark)
	_guest.position = at
	front.add_child(_guest)
	return _guest


func _well_done() -> void:
	# Quiet. The crocodile left because of the lava, and he has a seat outside.
	for line in _smears:
		glide(line, "modulate:a", 0.0, 1.0, 0.2)
	_visitor(Vector2(1230, 1492))
	_guest.scale = Vector2.ONE * 1.2
	_guest.mood = Crocodile.Mood.SMUG
	_guest.bored = 1.0
	_guest.lid = 0.3
	_guest.gaze = Vector2(-3, -7)
	_guest.jaw = 1.0
	glide(_guest, "position:x", 700.0, 0.42, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(_guest, "scramble", 1.0, 0.05)
	glide(_guest, "scramble", 0.0, 0.10, 0.36)
	sound("paws", -4.0)
	await wait(0.46)
	glide(_guest, "jaw", -0.55, 0.16, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(_guest, "head_move", Vector2(0, -14), 0.2)
	sound("clap_open", -6.0)
	var pack := Sprite2D.new()
	pack.texture = preload("res://art/shared/miner/pack.png")
	pack.region_enabled = true
	pack.region_rect = Rect2(8, 126, 98, 200)
	pack.position = Vector2(540, 300)
	pack.scale = Vector2.ONE * 0.72
	pack.modulate = Color(1.35, 1.25, 1.15)
	front.add_child(pack)
	front.move_child(pack, _guest.get_index())
	var trail := Fx.steam(pack, Vector2.ZERO, Vector2(10, 6), 14, 30.0, Color(0.45, 0.42, 0.40), 0.6, 0.5)
	trail.lifetime = 0.9
	sound("fall", -3.0)
	glide(pack, "position", Vector2(588, 1430), 0.78, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(pack, "rotation", TAU * 1.5, 0.78, 0.0, Tween.TRANS_LINEAR)
	look(1.35, Vector2(610, 1340), 0.6)
	await wait(0.76)
	_guest.jaw = 1.0
	await wait(0.05)
	pack.queue_free()
	sound("chomp", -1.0, 1.1)
	board.knock(5.0)
	_guest.gaze = Vector2.INF
	_guest.mood = Crocodile.Mood.FULL
	_guest.lid = -1.0
	for i in 3:
		await wait(0.13)
		_guest.jaw = 0.80
		sound("crunch", -4.0, 1.0 + i * 0.05)
		await wait(0.12)
		_guest.jaw = 1.0
	glide(_guest, "head_move", Vector2(6, -22), 0.35, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(_guest, "head_turn", 0.07, 0.35)
	sound("mmm", -1.0)
	punchline()
	puff(Vector2(520, 1360), Vector2(4, 4), 3, 0.12, Color(0.6, 0.58, 0.56), 0.35, 0.6)
	await wait(0.80)
	look(1.0, Vector2(610, 1340), 0.35)
	await wait(0.22)
