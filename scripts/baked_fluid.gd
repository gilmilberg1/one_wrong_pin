class_name BakedFluid
extends Node2D
## Plays one baked liquid flipbook in board units. See tools/art/motion/fluid.py.

const SHADER := preload("res://shaders/baked_fluid.gdshader")
const FPS := 30.0

@export var frames: Texture2D
@export var surface: Texture2D
@export var cell := Vector2(128.0, 128.0)
@export var columns := 16
@export var last_frame := 71
@export var region := Vector2(512.0, 512.0)
@export var lava := false

var _playing := false
var _frame := 0.0
var _look := ShaderMaterial.new()


func _ready() -> void:
	visible = false
	_look.shader = SHADER
	material = _look
	for pair: Array in [["frames", frames], ["surface", surface], ["cell", cell], ["columns", float(columns)],
			["last_frame", float(last_frame)], ["region", region], ["lava", lava]]:
		_look.set_shader_parameter(pair[0], pair[1])


## Start from the first frame.
func play() -> void:
	_frame = 0.0
	_playing = true
	visible = true
	_look.set_shader_parameter("frame", 0.0)
	Sound.some("lava_pour" if lava else "water_pour", -2.0)


## Fade 1 to 0 and hide at the end.
func fade_out(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void: _look.set_shader_parameter("opacity", value), 1.0, 0.0, seconds)
	tween.tween_callback(hide)


func _process(delta: float) -> void:
	if _playing:
		_frame = minf(_frame + delta * FPS, float(last_frame))
		_look.set_shader_parameter("frame", _frame)
		_playing = _frame < last_frame


func _draw() -> void:
	draw_texture_rect(frames, Rect2(Vector2.ZERO, region), false)
