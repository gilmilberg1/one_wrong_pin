class_name Ui
extends RefCounted
## Small building blocks of the menus: words, gold-rimmed pills and pictures.
## Every Control made here is pinned to left-to-right, or a phone in Hebrew or
## Arabic would mirror it.

const FONT := preload("res://art/fonts/EBGaramond-Bold.ttf")
const CREAM := Color(0.93, 0.87, 0.77)
const GOLD := Color(0.98, 0.78, 0.38)
const DIM := Color(0.62, 0.66, 0.74)
const INK := Color(0.027, 0.047, 0.075, 0.96)

static var _settings := {}


## One line of words centred on its position, or anchored to one side of it.
static func label(words: String, size: int, color := CREAM, align := HORIZONTAL_ALIGNMENT_CENTER, width := 900.0) -> Label:
	var item := Label.new()
	item.layout_direction = Control.LAYOUT_DIRECTION_LTR
	item.text = words
	item.label_settings = _look(size, color)
	item.horizontal_alignment = align
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.size = Vector2(width, size * 1.5)
	place(item, Vector2.ZERO)
	return item


## Put a label at a point. It hangs on its middle, left or right by alignment.
static func place(item: Label, at: Vector2) -> void:
	var share := 0.5
	if item.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
		share = 0.0
	elif item.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		share = 1.0
	item.position = at - Vector2(item.size.x * share, item.size.y * 0.5)


static func picture(texture: Texture2D, at := Vector2.ZERO, size := 1.0) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = texture
	item.position = at
	item.scale = Vector2.ONE * size
	return item


static func _look(size: int, color: Color) -> LabelSettings:
	var key := "%d %s" % [size, color]
	if not _settings.has(key):
		var look := LabelSettings.new()
		look.font = FONT
		look.font_size = size
		look.font_color = color
		look.shadow_size = 7
		look.shadow_color = Color(0, 0, 0, 0.8)
		look.shadow_offset = Vector2(0, 2)
		_settings[key] = look
	return _settings[key]


## A dark plate with a golden rim that holds a few words.
class Pill:
	extends Node2D

	var size := Vector2(300.0, 84.0)
	var lit := false:
		set(value):
			lit = value
			queue_redraw()
	var words: Label

	func _init(text: String, box := Vector2(300.0, 84.0), letters := 32) -> void:
		size = box
		words = Ui.label(text, letters, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, box.x - 20.0)
		add_child(words)

	func _draw() -> void:
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(0.20, 0.13, 0.045, 0.97) if lit else Color(0.045, 0.072, 0.11, 0.97)
		plate.border_color = Ui.GOLD if lit else Color(0.60, 0.45, 0.22)
		plate.set_border_width_all(4)
		plate.set_corner_radius_all(int(size.y * 0.5))
		plate.shadow_color = Color(0, 0, 0, 0.55)
		plate.shadow_size = 8
		plate.draw(get_canvas_item(), Rect2(-size * 0.5, size))

	## True when a point in the parent's space lands on the pill.
	func holds(point: Vector2, reach: float) -> bool:
		var away := (point - position).abs() - size * 0.5
		return visible and away.x <= maxf(0.0, reach - size.x * 0.5) and away.y <= maxf(0.0, reach - size.y * 0.5)
