class_name CartoonEye
extends Sprite2D
## An eye drawn by a shader so it can look around, blink, squint and smile.

const SHADER := preload("res://shaders/eye.gdshader")
const DOT := preload("res://art/shared/glow_soft.png")

var _material := ShaderMaterial.new()
var _radius := Vector2.ONE


## Set the fixed shape. All sizes are pixels of the painted character.
func setup(radius: Vector2, options := {}) -> CartoonEye:
	_radius = radius
	texture = DOT
	var box := (radius + Vector2(4.0, 4.0)) * 2.0
	scale = box / DOT.get_size()
	_material.shader = SHADER
	material = _material
	put("box", box)
	put("radius", radius)
	for key: String in options:
		put(key, options[key])
	return self


func put(key: String, value: Variant) -> void:
	_material.set_shader_parameter(key, value)


## Resize the eyeball, used when a character is startled.
func swell(factor: float) -> void:
	var radius := _radius * factor
	var box := (radius + Vector2(4.0, 4.0)) * 2.0
	scale = box / DOT.get_size()
	put("box", box)
	put("radius", radius)
