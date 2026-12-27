class_name LevelsPage
extends Node2D
## Every level on four painted cards, one per trip, reached from the backpack on the
## home screen. It answers the same names as the picker of the pause screen, level:n
## and trip:i, so another look, such as a trail, can take its place.

const WIDE := 898.0
const TOP := 156.0
const GAP := 18.0
const FIRST := -348.0
const STEP := 174.0
const COIN_SIZE := 0.86

var picks: Array[Node2D] = []

var _cards: Array[Node2D] = []
var _rows: Array[Dictionary] = []
var _tall := 420.0
var _trip: Expedition
var _seat := 1


func _ready() -> void:
	for trip in Expedition.TRIPS:
		_build(trip)


func _build(trip: int) -> void:
	var card := Node2D.new()
	card.name = "Card%d" % (trip + 1)
	card.draw.connect(_draw_card.bind(card, trip))
	add_child(card)
	_cards.append(card)
	var title := Ui.label(Expedition.TRIP_NAMES[trip], 46, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 480.0)
	card.add_child(title)
	var pouch := Ui.picture(load("res://art/expedition/pouch.png"), Vector2.ZERO, 0.62)
	card.add_child(pouch)
	var haul := Ui.label("", 34, Ui.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 240.0)
	haul.text_direction = Control.TEXT_DIRECTION_LTR
	card.add_child(haul)
	var lock := Node2D.new()
	lock.draw.connect(_draw_lock.bind(lock))
	card.add_child(lock)
	var fresh := Ui.Pill.new("NEW TRIP", Vector2(200.0, 66.0), 28)
	fresh.name = "Trip%d" % (trip + 1)
	card.add_child(fresh)
	_rows.append({"title": title, "pouch": pouch, "haul": haul, "lock": lock, "fresh": fresh, "art": load("res://art/home/trip_%d.png" % (trip + 1))})
	for i in Expedition.ROOMS:
		var coin := Node2D.new()
		coin.name = "Pick%d" % (trip * Expedition.ROOMS + i + 1)
		var halo := Ui.picture(load("res://art/shared/glow_soft.png"), Vector2.ZERO, 0.92)
		halo.name = "Halo"
		halo.modulate = Color(0.95, 0.66, 0.24, 0.85)
		coin.add_child(halo)
		coin.add_child(Ui.picture(PauseMenu.BLANK, Vector2.ZERO, COIN_SIZE))
		var gold := Node2D.new()
		gold.name = "Gold"
		gold.draw.connect(func() -> void:
			gold.draw_circle(Vector2.ZERO, 50.0, Color(0.98, 0.76, 0.34))
			gold.draw_circle(Vector2(0, -5), 40.0, Color(1.0, 0.86, 0.52)))
		coin.add_child(gold)
		var number := Ui.label(str(trip * Expedition.ROOMS + i + 1), 54, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 120.0)
		number.name = "Number"
		coin.add_child(number)
		for n in 3:
			var star := Ui.picture(PauseMenu.NO_STAR, Vector2((n - 1) * 36.0, 76.0 + (4.0 if n == 1 else 0.0)), 0.62)
			star.name = "Star%d" % (n + 1)
			coin.add_child(star)
		var badge := Ui.picture(PauseMenu.DIAMOND, Vector2(48, -46), 0.66)
		badge.name = "Find"
		coin.add_child(badge)
		card.add_child(coin)
		picks.append(coin)


## room is the height from the top of the page to the lower edge of the screen.
func fit(room: float) -> void:
	_tall = clampf((room - TOP - 24.0) / 4.0 - GAP, 326.0, 424.0)
	for i in _cards.size():
		_cards[i].position = Vector2(0.0, TOP + (i + 0.5) * (_tall + GAP) - GAP * 0.5)
		var up := -_tall * 0.5
		var row := _rows[i]
		Ui.place(row.title, Vector2(-414, up + 48.0))
		Ui.place(row.haul, Vector2(412, up + 48.0))
		row.pouch.position = Vector2(232.0, up + 44.0)
		row.lock.position = Vector2(388.0, up + 50.0)
		row.fresh.position = Vector2(318.0, -up - 46.0)
		for k in Expedition.ROOMS:
			picks[i * Expedition.ROOMS + k].position = Vector2(FIRST + k * STEP, up + lerpf(144.0, 194.0, (_tall - 326.0) / 98.0))
		_cards[i].queue_redraw()


func refresh(trip: Expedition, seat: int) -> void:
	_trip = trip
	_seat = seat
	for i in _rows.size():
		var open := _is_open(i)
		var here := (seat - 1) / Expedition.ROOMS == i
		_rows[i].title.label_settings = Ui._look(46, Ui.GOLD if here else (Ui.CREAM if open else Ui.DIM))
		_rows[i].haul.text = "%d / 150" % trip.data.hauls[i]
		for part: String in ["haul", "pouch", "fresh"]:
			_rows[i][part].visible = open
		_rows[i].lock.visible = not open
		_cards[i].queue_redraw()
	for i in picks.size():
		_dress(picks[i], i + 1)


func _dress(coin: Node2D, position_shown: int) -> void:
	var id := Campaign.board_at(position_shown)
	var open := Progress.is_open(position_shown)
	var here := position_shown == _seat
	coin.modulate = Color.WHITE if open or here else Color(0.45, 0.47, 0.52, 0.85)
	coin.scale = Vector2.ONE * rest_size(position_shown)
	(coin.get_node("Halo") as Sprite2D).visible = here
	(coin.get_node("Gold") as Node2D).visible = here
	var number := coin.get_node("Number") as Label
	number.label_settings = Ui._look(54, Color(0.27, 0.13, 0.03) if here else Ui.CREAM)
	if here:
		number.label_settings = number.label_settings.duplicate()
		number.label_settings.shadow_color = Color(1.0, 0.9, 0.6, 0.6)
	for n in 3:
		var star := coin.get_node("Star%d" % (n + 1)) as Sprite2D
		star.texture = PauseMenu.STAR if n < _trip.stars(id) else PauseMenu.NO_STAR
		star.visible = open
	(coin.get_node("Find") as Sprite2D).visible = _trip.has_find(id)


func _is_open(trip: int) -> bool:
	return Progress.is_open(trip * Expedition.ROOMS + 1)


func rest_size(position_shown: int) -> float:
	return 1.10 if position_shown == _seat else 1.0


func _draw_card(card: Node2D, i: int) -> void:
	var box := Rect2(-WIDE * 0.5, -_tall * 0.5, WIDE, _tall)
	var here := (_seat - 1) / Expedition.ROOMS == i
	if here:
		var light := StyleBoxFlat.new()
		light.bg_color = Color(0, 0, 0, 0)
		light.set_corner_radius_all(18)
		light.shadow_color = Color(0.95, 0.62, 0.20, 0.40)
		light.shadow_size = 26
		light.draw(card.get_canvas_item(), box)
	var art: Texture2D = _rows[i].art
	var full := art.get_size()
	var part := Vector2(full.x, minf(full.y, full.x * box.size.y / box.size.x))
	card.draw_texture_rect_region(art, box.grow(-4.0), Rect2((full - part) * 0.5, part), Color.WHITE if _is_open(i) else Color(0.42, 0.45, 0.52))
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = Ui.GOLD if here else Color(0.60, 0.45, 0.22)
	rim.set_border_width_all(5)
	rim.set_corner_radius_all(12)
	rim.draw(card.get_canvas_item(), box)


func _draw_lock(lock: Node2D) -> void:
	var tint := Color(0.79, 0.71, 0.55)
	lock.draw_arc(Vector2(0, -8), 13.0, PI, TAU, 18, tint, 6.0, true)
	for side: float in [-13.0, 13.0]:
		lock.draw_line(Vector2(side, -9), Vector2(side, 4), tint, 6.0)
	var body := StyleBoxFlat.new()
	body.bg_color = tint
	body.set_corner_radius_all(7)
	body.draw(lock.get_canvas_item(), Rect2(-21, 0, 42, 32))
	lock.draw_circle(Vector2(0, 15), 5.0, Color(0.16, 0.10, 0.04))


func button_at(at: Vector2, reach: float) -> String:
	for i in _rows.size():
		if _rows[i].fresh.visible and _rows[i].fresh.holds(at - _cards[i].position, minf(reach, 40.0)):
			return "trip:%d" % i
	for i in picks.size():
		if at.distance_to(_cards[i / Expedition.ROOMS].position + picks[i].position) < maxf(66.0, reach):
			return "level:%d" % (i + 1) if Progress.is_open(i + 1) else ""
	return ""


func target(button: String) -> Node2D:
	var i := int(button.get_slice(":", 1))
	return _rows[i].fresh if button.begins_with("trip") else picks[i - 1]
