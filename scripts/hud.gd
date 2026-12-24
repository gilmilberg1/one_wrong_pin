class_name Hud
extends Node2D
## Shared header and hint button. The title is live text, never part of an image.

const ART_WIDTH := 941.0
## Distance of the hint button centre from the bottom edge, in art units.
const HINT_FROM_BOTTOM := 96.0

@onready var _header: Node2D = %Header
@onready var _footer: Node2D = %Footer
@onready var _title: Label = %Title


## Show the current level number.
func set_level(level: int) -> void:
	_title.text = "LEVEL %d" % level


## Pin the header to the top safe edge and the hint button to the bottom edge.
func fit(view: Vector2, art_scale: float, safe_top: float) -> void:
	var left := (view.x - ART_WIDTH * art_scale) * 0.5
	_header.scale = Vector2.ONE * art_scale
	_header.position = Vector2(left, safe_top)
	_footer.scale = Vector2.ONE * art_scale
	_footer.position = Vector2(view.x * 0.5, view.y - HINT_FROM_BOTTOM * art_scale)
