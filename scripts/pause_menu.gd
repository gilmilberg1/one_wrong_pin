class_name PauseMenu
extends Node2D
## The pause screen: resume, the four trips with all their rooms, what the vault
## has unlocked, and the settings. It shows an Expedition and answers which button
## lies under a finger. What a button does is decided in Main.

const HEIGHT := 1490.0
const FIRST_ROW := 156.0
const ROW := 204.0
const FIRST_COIN := -372.0
const COIN := 139.0
const COIN_SIZE := 0.78
const VAULT_ROW := FIRST_ROW + 4 * ROW + 6.0
## Settings: name in the save, words on the pill.
const TOGGLES := [["calm_motion", "CALM MOTION"]]
## The same for what can be heard and felt. They are saved the other way round, so
## that a save without them has everything on.
const SENSES := [["no_effects", "SOUND"], ["no_music", "MUSIC"], ["no_touch", "VIBRATION"]]
const THIRD := Vector2(280.0, 84.0)
const FINISH_NAMES := {
	"clasp": "BRASS CLASP", "pack": "LEATHER TRIM", "moonstone": "MOONSTONE RINGS",
	"helmet": "STEEL HELMET", "cart": "GOLDEN CART",
}
const FINISH_ART := {
	"clasp": ["res://art/expedition/pouch_clasp.png", 0.86], "pack": ["res://art/expedition/icon_pack.png", 0.8],
	"moonstone": ["res://art/expedition/icon_ring.png", 0.8], "helmet": ["res://art/expedition/icon_helmet.png", 0.8],
	"cart": ["res://art/expedition/icon_cart.png", 0.8],
}
const BLANK := preload("res://art/shared/btn_blank.png")
const PLAY := preload("res://art/shared/icon_play.png")
const STAR := preload("res://art/expedition/star.png")
const NO_STAR := preload("res://art/expedition/star_empty.png")
const DIAMOND := preload("res://art/expedition/diamond.png")
const PAW := preload("res://art/expedition/paw.png")
const FOXES := "res://art/expedition/badge_reunion.png"
const SHELTER := "res://art/expedition/badge_shelter.png"

## One coin per position, in order.
var picks: Array[Node2D] = []

var _trip: Expedition
var _shown := 1
var _rows: Array = []
var _finishes := {}
var _toggles := {}
var _resume := Node2D.new()
## To the home screen.
var _home := Node2D.new()
var _back := Ui.Pill.new("", Vector2(400.0, 88.0), 29)
var _vault := Ui.label("", 36, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 460.0)
var _next := Ui.label("", 30, Ui.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 460.0)
var _details := Ui.label("", 31, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
## Turns the vault over to the small print and back. It always shows the speed.
var _more := Ui.Pill.new("", THIRD, 27)
## Level 3 as it was, or as it is, in a free practice. Only beside the small print.
var _compare := Ui.Pill.new("", Vector2(572.0, 84.0), 29)
var _speed := ""
## The door to the bonus rooms, and the page behind it.
var _bonuses := Ui.Pill.new("BONUS ROOMS", THIRD, 27)
## The disaster album.
var _disasters := Ui.Pill.new("DISASTERS", THIRD, 27)
var _album := AlbumPage.new()
var _page := BonusPage.new()
var _heading: Label
## What was visible before the page covered it.
var _covered := {}


func _ready() -> void:
	_resume.name = "Rim"
	_resume.position = Vector2(-372.0, 60.0)
	_resume.add_child(Ui.picture(BLANK, Vector2.ZERO, 0.86))
	_resume.add_child(Ui.picture(PLAY, Vector2(3, 0), 1.05))
	add_child(_resume)
	_home.name = "Home"
	_home.position = Vector2(-240.0, 60.0)
	_home.add_child(Ui.picture(BLANK, Vector2.ZERO, 0.80))
	_home.add_child(Ui.picture(load("res://art/home/icon_home.png"), Vector2.ZERO, 0.92))
	add_child(_home)
	_heading = _say("PAUSED", 52, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT, Vector2(-166, 58))
	_back.name = "Back"
	_back.position = Vector2(246.0, 60.0)
	_back.lit = true
	add_child(_back)
	for trip in Expedition.TRIPS:
		_build_row(trip)
	Ui.place(_vault, Vector2(-438, VAULT_ROW))
	Ui.place(_next, Vector2(438, VAULT_ROW))
	add_child(_vault)
	add_child(_next)
	for i in Expedition.FINISHES.size():
		_build_finish(i)
	for i in TOGGLES.size():
		var pill := Ui.Pill.new("", Vector2(420.0, 84.0), 29)
		pill.name = "Toggle_" + TOGGLES[i][0]
		pill.position = Vector2((i - (TOGGLES.size() - 1) * 0.5) * 444.0, VAULT_ROW + 330.0)
		add_child(pill)
		_toggles[TOGGLES[i][0]] = pill
	for i in SENSES.size():
		var pill := Ui.Pill.new("", THIRD, 27)
		pill.name = "Toggle_" + SENSES[i][0]
		pill.position = Vector2((i - 1) * 292.0, VAULT_ROW + 232.0)
		add_child(pill)
		_toggles[SENSES[i][0]] = pill
	_details.size.y = 250.0
	_details.position = Vector2(-450.0, VAULT_ROW - 66.0)
	add_child(_details)
	_more.name = "Details"
	_more.position = Vector2(292.0, VAULT_ROW + 428.0)
	add_child(_more)
	_bonuses.name = "Bonuses"
	_compare.name = "Compare"
	_compare.position = Vector2(-146.0, VAULT_ROW + 428.0)
	add_child(_compare)
	_disasters.name = "Disasters"
	_disasters.position = Vector2(0.0, VAULT_ROW + 428.0)
	_disasters.lit = true
	add_child(_disasters)
	_bonuses.position = Vector2(-292.0, VAULT_ROW + 428.0)
	_bonuses.lit = true
	add_child(_bonuses)
	_page.name = "Page"
	_page.hide()
	add_child(_page)
	_album.name = "Album"
	_album.hide()
	add_child(_album)
	show_details(false)


func _build_row(trip: int) -> void:
	var y := FIRST_ROW + trip * ROW
	var title := _say(Expedition.TRIP_NAMES[trip], 30, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT, Vector2(-438, y))
	var haul := _say("", 30, Ui.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, Vector2(438, y))
	var fresh := Ui.Pill.new("NEW TRIP", Vector2(178.0, 84.0), 27)
	fresh.name = "Trip%d" % (trip + 1)
	fresh.position = Vector2(350.0, y + 82.0)
	add_child(fresh)
	_rows.append({"title": title, "haul": haul, "fresh": fresh})
	for i in Expedition.ROOMS:
		var position_shown := trip * Expedition.ROOMS + i + 1
		var coin := Node2D.new()
		coin.name = "Pick%d" % position_shown
		coin.position = Vector2(FIRST_COIN + i * COIN, y + 82.0)
		coin.add_child(Ui.picture(BLANK, Vector2.ZERO, COIN_SIZE))
		coin.add_child(Ui.label(str(position_shown), 46, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 100.0))
		for n in 3:
			var star := Ui.picture(NO_STAR, Vector2((n - 1) * 30.0, 62.0 + (3.0 if n == 1 else 0.0)), 0.50)
			star.name = "Star%d" % (n + 1)
			coin.add_child(star)
		var badge := Ui.picture(DIAMOND, Vector2(44, -42), 0.62)
		badge.name = "Find"
		coin.add_child(badge)
		var home := Sprite2D.new()
		home.name = "Home"
		home.position = Vector2(-44, -40)
		coin.add_child(home)
		add_child(coin)
		picks.append(coin)


func _build_finish(i: int) -> void:
	var id: String = Expedition.FINISHES[i]
	var item := Node2D.new()
	item.name = "Finish_" + id
	item.position = Vector2((i - 2) * 172.0, VAULT_ROW + 88.0)
	var rim := Ui.picture(BLANK, Vector2.ZERO, COIN_SIZE)
	rim.name = "Rim"
	item.add_child(rim)
	var art: Array = FINISH_ART[id]
	if ResourceLoader.exists(art[0]):
		item.add_child(Ui.picture(load(art[0]), Vector2.ZERO, art[1]))
	var words := Ui.label("", 30, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 170.0)
	words.name = "Words"
	Ui.place(words, Vector2(0, 72))
	item.add_child(words)
	add_child(item)
	_finishes[id] = item


## Show a session. shown is the position on the screen behind the pause.
func refresh(trip: Expedition, shown: int) -> void:
	_trip = trip
	_shown = shown
	for entry: Array in TOGGLES:
		var on := Progress.option(entry[0])
		_toggles[entry[0]].lit = on
		_toggles[entry[0]].words.text = "%s  ·  %s" % [entry[1], "ON" if on else "OFF"]
	for entry: Array in SENSES:
		var on := not Progress.option(entry[0])
		_toggles[entry[0]].lit = on
		_toggles[entry[0]].words.text = "%s  ·  %s" % [entry[1], "ON" if on else "OFF"]
	var before := Progress.option("original_show")
	_compare.lit = before
	_compare.words.text = "LEVEL 3  ·  " + ("AS IT WAS BEFORE" if before else "THE NEW SHOW")
	if trip == null:
		return
	_disasters.words.text = "DISASTERS  %d/%d" % [trip.data.album.size(), Album.ENTRIES.size()]
	_album.refresh(trip)
	var beside := trip.mode() != "scored"
	_back.visible = beside
	_back.words.text = "CONTINUE TRIP · LEVEL %d" % trip.data.run.seat
	for i in Expedition.TRIPS:
		var here: bool = trip.data.run.trip == i
		_rows[i].title.label_settings = Ui._look(30, Ui.GOLD if here else Ui.CREAM)
		_rows[i].haul.text = "BEST HAUL %d OF %d" % [trip.data.hauls[i], trip.haul_goal(i)]
		_rows[i].fresh.modulate = Color.WHITE if Progress.is_open(i * Expedition.ROOMS + 1) else Color(0.42, 0.46, 0.55, 0.6)
	for i in picks.size():
		_dress(picks[i], i + 1)
	var vault := trip.vault()
	_vault.text = "VAULT %d OF %d" % [vault, trip.vault_goal()] + ("  +%d BONUS" % trip.bonus_gold() if trip.bonus_gold() > 0 else "")
	_page.refresh(trip)
	_next.text = ""
	for id: String in Expedition.FINISHES:
		var need: int = Expedition.BALANCE.finish_at[Expedition.FINISHES.find(id)]
		var open := trip.is_unlocked(id)
		if not open and _next.text == "":
			_next.text = "%s AT %d" % [FINISH_NAMES[id], need]
		var item: Node2D = _finishes[id]
		item.modulate = Color.WHITE if open else Color(0.36, 0.40, 0.50, 0.85)
		(item.get_node("Rim") as Sprite2D).self_modulate = Color(1.25, 1.15, 0.85) if trip.wears(id) else Color(0.75, 0.78, 0.85)
		(item.get_node("Words") as Label).text = str(need) if not open else ("ON" if trip.wears(id) else "OFF")


func _dress(coin: Node2D, position_shown: int) -> void:
	var id := Campaign.board_at(position_shown)
	var earned := _trip.stars(id)
	coin.modulate = Color.WHITE if Progress.is_open(position_shown) else Color(0.42, 0.46, 0.55, 0.75)
	coin.scale = Vector2.ONE * rest_size(position_shown)
	for n in 3:
		(coin.get_node("Star%d" % (n + 1)) as Sprite2D).texture = STAR if n < earned else NO_STAR
	(coin.get_node("Find") as Sprite2D).visible = _trip.has_find(id)
	var home := coin.get_node("Home") as Sprite2D
	home.visible = id == 110 and (_trip.data.shelter or _trip.data.reunion)
	if home.visible:
		var art: String = FOXES if _trip.data.reunion else SHELTER
		home.texture = load(art) if ResourceLoader.exists(art) else PAW
		home.scale = Vector2.ONE * 0.9


func rest_size(position_shown: int) -> float:
	return 1.12 if position_shown == _shown else 1.0


## Small print: the best run here and what this phone does. speed is a short one.
func set_details(text: String, speed := "") -> void:
	_details.text = text
	_speed = speed
	show_details(false)


## The small print stands where the vault was, large enough to read on a phone.
func show_details(on: bool) -> void:
	_details.visible = on
	_more.lit = on
	_compare.visible = on
	_bonuses.visible = not on
	_disasters.visible = not on
	_more.words.text = "THE VAULT" if on else (_speed + "  ·  MORE" if _speed != "" else "DETAILS")
	for item: CanvasItem in [_vault, _next]:
		item.visible = not on
	for id: String in _finishes:
		_finishes[id].visible = not on


## Turn the whole screen over to the bonus rooms, or back.
func show_bonus(on: bool) -> void:
	_turn(_page, "BONUS ROOMS", on)


## The same for the disaster album.
func show_album(on: bool) -> void:
	_turn(_album, "DISASTERS", on)


func album_is_open() -> bool:
	return _album.visible


func _turn(page: Node2D, title: String, on: bool) -> void:
	if on == page.visible:
		return
	_heading.text = title if on else "PAUSED"
	Ui.place(_heading, Vector2(-290 if on else -166, 58))
	if on:
		for item: CanvasItem in get_children():
			if item not in [_resume, _heading, page]:
				_covered[item] = item.visible
				item.hide()
	else:
		for item: CanvasItem in _covered:
			item.visible = _covered[item]
		_covered.clear()
	page.visible = on


## Name of the button under a point, or an empty string. reach is the smallest
## half size of a target in screen pixels.
func button_at(point: Vector2, reach: float) -> String:
	var unit := scale.x
	var at := to_local(point)
	var room := reach / unit
	if at.distance_to(_resume.position) < maxf(66.0, room):
		return "pause"
	if _page.visible:
		return _page.button_at(at, room)
	if _album.visible:
		return _album.button_at(at, room)
	if at.distance_to(_home.position) < maxf(60.0, room):
		return "home"
	if _disasters.holds(at, room):
		return "disasters"
	if _compare.holds(at, room):
		return "compare"
	if _bonuses.holds(at, room):
		return "bonuses"
	if _back.holds(at, room):
		return "back"
	for i in picks.size():
		if at.distance_to(picks[i].position) < maxf(60.0, room):
			return "level:%d" % (i + 1) if Progress.is_open(i + 1) else ""
	for i in _rows.size():
		if _rows[i].fresh.holds(at, room):
			return "trip:%d" % i if Progress.is_open(i * Expedition.ROOMS + 1) else ""
	if _more.holds(at, room):
		return "details"
	for id: String in _finishes if not _details.visible else {}:
		if at.distance_to(_finishes[id].position) < maxf(60.0, room):
			return "finish:" + id if _trip != null and _trip.is_unlocked(id) else ""
	for option: String in _toggles:
		if _toggles[option].holds(at, room):
			return "option:" + option
	return ""


## The node that gives under the finger.
func target(button: String) -> Node2D:
	var id := button.get_slice(":", 1)
	match button.get_slice(":", 0):
		"pause":
			return _resume
		"home":
			return _home
		"back":
			return _back
		"details":
			return _more
		"disasters":
			return _album.back if _album.visible else _disasters
		"page":
			return _album.cards[int(id)]
		"compare":
			return _compare
		"bonuses":
			return _page.back if _page.visible else _bonuses
		"bonus":
			return _page.cards[int(id) - 1]
		"level":
			return picks[int(id) - 1]
		"trip":
			return _rows[int(id)].fresh
		"finish":
			return _finishes[id]
		"option":
			return _toggles[id]
	return null


func _say(words: String, size: int, color: Color, align: int, at: Vector2) -> Label:
	var item := Ui.label(words, size, color, align, 500.0)
	Ui.place(item, at)
	add_child(item)
	return item
