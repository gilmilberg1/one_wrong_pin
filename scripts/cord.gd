class_name Cord
extends Sprite2D
## A rope or chain between two points of its parent. Set both ends whenever one
## of them moves, the texture never stretches along the way.

const ROPE := preload("res://art/shared/rope.png")
const CHAIN := preload("res://art/shared/chain.png")

var _wide := 1.0


func _init(chain := false, wide := 1.0) -> void:
	texture = CHAIN if chain else ROPE
	centered = false
	region_enabled = true
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	offset = Vector2(-texture.get_width() * 0.5, 0.0)
	_wide = wide
	scale = Vector2.ONE * wide


func ends(from: Vector2, to: Vector2) -> void:
	position = from
	rotation = (to - from).angle() - PI * 0.5
	region_rect = Rect2(0, 0, texture.get_width(), maxf(from.distance_to(to) / _wide, 0.0))
