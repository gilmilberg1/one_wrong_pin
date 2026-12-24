class_name Pin
extends Node2D
## One golden pull pin. The node sits on the ring centre and its local +X axis
## points from the ring toward the far end of the rod, so pulling the pin is a
## move along local -X. The rod is cropped to length, never stretched.

## Pixel layout of a painted pin. All values are texture pixels along the rod.
const KITS := {
	"rod": {
		"texture": preload("res://art/shared/pin_long.png"), "flip": true,
		"ring": Vector2(612.0, 67.3), "ring_radius": 59.5,
		"head": Vector2(488.0, 678.0), "rod": Vector2(30.0, 488.0), "foot": Vector2(0.0, 30.0),
	},
	"gate": {
		"texture": preload("res://art/shared/pin_gate.png"), "flip": false,
		"ring": Vector2(59.1, 59.1), "ring_radius": 50.0,
		"head": Vector2(0.0, 130.0), "rod": Vector2(130.0, 430.0), "foot": Vector2(430.0, 482.0),
	},
}

## Semantic ID, identical to the ID used by the rules and by pins.json.
var pin_id := ""
## Painted ring radius in board units.
var ring_radius := 0.0
var _kit: Dictionary
var _art_scale := 1.0
var _length := 0.0
var _home := Vector2.ZERO
var _out := Vector2.ZERO
var _slide := 0.0
var _shine := 0.0
var _held := false
var _hint := 0.0
var _time := 0.0
var _look := ShaderMaterial.new()
var pulled := false


## Place the pin from a [ring_x, ring_y, tip_x, tip_y] tuple in board units.
func setup(id: String, tuple: Array, kit_name: String, art_scale: float) -> void:
	pin_id = id
	name = "Pin_" + id
	_kit = KITS[kit_name]
	_art_scale = art_scale
	ring_radius = float(_kit.ring_radius) * art_scale
	var ring := Vector2(tuple[0], tuple[1])
	var tip := Vector2(tuple[2], tuple[3])
	position = ring
	rotation = (tip - ring).angle()
	_length = ring.distance_to(tip)
	_home = ring
	_out = (ring - tip).normalized()
	_look.shader = preload("res://shaders/pin.gdshader")
	material = _look
	queue_redraw()


## Ring centre at rest, the point fingers aim at.
func home() -> Vector2:
	return _home


## A pin that sits in something moving goes along with it, ring and touch target.
func carry(offset: Vector2) -> void:
	_home += offset
	position += offset


## Unit vector a finger must follow to pull this pin.
func pull_direction() -> Vector2:
	return _out


## Finger down or up. A held ring lights up and gives a little.
func hold(on: bool) -> void:
	_held = on
	if not on and not pulled:
		create_tween().tween_property(self, "_slide", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Let a held pin follow the finger a short way before it comes loose.
func follow(outward: float) -> void:
	if not pulled:
		_slide = clampf(outward * 0.6, -3.0, 26.0)


## Slide out along the rod and leave the board. Clears the shaft in about 180 ms.
func pull(distance: float, seconds: float) -> void:
	pulled = true
	_held = false
	_hint = 0.0
	_shine = 1.0
	var tween := create_tween()
	tween.tween_property(self, "_slide", distance, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(hide)


## Pulse the ring for a few seconds as a hint.
func pulse_hint(seconds := 2.6) -> void:
	_hint = seconds


## One slow beat of light, an invitation rather than a hint.
func beckon() -> void:
	if not pulled and _hint <= 0.0:
		_time = 0.0
		_hint = TAU / 7.0


func is_hinted() -> bool:
	return _hint > 0.0


func _process(delta: float) -> void:
	_time += delta
	_hint = maxf(0.0, _hint - delta)
	var beat := 0.0
	if _hint > 0.0:
		beat = 0.5 - 0.5 * cos(_time * 7.0)
	var target := 0.55 if _held else (0.25 + 0.75 * beat if _hint > 0.0 else 0.0)
	_shine = lerpf(_shine, 1.0 if pulled else target, 1.0 - exp(-delta * 20.0))
	_look.set_shader_parameter("shine", _shine)
	position = _home + _out * (_slide + beat * 7.0)


## Draw foot, rod and head as three crops of the same painted pin.
func _draw() -> void:
	if _kit.is_empty():
		return
	if _kit.flip:
		_draw_horizontal()
	else:
		_draw_vertical()


## The long pin is painted lying down with its ring on the right.
func _draw_horizontal() -> void:
	var texture: Texture2D = _kit.texture
	var height := float(texture.get_height())
	var ring: Vector2 = _kit.ring
	# Keep the painted light on top of the rod for both pull directions.
	var pointing_left := absf(wrapf(rotation, -PI, PI)) > PI * 0.5
	var turn := PI if pointing_left else 0.0
	var mirror := 1.0 if pointing_left else -1.0
	draw_set_transform(Vector2.ZERO, turn, Vector2(mirror, 1.0) * _art_scale)
	var tip_x := ring.x - _length / _art_scale
	var foot: Vector2 = _kit.foot
	var rod: Vector2 = _kit.rod
	var head: Vector2 = _kit.head
	var foot_w := foot.y - foot.x
	_crop(texture, Rect2(foot.x, 0, foot_w, height), Vector2(tip_x, 0) - ring)
	var x := tip_x + foot_w
	while x < head.x - 0.01:
		var w := minf(rod.y - rod.x, head.x - x)
		_crop(texture, Rect2(rod.x, 0, w, height), Vector2(x, 0) - ring)
		x += w
	_crop(texture, Rect2(head.x, 0, head.y - head.x, height), Vector2(head.x, 0) - ring)


## The gate pin is painted standing up with its ring on top.
func _draw_vertical() -> void:
	var texture: Texture2D = _kit.texture
	var width := float(texture.get_width())
	var ring: Vector2 = _kit.ring
	draw_set_transform(Vector2.ZERO, -PI * 0.5, Vector2.ONE * _art_scale)
	var foot: Vector2 = _kit.foot
	var rod: Vector2 = _kit.rod
	var head: Vector2 = _kit.head
	var end := ring.y + _length / _art_scale
	var rod_h := maxf(0.0, end - (foot.y - foot.x) - head.y)
	_crop(texture, Rect2(0, head.x, width, head.y - head.x), Vector2(0, head.x) - ring)
	_crop(texture, Rect2(0, rod.x, width, rod_h), Vector2(0, head.y) - ring)
	_crop(texture, Rect2(0, foot.x, width, foot.y - foot.x), Vector2(0, head.y + rod_h) - ring)


func _crop(texture: Texture2D, source: Rect2, at: Vector2) -> void:
	draw_texture_rect_region(texture, Rect2(at, source.size), source)
