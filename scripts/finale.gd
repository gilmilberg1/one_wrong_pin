class_name Finale
extends CanvasLayer
## The last screen, after position 20 was won: both explorers in the morning at
## the way out, a coin with the best run of every level, and a new game. A coin
## leads back to its level. Loaded only when it is needed.

const COLUMNS := 5
const STEP := Vector2(164.0, 136.0)
const TOP := 64.0
const LEDGE := -186.0

## Where the glass in the arch begins, and the outer edge of each pane.
const GLASS := Vector2(-235.0, -636.0)
const HINGES := [14.0, 126.0, 344.0, 456.0]
## The road over the far viaduct.
const ROAD := -323.0

## The session, set before the view opens.
var trip: Expedition

## The four windows, one per hidden diamond, and what holds them.
var panes: Array[Sprite2D] = []
var _leads: Array[Sprite2D] = []

var _coins: Array[Node2D] = []
var _time := 0.0

@onready var _scene: Node2D = %Scene
@onready var _footer: Node2D = %Again
@onready var _halo: Sprite2D = %AgainHalo
@onready var _sun: Sprite2D = %Sun
@onready var _pair: Array[Miner] = [%Scout, %Partner]


func _ready() -> void:
	var total := 0
	for i in Campaign.ORDER.size():
		var best := Progress.best(Campaign.board_at(i + 1))
		var coin: Node2D = %Coin.duplicate()
		coin.name = "Level%d" % (i + 1)
		coin.position = Vector2((i % COLUMNS - (COLUMNS - 1) * 0.5) * STEP.x, TOP + i / COLUMNS * STEP.y)
		(coin.get_node("Number") as Label).text = str(i + 1)
		(coin.get_node("Best") as Label).text = "" if best == 0 else "%d %s" % [best, "PULL" if best == 1 else "PULLS"]
		coin.show()
		_scene.add_child(coin)
		_coins.append(coin)
		total += best
	%Total.text = "20 LEVELS  ·  %d PULLS AT BEST" % total
	for who in _pair:
		who.feel(Miner.Mood.CALM)
	if trip == null:
		return
	for i in Expedition.FINDS.size():
		panes.append(_glass("glass_%d" % i, HINGES[i]))
		panes[i].visible = trip.has_find(Expedition.FINDS[i])
	_leads = [_glass("glass_clear"), _glass("glass_leads")]
	_scene.move_child(_leads[0], panes[0].get_index())
	if trip.wears("cart"):
		_load_the_cart()


## The chest rides in the golden cart.
func _load_the_cart() -> void:
	var chest: Sprite2D = _scene.get_node("Chest")
	chest.position += Vector2(8.0, -52.0)
	chest.scale *= 0.92
	for part: Array in [["res://art/expedition/cart_gold.png", Vector2(0.0, -254.0), 0.66], ["res://art/level_106/wheel.png", Vector2(-50.0, -204.0), 0.50], ["res://art/level_106/wheel.png", Vector2(50.0, -204.0), 0.50]]:
		var item := Ui.picture(load(part[0]), part[1], part[2])
		chest.add_sibling(item)
		_scene.move_child(item, _scene.get_node("Partner").get_index() - 1)


## One sheet of the glass, right behind the shadows. It folds towards its hinge.
func _glass(art: String, hinge := 0.0) -> Sprite2D:
	var sheet := Sprite2D.new()
	sheet.texture = load("res://art/finale/%s.png" % art)
	sheet.centered = false
	sheet.scale = Vector2.ONE * 470.0 / sheet.texture.get_width()
	sheet.offset.x = -hinge / sheet.scale.x
	sheet.position = GLASS + Vector2(hinge, 0.0)
	_scene.add_child(sheet)
	_scene.move_child(sheet, _scene.get_node("ShadowLeft").get_index())
	return sheet


func _is_whole() -> bool:
	return panes.size() == 4 and panes.all(func(pane: Sprite2D) -> bool: return pane.visible)


func _process(delta: float) -> void:
	_time += delta
	_halo.modulate = Color(0.55, 0.36, 0.12) * (0.55 + 0.45 * sin(_time * 3.4))
	_sun.modulate = Color(0.62, 0.36, 0.16) * (0.80 + 0.12 * sin(_time * 0.9))


## Everything hangs on the middle of the screen, the round button on its foot.
func fit(view: Vector2, art_scale: float, safe_top: float) -> void:
	_scene.scale = Vector2.ONE * art_scale
	_footer.scale = Vector2.ONE * art_scale
	_scene.position = Vector2(view.x * 0.5, (view.y + safe_top) * 0.5 - 20.0 * art_scale)
	_footer.position = Vector2(view.x * 0.5, view.y - Hud.HINT_FROM_BOTTOM * art_scale)
	%Far.scale = Vector2(view.x / 941.0, view.y / 660.0)


## Coins fly and the two of them jump. Called once the picture is in view.
func celebrate() -> void:
	Fx.coins(_scene, Vector2(-8.0, LEDGE - 74.0), 34)
	for i in _pair.size():
		var tween := create_tween()
		tween.tween_interval(0.15 + i * 0.13)
		tween.tween_callback(func() -> void:
			_pair[i].feel(Miner.Mood.HAPPY)
			_pair[i].hop(4, 56.0))
	for i in _coins.size():
		_coins[i].scale = Vector2.ZERO
		create_tween().tween_property(_coins[i], "scale", Vector2.ONE, 0.34).set_delay(0.25 + i * 0.045).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in panes.size():
		if panes[i].visible:
			var glint := create_tween()
			glint.tween_property(panes[i], "modulate", Color(1.5, 1.45, 1.35), 0.22).set_delay(0.9 + i * 0.28)
			glint.tween_property(panes[i], "modulate", Color.WHITE, 0.5)
	if _is_whole():
		_go_home()


## All four windows are full: they open, and the three of them walk into the morning.
func _go_home() -> void:
	await _wait(3.2)
	for i in panes.size():
		create_tween().tween_property(panes[i], "scale:x", 0.0, 0.9).set_delay(0.12 * absf(i - 1.5)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for sheet in _leads:
		create_tween().tween_property(sheet, "modulate:a", 0.0, 0.7).set_delay(0.3)
	var fox := Fox.new(0.42)
	fox.position = Vector2(-232.0, -180.0)
	fox.modulate.a = 0.0
	_scene.add_child(fox)
	create_tween().tween_property(fox, "modulate:a", 1.0, 0.3)
	await fox.trot(Vector2(-92.0, -176.0), 0.9)
	for who in _pair:
		who.feel(Miner.Mood.RELIEF)
	await _wait(0.7)
	var leaving: Array[Node2D] = [_pair[0], _pair[1], fox]
	fox.trot(Vector2(-40.0, -214.0), 0.9, false)
	for who in leaving:
		var tween := create_tween().set_parallel()
		if who != fox:
			tween.tween_property(who, "position", Vector2(who.position.x * 0.62, -212.0), 0.9)
		tween.tween_property(who, "scale", Vector2.ONE * 0.72, 0.9)
		tween.tween_property(who, "modulate", Color(1.0, 0.75, 0.5, 0.0), 0.5).set_delay(0.4)
	for shadow in ["ShadowLeft", "ShadowRight"]:
		create_tween().tween_property(_scene.get_node(shadow), "modulate:a", 0.0, 0.5).set_delay(0.3)
	await _wait(1.3)
	for who in leaving:
		who.hide()
	_cross_the_viaduct()


## Three small shapes on the far road, up to the sun.
func _cross_the_viaduct() -> void:
	var small := Fox.new(0.17)
	var partner := Explorer.new()
	var scout := Miner.new()
	var party: Array[Node2D] = [small, partner, scout]
	for i in party.size():
		if i > 0:
			party[i].size = 0.17
			party[i].pace = 78.0
		party[i].position = Vector2(-196.0 - i * 6.0, ROAD)
		party[i].modulate = Color(0.42, 0.24, 0.20, 0.0)
		_scene.add_child(party[i])
		_scene.move_child(party[i], _scene.get_node("ShadowLeft").get_index())
		create_tween().tween_property(party[i], "modulate:a", 1.0, 0.4).set_delay(i * 0.55)
	small.trot(Vector2(196.0, ROAD), 5.0)
	await _wait(0.55)
	partner.walk_to(154.0)
	await _wait(0.55)
	scout.walk_to(118.0)
	await _wait(5.0)
	for who: Miner in [partner, scout]:
		who.feel(Miner.Mood.HAPPY)
		who.hop(2, 20.0)


func _wait(seconds: float) -> void:
	await create_tween().tween_interval(seconds).finished


## Name of the button under a point, or an empty string.
func button_at(point: Vector2, pixels_per_dp: float) -> String:
	var reach := Hud.MIN_TOUCH_DP * 0.5 * pixels_per_dp
	var unit := _scene.scale.x
	if point.distance_to(_footer.global_position) < maxf(84.0 * unit, reach):
		return "again"
	for i in _coins.size():
		if point.distance_to(_coins[i].global_position) < maxf(62.0 * unit, reach):
			return "level:%d" % (i + 1)
	return ""


## A button gives under the finger and springs back.
func press(button: String, down: bool) -> void:
	var target: Node2D = %AgainFace if button == "again" else _coins[int(button.get_slice(":", 1)) - 1]
	var tween := create_tween()
	tween.tween_property(target, "scale", Vector2.ONE * (0.90 if down else 1.0), 0.06 if down else 0.20).set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
