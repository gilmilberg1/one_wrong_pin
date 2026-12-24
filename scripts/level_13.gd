class_name Level13
extends Board
## Crocodile cistern. Lava drives the crocodile out and fills the trench, water
## turns it into a bridge, and the lifted gate lets the miner walk across.
## Everything here only shows what the rules already decided.

const HELMET := preload("res://art/shared/miner/helmet.png")
const ACTOR := preload("res://shaders/actor.gdshader")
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
@onready var _croc: Crocodile = %Crocodile
@onready var _croc_shadow: Sprite2D = %CrocodileShadow
@onready var _miner: Miner = %Miner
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
	_blob(Vector2(328, 1181))
	for fluid: BakedFluid in [_lava_drop, _water_drop, _water_plug]:
		fluid.play()


func _process(delta: float) -> void:
	super(delta)
	var flicker := 0.94 + 0.06 * sin(_clock * 6.3) * sin(_clock * 3.1)
	_rays.modulate = Color.WHITE * (_rays_gain * (0.92 + 0.08 * sin(_clock * 1.4)))
	var lamp := _miner.lamp * flicker if _miner.visible else 0.0
	_lamp_glow.modulate = Color(0.5, 0.29, 0.12) * lamp
	var at := (_miner.position + Vector2(8.0, -156.0))
	_lamp_glow.position = at - _lamp_glow.texture.get_size() * _lamp_glow.scale * 0.5
	_miner_shadow.position.x = _miner.position.x - 65.0
	_miner_shadow.visible = _miner.visible


func _play(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"lava":
			await _release_lava()
		"water" when next.status == "lost":
			await _jam_the_funnel()
		"water":
			await _cool_the_trench()
		"gate" when next.status == "won":
			await _cross()
		"gate" when next.reason == "crocodile":
			await _feed_the_crocodile()
		"gate":
			await _step_to_the_heat()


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


## Water first: the lava sets inside the funnel and the way down is blocked.
func _jam_the_funnel() -> void:
	pin("water").pull(860.0, 0.30)
	_water_plug.play()
	glide(_water, "modulate:a", 0.0, 0.14)
	var rock: ShaderMaterial = _plug.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	cue([
		[0.02, func() -> void: _miner.feel(Miner.Mood.ALARM)],
		[0.10, func() -> void: _croc.head_move = Vector2(2, -8)],
		[0.34, func() -> void:
			_plug.show()
			knock(5.0)
			_embers.emitting = false
			Fx.steam(_steam, Vector2(470, 610), Vector2(150, 24), 26, 1.3, Color(0.93, 0.97, 1.0), 1.15, 1.0)
			Fx.steam(_steam, Vector2(470, 575), Vector2(150, 8), 7, 5.0, Color(0.80, 0.88, 0.95), 0.6, 0.55)],
		[1.75, func() -> void: _lava.hide(); _miner.feel(Miner.Mood.SAD); _miner.jolt(0.9)],
		[1.55, func() -> void: _croc.mood = Crocodile.Mood.SMUG],
	])
	# Three deep chuckles from below.
	for i in 5:
		cue([[1.65 + i * 0.26, func() -> void: _croc.jaw = 0.25; _croc.head_move = Vector2(-2, -10)],
			[1.78 + i * 0.26, func() -> void: _croc.jaw = 0.85; _croc.head_move = Vector2(0, 0)]])
	glide(rock, "shader_parameter/cool", 1.0, 1.35, 0.35)
	glide(rock, "shader_parameter/glow", 0.22, 1.6, 1.1)
	_heat(0.0, 1.4, 0.5, "funnel")
	glide(_haze, "modulate", Color.BLACK, 1.0, 0.4)
	await wait(2.7)


## Gate first: he steps up to the edge and the crocodile is quicker. The mouth
## closes on him, only the helmet comes back.
func _feed_the_crocodile() -> void:
	_lift_gate()
	await wait(0.2)
	_miner.feel(Miner.Mood.CALM)
	await wait(0.25)
	_miner.walk_to(212.0)
	await _miner.arrived
	_croc.mood = Crocodile.Mood.STARTLED
	_croc.jaw = 0.55
	await wait(0.16)
	# The crouch before the jump tells him, and us, what comes next.
	_croc.mood = Crocodile.Mood.SMUG
	glide(_croc, "head_move", Vector2(22, 26), 0.20)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.hop(1, 26.0)
	await wait(0.30)
	_croc.z_index = 4
	_croc.jaw = -0.42
	glide(_croc, "head_move", Vector2(-112, -148), 0.13, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(_croc, "head_turn", -0.05, 0.13)
	await wait(0.13)
	_croc.jaw = 1.0
	await wait(0.05)
	knock(9.0)
	_miner.hide()
	Fx.dust(_front, Vector2(205, 1130), 10, 0.75)
	_toss_helmet(Vector2(200, 1010))
	await wait(0.14)
	_croc.mood = Crocodile.Mood.FULL
	glide(_croc, "bulge", 1.0, 0.1)
	glide(_croc, "head_turn", 0.0, 0.3)
	glide(_croc, "head_move", Vector2(0, 6), 0.34, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.40)
	_croc.z_index = 0
	for i in 3:
		_croc.jaw = 0.80
		await wait(0.11)
		_croc.jaw = 1.0
		await wait(0.13)
	glide(_croc, "bulge", 0.0, 0.2)
	await wait(0.18)
	_croc.jaw = 0.62
	Fx.steam(_front, Vector2(292, 1262), Vector2(5, 5), 4, 0.2, Color(0.72, 0.80, 0.62), 0.32, 0.5)
	await wait(0.30)
	_croc.jaw = 0.95
	_croc.mood = Crocodile.Mood.SMUG
	await wait(0.35)


## The helmet flies up, bounces on the ledge and rocks to a stop, lamp fading.
func _toss_helmet(from: Vector2) -> void:
	var hat := Sprite2D.new()
	hat.texture = HELMET
	hat.region_enabled = true
	hat.region_rect = Rect2(60, 8, 160, 158)
	hat.scale = Vector2.ONE * Miner.SIZE
	hat.position = from
	var look := ShaderMaterial.new()
	look.shader = ACTOR
	hat.material = look
	_front.add_child(hat)
	var rest := LEDGE_Y - 24.0
	var tween := create_tween()
	tween.tween_property(hat, "position:y", from.y - 48.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(hat, "position:y", rest, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: Fx.dust(_front, Vector2(hat.position.x, LEDGE_Y), 5, 0.32))
	tween.tween_property(hat, "position:y", rest - 26.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(hat, "position:y", rest, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var side := create_tween()
	side.tween_property(hat, "position:x", 150.0, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var turn := create_tween()
	turn.tween_property(hat, "rotation", -TAU + 0.62, 0.98).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in 4:
		turn.tween_property(hat, "rotation", -TAU + 0.48 + 0.16 * pow(-0.6, i), 0.13).set_trans(Tween.TRANS_SINE)
	for spec: Array in [[1.35, 0.1], [1.42, 1.0], [1.60, 0.0], [1.68, 0.8], [1.80, 0.1]]:
		cue([[spec[0], func() -> void: look.set_shader_parameter("lamp", spec[1])]])


## Gate before water: he reaches the glowing trench and a bubble bursts at him.
func _step_to_the_heat() -> void:
	_lift_gate()
	await wait(0.2)
	_miner.feel(Miner.Mood.CALM)
	await wait(0.2)
	_miner.walk_to(216.0)
	await _miner.arrived
	_miner.feel(Miner.Mood.ALARM)
	glide(_miner, "heat", 1.0, 0.35)
	await wait(0.18)
	var blob := _blob(Vector2(328, 1181))
	var grow := create_tween()
	grow.tween_property(blob, "scale", Vector2(1.25, 1.1), 0.34).from(Vector2(0.5, 0.05)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	grow.tween_property(blob, "scale", Vector2(1.42, 0.86), 0.07)
	await wait(0.42)
	blob.queue_free()
	knock(6.0)
	Fx.sparks(_front, Vector2(306, 1160), Vector2(22, 8), 26, 0.12, 1.0)
	Fx.steam(_front, Vector2(262, 1100), Vector2(48, 38), 13, 0.12, Color(0.20, 0.17, 0.17), 1.0, 0.6)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.hop(1, 70.0)
	_miner.jolt(1.0)
	glide(_miner, "soot", 1.0, 0.06)
	glide(_miner, "lamp", 0.0, 0.1)
	glide(_miner, "heat", 0.12, 0.5)
	var back := create_tween()
	back.tween_property(_miner, "position:x", 158.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await wait(0.45)
	_miner.feel(Miner.Mood.SOOTY)
	Fx.dust(_front, Vector2(158, LEDGE_Y), 6, 0.4)
	var smoke := Fx.steam(_front, _miner.position + Vector2(6, -168), Vector2(16, 4), 7, 30.0, Color(0.42, 0.40, 0.40), 0.36, 0.42)
	smoke.lifetime = 1.9
	await wait(0.75)
	# One small cough.
	_miner.jolt(1.3)
	Fx.steam(_front, _miner.position + Vector2(34, -108), Vector2(3, 3), 4, 0.1, Color(0.30, 0.28, 0.28), 0.30, 0.5)
	await wait(0.55)


## A swelling lava bubble at the trench edge.
func _blob(at: Vector2) -> Sprite2D:
	var blob := Sprite2D.new()
	blob.texture = preload("res://art/level_13/lava_bubble.png")
	# Only the dome shows, the rest is still inside the lava.
	blob.region_enabled = true
	blob.region_rect = Rect2(0, 0, 80, 48)
	blob.offset = Vector2(0, -22)
	blob.position = at
	$Flow.add_child(blob)
	return blob


func _lift_gate() -> void:
	pin("gate").pull(330.0, 0.26)
	Fx.dust(_steam, Vector2(236, LEDGE_Y + 3.0), 5, 0.32)


## Move one of the two fire lights on stone and back wall.
func _heat(to: float, seconds: float, delay: float, where: String) -> void:
	glide(_stone.material, "shader_parameter/%s_light" % where, to, seconds, delay)
	glide(_wall.material, "shader_parameter/%s_heat" % where, clampf(to, 0.0, 1.0), seconds, delay)
