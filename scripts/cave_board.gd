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
	_lamp_glow.modulate = Color(0.5, 0.29, 0.12) * lamp
	var times := _miner.size / Miner.SIZE
	_lamp_glow.scale = Vector2.ONE * 0.8 * times
	_lamp_glow.position = _miner.position + Vector2(8.0 * _miner.look * _miner.facing, -156.0) * times - _lamp_glow.texture.get_size() * _lamp_glow.scale * 0.5
	_miner_shadow.scale = Vector2(0.5, 0.1) * times
	_miner_shadow.position = Vector2(_miner.position.x, ledge_y) + Vector2(-65.0, -10.0) * times
	_miner_shadow.visible = _miner.visible


## Pull the gate up behind the stone above it.
func _lift_gate(seconds := 0.28) -> void:
	var gate := pin("gate")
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
