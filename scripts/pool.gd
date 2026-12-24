class_name Pool
extends Node2D
## Liquid that stands in a vessel of any shape, for boards whose rooms fill and
## empty. room is the vessel in board units, level the height of the surface.

const SHADER := preload("res://shaders/pool.gdshader")
const WATER := preload("res://art/fluids/water_flow.png")
const LAVA := preload("res://art/fluids/lava_flow.png")

@export var room := PackedVector2Array()
@export var lava := false
@export var shade := 1.0
@export var swell := 2.4

## Board height of the surface. At the bottom of the room nothing is left.
var level := 0.0:
	set(value):
		level = value
		_look.set_shader_parameter("surface", value)
		visible = value < bottom - 0.6
var bottom := 0.0
var _look := ShaderMaterial.new()


func _ready() -> void:
	_look.shader = SHADER
	for point in room:
		bottom = maxf(bottom, point.y)
	for pair: Array in [["grain", LAVA if lava else WATER], ["bottom", bottom], ["lava", lava], ["shade", shade], ["swell", swell]]:
		_look.set_shader_parameter(pair[0], pair[1])
	material = _look
	level = bottom


func _draw() -> void:
	draw_colored_polygon(room, Color.WHITE)


func is_empty() -> bool:
	return level >= bottom - 0.6


## Let the surface rise or sink to a height.
func move(to: float, seconds: float, delay := 0.0, curve := Tween.TRANS_SINE) -> void:
	create_tween().tween_property(self, "level", to, seconds).set_delay(delay).set_trans(curve)


## Everything runs out.
func drain(seconds: float, delay := 0.0) -> void:
	move(bottom, seconds, delay)
