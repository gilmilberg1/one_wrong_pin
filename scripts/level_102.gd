class_name Level102
extends CaveBoard
## Steam Steps. The channel glows from the start. Water turns it into a path at
## foot height, and an early gate costs him his boots.

## The channel between the two ledges.
const CHANNEL := Vector2(470.0, 1326.0)

var _simmer: CPUParticles2D

@onready var _stone: Sprite2D = %Walls
@onready var _wall: Sprite2D = %BackWall
@onready var _water: Sprite2D = %Water
@onready var _lava: Sprite2D = %Lava
@onready var _bridge: Sprite2D = %Bridge
@onready var _drop: BakedFluid = %WaterDrop
@onready var _glow: Sprite2D = %ChannelGlow
@onready var _embers: CPUParticles2D = %Embers


func _ready() -> void:
	super()
	# Shared scene materials must not leak from one try into the next.
	for item: CanvasItem in [_stone, _wall, _water, _lava, _bridge]:
		item.material = item.material.duplicate()
	_heat(1.55, 0.0, 0.0)
	_miner.heat = 0.30


func warm_up() -> void:
	super()
	_drop.play()


func _play(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"water":
			await _cool_the_channel()
		"gate" when next.status == "won":
			await _cross()
		"gate":
			await _scorch_the_boots()


## The tank empties in one gush. Steam rolls up and the glow sets to stone.
func _cool_the_channel() -> void:
	pin("water").pull(560.0, 0.30)
	_drop.play()
	glide(_water, "modulate:a", 0.0, 0.14)
	var rock: ShaderMaterial = _bridge.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	cue([
		[0.02, func() -> void: _miner.feel(Miner.Mood.ALARM); _miner.jolt(0.6)],
		[0.62, func() -> void:
			_bridge.show()
			_embers.emitting = false
			knock(6.0)
			Fx.steam(_steam, CHANNEL + Vector2(0, -8), Vector2(96, 10), 30, 1.5, Color.WHITE, 1.25, 1.35)
			Fx.steam(_steam, CHANNEL, Vector2(112, 6), 10, 2.6, Color(0.80, 0.88, 0.95), 0.75, 0.8)],
		[1.5, func() -> void: _miner.feel(Miner.Mood.SCARED)],
		[2.2, func() -> void: _lava.hide(); _miner.feel(Miner.Mood.RELIEF); _miner.jolt(0.7)],
		[1.95, func() -> void: _drop.fade_out(0.35)],
	])
	glide(rock, "shader_parameter/cool", 1.0, 1.4, 0.72)
	glide(rock, "shader_parameter/glow", 0.28, 1.5, 1.5)
	create_tween().tween_property(rock, "shader_parameter/glow", 0.04, 5.0).set_delay(3.0)
	_heat(0.0, 1.5, 0.9)
	glide(_glow, "modulate", Color(0.08, 0.025, 0.008), 1.4, 0.9)
	glide(_miner, "heat", 0.0, 1.2, 0.9)
	await wait(2.7)
	_miner.feel(Miner.Mood.CALM)


func _cross() -> void:
	_lift_gate()
	await wait(0.18)
	_miner.feel(Miner.Mood.CALM)
	_miner.hop(1, 30.0)
	await wait(0.42)
	_miner.walk_to(treasure_x)
	await _miner.arrived
	await _find_treasure()


## He walks before he looks. One step on the glow, and he is back in the air.
func _scorch_the_boots() -> void:
	_lift_gate()
	await wait(0.2)
	_miner.feel(Miner.Mood.CALM)
	await wait(0.2)
	_miner.walk_to(372.0)
	await _miner.arrived
	knock(4.0)
	Fx.sparks(_front, Vector2(388, 1322), Vector2(30, 5), 22, 0.12, 0.8)
	Fx.steam(_front, Vector2(384, 1318), Vector2(34, 5), 9, 0.12, Color(0.24, 0.20, 0.19), 0.7, 0.7)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.boot_soot = 1.0
	glide(_miner, "heat", 0.9, 0.08)
	_miner.hop(1, 118.0)
	var smoke := Fx.steam(_front, Vector2.ZERO, Vector2(24, 4), 12, 30.0, Color(0.46, 0.43, 0.42), 0.40, 0.45)
	smoke.lifetime = 1.3
	smoke.local_coords = false
	smoke.reparent(_miner, false)
	smoke.scale = Vector2.ONE / _miner.size
	smoke.position = Vector2(0, -14)
	var back := create_tween()
	back.tween_property(_miner, "position:x", 236.0, 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await wait(0.5)
	glide(_miner, "heat", 0.25, 0.4)
	Fx.dust(_front, Vector2(236, ledge_y), 7, 0.42)
	# Hot soles: a little dance until they stop smoking so much.
	_miner.hop(4, 24.0)
	await wait(1.15)
	_miner.feel(Miner.Mood.SAD)
	_miner.jolt(0.8)
	await wait(0.5)


## The fire light on the stone and the shimmer above the channel.
func _heat(to: float, seconds: float, delay: float) -> void:
	if seconds <= 0.0:
		_stone.material.set_shader_parameter("trench_light", 1.0 + to)
		_wall.material.set_shader_parameter("trench_heat", clampf(to, 0.0, 1.0))
		return
	glide(_stone.material, "shader_parameter/trench_light", 1.0 + to, seconds, delay)
	glide(_wall.material, "shader_parameter/trench_heat", clampf(to, 0.0, 1.0), seconds, delay)
