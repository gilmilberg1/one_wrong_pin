class_name Stream
extends Node2D
## Falling water or lava between a spout and whatever is below it. The node sits on the
## middle of the spout, size is its width and the height of the fall.

const SHADER := preload("res://shaders/stream.gdshader")
const SURFACE := preload("res://art/fluids/water_flow.png")
const LAVA := preload("res://art/fluids/lava_flow.png")

@export var size := Vector2(40.0, 200.0)
@export var narrow := 0.72
@export var lava := false

var _look := ShaderMaterial.new()


func _ready() -> void:
	_look.shader = SHADER
	_look.set_shader_parameter("surface", LAVA if lava else SURFACE)
	_look.set_shader_parameter("lava", lava)
	_look.set_shader_parameter("size", size)
	_look.set_shader_parameter("narrow", narrow)
	material = _look
	visible = false


func _draw() -> void:
	draw_texture_rect(SURFACE, Rect2(-size.x * 0.5, 0.0, size.x, size.y), false)


## Change the length of the fall while it runs.
func reach(height: float) -> void:
	size.y = height
	_look.set_shader_parameter("size", size)
	queue_redraw()


## Run for a while: down in fall seconds, and the end follows after seconds.
func pour(seconds: float, fall := 0.22) -> void:
	visible = true
	_look.set_shader_parameter("tail", 0.0)
	_look.set_shader_parameter("head", 0.0)
	var tween := create_tween()
	tween.tween_property(_look, "shader_parameter/head", 1.2, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(maxf(seconds - fall, 0.0))
	tween.tween_property(_look, "shader_parameter/tail", 1.2, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(hide)
