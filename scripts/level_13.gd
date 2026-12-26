class_name Level13
extends Board
## Crocodile cistern. Lava drives the crocodile out and fills the trench, water
## turns it into a bridge, and the lifted gate lets the miner walk across.
## Everything here only shows what the rules already decided.

## Where the miner stops beside the chest.
const TREASURE_X := 596.0
const LEDGE_Y := 1162.0

@onready var _wall: Sprite2D = %ChamberWall
@onready var _stone: Sprite2D = %Walls
@onready var _water: Sprite2D = %Water
@onready var _lava: Sprite2D = %Lava
@onready var _lava_drop: BakedFluid = %LavaDrop
@onready var _water_drop: BakedFluid = %WaterDrop
@onready var _water_plug: BakedFluid = %WaterPlug
@onready var _bridge: Sprite2D = %Bridge
@onready var _plug: Sprite2D = %Plug
@onready var _embers: CPUParticles2D = %Embers
@onready var _haze: Sprite2D = %LavaHaze
@onready var _trench_glow: Sprite2D = %TrenchGlow
@onready var _rays: Sprite2D = %ChestRays
@onready var _lamp_glow: Sprite2D = %LampGlow
@onready var _croc: Diner = %Crocodile
@onready var _croc_shadow: Sprite2D = %CrocodileShadow
@onready var _miner: Clown = %Miner
@onready var _miner_shadow: Sprite2D = %MinerShadow
@onready var _steam: Node2D = %Steam
@onready var _mist: Array[Sprite2D] = [%MistBehind, %TrenchMist]

var _rays_gain := 1.0
var _front: Node2D
## Sparks over the filled trench, until water ends them.
var _simmer: CPUParticles2D


func _ready() -> void:
	super()
	_front = $Front
	# Shared scene materials must not leak from one try into the next.
	for item: CanvasItem in [_wall, _stone, _water, _lava, _bridge, _plug]:
		item.material = item.material.duplicate()
	for where: String in ["funnel", "trench"]:
		_stone.material.set_shader_parameter(where + "_light", 1.0)
		_wall.material.set_shader_parameter(where + "_heat", 1.0 if where == "funnel" else 0.0)


func warm_up() -> void:
	super()
	for scene: Disaster in [Flushed.new(), HotSeat.new(), BorrowedHelmet.new(), BlownOut.new()]:
		add_child(scene)
		scene.rehearse(self)
	for fluid: BakedFluid in [_lava_drop, _water_drop, _water_plug]:
		fluid.play()


func _process(delta: float) -> void:
	super(delta)
	var flicker := 0.94 + 0.06 * sin(_clock * 6.3) * sin(_clock * 3.1)
	_rays.modulate = Color.WHITE * (_rays_gain * (0.92 + 0.08 * sin(_clock * 1.4)))
	var lamp := _miner.lamp * flicker if _miner.visible else 0.0
	_lamp_glow.modulate = Color(0.5, 0.29, 0.12) * lamp
	# In a scene he may be anywhere, also in somebody's mouth.
	var home := _miner.get_parent() == $Heroes
	var at := (_miner.position + Vector2(8.0, -156.0))
	_lamp_glow.position = at - _lamp_glow.texture.get_size() * _lamp_glow.scale * 0.5
	_miner_shadow.position.x = _miner.position.x - 65.0
	_miner_shadow.visible = _miner.visible and home and absf(_miner.position.y - LEDGE_Y) < 30.0
	_lamp_glow.visible = home


func _play(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"lava":
			await _release_lava()
		"water" when next.status == "lost":
			await _lose("Flushed")
		"water":
			await _cool_the_trench()
		"gate" when next.status == "won":
			await _cross()
		"gate" when next.reason == "crocodile":
			await _lose("ToothyBridge")
		"gate":
			await _lose("HotSeat")


## Each way to lose is a small scene of its own, short at first. Whoever does the same
## three times in a row gets the long one. The old presentation stays for comparison.
func _lose(long: String) -> void:
	var scene: Disaster
	match variant:
		"original":
			scene = OriginalLoss.new()
		"encore":
			scene = {"Flushed": Flushed, "ToothyBridge": ToothyBridge, "HotSeat": HotSeat}[long].new()
		_:
			scene = {"Flushed": LastDrop, "ToothyBridge": BorrowedHelmet, "HotSeat": BlownOut}[long].new()
	scene.name = "Disaster"
	add_child(scene)
	await scene.run(self)


## Lava pours down, the crocodile bolts into its side channel, the trench fills.
func _release_lava() -> void:
	pin("lava").pull(760.0, 0.30)
	_lava_drop.play()
	glide(_lava, "modulate:a", 0.0, 0.14)
	_embers.emitting = false
	glide(_haze, "modulate", Color.BLACK, 0.32, 0.02)
	_heat(0.0, 0.8, 0.25, "funnel")
	cue([
		[0.02, func() -> void: _miner.feel(Miner.Mood.ALARM); _miner.jolt(0.8)],
		[0.04, func() -> void: _croc.mood = Crocodile.Mood.STARTLED; _croc.jaw = -0.22; _croc.head_move = Vector2(6, -14)],
		[0.30, func() -> void: _croc.jaw = 0.35],
		[0.36, _bolt],
		[0.84, func() -> void:
			knock(5.0)
			Fx.sparks(_steam, Vector2(462, 1340), Vector2(90, 8), 26, 0.9)
			Fx.steam(_steam, Vector2(456, 1330), Vector2(150, 10), 9, 0.8, Color(0.55, 0.36, 0.30), 0.9, 0.8)],
		[1.9, func() -> void: _miner.feel(Miner.Mood.SCARED)],
		[2.3, func() -> void: _simmer = Fx.sparks(_steam, Vector2(456, 1188), Vector2(160, 5), 10, 600.0, 0.55)],
	])
	_heat(1.9, 0.8, 0.8, "trench")
	glide(_trench_glow, "modulate", Color(0.62, 0.21, 0.05), 0.9, 0.8)
	glide(_trench_glow, "scale", Vector2(2.3, 1.2), 0.9, 0.8)
	glide(_trench_glow, "position", Vector2(162, 1020), 0.9, 0.8)
	glide(_miner, "heat", 0.42, 1.0, 0.8)
	for mist in _mist:
		glide(mist, "modulate:a", 0.0, 0.5, 0.6)
	await wait(2.7)


## The crocodile crouches, then scrambles off behind the right wall.
func _bolt() -> void:
	_croc.head_move = Vector2(0, 8)
	var x := _croc.position.x
	var tween := create_tween()
	tween.tween_property(_croc, "position:x", x - 12.0, 0.09).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_croc, "position:x", x + 420.0, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_croc.hide)
	glide(_croc, "scramble", 1.0, 0.08)
	glide(_croc, "shadow", 0.6, 0.45, 0.12)
	glide(_croc_shadow, "modulate:a", 0.0, 0.35, 0.12)
	Fx.dust(_steam, Vector2(440, 1362), 8, 0.5)


## Water bursts on the lava, steam rolls up and stone grows across the trench.
func _cool_the_trench() -> void:
	pin("water").pull(860.0, 0.30)
	_water_drop.play()
	glide(_water, "modulate:a", 0.0, 0.14)
	var rock: ShaderMaterial = _bridge.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	cue([
		[0.02, func() -> void: _miner.feel(Miner.Mood.ALARM); _miner.jolt(0.6)],
		[0.72, func() -> void:
			_bridge.show()
			if _simmer != null:
				_simmer.emitting = false
			knock(6.0)
			Fx.steam(_steam, Vector2(456, 1165), Vector2(150, 14), 34, 1.6, Color.WHITE, 1.3, 1.4)
			Fx.steam(_steam, Vector2(456, 1175), Vector2(175, 8), 12, 2.8, Color(0.80, 0.88, 0.95), 0.8, 0.8)],
		[1.7, func() -> void: _miner.feel(Miner.Mood.SCARED)],
		[2.45, func() -> void: _lava_drop.hide(); _miner.feel(Miner.Mood.RELIEF); _miner.jolt(0.7)],
	])
	glide(rock, "shader_parameter/cool", 1.0, 1.6, 0.8, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	glide(rock, "shader_parameter/glow", 0.30, 1.6, 1.7)
	create_tween().tween_property(rock, "shader_parameter/glow", 0.05, 6.0).set_delay(3.4)
	_heat(0.0, 1.6, 1.0, "trench")
	glide(_trench_glow, "modulate", Color(0.16, 0.05, 0.015), 1.5, 1.0)
	glide(_miner, "heat", 0.0, 1.2, 1.0)
	glide(_water_drop, "position:y", 411.0, 0.7)
	cue([[2.05, func() -> void: _water_drop.fade_out(0.35)]])
	await wait(2.9)
	_miner.feel(Miner.Mood.CALM)


## The gate lifts, he crosses his new bridge and finds the treasure.
func _cross() -> void:
	_lift_gate()
	await wait(0.16)
	_miner.feel(Miner.Mood.CALM)
	_miner.hop(1, 30.0)
	await wait(0.42)
	_miner.walk_to(TREASURE_X)
	await _miner.arrived
	Fx.dust(_steam, Vector2(TREASURE_X + 16.0, LEDGE_Y + 2.0), 4, 0.3)
	await wait(0.12)
	_miner.feel(Miner.Mood.HAPPY)
	_miner.hop(3, 62.0)
	Fx.coins(_front, Vector2(757, 1066), 22)
	glide(self, "_rays_gain", 1.9, 0.25)
	create_tween().tween_property(self, "_rays_gain", 1.25, 1.2).set_delay(0.5)
	await wait(0.55)


func _lift_gate() -> void:
	pin("gate").pull(330.0, 0.26)
	Fx.dust(_steam, Vector2(236, LEDGE_Y + 3.0), 5, 0.32)


## Move one of the two fire lights on stone and back wall.
func _heat(to: float, seconds: float, delay: float, where: String) -> void:
	glide(_stone.material, "shader_parameter/%s_light" % where, to, seconds, delay)
	glide(_wall.material, "shader_parameter/%s_heat" % where, clampf(to, 0.0, 1.0), seconds, delay)
