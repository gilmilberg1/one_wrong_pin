class_name Sheet
extends CanvasLayer
## A small question over the board: a price, a clue, a way out. While it is open
## it takes every touch, and a tap beside it means no.

const SIZE := Vector2(820.0, 330.0)

var _panel := Node2D.new()
var _title := Ui.label("", 42, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 780.0)
var _line := Ui.label("", 31, Ui.DIM, HORIZONTAL_ALIGNMENT_CENTER, 780.0)
var _note := Ui.label("", 31, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 780.0)
var _icon := Sprite2D.new()
var _buttons := {}
var _dim := ColorRect.new()
var _unit := 1.0


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.01, 0.02, 0.04, 0.45)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	add_child(_panel)
	_panel.name = "Panel"
	_panel.draw.connect(_draw_panel)
	Ui.place(_title, Vector2(0, -108))
	Ui.place(_line, Vector2(0, -50))
	Ui.place(_note, Vector2(0, -6))
	_icon.position = Vector2(-352, -106)
	_icon.scale = Vector2.ONE * 0.9
	for item: Node in [_title, _line, _note, _icon]:
		_panel.add_child(item)
	hide()


## Ask. buttons is a list of [id, words, stands out], shown from left to right.
func ask(title: String, line: String, buttons: Array, note := "", icon: Texture2D = null) -> void:
	_title.text = title
	_line.text = line
	_note.text = note
	_icon.texture = icon
	for id: String in _buttons:
		_buttons[id].queue_free()
	_buttons.clear()
	var wide := (SIZE.x - 60.0) / buttons.size()
	for i in buttons.size():
		var pill := Ui.Pill.new(buttons[i][1], Vector2(minf(wide - 20.0, 370.0), 92.0), 34)
		pill.name = "Button_" + buttons[i][0]
		pill.lit = buttons[i][2]
		pill.position = Vector2((i - (buttons.size() - 1) * 0.5) * wide, 92.0)
		_panel.add_child(pill)
		_buttons[buttons[i][0]] = pill
	show()
	_panel.scale = Vector2.ONE * _unit * 0.92
	create_tween().tween_property(_panel, "scale", Vector2.ONE * _unit, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Change the golden line of the open question.
func note(words: String) -> void:
	_note.text = words


func fit(view: Vector2, art_scale: float) -> void:
	_unit = art_scale
	_panel.scale = Vector2.ONE * art_scale
	_panel.position = Vector2(view.x * 0.5, view.y - 400.0 * art_scale)


## ID of the button under a point, "no" beside the panel, "" on its empty parts.
func button_at(point: Vector2, reach: float) -> String:
	var at := (point - _panel.position) / _unit
	for id: String in _buttons:
		if _buttons[id].holds(at, reach / _unit):
			return id
	return "" if Rect2(-SIZE * 0.5, SIZE).has_point(at) else "no"


## A button gives under the finger and springs back.
func press(id: String, down: bool) -> void:
	if _buttons.has(id):
		create_tween().tween_property(_buttons[id], "scale", Vector2.ONE * (0.92 if down else 1.0), 0.06 if down else 0.2).set_trans(Tween.TRANS_SINE)


func _draw_panel() -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.030, 0.050, 0.080, 0.98)
	plate.border_color = Color(0.72, 0.53, 0.25)
	plate.set_border_width_all(4)
	plate.set_corner_radius_all(34)
	plate.shadow_color = Color(0, 0, 0, 0.7)
	plate.shadow_size = 22
	plate.draw(_panel.get_canvas_item(), Rect2(-SIZE * 0.5, SIZE))
