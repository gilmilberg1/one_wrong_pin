class_name GuardedBoard
extends StageBoard
## Boards with the giant in the way: a padded cart rolls in front of him, a rock
## falls on his head and lands in the cart, and he hides in his alcove.

## Where he stands, where he hides, and how large he is in both places.
@export var guard_at := Vector2.ZERO
@export var alcove_at := Vector2.ZERO
@export var guard_size := 0.44
@export var alcove_size := 0.30
## Where the cart stops under the rock.
@export var cart_stop := 0.0
@export var rock_seat := Vector2(0.0, -92.0)
## How long the rock is in the air between his head and the cart, and how high it goes.
@export var bounce := Vector2(0.40, 40.0)

var _cart_ready := false

@onready var _giant: Giant = %Giant
@onready var _den: Node2D = %Den
@onready var _cart: Node2D = %Cart
@onready var _rock: Sprite2D = %Rock
@onready var _wheels: Array[Sprite2D] = [%WheelBack, %WheelFront]


func _ready() -> void:
	super()
	_giant.size = guard_size


## The chock is gone. The cart rumbles past his toes and stops under the rock.
func _roll_the_cart() -> void:
	pin("cart").pull(300.0, 0.24)
	_startle()
	var from := _cart.position.x
	var seconds := 0.85
	create_tween().tween_method(func(t: float) -> void:
		_cart.position.x = lerpf(from, cart_stop, t)
		for wheel in _wheels:
			wheel.rotation = (_cart.position.x - from) / 15.0, 0.0, 1.0, seconds).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	Fx.dust(_steam, _cart.position + Vector2(30, 0), 5, 0.35)
	await wait(0.5)
	_giant.lunge = Vector2(10, 8)
	await wait(0.47)
	knock(3.0)
	Fx.sparks(_steam, _cart.position + Vector2(-30, 0), Vector2(8, 2), 6, 0.06, 0.4)
	create_tween().tween_property(_cart, "rotation", -0.03, 0.06)
	create_tween().tween_property(_cart, "rotation", 0.0, 0.14).set_delay(0.06)
	_cart_ready = true
	await wait(0.35)
	glide(_giant, "lunge", Vector2.ZERO, 0.3)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_miner.feel(Miner.Mood.CALM)


## The rock falls on a thick skull. Returns when it has bounced off.
func _knock_his_head() -> void:
	pin("rocks").pull(460.0, 0.26)
	_startle()
	var hit := guard_at + Vector2(6.0, -490.0 * guard_size - 20.0)
	_throw(_rock, hit, 0.32, 0.0, 0.5, 0.14)
	await wait(0.46)
	_giant.jolt(1.2)
	_giant.feel(Giant.Mood.STARTLED)
	_giant.duck = 0.7
	knock(6.0)
	Fx.dust(_front, hit + Vector2(0, 30), 9, 0.6)


## It lands in the padding, and he has had enough.
func _rock_into_the_cart() -> void:
	await _knock_his_head()
	_throw(_rock, _cart.position + rock_seat, bounce.x, bounce.y, 1.2)
	await wait(bounce.x)
	_rock.reparent(%Load)
	knock(6.0)
	Fx.steam(_front, _cart.position + Vector2(0, -80), Vector2(40, 6), 10, 0.10, Color(0.80, 0.70, 0.55), 0.5, 0.5)
	for part: Node2D in [%Body, %Pads, %Load]:
		var home := part.position
		create_tween().tween_property(part, "position:y", home.y + 7.0, 0.05)
		create_tween().tween_property(part, "position:y", home.y, 0.30).set_delay(0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_giant.duck = 0.9
	await wait(0.16)
	_hide_the_giant()
	await wait(1.1)
	_miner.feel(Miner.Mood.RELIEF)
	_miner.jolt(0.6)
	await wait(0.5)
	_miner.feel(Miner.Mood.CALM)


func _hide_the_giant() -> void:
	var seconds := 0.75
	_giant.hurry = 1.0
	glide(_giant, "position", alcove_at, seconds)
	glide(_giant, "size", alcove_size, seconds)
	glide(_giant, "shadow", 0.74, seconds, 0.12)
	cue([
		[seconds * 0.5, func() -> void: _giant.reparent(_den)],
		[seconds, func() -> void: _giant.feel(Giant.Mood.HIDING)],
	])
	glide(_giant, "hurry", 0.0, 0.2, seconds)
	glide(_giant, "duck", 0.5, 0.3, seconds)


## He was not gone. A roar from close up, and the helmet leaves first.
func _roar_at_him(back_to: Vector2) -> void:
	_miner.feel(Miner.Mood.ALARM)
	glide(_giant, "lunge", Vector2(-34, 34), 0.26)
	await wait(0.36)
	_giant.feel(Giant.Mood.ROAR)
	glide(_giant, "lunge", Vector2(-92, 74), 0.12, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.10)
	knock(8.0)
	var breath := Fx.steam(_front, _giant.position + Vector2(-60, -130), Vector2(10, 12), 18, 0.7, Color(0.72, 0.80, 0.70), 0.50, 0.0)
	breath.direction = Vector2(-1.0, 0.25)
	breath.spread = 13.0
	breath.gravity = Vector2.ZERO
	breath.initial_velocity_min = 260.0
	breath.initial_velocity_max = 420.0
	breath.lifetime = 0.5
	_miner.feel(Miner.Mood.SHOUT)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(-4, -140), back_to.x - 50.0, 80.0)
	_throw(_miner, back_to, 0.5, 46.0)
	for i in 4:
		cue([[0.12 + i * 0.13, func() -> void: knock(5.0)]])
	await wait(0.72)
	_giant.feel(Giant.Mood.SMUG)
	glide(_giant, "lunge", Vector2.ZERO, 0.45)
	_miner.feel(Miner.Mood.SOOTY)
	await wait(0.5)
	await _give_up(0.6)
