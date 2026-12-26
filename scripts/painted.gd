class_name Painted
extends Node2D
## A figure whose poses are painted as a whole, see tools/art/level_13/painted.py. It
## stands with its feet on the position. A pose does not simply change: it arrives with a
## squash, swings out and is held, and it breathes while it is held.

## Board units of one pixel of the pictures.
const SIZES := {"miner": 0.374, "crocodile": 0.76}

var who := ""
var shown := ""
## Squeezed or stretched from the ground.
var press := Vector2.ONE
## The whole figure turned about its feet.
var lean := 0.0
## How deep it breathes.
var breath := 1.0
## Trembles this much, in units.
var fear := 0.0
var look := ShaderMaterial.new()

var _turn := Node2D.new()
var _body := Sprite2D.new()
var _shade := Sprite2D.new()
var _squash := Vector2.ZERO
var _time := 0.0


func _init(name_now: String, first: String) -> void:
	who = name_now
	_shade.texture = preload("res://art/shared/glow_soft.png")
	_shade.modulate = Color(0, 0, 0, 0.62)
	_shade.scale = Vector2(150 if who == "miner" else 400, 26) / _shade.texture.get_size()
	add_child(_shade)
	add_child(_turn)
	_turn.scale = Vector2.ONE * SIZES[who]
	_turn.add_child(_body)
	_body.centered = false
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	look.shader = preload("res://shaders/painted_actor.gdshader")
	_body.material = look
	pose(first, 0.0)


## Every picture of a figure, for the warm-up.
static func pictures(of: String) -> Array:
	return PoseMap.FEET.keys().filter(func(key: String) -> bool: return key.begins_with(of)).map(func(key: String) -> Texture2D: return load("res://art/cave_13/%s.png" % key))


## Take another pose. hit is how hard it arrives, below 0 it stretches instead.
func pose(to: String, hit := 1.0) -> void:
	shown = to
	var key := who + "_" + to
	_body.texture = load("res://art/cave_13/%s.png" % key)
	_body.offset = -PoseMap.FEET[key]
	jolt(hit)


## Knock it down a little. It swings back by itself.
func jolt(hit := 1.0) -> void:
	_squash.x += 0.055 * hit
	_squash.y += 2.6 * hit


## Hang something on the figure, at a point of its picture in pixels from the feet.
func hang(what: Node2D, at: Vector2, behind := false) -> void:
	_turn.add_child(what)
	what.position = at
	if behind:
		_turn.move_child(what, 0)


func point(at: Vector2) -> Vector2:
	return _turn.global_transform * at


func shadow(on: bool) -> void:
	_shade.visible = on


func light(property: String, to: Color) -> void:
	look.set_shader_parameter(property, Vector3(to.r, to.g, to.b))


func _process(delta: float) -> void:
	_time += delta
	_squash = Spring.step(_squash, 360.0, 15.0, delta)
	var air := sin(_time * 3.0) * 0.008 * breath
	var flat := clampf(_squash.x, -0.30, 0.30)
	_turn.scale = Vector2(press.x * (1.0 + flat * 0.75), press.y * (1.0 - flat + air)) * SIZES[who]
	_turn.rotation = lean + sin(_time * 1.7) * 0.006 * breath
	_turn.position = Vector2(sin(_time * 61.0), 0.0) * fear
