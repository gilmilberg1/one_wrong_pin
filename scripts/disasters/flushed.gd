class_name Flushed
extends Disaster
## Water first. The lava sets, the way down is blocked, and for a long moment
## nothing happens at all. Then the plug pops out like a cork, onto the crocodile,
## and the whole room does what a bowl does when somebody pulls the handle. Both
## come up again in the lake outside, and neither wants to talk about it.

const FLOOD := preload("res://shaders/flood.gdshader")
const ROOM: PackedVector2Array = [Vector2(74, 930), Vector2(866, 930), Vector2(866, 1206), Vector2(648, 1208), Vector2(648, 1402), Vector2(270, 1402), Vector2(270, 1208), Vector2(74, 1206)]
## The same room, open at the top. Nobody can be seen outside of it.
const SHAFT: PackedVector2Array = [Vector2(74, 300), Vector2(866, 300), Vector2(866, 1206), Vector2(648, 1208), Vector2(648, 1402), Vector2(270, 1402), Vector2(270, 1208), Vector2(74, 1206)]
const BOTTOM := 1402.0
const DRAIN := Vector2(456, 1380)
const LAKE := 1548.0

var _basin: Polygon2D
var _flood: Polygon2D
var _water: ShaderMaterial
var _pool: Control
var _shore: Line2D
var _shade: Sprite2D
var _turning := 0.0
var _pace := 0.0


func rehearse(on: Level13) -> void:
	super(on)
	_make_flood()
	_water.set_shader_parameter("surface", 1000.0)
	_make_lake()


func _process(delta: float) -> void:
	super(delta)
	if _water != null:
		_turning += delta * _pace
		_water.set_shader_parameter("spin", _turning)
	if _shore != null:
		var points := PackedVector2Array()
		for i in 25:
			points.append(Vector2(300.0 + i * 27.0, LAKE + 3.5 * sin(board._clock * 3.4 + i * 0.9) + 2.0 * sin(board._clock * 5.1 - i * 1.7)))
		_shore.points = points


func _play() -> void:
	await _jam()
	await _wait_for_it()
	await _pop()
	await _whirl()
	await _come_up()


## The lava sets under the water, with all the noise and steam that belongs to it.
func _jam() -> void:
	board.pin("water").pull(860.0, 0.30)
	board._water_plug.play()
	glide(board._water, "modulate:a", 0.0, 0.14)
	var rock: ShaderMaterial = board._plug.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	sound("water_pour", -3.0)
	sound("hiss", 0.0, 1.0, 0.30)
	sound("stone_set", -4.0, 1.0, 0.75)
	board.cue([
		[0.02, func() -> void: miner.feel(Miner.Mood.ALARM)],
		[0.10, func() -> void: croc.head_move = Vector2(2, -8)],
		[0.34, func() -> void:
			board._plug.show()
			board.knock(5.0)
			board._embers.emitting = false
			puff(Vector2(470, 610), Vector2(150, 24), 26, 1.0, Color(0.93, 0.97, 1.0), 1.15, 1.0, board._steam)],
		[1.20, func() -> void: board._lava.hide()],
	])
	glide(rock, "shader_parameter/cool", 1.0, 1.0, 0.30)
	glide(rock, "shader_parameter/glow", 0.15, 1.1, 0.7)
	board._heat(0.0, 1.0, 0.4, "funnel")
	glide(board._haze, "modulate", Color.BLACK, 0.8, 0.3)
	await wait(1.12)


## Nobody breathes. A drop falls on a nose.
func _wait_for_it() -> void:
	Sound.music(false, 0.15)
	miner.feel(Miner.Mood.CALM)
	miner.says = "oh"
	miner.lids = 0.0
	miner.stare = Vector2(7, -6)
	glide(miner, "tall", 0.7, 0.4)
	croc.mood = Crocodile.Mood.SMUG
	croc.bored = 1.0
	croc.lid = 0.0
	croc.gaze = Vector2(-1, -6)
	glide(croc, "jaw", 1.0, 0.5)
	look(1.22, Vector2(430, 1030), 1.2)
	await wait(0.50)
	_drop(0.30)
	await wait(0.32)
	croc.lid = 1.0
	sound("plip", 0.0)
	await wait(0.12)
	croc.lid = 0.0
	croc.gaze = Vector2(-7, 4)
	await wait(0.36)
	croc.gaze = Vector2(-1, -7)
	# It gives a little. They both know now.
	sound("crack", -1.0)
	buzz(30, 0.5)
	board.knock(3.0)
	glide(board._plug, "position:y", board._plug.position.y + 9.0, 0.05)
	puff(Vector2(470, 896), Vector2(110, 3), 7, 0.08, Color(0.62, 0.58, 0.54), 0.45, -0.4, board._steam)
	miner.eyes = 1.3
	await wait(0.34)
	croc.gaze = Vector2(1, 1)
	glide(croc, "eye", 1.45, 0.10)
	glide(croc, "pupil", 0.5, 0.10)
	miner.stare = Vector2.ZERO
	glide(miner, "eyes", 1.65, 0.10)
	glide(miner, "pupils", 0.5, 0.10)
	sound("uh_oh", -1.0)
	look(1.5, Vector2(400, 1140), 0.12, Tween.TRANS_EXPO)
	await wait(0.62)


func _drop(seconds: float) -> void:
	var drop := Ui.picture(preload("res://art/shared/miner/sweat.png"), Vector2(330, 905), 1.5)
	drop.modulate = Color(0.75, 1.1, 1.3)
	board._steam.add_child(drop)
	glide(drop, "position:y", 1246.0, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	board.cue([[seconds, func() -> void:
		drop.queue_free()
		drops(Vector2(330, 1246), Vector2(3, 2), 7, 0.35)]])


func _pop() -> void:
	look(1.12, Vector2(456, 1060), 0.14)
	sound("cork", 1.0)
	board.pin("lava").pull(760.0, 0.16)
	var plug: Sprite2D = board._plug
	glide(plug, "position:y", 736.0 + 398.0, 0.24, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.23)
	croc.jaw = 0.75
	croc.gaze = Vector2(0, 0)
	croc.eye = 1.8
	croc.pupil = 0.4
	glide(croc, "flat", 1.0, 0.05)
	sound("bonk", 2.0)
	buzz(110)
	board.knock(13.0)
	shout("BONK!", Vector2(470, 1010), 1.25, -0.10, 0.36)
	puff(Vector2(456, 1330), Vector2(170, 10), 14, 0.08, Color(0.66, 0.60, 0.54), 0.8)
	miner.feel(Miner.Mood.SHOUT)
	miner.says = ""
	miner.gape = 1.6
	await wait(0.30)
	# And then all the water.
	_make_flood()
	sound("flood", 0.0)
	buzz(500, 0.35)
	glide(board._water_plug, "position:y", 1000.0, 0.45, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	board._water_plug.fade_out(0.45)
	board._water_drop.position.y = 420.0
	board._water_drop.play()
	board.cue([[1.0, func() -> void: board._water_drop.fade_out(0.4)]])
	board._simmer = null
	hand_over(croc, _basin)
	hand_over(miner, _basin)
	var tail := Ui.picture(preload("res://art/level_109/tail.png"), Vector2(302, -22))
	tail.centered = false
	tail.offset = Vector2(0, -55)
	croc.add_child(tail)
	croc.move_child(tail, 0)
	# Up with the water, paddling.
	_rise(1010.0, 0.72)
	drops(Vector2(456, 1180), Vector2(150, 10), 34, 1.1)
	await wait(0.16)
	glide(croc, "flat", 0.0, 0.5, 0.0, Tween.TRANS_ELASTIC, Tween.EASE_OUT)
	glide(plug, "modulate:a", 0.0, 0.3)
	croc.scramble = 0.8
	glide(croc, "position", Vector2(520, 1130), 0.55)
	glide(croc, "jaw", -0.2, 0.2)
	miner.sprint = 2.6
	glide(miner, "position", Vector2(210, 1096), 0.55)
	board._miner_shadow.hide()
	await wait(0.56)


func _rise(to: float, seconds: float, delay := 0.0) -> void:
	glide(_water, "shader_parameter/surface", to, seconds, delay)


## Round and round, smaller and smaller, and gone.
func _whirl() -> void:
	look(1.0, Vector2(456, 1100), 0.4)
	board.pin("gate").pull(330.0, 0.26)
	glide(self, "_pace", 15.0, 0.5)
	glide(_water, "shader_parameter/whirl", 1.0, 0.6, 0.05)
	sound("flush", 1.0)
	buzz(900, 0.45)
	var long := 1.95
	_rise(1130.0, 0.9, 0.2)
	_rise(BOTTOM, 0.75, 1.25)
	_carry_round(miner, PI, long, miner.size, -60.0)
	_carry_round(croc, 0.0, long, 1.0, 10.0)
	miner.stare = Vector2.INF
	sound("yell_round", -2.0)
	await wait(long)
	miner.hide()
	croc.hide()
	sound("glorp", 1.0)
	buzz(60)
	drops(DRAIN + Vector2(0, -6), Vector2(8, 3), 16, 0.6)
	glide(self, "_pace", 0.0, 0.2)
	await wait(0.10)
	_flood.hide()
	await wait(0.36)
	_drop(0.34)
	await wait(0.34)
	sound("plip", -3.0, 0.85)
	await wait(0.34)


## One of the two on his way round the funnel and down.
func _carry_round(who: Node2D, start: float, seconds: float, size: float, lift: float) -> void:
	var from := who.position
	var turn := board.create_tween()
	turn.tween_method(func(t: float) -> void:
		var a := start + TAU * 3.4 * (t * 0.55 + t * t * 0.45)
		var wide := lerpf(250.0, 12.0, smoothstep(0.1, 0.95, t))
		var water: float = _water.get_shader_parameter("surface")
		var sink := smoothstep(0.35, 1.0, t)
		var at := Vector2(DRAIN.x + cos(a) * wide, lerpf(water + 86.0 + lift + sin(a) * 26.0, DRAIN.y, sink * sink))
		who.position = from.lerp(at, minf(t * 7.0, 1.0))
		var near := 1.0 + 0.16 * sin(a)
		var small := lerpf(1.0, 0.10, pow(sink, 1.6))
		if who is Clown:
			who.scale = Vector2.ONE * size * near * small
			who.facing = 1.0 if sin(a) < 0.0 else -1.0
			who.spin = sin(a * 1.0) * 0.5 + t * t * 9.0
		else:
			who.modulate = Color(0.86, 0.93, 1.0)
			who.rotation = sin(a) * 0.35 + t * t * 7.0
			who.head_move = Vector2(0, -20)
			croc.shrink = near * small, 0.0, 1.0, seconds)


func _make_flood() -> void:
	_basin = Polygon2D.new()
	_basin.polygon = SHAFT
	_basin.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	front.add_child(_basin)
	_flood = Polygon2D.new()
	_flood.polygon = ROOM
	_water = ShaderMaterial.new()
	_water.shader = FLOOD
	_water.set_shader_parameter("grain", Pool.WATER)
	_water.set_shader_parameter("bottom", BOTTOM)
	_water.set_shader_parameter("surface", BOTTOM - 40.0)
	_water.set_shader_parameter("whirl", 0.0)
	_flood.material = _water
	front.add_child(_flood)


## The lake in front of the tower, as far as somebody can come out of it: what is
## below its surface is cut off, and the surface itself is a dark moving edge.
func _make_lake() -> void:
	_pool = Control.new()
	_pool.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_pool.clip_contents = true
	_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pool.position = Vector2(-400, 0)
	_pool.size = Vector2(1741, LAKE)
	front.add_child(_pool)
	_shore = Line2D.new()
	_shore.width = 7.0
	_shore.default_color = Color(0.55, 0.90, 1.0, 0.9)
	_shore.gradient = Fx._ramp([[0.0, Color(0.55, 0.9, 1.0, 0.0)], [0.14, Color(0.75, 0.97, 1.0, 0.95)], [0.86, Color(0.55, 0.9, 1.0, 0.8)], [1.0, Color(0.55, 0.9, 1.0, 0.0)]])
	_shade = Ui.picture(preload("res://art/shared/glow_soft.png"), Vector2(560, LAKE + 26))
	_shade.scale = Vector2(0.1, 0.1)
	_shade.modulate = Color(0.0, 0.03, 0.07, 0.95)
	front.add_child(_shade)
	front.add_child(_shore)
	_shore.modulate.a = 0.0


## Water that somebody spits: an arc whose head runs ahead and whose tail follows.
func _spit(from: Vector2, seconds: float) -> void:
	var jet := Line2D.new()
	jet.width = 15.0
	jet.width_curve = Fx._curve([[0.0, 0.55], [0.7, 1.0], [1.0, 1.5]])
	jet.default_color = Color(0.66, 0.93, 1.0, 0.92)
	jet.begin_cap_mode = Line2D.LINE_CAP_ROUND
	jet.end_cap_mode = Line2D.LINE_CAP_ROUND
	jet.joint_mode = Line2D.LINE_JOINT_ROUND
	front.add_child(jet)
	var arc := func(t: float) -> Vector2: return from + Vector2(-330.0 * t, -190.0 * t + 640.0 * t * t)
	var land := 0.72
	var tween := board.create_tween()
	tween.tween_method(func(t: float) -> void:
		var points := PackedVector2Array()
		var tail := maxf(0.0, (t - seconds) / 0.42) * land
		var head := minf(t / 0.42, 1.0) * land
		for i in 15:
			points.append(arc.call(lerpf(minf(tail, head), head, i / 14.0)) + Vector2(0, sin(t * 40.0 + i) * 1.6))
		jet.points = points, 0.0, seconds + 0.42, seconds + 0.42)
	tween.tween_callback(jet.queue_free)
	for i in 5:
		board.cue([[0.42 + i * seconds / 5.0, func() -> void: drops(arc.call(land), Vector2(10, 2), 6, 0.45)]])


func _come_up() -> void:
	_make_lake()
	look(1.75, Vector2(560, 1430), 0.8)
	for i in 5:
		board.cue([[i * 0.13, func() -> void:
			sound("bubble", -3.0, 0.9 + i * 0.08)
			drops(Vector2(400 + (i * 53) % 120, LAKE), Vector2(12, 2), 5, 0.42)]])
	await wait(0.62)
	croc.modulate = Color.WHITE
	croc.shrink = 1.0
	croc.scramble = 0.0
	croc.head_move = Vector2.ZERO
	croc.rotation = 0.0
	croc.flat = 0.0
	croc.jaw = 1.0
	croc.lid = 0.55
	croc.eye = 1.0
	croc.pupil = 1.0
	croc.gaze = Vector2(-1, 1)
	croc.reparent(_pool, false)
	croc.position = Vector2(400 + 520, LAKE + 270)
	croc.show()
	miner.reparent(croc.crown, false)
	miner.position = Vector2(0, 8)
	miner.scale = Vector2.ONE * 0.54
	miner.freeze_legs()
	miner.spin = 0.0
	miner.facing = -1.0
	miner.tall = 0.0
	miner.feel(Miner.Mood.SOOTY)
	miner.says = "oh"
	miner.gape = 0.8
	miner.lids = 0.45
	miner.eyes = 1.12
	miner.pupils = 0.8
	miner.stare = Vector2.ZERO
	miner.show()
	sound("surface", 0.0)
	buzz(60, 0.6)
	drops(Vector2(470, LAKE), Vector2(170, 4), 30, 0.9)
	glide(croc, "position:y", LAKE + 46.0, 0.42, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(_shore, "modulate:a", 1.0, 0.2)
	glide(_shade, "scale", Vector2(2.5, 0.26), 0.35)
	await wait(0.86)
	# He has swallowed some of it.
	miner.lids = 0.3
	sound("squirt", 0.0)
	_spit(front.to_local(miner.to_global(Vector2(-52, -226))), 0.62)
	miner.gape = 1.1
	# It lands on somebody's nose.
	await wait(0.40)
	croc.lid = 1.0
	glide(croc, "head_turn", -0.05, 0.1)
	await wait(0.42)
	miner.gape = 0.8
	miner.lids = 1.0
	await wait(0.12)
	miner.lids = 0.45
	miner.says = "sad"
	await wait(0.24)
	# The crocodile rolls his eye up to him, and back to us.
	glide(croc, "head_turn", 0.0, 0.3)
	croc.lid = 0.25
	croc.gaze = Vector2(7, -4)
	await wait(0.44)
	croc.gaze = Vector2(-1, 1)
	croc.lid = 1.0
	sound("sigh", -2.0)
	await wait(0.14)
	croc.lid = 0.6
	await wait(0.42)
	look(1.0, Vector2(560, 1430), 0.35)
	await wait(0.22)
