class_name Finale
extends CanvasLayer
## The last screen, after position 20 was won: both explorers in the morning at
## the way out, a coin with the best run of every level, and a new game. A coin
## leads back to its level. Loaded only when it is needed.

const COLUMNS := 5
const STEP := Vector2(164.0, 136.0)
const TOP := 64.0
const LEDGE := -186.0

## The session, set before the view opens.
var trip: Expedition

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
