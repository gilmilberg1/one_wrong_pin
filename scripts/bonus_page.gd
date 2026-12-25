class_name BonusPage
extends Node2D
## The bonus rooms on the pause screen: one card per room, all open from the
## start. It shows what an Expedition says, Main opens the room.

const Rules := preload("res://logic/bonus_rules.gd")
const CARD := Vector2(424.0, 232.0)
const FIRST := 296.0
const STEP := 252.0
const NAMES := {"gorge": "THE GORGE", "volcano": "THE VOLCANO", "island": "THE ISLAND",
	"pier": "THE LIGHTHOUSE", "springs": "HOT SPRINGS", "ice": "FROZEN LAKE", "jungle": "THE JUNGLE", "bridge": "FIRE BRIDGE"}

var cards: Array[Node2D] = []
var back := Ui.Pill.new("BACK", Vector2(420.0, 84.0), 32)

var _prizes: Array[Label] = []


func _ready() -> void:
	add_child(Ui.label("FAST ROOMS IN DAYLIGHT  ·  +50 GOLD, +25 FOR SPEED", 28, Ui.CREAM))
	get_child(0).position.y += 142.0
	for i in Rules.rooms().size():
		_build(i, Rules.rooms()[i])
	back.name = "Back"
	back.position = Vector2(0.0, FIRST + 4 * STEP - 52.0)
	add_child(back)


func _build(i: int, room: Dictionary) -> void:
	var card := Node2D.new()
	card.name = "Card%d" % (i + 1)
	card.position = Vector2((i % 2 - 0.5) * 444.0, FIRST + i / 2 * STEP)
	card.draw.connect(_draw_card.bind(card))
	var view := Ui.picture(load("res://art/bonus/thumb_%s.png" % room.world), Vector2(0, -24))
	view.scale = Vector2.ONE * (CARD.x - 16.0) / view.texture.get_width()
	view.position.y = -CARD.y * 0.5 + 8.0 + view.texture.get_height() * view.scale.y * 0.5
	card.add_child(view)
	var title := Ui.label("%d  ·  %s" % [i + 1, NAMES[room.world]], 28, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 300.0)
	Ui.place(title, Vector2(-194, 92))
	card.add_child(title)
	var prize := Ui.label("", 28, Ui.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 140.0)
	prize.text_direction = Control.TEXT_DIRECTION_LTR
	Ui.place(prize, Vector2(194, 92))
	card.add_child(prize)
	add_child(card)
	cards.append(card)
	_prizes.append(prize)


func _draw_card(card: Node2D) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.045, 0.072, 0.11, 0.97)
	plate.border_color = Color(0.60, 0.45, 0.22)
	plate.set_border_width_all(4)
	plate.set_corner_radius_all(16)
	plate.draw(card.get_canvas_item(), Rect2(-CARD * 0.5, CARD))


func refresh(trip: Expedition) -> void:
	for i in _prizes.size():
		var gold := trip.bonus_won(i + 1)
		_prizes[i].text = "+%d" % gold if gold > 0 else "NEW"


func button_at(at: Vector2, reach: float) -> String:
	if back.holds(at, reach):
		return "bonuses"
	for i in cards.size():
		if Rect2(-CARD * 0.5, CARD).has_point(at - cards[i].position):
			return "bonus:%d" % (i + 1)
	return ""
