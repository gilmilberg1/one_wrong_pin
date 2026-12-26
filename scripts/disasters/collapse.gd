class_name Collapse
extends Disaster
## The gate first, the way gil picked it: everything comes down. The gate's dust
## tickles the crocodile. Ah. Aah. Nothing. Then the sneeze blows the helmet away, the
## helmet knocks out a pin, the pin knocks out another, one stone falls, and then the
## whole room. When the dust has gone the miner stands on what is left of his ledge,
## holding the ring that was pulled, and it seems to be over.

const HELMET_HIT := Vector2(829.0, 611.0)
const PIN_HIT := Vector2(200.0, 865.0)

var _ruin: Ruin
var _hat: Sprite2D
var _rod: Pin
var _dust: Array[Sprite2D] = []
var _veil: ColorRect
var _wind: Wind


func rehearse(on: Board) -> void:
	super(on)
	_build()
	_ruin.show()
	miner._long.show()
	miner._bare.show()


func _build() -> void:
	_ruin = Ruin.new()
	board.get_node("Masonry").add_child(_ruin)
	_ruin.build(board._stone, front)
	_wind = Wind.new()
	front.add_child(_wind)


func _play() -> void:
	_build()
	croc.wear(false)
	await _tickle()
	await _sneeze()
	await _chain()
	await _fall()
	await _over()
	await _not_quite()


## --- A nose ---------------------------------------------------------------------

func _tickle() -> void:
	board._lift_gate()
	sound("gate")
	miner.feel(Miner.Mood.CALM)
	miner.gape = 1.15
	glide(miner, "upright", 1.0, 0.24, 0.05, Tween.TRANS_BACK, Tween.EASE_OUT)
	look(1.95, Vector2(330, 1160), 0.34)
	croc.mood = Crocodile.Mood.SMUG
	croc.jaw = 0.75
	croc.bored = 1.0
	glide(croc, "head_move", Vector2(-10, -46), 0.3)
	# The dust of the gate comes down on his nose, and he watches it come.
	var fluff := puff(Vector2(284, 1070), Vector2(14, 10), 10, 0.16, Color(0.96, 0.90, 0.78), 0.36, 0.15)
	fluff.direction = Vector2(0.12, 1.0)
	fluff.spread = 8.0
	fluff.initial_velocity_min = 110.0
	fluff.initial_velocity_max = 190.0
	fluff.gravity = Vector2(16, 90)
	fluff.lifetime = 0.95
	croc.lid = 0.0
	croc.gaze = Vector2(-8, -5)
	await wait(0.42)
	croc.gaze = Vector2(-8, 5)
	croc.eye = 1.25
	sound("sniff")
	glide(croc, "head_turn", 0.04, 0.07)
	glide(croc, "head_turn", -0.02, 0.07, 0.07)
	miner.stare = Vector2(7, 6)
	miner.lids = 0.0
	await wait(0.26)
	# Ah.
	_inhale(Vector2(4, -92), 0.10, -0.12, 0.30)
	sound("ah")
	shout("ah..", Vector2(400, 1110), 0.62, -0.06, 0.22)
	miner.says = "oh"
	glide(miner, "eyes", 1.3, 0.1)
	await wait(0.46)
	# Aaah.
	_inhale(Vector2(22, -142), 0.22, -0.34, 0.46)
	sound("aah")
	shout("aaAAH..", Vector2(330, 930), 0.85, -0.10, 0.34)
	miner.says = "fear"
	glide(miner, "bow", -0.16, 0.4)
	glide(miner, "eyes", 1.6, 0.3)
	glide(miner, "pupils", 0.55, 0.3)
	look(2.05, Vector2(340, 1140), 0.5)
	await wait(0.66)
	# Nothing. It has gone away.
	glide(croc, "head_move", Vector2(-4, -58), 0.34)
	glide(croc, "head_turn", 0.0, 0.34)
	croc.jaw = 0.95
	croc.lid = 0.45
	croc.gaze = Vector2(-2, 2)
	croc.eye = 1.0
	glide(miner, "bow", 0.02, 0.3)
	await wait(0.22)
	sound("exhale", -4.0)
	miner.says = "grin"
	miner.lids = 0.9
	glide(miner, "eyes", 1.0, 0.1)
	glide(miner, "pupils", 1.0, 0.1)
	await wait(0.44)


func _inhale(to: Vector2, turn: float, jaw: float, seconds: float) -> void:
	glide(croc, "head_move", to, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(croc, "head_turn", turn, seconds)
	glide(croc, "jaw", jaw, seconds * 0.6)
	glide(croc, "puffed", 0.5 - jaw, seconds)
	croc.lid = 0.6
	croc.gaze = Vector2(-6, -6)


func _sneeze() -> void:
	croc.lid = 1.0
	_inhale(Vector2(30, -150), 0.26, -0.30, 0.10)
	await wait(0.10)
	croc.z_index = 4
	croc.jaw = -0.62
	croc.lid = 1.0
	glide(croc, "puffed", 0.0, 0.06)
	glide(croc, "head_move", Vector2(-58, -96), 0.07, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(croc, "head_turn", -0.10, 0.07)
	sound("sneeze", 3.0)
	Sound.music(false, 0.05)
	hit(90, 14.0)
	board.slow(0.55, 0.5)
	shout("ACHOOO!", Vector2(268, 845), 0.92, -0.08, 0.50)
	look(1.80, Vector2(262, 1100), 0.10)
	_wind.blow(board, Vector2(300, 1190), 0.62)
	drops(Vector2(330, 1190), Vector2(16, 20), 34, 1.1)
	var gust := puff(Vector2(330, 1180), Vector2(10, 18), 16, 0.2, Color(0.84, 0.95, 0.88), 0.7, 0.4)
	gust.direction = Vector2(-1.0, -0.45)
	gust.initial_velocity_min = 300.0
	gust.initial_velocity_max = 760.0
	# The whole man bends like a reed.
	miner.feel(Miner.Mood.SHOUT)
	miner.says = "fear"
	miner.lids = 1.0
	miner.gape = 1.5
	glide(miner, "bow", -0.50, 0.07)
	glide(miner, "nod", -0.18, 0.07)
	glide(miner, "press", Vector2(1.0, 1.05), 0.07)
	miner.wear_helmet(false)
	_hat = Sprite2D.new()
	_hat.texture = croc.helmet.texture
	_hat.region_enabled = true
	_hat.region_rect = croc.helmet.region_rect
	_hat.scale = Vector2.ONE * 0.5
	_hat.position = Vector2(140, 985)
	_hat.material = croc.helmet.material
	croc.shine(true)
	front.add_child(_hat)
	throw(_hat, Vector2(120, 700), 0.5, 40.0, -1.0)
	await wait(0.44)


## --- One thing leads to another ---------------------------------------------------

func _chain() -> void:
	# The helmet, all the way across.
	look(1.30, Vector2(520, 720), 0.30)
	throw(_hat, HELMET_HIT + Vector2(-20, -56), 0.50, 210.0, 3.0)
	glide(_hat, "scale", Vector2.ONE * 0.9, 0.24)
	sound("whistle", -7.0, 1.5)
	glide(croc, "head_move", Vector2(-10, -50), 0.25)
	glide(croc, "head_turn", 0.0, 0.25)
	croc.jaw = 0.9
	await wait(0.50)
	_ting(HELMET_HIT)
	throw(_hat, Vector2(650, 300), 0.8, 120.0, 2.0)
	# The pin, in one piece, end over end.
	var pinned: Pin = board.pin("water")
	pinned.hide()
	_rod = Pin.new()
	_rod.setup("loose", [0, 0, 330, 0], "rod", 1.0)
	_rod.position = pinned.home()
	_rod.rotation = pinned.rotation
	front.add_child(_rod)
	_rod.set_process(false)
	await wait(0.10)
	look(1.30, Vector2(400, 800), 0.45)
	# It comes down on its ring with the rod straight up, and never lies across the other pin.
	throw(_rod, PIN_HIT + Vector2(14, -62), 0.62, 190.0, 1.25)
	sound("whoosh_near", 0.0, 0.8)
	miner.lids = 0.0
	miner.stare = Vector2(5, -9)
	miner.gape = 1.0
	miner.says = "oh"
	glide(miner, "bow", 0.0, 0.3, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(miner, "nod", -0.12, 0.3)
	await wait(0.62)
	_ting(PIN_HIT, 0.84)
	board.pin("lava").pull(760.0, 0.24)
	throw(_rod, Vector2(-520, 560), 0.36, 40.0, -0.25)
	hit(40, 7.0)
	await wait(0.16)
	# Quiet. Both look up. Perhaps that was all.
	look(1.0, Vector2(470, 800), 0.32)
	_hat.hide()
	miner.feel(Miner.Mood.SCARED)
	miner.stare = Vector2(4, -10)
	glide(miner, "eyes", 1.35, 0.1)
	croc.lid = 0.0
	croc.jaw = 0.6
	croc.gaze = Vector2(-4, -8)
	croc.eye = 1.3
	await wait(0.62)
	sound("pebble")
	puff(Vector2(473, 300), Vector2(26, 3), 5, 0.1, Color(0.62, 0.56, 0.50), 0.4, -0.4)


func _ting(at: Vector2, pitch := 1.0) -> void:
	sound("ting", 1.0, pitch)
	board.knock(6.0)
	Fx.sparks(front, at, Vector2(6, 6), 14, 0.05, 0.9)
	shout("TING!", at + Vector2(-90 if at.x > 470.0 else 130, -150), 0.75, 0.10 if at.x > 470.0 else -0.10, 0.22)


## --- Down it comes ------------------------------------------------------------------

func _fall() -> void:
	_ruin.begin(board._stone)
	board.create_tween().tween_method(_ruin.at_time, 0.0, _ruin.lasts, _ruin.lasts)
	# First only the keystone.
	sound("crack", 0.0, 1.0, 0.0)
	await wait(0.50)
	sound("thud_far", 2.0, 0.8, 0.45)
	sound("rumble", 3.0)
	board.knock(10.0)
	look(1.35, Vector2(400, 900), 1.3)
	board._embers.emitting = false
	board._water_plug.play()
	glide(board._water, "modulate:a", 0.0, 0.2)
	glide(board._lava, "modulate:a", 0.0, 0.3, 0.1)
	glide(board._haze, "modulate", Color.BLACK, 0.4)
	Fx.steam(board._steam, Vector2(466, 760), Vector2(160, 20), 26, 0.7, Color.WHITE, 1.5, 1.4)
	miner.feel(Miner.Mood.SHOUT)
	miner.says = "fear"
	miner.gape = 1.7
	glide(miner, "eyes", 1.7, 0.1)
	glide(miner, "pupils", 0.5, 0.1)
	miner.nod = 0.0
	miner.stare = Vector2(0, -8)
	croc.jaw = -0.3
	croc.mood = Crocodile.Mood.STARTLED
	_make_dust()
	await wait(0.18)
	sound("collapse", 4.0)
	hit(260, 18.0)
	for i in 5:
		board.cue([[i * 0.17, board.knock.bind(15.0 + i)]])
	board.pin("pan").pull(500.0, 0.3)
	for layer: Node2D in board.find_children("Extra*", "Node2D", true, false):
		if layer.get_parent() == board or layer.get_parent().get_parent() == board:
			glide(layer, "position:y", layer.position.y + 1500.0, 0.7, 0.28, Tween.TRANS_QUAD, Tween.EASE_IN)
	throw(board.get_node("%Chest"), Vector2(700, 1900), 0.8, 90.0, 0.2)
	board.get_node("Treasure/ChestShadow").hide()
	board._rays.hide()
	Fx.coins(front, Vector2(757, 1040), 16)
	glide(croc, "head_move", Vector2(20, 60), 0.3, 0.3)
	# Water and wall have nothing left to hold on to.
	glide(board._water_plug, "position:y", 1900.0, 0.62, 0.30, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(board._wall, "position:y", 1900.0, 0.70, 0.42, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.62)
	# Now hide, for what it is worth.
	miner.lids = 1.0
	miner.feel(Miner.Mood.HAPPY)
	miner.says = "fear"
	miner.gape = 0.8
	_cover()
	await wait(0.50)


## A cloud that swallows the screen, so that it can open on something else.
func _make_dust() -> void:
	var pane := pane()
	_veil = ColorRect.new()
	_veil.color = Color(0.66, 0.59, 0.51)
	_veil.position = Vector2(-600, -800)
	_veil.size = Vector2(2200, 3600)
	_veil.modulate.a = 0.0
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.add_child(_veil)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i in 16:
		var cloud := Sprite2D.new()
		cloud.texture = Fx.STEAM
		cloud.hframes = 4
		cloud.frame = i % 4
		cloud.modulate = Color(0.74, 0.67, 0.58).darkened(dice.randf_range(0.0, 0.22))
		cloud.modulate.a = 0.0
		cloud.position = Vector2(dice.randf_range(0, 941), dice.randf_range(1250, 1900) if i % 2 == 0 else dice.randf_range(100, 1300))
		cloud.rotation = dice.randf_range(-3.0, 3.0)
		cloud.scale = Vector2.ONE
		pane.add_child(cloud)
		_dust.append(cloud)


func _cover() -> void:
	for i in _dust.size():
		glide(_dust[i], "modulate:a", 0.95, 0.22, i * 0.018)
		glide(_dust[i], "scale", Vector2.ONE * 8.5, 0.55, i * 0.018, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(_veil, "modulate:a", 1.0, 0.26, 0.24)


func _uncover() -> void:
	glide(_veil, "modulate:a", 0.0, 0.7, 0.1)
	for i in _dust.size():
		var away := Vector2(-900 if _dust[i].position.x < 470.0 else 900, -120)
		glide(_dust[i], "position", _dust[i].position + away, 1.1, i * 0.02, Tween.TRANS_QUAD, Tween.EASE_IN)
		glide(_dust[i], "modulate:a", 0.0, 0.8, 0.25 + i * 0.02)


## --- After --------------------------------------------------------------------------

func _over() -> void:
	# Nothing of the room is left behind the cloud.
	board._wall.hide()
	board._lava.hide()
	board._water_plug.hide()
	board._haze.hide()
	board._trench_glow.hide()
	board._croc_shadow.hide()
	board.get_node("Trench/Floor").hide()
	for mist: Sprite2D in board._mist:
		mist.hide()
	board.extras.hide()
	for layer: Node in board.find_children("Extra*", "Node2D", true, false):
		layer.hide()
	board.get_node("%Chest").hide()
	miner.soot = 0.16
	miner.fist = 0.0
	miner.bow = 0.0
	miner.eyes = 1.0
	miner.pupils = 1.0
	croc.z_index = 0
	croc.hide()
	(board.get_node("%Den") as Control).size.x += 500.0
	_mend(Vector2(150, 960), Vector2(330, 330))
	_mend(Vector2(20, 1040), Vector2(200, 560))
	_mend(Vector2(20, 1040), Vector2(200, 560))
	board.zoom = 1.5 if Fx.calm else 2.5
	board.focus = Vector2(190, 1110)
	# Daylight, where there used to be a roof.
	var light := Sprite2D.new()
	light.texture = Fx.SOFT
	light.material = Fx._add()
	light.modulate = Color(0.30, 0.36, 0.36)
	light.position = Vector2(165, 1075)
	light.scale = Vector2(420, 560) / light.texture.get_size()
	board.get_node("Light").add_child(light)
	await wait(0.10)
	_uncover()
	sound("collapse", -12.0, 1.4)
	await wait(0.80)
	# Still here? One eye at a time would be too much to ask.
	miner.lids = 0.0
	miner.gape = 0.7
	miner.stare = Vector2(-7, 0)
	sound("blink")
	await wait(0.28)
	miner.stare = Vector2(7, 0)
	await wait(0.28)
	# And that comes down as well, into his raised hand.
	var drop := Sprite2D.new()
	drop.texture = miner.ring.texture
	drop.scale = Vector2.ONE * 0.42
	drop.position = Vector2(238, 560)
	front.add_child(drop)
	var hand: Vector2 = front.to_local(miner.ring.global_position)
	board.create_tween().tween_property(drop, "position", hand, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sound("fall", -8.0, 1.3)
	await wait(0.36)
	drop.queue_free()
	miner.fist = 1.0
	miner.ring.show()
	miner.feel(Miner.Mood.CALM)
	miner.says = "oh"
	miner.jolt(0.8)
	sound("ting", 0.0, 1.2)
	miner.stare = Vector2(8, -3)
	miner.nod = 0.0
	await wait(0.42)
	# Oh, that one.
	miner.stare = Vector2.ZERO
	miner.lids = 0.35
	miner.says = "grin"
	miner.gape = 1.0
	sound("hello", -5.0)
	look(3.0, Vector2(170, 1085), 0.5)
	await wait(0.62)


## The painted cave has seams where the masonry always stood.
func _mend(at: Vector2, size_now: Vector2) -> void:
	var patch := Sprite2D.new()
	patch.texture = Fx.SOFT
	patch.modulate = Color(0.075, 0.245, 0.375)
	patch.position = at
	patch.scale = size_now / patch.texture.get_size()
	board.get_node("Scenery").add_child(patch)


## One last thing comes down.
func _not_quite() -> void:
	board.create_tween().tween_property(miner, "undress", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sound("trousers", 2.0)
	await wait(0.20)
	hit(30, 3.0)
	miner.undress = 1.0
	miner.jolt(0.9)
	puff(Vector2(153, 1158), Vector2(46, 2), 6, 0.08, Color(0.62, 0.56, 0.50), 0.22, 0.3)
	await wait(0.26)
	miner.says = "oh"
	miner.lids = 0.0
	miner.stare = Vector2(2, 9)
	glide(miner, "nod", 0.24, 0.10)
	await wait(0.42)
	glide(miner, "nod", 0.0, 0.10)
	miner.stare = Vector2.ZERO
	glide(miner, "eyes", 1.55, 0.08)
	glide(miner, "pupils", 0.55, 0.08)
	sound("eye_roll", -4.0)
	punchline()
	await wait(0.34)
	await _somebody_laughs()


## He is fine too, and he has a new hat.
func _somebody_laughs() -> void:
	croc.show()
	croc.position.y += 260.0
	croc.wear(true)
	croc.shine(true)
	croc.mood = Crocodile.Mood.SMUG
	croc.head_move = Vector2.ZERO
	croc.head_turn = 0.0
	croc.jaw = 0.2
	croc.lid = 0.5
	croc.eye = 1.0
	croc.gaze = Vector2(-8, -4)
	look(1.95, Vector2(310, 1200), 0.3)
	glide(croc, "position:y", croc.position.y - 164.0, 0.24, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.26)
	sound("croc_laugh")
	for i in 4:
		glide(croc, "head_move", Vector2(0, -16), 0.07, i * 0.17)
		glide(croc, "head_move", Vector2(0, 0), 0.08, i * 0.17 + 0.08)
		glide(croc, "jaw", -0.2, 0.07, i * 0.17)
		glide(croc, "jaw", 0.4, 0.08, i * 0.17 + 0.08)
	miner.lids = 0.45
	miner.says = "sad"
	glide(miner, "eyes", 1.0, 0.2)
	glide(miner, "pupils", 0.9, 0.2)
	await wait(0.95)
	look(1.0, Vector2(320, 1130), 0.45)
	await wait(0.50)


## Lines of air from his nostrils across the whole picture.
class Wind:
	extends Node2D

	var _t := -1.0
	var _from := Vector2.ZERO

	func blow(board: Node2D, from: Vector2, seconds: float) -> void:
		_from = from
		board.create_tween().tween_method(func(t: float) -> void: _t = t; queue_redraw(), 0.0, 1.0, seconds)

	func _draw() -> void:
		if _t < 0.0 or _t >= 1.0:
			return
		var fade := sin(minf(_t * 1.15, 1.0) * PI)
		for i in 15:
			var way := Vector2.from_angle(PI + 0.72 - i * 0.075 + 0.05 * sin(i * 5.1))
			var far := 520.0 + 130.0 * sin(i * 2.7)
			var head := far * clampf(_t * 2.6 - 0.05 * (i % 4), 0.0, 1.0)
			var tail := far * clampf(_t * 1.9 - 0.45, 0.0, 1.0)
			if head > tail + 4.0:
				draw_line(_from + way * tail, _from + way * head, Color(0.92, 1.0, 0.96, 0.55 * fade), 2.5 + 2.0 * (i % 3), true)
