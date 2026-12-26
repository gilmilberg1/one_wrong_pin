class_name AlbumPage
extends Node2D
## The disaster album on the pause screen. A found page shows its picture and plays
## again, a missing one asks a riddle and leads to a free practice of its room.

const CARD := Vector2(424.0, 300.0)
const VIEW := Vector2(408.0, 210.0)
const FIRST := 336.0
const STEP := 318.0

var cards: Array[Node2D] = []
var back := Ui.Pill.new("BACK", Vector2(420.0, 84.0), 32)

var _views: Array[Sprite2D] = []
var _marks: Array[Label] = []
var _titles: Array[Label] = []
var _lines: Array[Label] = []
var _found := {}
var _head := Ui.label("", 28, Ui.CREAM)


func _ready() -> void:
	Ui.place(_head, Vector2(0, 146))
	add_child(_head)
	for i in Album.ENTRIES.size():
		_build(i)
	back.name = "Back"
	back.position = Vector2(0.0, FIRST + 3 * STEP - 82.0)
	add_child(back)


func _build(i: int) -> void:
	var card := Node2D.new()
	card.name = "Card%d" % (i + 1)
	card.position = Vector2((i % 2 - 0.5) * 444.0, FIRST + i / 2 * STEP)
	card.draw.connect(_draw_card.bind(card, i))
	var view := Sprite2D.new()
	view.texture = load("res://art/album/%s.jpg" % Album.slug(Album.ENTRIES[i].id))
	view.scale = Vector2.ONE * VIEW.x / view.texture.get_width()
	view.position.y = -CARD.y * 0.5 + 8.0 + VIEW.y * 0.5
	card.add_child(view)
	_views.append(view)
	var mark := Ui.label("?", 150, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 300.0)
	Ui.place(mark, Vector2(0, view.position.y))
	card.add_child(mark)
	_marks.append(mark)
	var title := Ui.label("", 32, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 400.0)
	Ui.place(title, Vector2(0, 92))
	card.add_child(title)
	_titles.append(title)
	var line := Ui.label("", 27, Ui.DIM, HORIZONTAL_ALIGNMENT_CENTER, 408.0)
	Ui.place(line, Vector2(0, 126))
	card.add_child(line)
	_lines.append(line)
	add_child(card)
	cards.append(card)


func _draw_card(card: Node2D, i: int) -> void:
	var here: bool = _found.has(Album.ENTRIES[i].id)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.045, 0.072, 0.11, 0.97)
	plate.border_color = Ui.GOLD if here else Color(0.36, 0.34, 0.32)
	plate.set_border_width_all(4)
	plate.set_corner_radius_all(16)
	plate.draw(card.get_canvas_item(), Rect2(-CARD * 0.5, CARD))


func refresh(trip: Expedition) -> void:
	_found = trip.data.album
	_head.text = "%d OF %d DISASTERS FOUND  ·  PRACTICE COSTS NOTHING" % [_found.size(), Album.ENTRIES.size()]
	for i in cards.size():
		var entry: Dictionary = Album.ENTRIES[i]
		var here := _found.has(entry.id)
		var seat := Campaign.position_of(Album.board_of(entry.id))
		_views[i].visible = here
		_marks[i].visible = not here
		_titles[i].text = entry.title if here else "LEVEL %d" % seat
		_titles[i].label_settings = Ui._look(32, Ui.GOLD if here else Ui.CREAM)
		if not here:
			_lines[i].text = entry.riddle
		elif Show.has_encore(Album.board_of(entry.id)):
			_lines[i].text = "SHORT AND LONG VERSION" if _found[entry.id].get("variant") == "encore" else "THREE IN A ROW FOR MORE"
		else:
			_lines[i].text = "LEVEL %d" % seat
		cards[i].queue_redraw()


func button_at(at: Vector2, reach: float) -> String:
	if back.holds(at, reach):
		return "disasters"
	for i in cards.size():
		if Rect2(-CARD * 0.5, CARD).has_point(at - cards[i].position):
			return "page:%d" % i
	return ""
