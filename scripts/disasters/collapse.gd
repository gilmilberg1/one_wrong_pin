class_name Collapse
extends Disaster
## The gate first, the way gil picked it: everything comes down, and one can watch it.
## The miner whistles while the gate's dust settles on the nose of the crocodile. The
## sneeze blows his helmet away, the helmet knocks out a pin, the pin knocks out another.
## Then, with a still camera and one at a time, each larger than the last: a stone, a
## column onto the treasure, the ledge with the treasure, the whole tower, the back wall.
## What is left is the miner on a pillar, the ring in his fist, and the pillar goes down
## like a lift, to the crocodile, who has never seen anything funnier.
##
## Both are the owner's painted poses here, see Painted. The cave behind it is his, too.
## House rules of the owner: nobody loses clothes, nothing covers the picture.

const HELMET_HIT := Vector2(829.0, 611.0)
const PIN_HIT := Vector2(200.0, 865.0)
## How far the pillar goes down.
const LIFT := 226.0
## Top of the crocodile's head in the poses that wear the helmet, from its feet.
const CROWN := {"smug": Vector2(-122, -388), "laugh": Vector2(-112, -462)}
const TILT := {"smug": -0.34, "laugh": -0.10}
## Where dust comes to rest while he looks at it.
const NOSE := Vector2(316, 1262)
const SEAT := Vector2(505, 1393)
const FIST := Vector2(151, -494)

var _ruin: Ruin
var _hat: Sprite2D
var _rod: Pin
var _wind: Wind
var man: Painted
var beast: Painted
var _worn: Sprite2D
## What hangs on the tower and leaves it before it falls.
var _small: Array[Node2D] = []


func rehearse(on: Board) -> void:
	super(on)
	_build()
	_ruin._show(true)
	for who: String in ["miner", "crocodile"]:
		for picture: Texture2D in Painted.pictures(who):
			var item := Ui.picture(picture, Vector2(470, 900), 0.2)
			item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			front.add_child(item)


func _build() -> void:
	_ruin = Ruin.new()
	add_child(_ruin)
	_ruin.build(board)
	_wind = Wind.new()
	front.add_child(_wind)
	man = Painted.new("miner", "whistle")
	man.position = Vector2(163, Level13.LEDGE_Y + 2.0)
	board.get_node("Heroes").add_child(man)
	beast = Painted.new("crocodile", "cross_eyed")
	# In front of everything while he sneezes, later behind the ledge with the treasure.
	board.get_node("Heroes").add_child(beast)
	beast.position = SEAT
	# The lava is still burning above them, on the right.
	for one: Painted in [man, beast]:
		one.hide()
		one.light("tone", Color(0.86, 0.82, 0.83))
		one.light("rim", Color(0.95, 0.45, 0.14))
		one.light("glow", Color(0.20, 0.07, 0.01))
	beast.look.set_shader_parameter("rim_from", Vector2(-4, -9))


func _play() -> void:
	_build()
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
	look(1.95, Vector2(330, 1160), 0.30)
	glide(miner, "press", Vector2(1.12, 0.84), 0.07)
	await wait(0.07)
	# In the dust of the gate the two get up, and are the painted ones from here on.
	puff(Vector2(200, 1150), Vector2(60, 6), 8, 0.08, Color(0.80, 0.72, 0.62), 0.45, 0.4).lifetime = 0.45
	miner.hide()
	board._miner_shadow.hide()
	croc.hide()
	board._croc_shadow.hide()
	man.show()
	man.jolt(-1.5)
	beast.show()
	beast.jolt(0.9)
	sound("clap_shut", -9.0)
	sound("whistle", -6.0)
	board.create_tween().tween_method(func(t: float) -> void: man.lean = 0.05 * sin(t * TAU * 1.5), 0.0, 1.0, 1.35)
	# One flake of it comes down on his nose. He watches it all the way.
	var flake := Sprite2D.new()
	flake.texture = preload("res://art/shared/glow_soft.png")
	flake.scale = Vector2(13, 9) / flake.texture.get_size() * 1.6
	flake.modulate = Color(1.0, 0.93, 0.80)
	front.add_child(flake)
	board.create_tween().tween_method(func(t: float) -> void:
		flake.position = Vector2(NOSE.x + sin(t * 9.0) * 26.0 * (1.0 - t), lerpf(1060.0, NOSE.y, t))
		flake.rotation = sin(t * 11.0) * 0.6 * (1.0 - t), 0.0, 1.0, 0.44)
	await wait(0.42)
	sound("sniff")
	beast.jolt(-0.5)
	await wait(0.12)
	sound("sniff", 0.0, 1.12)
	beast.jolt(-0.6)
	await wait(0.18)
	# Ah.
	flake.queue_free()
	beast.pose("breathe", -1.4)
	sound("ah")
	shout("ah..", Vector2(330, 930), 0.62, -0.06, 0.12)
	await wait(0.32)
	# Aaah. He leans back as far as a crocodile can. The miner still whistles.
	sound("aah")
	shout("aaAAH..", Vector2(330, 905), 0.85, -0.10, 0.26)
	glide(beast, "press", Vector2(0.93, 1.10), 0.40, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(beast, "lean", 0.09, 0.40, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(beast, "fear", 1.6, 0.36)
	await wait(0.52)


func _sneeze() -> void:
	beast.fear = 0.0
	beast.pose("sneeze", 3.0)
	beast.press = Vector2(1.10, 0.92)
	glide(beast, "press", Vector2.ONE, 0.5, 0.05, Tween.TRANS_ELASTIC, Tween.EASE_OUT)
	beast.lean = -0.10
	glide(beast, "lean", 0.0, 0.45, 0.10)
	sound("sneeze", 3.0)
	Sound.music(false, 0.05)
	hit(90, 14.0)
	board.slow(0.60, 0.42)
	shout("ACHOOO!", Vector2(268, 850), 0.92, -0.08, 0.50)
	look(1.80, Vector2(262, 1110), 0.10)
	_wind.blow(board, Vector2(212, 1180), 0.62)
	drops(Vector2(208, 1190), Vector2(6, 16), 30, 1.1, null, 1.4)
	var gust := puff(Vector2(215, 1185), Vector2(10, 20), 12, 0.2, Color(0.84, 0.95, 0.92), 0.6, 0.4)
	gust.direction = Vector2(-1.0, -0.45)
	gust.initial_velocity_min = 300.0
	gust.initial_velocity_max = 760.0
	# The whole man bends like a reed.
	man.pose("blown", 1.6)
	man.lean = -0.20
	glide(man, "lean", -0.04, 0.42, 0.10)
	glide(man, "position:x", 146.0, 0.30, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	_hat = Sprite2D.new()
	_hat.texture = croc.helmet.texture
	_hat.region_enabled = true
	_hat.region_rect = croc.helmet.region_rect
	_hat.scale = Vector2.ONE * 0.5
	_hat.position = Vector2(150, 975)
	_hat.material = croc.helmet.material
	croc.shine(true)
	front.add_child(_hat)
	throw(_hat, Vector2(120, 700), 0.5, 40.0, -1.0)
	await wait(0.36)


## --- One thing leads to another ---------------------------------------------------

func _chain() -> void:
	beast.reparent(board.get_node("%Den"), true)
	# The helmet, all the way across.
	look(1.30, Vector2(520, 720), 0.30)
	throw(_hat, HELMET_HIT + Vector2(-20, -56), 0.44, 210.0, 3.0)
	glide(_hat, "scale", Vector2.ONE * 0.9, 0.24)
	sound("whistle", -7.0, 1.5)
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
	glide(man, "position:x", 163.0, 0.35)
	beast.pose("smug", 0.6)
	await wait(0.54)
	_ting(PIN_HIT, 0.84)
	board.pin("lava").pull(760.0, 0.24)
	throw(_rod, Vector2(-520, 560), 0.36, 40.0, -0.25)
	hit(40, 7.0)
	await wait(0.14)
	# Quiet. The camera goes back and stays there. Perhaps that was all.
	look(1.0, Vector2(470, 800), 0.30)
	_hat.hide()
	man.pose("shock", 1.2)
	man.fear = 0.5
	beast.pose("startled", -1.2)
	sound("uh_oh", -5.0)
	glide(board, "daylight", 0.30, 0.6)
	_set_up()
	await wait(0.34)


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
			_small.append(layer)
	# Before the first win its pin is not there yet.
	if board.pin("pan") != null:
		var ring := _loose("pan")
		tower.add_child(ring)
		ring.set_process(false)
		ring.position = board.pin("pan").home() - tower.position
		board.pin("pan").hide()
		_small.append(ring)
	for name_now: String in ["Treasure/ChestShadow", "Light/ChestRays", "Treasure/Chest"]:
		_ruin.take(board.get_node(name_now), _ruin.vault)
	_ruin.vault.move_child(_ruin.column, -1)
	board.get_node("Trench/Floor").hide()
	for mist: Sprite2D in board._mist:
		glide(mist, "modulate:a", 0.0, 0.3)
	(board.get_node("%Den") as Control).size = Vector2(1500, 1400)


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
	await wait(0.24)


## 2. The column beside the treasure leans over and lands on it.
func _column() -> void:
	sound("creak", -2.0)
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
	man.jolt(1.0)
	beast.jolt(0.8)
	await wait(0.28)


## 3. The ledge under it gives in, and all of it goes into the lake.
func _treasure() -> void:
	sound("groan", -2.0, 1.2)
	glide(_ruin.vault, "position:y", _ruin.vault.position.y + 26.0, 0.10)
	glide(_ruin.den_back, "position:y", 1180.0 + 420.0, 0.5, 0.16, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_ruin.hall_right, "position:y", 1184.0 + 640.0, 0.6, 0.18, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.18)
	glide(_ruin.vault, "position:y", _ruin.vault.position.y + 620.0, 0.62, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_ruin.vault, "rotation", 0.10, 0.62)
	await wait(0.24)
	_splash(Vector2(780, Ruin.LAKE), 150.0, 28, 1.15, 3.2)
	sound("splash", 1.0)
	man.jolt(1.4)
	beast.jolt(1.2)
	glide(board, "daylight", 0.55, 0.6)
	glide(_ruin.hall, "modulate", Color(0.55, 0.54, 0.56), 0.6)
	board.knock(9.0)
	await wait(0.34)
	board._rays.hide()


## 4. Now nothing holds the tower. It takes its time, and then it takes everything.
func _tower() -> void:
	var tower := _ruin.tower
	sound("groan", 2.0, 0.8)
	glide(tower, "rotation", 0.075, 0.28)
	_small.append_array(_ruin.feet)
	for i in _small.size():
		_ruin.let_go(_small[i])
		glide(_small[i], "position:y", _small[i].position.y + 760.0, 0.50, 0.06 + 0.05 * (i % 3), Tween.TRANS_QUAD, Tween.EASE_IN)
	board.cue([[0.45, _splash.bind(Vector2(470, Ruin.LAKE), 150.0, 14, 0.6, 2.6)]])
	await wait(0.28)
	glide(tower, "rotation", 0.055, 0.12)
	await wait(0.14)
	sound("fall", -4.0, 0.6)
	# The roof was closed for a thousand years. Now the light comes in.
	glide(board, "daylight", 1.0, 0.9, 0.15)
	glide(_ruin.hall, "modulate", Color(0.92, 0.94, 0.96), 0.9, 0.15)
	for one: Painted in [man, beast]:
		one.look.set_shader_parameter("rim_from", Vector2(7, -7))
		board.create_tween().tween_method(func(t: float) -> void:
			one.light("tone", Color(0.86, 0.82, 0.83).lerp(Color(0.96, 0.98, 1.0), t))
			one.light("rim", Color(0.95, 0.45, 0.14).lerp(Color(0.40, 0.66, 0.72), t))
			one.light("glow", Color(0.20, 0.07, 0.01).lerp(Color.BLACK, t)), 0.0, 1.0, 0.9)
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
	man.jolt(1.7)
	beast.jolt(1.7)
	_splash(Vector2(800, Ruin.LAKE), 190.0, 46, 1.75, 4.6)
	board.cue([[0.16, board.knock.bind(16.0)], [0.34, board.knock.bind(9.0)]])
	_splash(Vector2(560, Ruin.LAKE), 170.0, 16, 0.9, 3.2)
	await wait(0.38)


## 5. The back wall was only standing there out of habit. It falls over backwards.
func _wall() -> void:
	sound("creak", -1.0, 0.7)
	glide(_ruin.hall, "scale:y", 0.96, 0.16)
	glide(_ruin.hall, "scale:y", 0.02, 0.38, 0.22, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_ruin.hall, "modulate", Color(0.62, 0.66, 0.72), 0.38, 0.22)
	await wait(0.58)
	_ruin.hall.hide()
	sound("thud_far", 4.0, 0.7)
	board.knock(12.0)
	man.jolt(1.6)
	beast.jolt(1.4)
	await wait(0.12)
	# The floor of the crocodile goes too. He has seen it coming.
	sound("splash", -3.0, 1.2)
	glide(_ruin.den, "position:y", _ruin.den.position.y + 420.0, 0.40, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(beast, "position:y", beast.position.y + 420.0, 0.40, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	# And half of the ledge that he stands on.
	glide(_ruin.outer, "position:y", _ruin.outer.position.y + 640.0, 0.50, 0.10, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_ruin.outer, "rotation", -0.12, 0.50, 0.10)
	board.cue([[0.20, _splash.bind(Vector2(456, Ruin.LAKE), 150.0, 20, 0.9, 3.5)], [0.40, _splash.bind(Vector2(60, Ruin.LAKE), 60.0, 12, 0.8, 3.0)]])
	await wait(0.44)


## Water thrown up where something goes under, and a little mist that stays low.
func _splash(at: Vector2, wide: float, count: int, speed: float, size: float) -> void:
	drops(at, Vector2(wide, 6), count, speed, null, size)
	puff(at + Vector2(0, -6), Vector2(wide, 4), clampi(count / 5, 3, 10), 0.10, Color(0.80, 0.93, 1.0), 0.35 + size * 0.09, 0.30)


## --- After --------------------------------------------------------------------------

## Quiet. Nothing is left but him, and the ring that was pulled comes back.
func _ring() -> void:
	beast.hide()
	board.extras.hide()
	man.fear = 0.0
	look(1.95, Vector2(300, 1110), 0.45)
	await wait(0.22)
	man.pose("proud", -1.8)
	var hand: Vector2 = front.to_local(man.point(FIST + Vector2(0, -52)))
	var drop := Sprite2D.new()
	drop.texture = miner.ring.texture
	drop.scale = Vector2.ONE * 0.42
	drop.position = Vector2(hand.x, 480)
	front.add_child(drop)
	sound("fall", -8.0, 1.4)
	board.create_tween().tween_property(drop, "position", hand, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.34)
	drop.queue_free()
	var ring := Sprite2D.new()
	ring.texture = miner.ring.texture
	ring.scale = Vector2.ONE * 0.42 / Painted.SIZES.miner
	man.hang(ring, FIST + Vector2(2, -58), true)
	man.jolt(1.2)
	# He has it. That is all that counts.
	sound("ting", 0.0, 1.2)
	sound("proud", -4.0, 1.0, 0.05)
	Fx.sparks(front, hand, Vector2(8, 8), 10, 0.05, 0.6)
	await wait(0.44)
	man.set_meta("ring", ring)


## The pillar is a lift. Going down. Somebody has been waiting there.
func _go_down() -> void:
	man.jolt(0.8)
	sound("lift", 0.0)
	look(1.66, Vector2(366, 1300), 0.85)
	glide(_ruin.pillar, "position:y", _ruin.pillar.position.y + LIFT, 0.85)
	glide(man, "position:y", man.position.y + LIFT, 0.85)
	drops(Vector2(190, Ruin.LAKE), Vector2(80, 3), 8, 0.35, null, 1.6)
	_ripple(190.0, 118.0)
	beast.reparent(board.get_node("Heroes"), true)
	beast.get_parent().move_child(beast, 0)
	beast.shadow(false)
	beast.pose("smug", 0.0)
	_helmet_on("smug")
	beast.position = Vector2(516, Ruin.LAKE + 420.0)
	beast.show()
	glide(beast, "position:y", Ruin.LAKE + 62.0, 0.36, 0.40, Tween.TRANS_BACK, Tween.EASE_OUT)
	board.cue([[0.40, func() -> void:
		sound("surface", -2.0)
		_ripple(524.0, 190.0)
		drops(Vector2(490, Ruin.LAKE), Vector2(150, 4), 22, 0.8, null, 2.0)]])
	await wait(0.86)
	sound("ding", -2.0)
	man.jolt(0.8)
	# Eye to eye. He knows that helmet.
	await wait(0.16)
	man.get_meta("ring").hide()
	man.pose("nervous", 1.4)
	man.fear = 0.6
	sound("gulp", -3.0)
	await wait(0.55)
	# One of them finds it funny.
	beast.pose("laugh", -1.8)
	_helmet_on("laugh")
	sound("croc_laugh")
	for i in 5:
		board.cue([[i * 0.17, beast.jolt.bind(1.1 if i % 2 == 0 else -0.8)]])
	await wait(0.38)
	# The other one looks at whoever pulled that pin.
	man.fear = 0.0
	man.breath = 0.4
	man.pose("blank", 1.0)
	man.shadow(true)
	punchline()
	await wait(0.85)
	# The two stay in the picture above whatever is asked next.
	look(1.45, Vector2(384, 1700), 0.32)
	await wait(0.33)


## He found it in the lake, and it suits him.
func _helmet_on(pose: String) -> void:
	if _worn == null:
		_worn = Sprite2D.new()
		_worn.texture = croc.helmet.texture
		_worn.region_enabled = true
		_worn.region_rect = croc.helmet.region_rect
		_worn.material = croc.helmet.material
		_worn.scale = Vector2(-0.92, 0.92)
		beast.hang(_worn, CROWN[pose])
	_worn.position = CROWN[pose]
	_worn.rotation = TILT[pose]


## The lake closes around something that stands in it.
func _ripple(x: float, wide: float) -> void:
	var rings := Ripple.new()
	rings.wide = wide
	rings.position = Vector2(x, Ruin.LAKE + 9.0)
	rings.z_index = 5
	front.add_child(rings)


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
				var white := Color(0.92, 1.0, 0.96, 0.50 * fade)
				var clear := Color(white, 0.0)
				var side := way.orthogonal() * (1.6 + 1.7 * (i % 3))
				var middle := _from + way * lerpf(tail, head, 0.62)
				draw_polygon([_from + way * tail, middle + side, _from + way * head, middle - side], [clear, white, clear, white])


## Slow flat rings on the water.
class Ripple:
	extends Node2D

	var wide := 100.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.10))
		for i in 3:
			var share := fposmod(_t * 0.45 + i / 3.0, 1.0)
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			for j in 33:
				# Only the near side, the far one is behind whatever stands in the water.
				var turn := -0.12 + j / 32.0 * (PI + 0.24)
				points.append(Vector2.from_angle(turn) * wide * (1.0 + share * 0.45))
				colors.append(Color(0.55, 0.85, 0.95, 0.42 * (1.0 - share) * minf(share * 5.0, 1.0) * clampf(sin(turn) * 2.2, 0.0, 1.0)))
			draw_polyline_colors(points, colors, 16.0, true)
