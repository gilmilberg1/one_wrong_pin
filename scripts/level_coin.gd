class_name LevelCoin
extends Node2D
## One level as a coin: its number, three stars under it, a diamond for a discovery. Used
## by the trail and by the four cards.

const SIZE := 0.86
const LOCKED := Color(0.62, 0.65, 0.72, 0.92)

var seat := 1

var _halo: Sprite2D
var _gold := Node2D.new()
var _number: Label


func _init(position_shown: int) -> void:
	seat = position_shown
	name = "Pick%d" % seat
	_halo = Ui.picture(load("res://art/shared/glow_soft.png"), Vector2.ZERO, 0.92)
	_halo.name = "Halo"
	_halo.modulate = Color(0.95, 0.66, 0.24, 0.85)
	add_child(_halo)
	add_child(Ui.picture(PauseMenu.BLANK, Vector2.ZERO, SIZE))
	_gold.name = "Gold"
	_gold.draw.connect(func() -> void:
		_gold.draw_circle(Vector2.ZERO, 50.0, Color(0.98, 0.76, 0.34))
		_gold.draw_circle(Vector2(0, -5), 40.0, Color(1.0, 0.86, 0.52)))
	add_child(_gold)
	_number = Ui.label(str(seat), 54, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	_number.name = "Number"
	add_child(_number)
	for n in 3:
		var star := Ui.picture(PauseMenu.NO_STAR, Vector2((n - 1) * 36.0, 76.0 + (4.0 if n == 1 else 0.0)), 0.62)
		star.name = "Star%d" % (n + 1)
		add_child(star)
	var badge := Ui.picture(PauseMenu.DIAMOND, Vector2(48, -46), 0.66)
	badge.name = "Find"
	add_child(badge)


## here is true for the level that the golden pin opens.
func dress(trip: Expedition, here: bool) -> void:
	var id := Campaign.board_at(seat)
	var open := Progress.is_open(seat)
	modulate = Color.WHITE if open or here else LOCKED
	scale = Vector2.ONE * rest_size(here)
	_halo.visible = here
	_gold.visible = here
	_number.label_settings = Ui._look(54, Color(0.27, 0.13, 0.03) if here else Ui.CREAM)
	if here:
		_number.label_settings = _number.label_settings.duplicate()
		_number.label_settings.shadow_color = Color(1.0, 0.9, 0.6, 0.6)
	for n in 3:
		var star := get_node("Star%d" % (n + 1)) as Sprite2D
		star.texture = PauseMenu.STAR if n < trip.stars(id) else PauseMenu.NO_STAR
		star.visible = open
	(get_node("Find") as Sprite2D).visible = trip.has_find(id)


## The light round the coin of the open level comes and goes.
func breathe(time: float) -> void:
	_halo.modulate.a = 0.78 + 0.20 * sin(time * 2.4)
	_halo.scale = Vector2.ONE * (0.98 + 0.05 * sin(time * 2.4))


## Both the light of a locked level and the edge of the page take some of it away.
func fade(shown: float) -> void:
	modulate.a = shown * (LOCKED.a if modulate.r < 1.0 else 1.0)


static func rest_size(here: bool) -> float:
	return 1.10 if here else 1.0
