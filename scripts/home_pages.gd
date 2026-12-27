class_name HomePages
extends Node2D
## What lies behind the things of the home screen: the levels, the vault, the bonus
## rooms, the disaster album and the settings. A page is built when it is opened and
## freed when it is left. The names of the buttons are those of the pause screen.

const HEADINGS := {"levels": "LEVELS", "vault": "THE VAULT", "bonus": "BONUS ROOMS", "disasters": "DISASTERS", "settings": "SETTINGS"}
## The album and the bonus rooms were laid out for the pause screen, with this height.
const HEADER := 80.0
## The levels as the painted trail, or as the four cards of 0.26 with false.
const TRAIL := true

var page := ""

var _back := Node2D.new()
var _heading := Ui.label("", 72, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 620.0)
var _stars := Node2D.new()
var _count := Ui.label("", 46, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 120.0)
var _open: Node2D
var _trip: Expedition
var _seat := 1
var _room := 1672.0
var _view := Vector2(941, 1672)
var _above := 0.0
var _items := {}


func _ready() -> void:
	_back.name = "Leave"
	_back.position = Vector2(-386.0, HEADER)
	_back.add_child(Ui.picture(PauseMenu.BLANK, Vector2.ZERO, 0.82))
	var arrow := Ui.picture(PauseMenu.PLAY, Vector2(-4, 0), 1.0)
	arrow.flip_h = true
	_back.add_child(arrow)
	add_child(_back)
	Ui.place(_heading, Vector2(0, HEADER))
	add_child(_heading)
	_stars.position = Vector2(316.0, HEADER)
	_stars.add_child(Ui.picture(PauseMenu.STAR, Vector2.ZERO, 1.05))
	Ui.place(_count, Vector2(38, 2))
	_stars.add_child(_count)
	add_child(_stars)


func fit(view: Vector2, art_scale: float, safe_top: float) -> void:
	scale = Vector2.ONE * art_scale
	position = Vector2(view.x * 0.5, safe_top)
	_room = (view.y - safe_top) / art_scale
	_view = view / art_scale
	_above = safe_top / art_scale
	_lay_out()


func refresh(trip: Expedition, seat: int) -> void:
	_trip = trip
	_seat = seat
	_show()


func turn_to(name_of: String) -> void:
	page = name_of
	_items.clear()
	if _open != null:
		_open.free()
		_open = null
	if page == "":
		return
	_heading.text = HEADINGS[page]
	_stars.visible = page == "levels"
	match page:
		"levels":
			_open = TrailPage.new() if TRAIL else LevelsPage.new()
		"bonus":
			_open = BonusPage.new()
		"disasters":
			_open = AlbumPage.new()
		"vault":
			_open = _vault()
		"settings":
			_open = _settings()
	_open.name = "Page"
	add_child(_open)
	if _open is TrailPage:
		# The trail fills the screen, the heading lies over it.
		move_child(_open, 0)
	_lay_out()
	_show()


func _lay_out() -> void:
	if _open == null:
		return
	if _open is TrailPage:
		_open.fit(_view, _above)
	elif _open is LevelsPage:
		_open.fit(_room)
	else:
		_open.position.y = HEADER - 60.0 + clampf((_room - PauseMenu.HEIGHT) * 0.28, 0.0, 170.0)


func _show() -> void:
	if _open == null or _trip == null:
		return
	if page == "levels":
		_open.refresh(_trip, _seat)
		var total := 0
		for id: int in Campaign.ORDER:
			total += _trip.stars(id)
		_count.text = str(total)
	elif page in ["bonus", "disasters"]:
		_open.refresh(_trip)
	elif page == "vault":
		_show_vault()
	else:
		for option: String in _items:
			var turned: bool = Progress.option(option) == (option == "calm_motion")
			_items[option].lit = turned
			_items[option].words.text = "%s  ·  %s" % [_items[option].get_meta("words"), "ON" if turned else "OFF"]


## --- The vault ----------------------------------------------------------------------

func _vault() -> Node2D:
	var whole := Node2D.new()
	var glow := Ui.picture(load("res://art/shared/glow_soft.png"), Vector2(0, 300), 2.4)
	glow.modulate = Color(0.95, 0.66, 0.24, 0.35)
	whole.add_child(glow)
	var chest := Ui.picture(load("res://art/shared/chest.png"), Vector2(0, 296))
	chest.scale = Vector2.ONE * 300.0 / chest.texture.get_width()
	whole.add_child(chest)
	var gold := Ui.label("", 74, Ui.GOLD)
	Ui.place(gold, Vector2(0, 490))
	whole.add_child(gold)
	_items.gold = gold
	var line := Ui.label("", 31, Ui.CREAM)
	Ui.place(line, Vector2(0, 556))
	whole.add_child(line)
	_items.line = line
	for i in Expedition.FINISHES.size():
		var id: String = Expedition.FINISHES[i]
		var row := Node2D.new()
		row.name = "Finish_" + id
		row.position = Vector2(0, 666.0 + i * 146.0)
		row.draw.connect(_draw_row.bind(row, id))
		row.add_child(Ui.picture(PauseMenu.BLANK, Vector2(-352, 0), 0.72))
		var art: Array = PauseMenu.FINISH_ART[id]
		if ResourceLoader.exists(art[0]):
			row.add_child(Ui.picture(load(art[0]), Vector2(-352, 0), art[1] * 0.92))
		var title := Ui.label(PauseMenu.FINISH_NAMES[id], 40, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 440.0)
		Ui.place(title, Vector2(-270, 0))
		row.add_child(title)
		var pill := Ui.Pill.new("", Vector2(210.0, 78.0), 32)
		pill.position = Vector2(306, 0)
		pill.name = "State"
		row.add_child(pill)
		whole.add_child(row)
		_items[id] = row
	return whole


func _draw_row(row: Node2D, _id: String) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.045, 0.072, 0.11, 0.97)
	plate.border_color = Color(0.60, 0.45, 0.22)
	plate.set_border_width_all(4)
	plate.set_corner_radius_all(18)
	plate.draw(row.get_canvas_item(), Rect2(-438, -64, 876, 128))


func _show_vault() -> void:
	_items.gold.text = "%d GOLD" % (_trip.vault() + _trip.bonus_gold())
	_items.line.text = "BEST HAULS %d OF %d" % [_trip.vault(), _trip.vault_goal()] + ("  ·  BONUS ROOMS %d" % _trip.bonus_gold() if _trip.bonus_gold() > 0 else "")
	for i in Expedition.FINISHES.size():
		var id: String = Expedition.FINISHES[i]
		var pill: Ui.Pill = _items[id].get_node("State")
		var open := _trip.is_unlocked(id)
		_items[id].modulate = Color.WHITE if open else Color(0.55, 0.58, 0.66)
		pill.lit = _trip.wears(id)
		pill.words.text = ("ON" if _trip.wears(id) else "OFF") if open else "AT %d" % Expedition.BALANCE.finish_at[i]


## --- Settings -----------------------------------------------------------------------

func _settings() -> Node2D:
	var whole := Node2D.new()
	var all: Array = PauseMenu.SENSES + PauseMenu.TOGGLES
	for i in all.size():
		var pill := Ui.Pill.new("", Vector2(620.0, 118.0), 42)
		pill.name = "Toggle_" + all[i][0]
		pill.set_meta("words", all[i][1])
		pill.position = Vector2(0, 300.0 + i * 156.0)
		whole.add_child(pill)
		_items[all[i][0]] = pill
	var print_line := Ui.label("ONE WRONG PIN  ·  V%s" % ProjectSettings.get_setting("application/config/version"), 28, Ui.DIM)
	Ui.place(print_line, Vector2(0, 300.0 + all.size() * 156.0 + 10.0))
	whole.add_child(print_line)
	return whole


## --- Touch --------------------------------------------------------------------------

## The trail follows the finger. See TrailPage.grab, drag and release.
func grab(point: Vector2, finger: int) -> bool:
	return _open is TrailPage and _open.grab((point - position) / scale.x, finger)


func drag(point: Vector2, finger: int, slack: float) -> bool:
	return _open is TrailPage and _open.drag((point - position) / scale.x, finger, slack / scale.x)


func release(finger: int) -> void:
	if _open is TrailPage:
		_open.release(finger)


## On to another place of the trail.
func walk_to(region: int) -> void:
	if _open is TrailPage:
		_open.walk_to(region)


## True when the page covers the whole screen, so nothing behind it has to be drawn.
func fills() -> bool:
	return _open is TrailPage


func button_at(point: Vector2, smallest: float) -> String:
	var at := (point - position) / scale.x
	var reach := smallest / scale.x
	if at.distance_to(_back.position) < maxf(72.0, reach):
		return "home:"
	var inner := at - _open.position
	match page:
		"levels", "bonus", "disasters":
			var button: String = _open.button_at(inner, reach)
			return "home:" if button in ["bonuses", "disasters"] else button
		"vault":
			for id: String in Expedition.FINISHES:
				if Rect2(-438, -64, 876, 128).has_point(inner - _items[id].position):
					return "finish:" + id if _trip.is_unlocked(id) else ""
		"settings":
			for option: String in _items:
				if _items[option].holds(inner, reach):
					return "option:" + option
	return ""


## The node that gives under the finger.
func target(button: String) -> Node2D:
	var id := button.get_slice(":", 1)
	match button.get_slice(":", 0):
		"home":
			return _back
		"level", "trip", "walk":
			return _open.target(button)
		"bonus":
			return _open.cards[int(id) - 1]
		"page":
			return _open.cards[int(id)]
		"finish", "option":
			return _items[id]
	return null


func rest_size(button: String) -> float:
	return _open.rest_size(int(button.get_slice(":", 1))) if button.begins_with("level:") else 1.0
