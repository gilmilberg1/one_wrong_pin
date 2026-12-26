class_name CaveBoard
extends Board
## What the campaign boards share: the helmet light, the glow of the chest, the
## lifted gate and the moment he reaches the treasure. A board's own script only
## holds its choreography.

const ACTOR := preload("res://shaders/actor.gdshader")

## Ground he walks on.
@export var ledge_y := 1326.0
## Where he stops beside the chest.
@export var treasure_x := 408.0
## How far the gate has to rise until it is gone behind the stone.
@export var gate_lift := 520.0
## Where coins leave the chest.
@export var coins_at := Vector2(650.0, 1190.0)

var _rays_gain := 1.0

@onready var _rays: Sprite2D = %ChestRays
@onready var _lamp_glow: Sprite2D = %LampGlow
@onready var _miner: Miner = %Miner
@onready var _miner_shadow: Sprite2D = %MinerShadow
@onready var _steam: Node2D = %Steam
@onready var _front: Node2D = %Front


func _process(delta: float) -> void:
	super(delta)
	var flicker := 0.94 + 0.06 * sin(_clock * 6.3) * sin(_clock * 3.1)
	_rays.modulate = Color.WHITE * (_rays_gain * (0.92 + 0.08 * sin(_clock * 1.4)))
	var lamp := _miner.lamp * flicker if _miner.visible else 0.0
	_accompany(_miner, _lamp_glow, _miner_shadow, lamp)


## Keep the light of a helmet and the shadow under the boots with their owner.
func _accompany(who: Miner, glow: Sprite2D, shadow: Sprite2D, lamp: float) -> void:
	glow.modulate = Color(0.5, 0.29, 0.12) * lamp
	var times := who.size / Miner.SIZE
	glow.scale = Vector2.ONE * 0.8 * times
	glow.position = who.position + Vector2(8.0 * who.look * who.facing, -156.0) * times - glow.texture.get_size() * glow.scale * 0.5
	shadow.scale = Vector2(0.5, 0.1) * times
	shadow.position = Vector2(who.position.x, ledge_y) + Vector2(-65.0, -10.0) * times
	shadow.visible = who.visible


## Pull the gate up behind the stone above it.
func _lift_gate(seconds := 0.28, id := "gate") -> void:
	Sound.some("gate")
	var gate := pin(id)
	gate.pull(gate_lift, seconds)
	Fx.dust(_steam, Vector2(gate.home().x, ledge_y + 3.0), 6, 0.36)


## He arrives, looks back with a grin, and only then the coins jump.
func _find_treasure() -> void:
	var times := _miner.size / Miner.SIZE
	Fx.dust(_steam, Vector2(_miner.position.x + 16.0, ledge_y + 2.0), 4, 0.3 * times)
	await wait(0.14)
	_miner.feel(Miner.Mood.CALM)
	_miner.look_back(true)
	await wait(0.62)
	_miner.look_back(false)
	await wait(0.18)
	_miner.feel(Miner.Mood.HAPPY)
	_miner.hop(3, 62.0)
	Fx.coins(_front, coins_at, 24)
	glide(self, "_rays_gain", 1.9, 0.25)
	create_tween().tween_property(self, "_rays_gain", 1.25, 1.2).set_delay(0.5)
	await wait(0.55)


## His helmet flies off, bounces and rocks to a stop with its lamp flickering.
func _toss_helmet(from: Vector2, to_x: float, height := 60.0, who := _miner) -> void:
	var hat := Sprite2D.new()
	hat.texture = who.helmet_art()
	hat.region_enabled = true
	hat.region_rect = who.helmet_rect
	hat.scale = Vector2.ONE * who.size
	hat.position = from
	var look := ShaderMaterial.new()
	look.shader = ACTOR
	hat.material = look
	_front.add_child(hat)
	var rest := ledge_y - 50.0 * who.size
	var tween := create_tween()
	tween.tween_property(hat, "position:y", from.y - height, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(hat, "position:y", rest, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: Fx.dust(_front, Vector2(hat.position.x, ledge_y), 5, 0.32))
	tween.tween_property(hat, "position:y", rest - 26.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(hat, "position:y", rest, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(hat, "position:x", to_x, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var turn := create_tween()
	turn.tween_property(hat, "rotation", -TAU + 0.62, 0.94).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in 4:
		turn.tween_property(hat, "rotation", -TAU + 0.48 + 0.16 * pow(-0.6, i), 0.13).set_trans(Tween.TRANS_SINE)
	for spec: Array in [[1.30, 0.1], [1.38, 1.0], [1.55, 0.0], [1.63, 0.8], [1.75, 0.1]]:
		cue([[spec[0], func() -> void: look.set_shader_parameter("lamp", spec[1])]])


## Move something along a thrown arc. height is how far it rises above its start.
func _throw(what: Node2D, to: Vector2, seconds: float, height: float, turn := 0.0, delay := 0.0) -> void:
	var path := {"from": Vector2.INF, "angle": 0.0}
	create_tween().tween_method(func(t: float) -> void:
		if path.from == Vector2.INF:
			path.from = what.position
			path.angle = what.rotation
		what.position = path.from.lerp(to, t) - Vector2(0.0, _arc(t, height, to.y - path.from.y))
		what.rotation = path.angle + turn * t, 0.0, 1.0, seconds).set_delay(delay)


## Extra height over the straight line, for a body that falls freely and peaks
## the given height above its start.
static func _arc(t: float, height: float, drop: float) -> float:
	# y(t) = -v t + g t^2 / 2 with peak v^2 / (2 g) = height and y(1) = drop.
	var v := 2.0 * height + 2.0 * sqrt(maxf(height * (height + drop), 0.0))
	return v * t - (drop + v) * t * t + drop * t


## Something heavy sinks into the dark water below.
func _splash(at: Vector2, strength := 1.0) -> void:
	knock(2.5 * strength)
	Fx.spray(_front, at, Vector2(34.0, 3.0) * strength, int(34 * strength), 0.75 + 0.25 * strength)
	Fx.steam(_front, at, Vector2(44.0, 2.0) * strength, int(6 * strength), 0.06, Color(0.42, 0.72, 0.90, 0.5), 0.36 * strength, 0.5)
