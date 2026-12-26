class_name Collapse
extends Disaster
## The gate first, the way gil picked it: everything comes down, and one can watch it.
## The gate's dust tickles the crocodile. The sneeze blows the helmet away, the helmet
## knocks out a pin, the pin knocks out another. Then, with a still camera and one at a
## time, each larger than the last: a stone, a column onto the treasure, the ledge with
## the treasure, the whole tower, the back wall. What is left is the miner on a pillar,
## the ring in his hand, and the pillar goes down like a lift, to the crocodile's floor.
##
## House rules of the owner: nobody loses clothes, nothing covers the picture.

const HELMET_HIT := Vector2(829.0, 611.0)
const PIN_HIT := Vector2(200.0, 865.0)
## How far the pillar goes down.
const LIFT := 258.0

var _ruin: Ruin
var _hat: Sprite2D
var _rod: Pin
var _wind: Wind


func rehearse(on: Board) -> void:
	super(on)
	_build()
	_ruin._show(true)
	miner._long.show()


func _build() -> void:
	_mend(Vector2(150, 960), Vector2(330, 330))
	for i in 3:
		_mend(Vector2(157, 1050), Vector2(200, 480))
	_mend(Vector2(20, 1040), Vector2(200, 560))
	_mend(Vector2(20, 1040), Vector2(200, 560))
	_ruin = Ruin.new()
	add_child(_ruin)
	_ruin.build(board)
	_wind = Wind.new()
	front.add_child(_wind)


## The painted cave has seams where the masonry always stood.
func _mend(at: Vector2, size_now: Vector2) -> void:
	var patch := Sprite2D.new()
	patch.texture = Fx.SOFT
	patch.modulate = Color(0.075, 0.245, 0.375)
	patch.position = at
	patch.scale = size_now / patch.texture.get_size()
	var scenery: Node = board.get_node("Scenery")
	scenery.add_child(patch)
	scenery.move_child(patch, 0)


func _play() -> void:
	_build()
	croc.wear(false)
	await _tickle()
	await _sneeze()
	await _chain()
	await _come_down()
	await _ring()
	await _go_down()


## --- A nose ---------------------------------------------------------------------

func _tickle() -> void:
	board._lift_gate()
	sound("gate")
	miner.feel(Miner.Mood.CALM)
	miner.gape = 1.15
	glide(miner, "upright", 1.0, 0.24, 0.05, Tween.TRANS_BACK, Tween.EASE_OUT)
	look(1.95, Vector2(330, 1160), 0.30)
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
	await wait(0.34)
	croc.gaze = Vector2(-8, 5)
	croc.eye = 1.25
	sound("sniff")
	miner.stare = Vector2(7, 6)
	miner.lids = 0.0
	await wait(0.20)
	# Ah.
	_inhale(Vector2(4, -92), 0.10, -0.12, 0.26)
	sound("ah")
	shout("ah..", Vector2(400, 1110), 0.62, -0.06, 0.14)
	miner.says = "oh"
	glide(miner, "eyes", 1.3, 0.1)
	await wait(0.30)
	# Aaah.
	_inhale(Vector2(22, -142), 0.22, -0.34, 0.40)
	sound("aah")
	shout("aaAAH..", Vector2(330, 930), 0.85, -0.10, 0.26)
	miner.says = "fear"
	glide(miner, "bow", -0.16, 0.36)
	glide(miner, "eyes", 1.6, 0.3)
	glide(miner, "pupils", 0.55, 0.3)
	await wait(0.56)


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
	await wait(0.34)


## --- One thing leads to another ---------------------------------------------------

func _chain() -> void:
	# The helmet, all the way across.
	look(1.30, Vector2(520, 720), 0.30)
	throw(_hat, HELMET_HIT + Vector2(-20, -56), 0.44, 210.0, 3.0)
	glide(_hat, "scale", Vector2.ONE * 0.9, 0.24)
	sound("whistle", -7.0, 1.5)
	glide(croc, "head_move", Vector2(-10, -50), 0.25)
	glide(croc, "head_turn", 0.0, 0.25)
	croc.jaw = 0.9
	await wait(0.44)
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
	_quench()
	await wait(0.08)
	look(1.30, Vector2(400, 800), 0.45)
	# It comes down on its ring with the rod straight up, and never lies across the other pin.
	throw(_rod, PIN_HIT + Vector2(14, -62), 0.54, 190.0, 1.25)
	sound("whoosh_near", 0.0, 0.8)
	miner.lids = 0.0
	miner.stare = Vector2(5, -9)
	miner.gape = 1.0
	miner.says = "oh"
	glide(miner, "bow", 0.0, 0.3, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(miner, "nod", -0.12, 0.3)
	await wait(0.54)
	_ting(PIN_HIT, 0.84)
	board.pin("lava").pull(760.0, 0.24)
	throw(_rod, Vector2(-520, 560), 0.36, 40.0, -0.25)
	hit(40, 7.0)
	await wait(0.14)
	# Quiet. The camera goes back and stays there. Perhaps that was all.
	look(1.0, Vector2(470, 800), 0.30)
	_hat.hide()
	miner.feel(Miner.Mood.SCARED)
	miner.stare = Vector2(4, -10)
	glide(miner, "eyes", 1.3, 0.1)
	croc.lid = 0.0
	croc.jaw = 0.6
	croc.gaze = Vector2(-4, -8)
	croc.eye = 1.3
	_set_up()
	await wait(0.40)


## Nothing holds the water any more. It puts the lava out, and the stone stays stuck in
## the funnel, exactly as the rules have it.
func _quench() -> void:
	board._water_plug.play()
	glide(board._water, "modulate:a", 0.0, 0.14)
	var rock: ShaderMaterial = board._plug.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	sound("hiss", -3.0, 1.0, 0.28)
	board.cue([
		[0.34, func() -> void:
			board._plug.show()
			board._embers.emitting = false
			puff(Vector2(470, 640), Vector2(130, 14), 12, 0.4, Color(0.93, 0.97, 1.0), 0.8, 0.9, board._steam)],
		[0.90, board._lava.hide],
	])
	glide(rock, "shader_parameter/cool", 1.0, 0.7, 0.30)
	glide(rock, "shader_parameter/glow", 0.10, 0.8, 0.5)
	board._heat(0.0, 0.8, 0.3, "funnel")
	board._heat(0.0, 0.8, 0.3, "trench")
	for light: Sprite2D in [board._haze, board._trench_glow]:
		glide(light, "modulate", Color.BLACK, 0.7, 0.3)


func _ting(at: Vector2, pitch := 1.0) -> void:
	sound("ting", 1.0, pitch)
	board.knock(6.0)
	Fx.sparks(front, at, Vector2(6, 6), 14, 0.05, 0.9)
	shout("TING!", at + Vector2(-90 if at.x > 470.0 else 130, -150), 0.75, 0.10 if at.x > 470.0 else -0.10, 0.22)


## --- Down it comes ------------------------------------------------------------------

## The parts take over from the painted walls, with everything that hangs on them.
func _set_up() -> void:
	var tower := _ruin.tower
	_ruin.begin()
	var fluid: Node = board._plug
	_ruin.take(fluid, tower)
	_ruin.take(board._water_plug, tower)
	# Between the back of the tower and its stone.
	tower.move_child(fluid, 1)
	tower.move_child(board._water_plug, 2)
	tower.move_child(_ruin.keystone, 1)
	for layer: Node2D in board.find_children("Extra*", "Node2D", true, false):
		if layer.get_parent() == board or layer.get_parent().get_parent() == board:
			_ruin.take(layer, tower)
	var ring := _loose("pan")
	tower.add_child(ring)
	ring.set_process(false)
	ring.position = board.pin("pan").home() - tower.position
	board.pin("pan").hide()
	for name_now: String in ["Treasure/ChestShadow", "Light/ChestRays", "Treasure/Chest"]:
		_ruin.take(board.get_node(name_now), _ruin.vault)
	_ruin.vault.move_child(_ruin.column, -1)
	_ruin.take(board.get_node("Trench/Floor"), _ruin.den)
	board._croc_shadow.hide()
	for mist: Sprite2D in board._mist:
		glide(mist, "modulate:a", 0.0, 0.3)
	(board.get_node("%Den") as Control).size = Vector2(1500, Ruin.LAKE - 700.0)


## A pin that nobody pulls, only to be looked at.
func _loose(id: String) -> Pin:
	var item := Pin.new()
	var was: Pin = board.pin(id)
	item.setup("loose_" + id, [0, 0, was._length, 0], "rod", was._art_scale)
	item.rotation = was.rotation
	return item


func _come_down() -> void:
	await _stone()
	await _column()
	await _treasure()
	await _tower()
	await _wall()


## 1. A single stone. It plops into the water, and that seems to be all.
func _stone() -> void:
	sound("crack", -4.0, 1.3)
	glide(_ruin.keystone, "position:y", _ruin.keystone.position.y + 385.0, 0.42, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.42)
	_ruin.keystone.hide()
	sound("plop", 1.0)
	drops(Vector2(470, 625), Vector2(24, 4), 16, 0.85, null, 2.6)
	miner.stare = Vector2(8, -4)
	await wait(0.30)


## 2. The column beside the treasure leans over and lands on it.
func _column() -> void:
	sound("creak", -2.0)
	miner.stare = Vector2(9, 1)
	croc.gaze = Vector2(5, -6)
	glide(_ruin.column, "rotation", -0.10, 0.16)
	glide(_ruin.column, "rotation", -0.86, 0.34, 0.18, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.52)
	sound("bonk", 0.0, 0.7)
	sound("coins", 0.0)
	board.knock(7.0)
	Fx.coins(front, Vector2(740, 1040), 14)
	puff(Vector2(760, 1150), Vector2(90, 3), 6, 0.08, Color(0.62, 0.56, 0.50), 0.4, 0.3)
	var chest: Sprite2D = _ruin.vault.get_node("Chest")
	chest.scale.y *= 0.88
	chest.position.y += 20.0
	glide(_ruin.column, "rotation", -0.80, 0.08)
	glide(_ruin.column, "rotation", -0.86, 0.10, 0.08)
	# There goes the chest. Well, at least it is still there.
	miner.says = "oh"
	await wait(0.36)


## The end of the crocodile that was always behind the ledge.
func _tail() -> void:
	var tail := Sprite2D.new()
	tail.texture = preload("res://art/level_109/tail.png")
	tail.position = Vector2(302, -22)
	tail.centered = false
	tail.offset = Vector2(0, -55)
	croc.add_child(tail)
	croc.move_child(tail, 0)


## 3. The ledge under it gives in, and all of it goes into the lake.
func _treasure() -> void:
	_tail()
	sound("groan", -2.0, 1.2)
	glide(_ruin.vault, "position:y", _ruin.vault.position.y + 26.0, 0.10)
	glide(_ruin.den_back, "position:y", 1180.0 + 420.0, 0.5, 0.16, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.18)
	glide(_ruin.vault, "position:y", _ruin.vault.position.y + 620.0, 0.62, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_ruin.vault, "rotation", 0.10, 0.62)
	miner.fist = 0.0
	glide(miner, "bow", 0.10, 0.2)
	await wait(0.24)
	_splash(Vector2(780, Ruin.LAKE), 150.0, 28, 1.15, 3.2)
	sound("splash", 1.0)
	board.knock(9.0)
	await wait(0.42)
	board._rays.hide()


## 4. Now nothing holds the tower. It takes its time, and then it takes everything.
func _tower() -> void:
	var tower := _ruin.tower
	miner.says = "fear"
	miner.stare = Vector2(7, -9)
	glide(miner, "eyes", 1.6, 0.15)
	glide(miner, "bow", -0.08, 0.3)
	croc.gaze = Vector2(3, -9)
	croc.eye = 1.5
	sound("groan", 2.0, 0.8)
	glide(tower, "rotation", 0.075, 0.28)
	await wait(0.32)
	glide(tower, "rotation", 0.055, 0.12)
	await wait(0.18)
	sound("fall", -4.0, 0.6)
	board.create_tween().tween_method(func(t: float) -> void:
		tower.rotation = 0.055 + 1.62 * t * t
		var after := maxf(t - 0.62, 0.0)
		tower.position = Vector2(604.0 + 120.0 * after, 1130.0 + 2900.0 * after * after), 0.0, 1.6, 1.52)
	board.cue([[0.45, func() -> void:
		sound("water_pour", 0.0)
		board._water_plug.fade_out(0.35)
		drops(Vector2(840, 700), Vector2(60, 60), 24, 0.7, null, 3.0)]])
	await wait(0.86)
	hit(260, 20.0)
	sound("crash", 5.0)
	_splash(Vector2(800, Ruin.LAKE), 190.0, 46, 1.75, 4.6)
	board.cue([[0.16, board.knock.bind(16.0)], [0.34, board.knock.bind(9.0)]])
	_splash(Vector2(560, Ruin.LAKE), 170.0, 16, 0.9, 3.2)
	await wait(0.46)


## 5. The back wall was only standing there out of habit. It falls over backwards.
func _wall() -> void:
	miner.stare = Vector2(7, 0)
	croc.gaze = Vector2(6, -3)
	sound("creak", -1.0, 0.7)
	glide(_ruin.hall, "scale:y", 0.94, 0.16)
	glide(_ruin.hall, "scale:y", 0.02, 0.38, 0.22, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_ruin.hall, "modulate", Color(0.45, 0.5, 0.6), 0.38, 0.22)
	await wait(0.58)
	_ruin.hall.hide()
	sound("thud_far", 4.0, 0.7)
	board.knock(12.0)
	await wait(0.12)
	# The floor of the crocodile goes too. He has seen it coming.
	croc.lid = 0.5
	croc.eye = 1.0
	croc.gaze = Vector2.ZERO
	sound("splash", -3.0, 1.2)
	glide(_ruin.den, "position:y", _ruin.den.position.y + 420.0, 0.40, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(croc, "position:y", croc.position.y + 420.0, 0.40, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	# And the corners of the ledge, left and right of two boots.
	glide(_ruin.outer, "position:y", _ruin.outer.position.y + 640.0, 0.50, 0.10, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_ruin.outer, "rotation", -0.12, 0.50, 0.10)
	glide(_ruin.corner, "position:y", _ruin.corner.position.y + 420.0, 0.42, 0.24, Tween.TRANS_QUAD, Tween.EASE_IN)
	board.cue([[0.20, _splash.bind(Vector2(456, Ruin.LAKE), 150.0, 20, 0.9, 3.5)], [0.40, _splash.bind(Vector2(60, Ruin.LAKE), 60.0, 12, 0.8, 3.0)], [0.50, _splash.bind(Vector2(280, Ruin.LAKE), 40.0, 10, 0.8, 3.0)]])
	await wait(0.50)


## Water thrown up where something goes under, and a little mist that stays low.
func _splash(at: Vector2, wide: float, count: int, speed: float, size: float) -> void:
	drops(at, Vector2(wide, 6), count, speed, null, size)
	puff(at + Vector2(0, -6), Vector2(wide, 4), clampi(count / 5, 3, 10), 0.10, Color(0.80, 0.93, 1.0), 0.35 + size * 0.09, 0.30)


## The lake closes around something that stands in it.
func _ripple(x: float, wide: float) -> void:
	var rings := Ripple.new()
	rings.wide = wide
	rings.position = Vector2(x, Ruin.LAKE)
	front.add_child(rings)


## --- After --------------------------------------------------------------------------

## Quiet. Nothing is left but him, and the ring that was pulled comes back.
func _ring() -> void:
	croc.hide()
	board.extras.hide()
	_ripple(158.0, 86.0)
	miner.lids = 0.0
	miner.eyes = 1.0
	miner.pupils = 1.0
	miner.says = "oh"
	miner.bow = 0.0
	miner.stare = Vector2(-7, 2)
	look(1.95, Vector2(300, 1110), 0.45)
	await wait(0.20)
	miner.stare = Vector2(4, -9)
	glide(miner, "fist", 1.0, 0.16)
	var drop := Sprite2D.new()
	drop.texture = miner.ring.texture
	drop.scale = Vector2.ONE * 0.42
	drop.position = Vector2(222, 480)
	front.add_child(drop)
	sound("fall", -8.0, 1.4)
	await wait(0.18)
	var hand: Vector2 = front.to_local(miner.ring.global_position)
	board.create_tween().tween_property(drop, "position", hand, 0.20)
	await wait(0.20)
	drop.queue_free()
	miner.ring.show()
	miner.jolt(0.8)
	sound("ting", 0.0, 1.2)
	# He has it. That is all that counts.
	miner.feel(Miner.Mood.CALM)
	miner.says = "grin"
	miner.stare = Vector2.ZERO
	miner.lids = 0.3
	glide(miner, "press", Vector2(1.05, 1.04), 0.14)
	sound("proud", -4.0)
	await wait(0.40)


## The pillar is a lift. Going down. Somebody has been waiting there.
func _go_down() -> void:
	miner.press = Vector2.ONE
	miner.jolt(0.5)
	sound("lift", 0.0)
	look(2.0, Vector2(302, 1300), 0.85)
	glide(_ruin.pillar, "position:y", _ruin.pillar.position.y + LIFT, 0.85)
	glide(miner, "position:y", miner.position.y + LIFT, 0.85)
	drops(Vector2(160, Ruin.LAKE), Vector2(60, 3), 8, 0.35)
	croc.reparent(_ruin.water_line(), false)
	croc.position = Vector2(486, Ruin.LAKE + 300.0)
	croc.wear(true)
	croc.shine(true)
	croc.mood = Crocodile.Mood.SMUG
	croc.head_move = Vector2(-8, -96)
	croc.head_turn = 0.0
	croc.jaw = 1.0
	croc.lid = 0.45
	croc.eye = 1.0
	croc.bored = 1.0
	croc.gaze = Vector2(-7, -2)
	croc.show()
	glide(croc, "position:y", Ruin.LAKE + 26.0, 0.36, 0.40, Tween.TRANS_BACK, Tween.EASE_OUT)
	board.cue([[0.40, func() -> void:
		sound("surface", -2.0)
		_ripple(440.0, 175.0)
		drops(Vector2(430, Ruin.LAKE), Vector2(110, 4), 18, 0.7, null, 1.6)]])
	miner.lids = 0.5
	await wait(0.86)
	sound("ding", -2.0)
	miner.jolt(0.5)
	# Eye to eye.
	miner.lids = 0.0
	miner.stare = Vector2(9, 1)
	miner.says = "oh"
	await wait(0.40)
	# And both of them to us.
	miner.stare = Vector2.ZERO
	croc.gaze = Vector2.ZERO
	miner.lids = 0.2
	sound("eye_roll", -5.0)
	punchline()
	await wait(0.34)
	miner.lids = 1.0
	croc.lid = 1.0
	sound("blink")
	await wait(0.10)
	miner.lids = 0.2
	croc.lid = 0.45
	await wait(0.32)
	look(1.0, Vector2(302, 1300), 0.32)
	await wait(0.33)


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


## Slow flat rings on the water, and the dark of the lake below them.
class Ripple:
	extends Node2D

	var wide := 100.0
	var _t := 0.0

	func _ready() -> void:
		var dark := Sprite2D.new()
		dark.texture = Fx.SOFT
		dark.modulate = Color(0.02, 0.09, 0.16, 0.95)
		dark.scale = Vector2(wide * 3.2, 74.0) / dark.texture.get_size()
		dark.position.y = 16.0
		dark.show_behind_parent = true
		add_child(dark)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.10))
		for i in 3:
			var share := fposmod(_t * 0.45 + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, wide * (1.0 + share * 0.55), 0.0, TAU, 48, Color(0.62, 0.92, 1.0, 0.55 * (1.0 - share) * minf(share * 6.0, 1.0)), 9.0)
