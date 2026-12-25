class_name BonusHero
extends Node2D
## The painted hero of a bonus room and how frightened it is. A room says how near
## the danger is, from 0 to 1, and this node turns that into six stages that can be
## told apart on a phone: another pose where one is painted, a wider face, sweat,
## trembling, hops, running about, and cries. It only shows and decides nothing.
##
## A painted pose lies in art/bonus/pose_NAME_1.png to _6.png, see POSES and
## poses() in tools/bonus/paint.py. Without them the one painted figure plays all
## stages with its warped face.

## What the six poses of a sheet are, in its order.
const POSES := ["worried", "nervous", "frightened", "panic", "terror", "joy"]
## Danger at which each stage begins: worried, nervous, frightened, panic, terror.
const STAGES := [0.12, 0.30, 0.48, 0.66, 0.82]
const CRIES := ["", "", "", "OH NO!", "HELP!", "AAAAH!"]
const JOY := 6
const S := 941.0 / 756.0

## miner or scout.
var figure := "miner"
## Room to run to each side, in units. A basket has little, a beach has more.
var room := 14.0
## Where the danger comes from, as seen from the hero.
var threat := Vector2(0, 1)
## 0 calm, 1 to 5 more and more afraid, 6 happy.
var stage := 0

var body := Sprite2D.new()
var look := ShaderMaterial.new()
var _plain: Texture2D
var _foot := Vector2.ZERO
var _seated := false
var _poses: Array[Texture2D] = []
var _turn := Node2D.new()
## Sweat that flies off to the left and to the right of the head.
var _drops: Array[CPUParticles2D] = []
var _bubble := Bubble.new()
var _marks := Marks.new()
var _fear := 0.0
var _start := 0.0
var _time := 0.0
var _punch := 0.0
var _said := 0.0
var _still := false
## Height of the figure in units, for whatever hangs above its head.
var _tall := 100.0


## art is the painted figure, foot the point of it that stays put, in its own pixels.
## features are the eyes and the mouth: x, y and radius in pixels each.
func build(called: String, art: Texture2D, foot: Vector2, features: Array) -> void:
	figure = called
	_plain = art
	_foot = foot
	_seated = room <= 30.0
	add_child(_turn)
	_turn.add_child(_marks)
	body.centered = false
	body.texture = art
	body.offset = -foot
	body.scale = Vector2.ONE * S
	look.shader = load("res://shaders/bonus/actor.gdshader")
	for i in 3:
		look.set_shader_parameter(["eye_a", "eye_b", "mouth"][i], features[i])
	look.set_shader_parameter("soot_from", 0.0)
	body.material = look
	_turn.add_child(body)
	_tall = foot.y * S
	for i in POSES.size():
		var path := "res://art/bonus/pose_%s_%d.png" % [figure, i + 1]
		if ResourceLoader.exists(path):
			_poses.append(load(path))
	if _poses.size() != POSES.size():
		_poses.clear()
	for side: float in [-1.0, 1.0]:
		_drops.append(_sweat(side))
	add_child(_bubble)
	_bubble.hide()
	_marks.tall = _tall


func has_poses() -> bool:
	return not _poses.is_empty()


func reset() -> void:
	_fear = 0.0
	_start = 0.0
	_said = 0.0
	_still = false
	for p in _drops:
		p.restart()
	_sweats(false)
	_bubble.hide()
	_enter(0)
	_punch = 0.0


## Called every frame while the danger grows.
func fear(danger: float) -> void:
	_fear = danger
	if stage == JOY or _still:
		return
	var next := 0
	for i in STAGES.size():
		# A stage holds on a little, so that it cannot flicker at its edge.
		if danger + _start * 0.10 >= STAGES[i] - (0.03 if stage > i else 0.0):
			next = i + 1
	if next != stage:
		_enter(next)


## A pull went wrong: a start, and for a moment one stage more.
func startle() -> void:
	_start = 1.0
	_punch = maxf(_punch, 0.7)


func rejoice() -> void:
	_enter(JOY)
	_say("PHEW!", 1.6)


## How far the figure stands from its place now, for its shadow.
func aside() -> float:
	return _turn.position.x


## The danger is here. Nothing is shown that hurts: the figure freezes as it is.
func give_up() -> void:
	_still = true
	_sweats(false)
	_bubble.hide()


func _sweat(side: float) -> CPUParticles2D:
	var head := minf(_tall, 150.0)
	var p := CPUParticles2D.new()
	p.texture = _drop()
	p.position = Vector2(side * head * 0.34, -_tall + head * 0.34)
	p.amount = 6
	p.lifetime = 0.7
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(4, head * 0.12)
	p.direction = Vector2(side, -0.8)
	p.spread = 24.0
	p.gravity = Vector2(0, 620)
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 240.0
	p.particle_flag_align_y = true
	p.scale_amount_min = head / 230.0
	p.scale_amount_max = head / 150.0
	p.color_ramp = Fx._ramp([[0.0, Color.WHITE], [0.75, Color.WHITE], [1.0, Color(1, 1, 1, 0)]])
	p.emitting = false
	add_child(p)
	return p


func _sweats(on: bool, pace := 1.0) -> void:
	for p in _drops:
		p.emitting = on
		p.speed_scale = pace


func _enter(next: int) -> void:
	var more := next > stage
	stage = next
	_punch = 1.0 if more else 0.3
	if has_poses():
		body.texture = _poses[clampi(next - 1, 0, 5)] if next > 0 else _plain
		if next > 0:
			var size := body.texture.get_size()
			# A miner from the waist up sits deeper in the basket than he is painted.
			var sink := maxf(_poses[0].get_height() - _foot.y - 14.0, 0.0) if _seated else 0.0
			body.offset = Vector2(-size.x * 0.5, sink - size.y)
			_tall = (size.y - sink) * S
		else:
			body.offset = -_foot
			_tall = _foot.y * S
		_marks.tall = _tall
	_sweats(next >= 2 and next < JOY and not Fx.calm, [1.0, 1.0, 0.7, 1.0, 1.4, 1.8, 1.0][next])
	if next < CRIES.size() and CRIES[next] != "" and more:
		_say(CRIES[next], 1.5)


func _say(words: String, seconds: float) -> void:
	_bubble.say(words)
	_said = seconds


func _process(delta: float) -> void:
	delta = minf(delta, 0.12)
	_time += delta
	_start = move_toward(_start, 0.0, delta * 1.1)
	_punch = move_toward(_punch, 0.0, delta * 3.2)
	_said -= delta
	if _said <= 0.0 and _bubble.visible:
		_bubble.hide()
	# From the panic on the cries come again and again.
	if stage in [4, 5] and not _still and _said < (-0.9 if stage == 4 else -0.35):
		_say(CRIES[stage], 1.1)
	var much := 0.25 if Fx.calm else 1.0
	# Whoever sits in something cannot jump out of it.
	var high := 0.42 if _seated else 1.0
	var at := Vector2.ZERO
	var lean := 0.0
	var size := Vector2.ONE
	var facing := 1.0
	var t := _time
	if _still:
		pass
	elif stage == JOY:
		var hop := absf(sin(t * 7.0))
		at.y = -hop * minf(_tall * 0.28, 46.0) * high * much
		size = Vector2(1.0 - 0.06 * hop, 1.0 + 0.10 * hop)
		lean = sin(t * 7.0) * 0.10 * much
	else:
		var tremble: float = [0.0, 0.0, 1.6, 2.4, 2.6, 4.0][stage]
		at += Vector2(sin(t * 71.0), sin(t * 83.0) * 0.6) * tremble * much
		match stage:
			1:
				# Looks over to it, and quickly away again.
				lean = (0.09 * threat.x + 0.05 * sin(t * 2.6)) * signf(sin(t * 1.7) + 0.4) * much
				at.y = -absf(sin(t * 2.6)) * 3.0
			2:
				lean = -0.05 * threat.x + sin(t * 5.0) * 0.05 * much
				size.y = 1.0 + sin(t * 10.0) * 0.02
			3:
				var hop := absf(sin(t * 5.2))
				at += Vector2(-threat.x * room * 0.5, -hop * 13.0 * high) * much
				lean = -0.12 * threat.x + sin(t * 5.2) * 0.09 * much
				size = Vector2(1.0 - 0.05 * hop, 1.0 + 0.07 * hop)
			4:
				# To and fro, there is nowhere to go.
				var way := sin(t * 3.4)
				var hop := absf(sin(t * 10.2))
				at += Vector2(way * room, -hop * 17.0 * high) * much
				facing = signf(cos(t * 3.4))
				lean = 0.10 * facing * much
				size = Vector2(1.02 - 0.06 * hop, 1.0 + 0.09 * hop)
			5:
				var hop := absf(sin(t * 8.6))
				at += Vector2(sin(t * 4.3) * room * 0.55, -hop * 30.0 * high) * much
				facing = signf(sin(t * 2.9)) if not has_poses() else 1.0
				lean = sin(t * 13.0) * 0.16 * much
				size = Vector2(1.08 - 0.12 * hop, 1.05 + 0.16 * hop)
	size *= 1.0 + 0.22 * sin(_punch * PI) * (1.0 if stage < JOY else 0.6)
	_turn.position = at
	for i in 2:
		_drops[i].position = Vector2(at.x + (i * 2 - 1) * minf(_tall, 150.0) * 0.34, -_tall + minf(_tall, 150.0) * 0.34)
	_turn.rotation = lean
	_turn.scale = Vector2(size.x * facing, size.y)
	_marks.level = 0.0 if _still or stage == JOY else [0.0, 0.0, 0.0, 0.5, 0.8, 1.0][stage]
	_bubble.position = Vector2(at.x * 0.4, -_tall - 26.0 + at.y * 0.3)
	var wide: float = [0.0, 0.25, 0.45, 0.72, 0.9, 1.0, 0.35][stage]
	look.set_shader_parameter("wide", 0.0 if has_poses() else lerpf(0.0, 1.0, wide))
	look.set_shader_parameter("gape", 0.0 if has_poses() else [0.0, 0.0, 0.25, 0.75, 0.85, 1.0, 0.5][stage] * (0.86 + 0.14 * sin(t * 17.0)))
	look.set_shader_parameter("pale", [0.0, 0.0, 0.08, 0.16, 0.24, 0.32, 0.0][stage])


## One drop of sweat with a dark rim, so that it shows on sky, sand and lava.
static func _drop() -> Texture2D:
	var item := Image.create(24, 34, false, Image.FORMAT_RGBA8)
	for y in 34:
		for x in 24:
			var p := Vector2(x + 0.5 - 12.0, y + 0.5 - 22.0)
			var wide := 8.5 if p.y >= 0.0 else 8.5 * (1.0 + p.y / 19.0)
			var d := p.length() - 8.5 if p.y >= 0.0 else absf(p.x) - maxf(wide, 0.0)
			var tone := Color(0.72, 0.93, 1.0).lerp(Color.WHITE, smoothstep(3.5, 1.5, p.distance_to(Vector2(-3, -1))))
			tone = tone.lerp(Color(0.05, 0.30, 0.52), smoothstep(-1.6, 0.0, d))
			item.set_pixel(x, y, Color(tone, 1.0 - smoothstep(0.6, 2.0, d)))
	return ImageTexture.create_from_image(item)


## A cry in a white balloon, big enough to read on a phone.
class Bubble:
	extends Node2D

	var _words := Ui.label("", 40, Color(0.75, 0.10, 0.04), HORIZONTAL_ALIGNMENT_CENTER, 300.0)
	var _wide := 100.0
	var _age := 0.0

	func _init() -> void:
		_words.label_settings = LabelSettings.new()
		_words.label_settings.font = Ui.FONT
		_words.label_settings.font_size = 40
		_words.label_settings.font_color = Color(0.75, 0.10, 0.04)
		_words.text_direction = Control.TEXT_DIRECTION_LTR
		Ui.place(_words, Vector2(0, -36))
		add_child(_words)
		z_index = 5

	func say(text: String) -> void:
		_words.text = text
		_wide = Ui.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x * 0.5 + 24.0
		_age = 0.0
		show()
		queue_redraw()

	func _process(delta: float) -> void:
		_age += delta
		scale = Vector2.ONE * minf(1.0, 0.4 + _age * 6.0) * (1.0 + 0.04 * sin(_age * 26.0) * float(not Fx.calm))

	func _draw() -> void:
		var tail := PackedVector2Array([Vector2(-16, -10), Vector2(16, -10), Vector2(-3, 22)])
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(1, 0.99, 0.95)
		plate.border_color = Color(0.20, 0.09, 0.03)
		plate.set_border_width_all(5)
		plate.set_corner_radius_all(30)
		plate.draw(get_canvas_item(), Rect2(-_wide, -68, _wide * 2.0, 62))
		draw_colored_polygon(tail, plate.bg_color)
		draw_polyline(PackedVector2Array([tail[0] + Vector2(0, 3), tail[2], tail[1] + Vector2(0, 3)]), plate.border_color, 5.0, true)


## Short strokes round the head, as in a comic.
class Marks:
	extends Node2D

	var tall := 100.0
	var level := 0.0
	var _time := 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		if level <= 0.0:
			return
		var middle := Vector2(0, -tall + minf(tall * 0.42, 62.0))
		for i in 9:
			var a := lerpf(-PI * 1.02, PI * 0.02, i / 8.0)
			var beat := 0.5 + 0.5 * sin(_time * 15.0 + i * 1.9)
			var way := Vector2(cos(a), sin(a))
			var from := minf(tall * 0.58, 78.0) + 6.0 * beat
			var tint := Color(1.0, 1.0, 0.94, level * (0.55 + 0.45 * beat))
			draw_line(middle + way * from, middle + way * (from + 20.0 * level * (0.6 + beat * 0.6)), Color(0.25, 0.10, 0.02, tint.a * 0.45), 7.0, true)
			draw_line(middle + way * from, middle + way * (from + 19.0 * level * (0.6 + beat * 0.6)), tint, 4.0, true)
