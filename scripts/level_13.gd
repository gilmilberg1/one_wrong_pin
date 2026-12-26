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

## In the first look the light of his helmet goes over the teeth.
var _sweep := Sprite2D.new()
## Seconds until somebody gets bored, and how often it has happened in this try.
var _bored_in := 7.0
var _boredom := 0
## What they do meanwhile. A touch ends it at once, see _attention.
var _act: Tween
var _rays_gain := 1.0
var _front: Node2D
## Sparks over the filled trench, until water ends them.
var _simmer: CPUParticles2D


func _init() -> void:
	cave = preload("res://art/cave_13/cave.png")


func _ready() -> void:
	super()
	_front = $Front
	_sweep.texture = preload("res://art/shared/glow_soft.png")
	_sweep.material = Fx._add()
	_sweep.modulate = Color.BLACK
	_front.add_child(_sweep)
	# Shared scene materials must not leak from one try into the next.
	for item: CanvasItem in [_wall, _stone, _water, _lava, _bridge, _plug]:
		item.material = item.material.duplicate()
	for where: String in ["funnel", "trench"]:
		_stone.material.set_shader_parameter(where + "_light", 1.0)
		_wall.material.set_shader_parameter(where + "_heat", 1.0 if where == "funnel" else 0.0)


func warm_up() -> void:
	super()
	for scene: Disaster in [Whirlpool.new(), HotPack.new(), Collapse.new(), BlownOut.new()]:
		add_child(scene)
		scene.rehearse(self)
	for fluid: BakedFluid in [_lava_drop, _water_drop, _water_plug]:
		fluid.play()


## The first look: his light finds the teeth, the crocodile finds him. The rings may
## be pulled from the first frame on, and any touch ends the show.
func greet() -> void:
	if not Show.enhanced:
		return
	if lesson == "crocodile":
		# He kept it.
		_croc.wear(true)
		_croc.shine(false)
	_act = create_tween().set_parallel()
	_act.tween_method(_shine_on_the_teeth, 0.0, 1.0, 1.5).set_delay(0.25)
	_act.tween_callback(_one_bubble).set_delay(1.15)
	_act.tween_method(func(t: float) -> void: _croc.gaze = Vector2(lerpf(1.0, -7.0, minf(t * 2.0, 1.0)), 1.0), 0.0, 1.0, 1.6).set_delay(0.3)
	match lesson:
		"crocodile":
			# A hand on the helmet. This one stays.
			_during(1.2, func(t: float) -> void:
				_miner.strap = sin(minf(t * 5.0, 1.0) * PI * 0.5) * (1.0 if t < 0.85 else 0.0)
				_miner.lids = 0.35
				_miner.stare = Vector2(8, 3))
		"solid_plug_above_crocodile":
			# He looks up first, and out of the way.
			_during(1.2, func(t: float) -> void:
				_miner.nod = -0.16 * sin(t * PI)
				_miner.lids = 0.0
				_miner.stare = Vector2(4, -9)
				_miner.bow = -0.10 * sin(t * PI))
		"hot_trench":
			# Sole still good? Fine.
			_during(1.2, func(t: float) -> void:
				_miner.lift = sin(t * PI) * 0.9
				_miner.nod = 0.22 * sin(t * PI)
				_miner.lids = 0.0
				_miner.stare = Vector2(4, 9))


func _during(seconds: float, step: Callable, delay := 0.3) -> void:
	_act.tween_method(step, 0.0, 1.0, seconds).set_delay(delay)
	_act.tween_callback(_rest).set_delay(delay + seconds + 0.02)


func _shine_on_the_teeth(t: float) -> void:
	_sweep.position = Vector2(lerpf(330.0, 540.0, t), 1236.0)
	_sweep.scale = Vector2(0.62, 0.42)
	_sweep.modulate = Color(0.62, 0.48, 0.24) * sin(t * PI)


func _one_bubble() -> void:
	Sound.play("bubble", -8.0)
	Fx.sparks(_steam, Vector2(520, 772), Vector2(3, 2), 5, 0.05, 0.4)


## Both faces and hands back to how the board stands.
func _rest() -> void:
	for item: Array in [["strap", 0.0], ["nod", 0.0], ["bow", 0.0], ["lift", 0.0], ["tall", 0.0], ["lids", -1.0], ["stare", Vector2.INF], ["says", ""], ["gape", 1.0], ["eyes", 1.0], ["press", Vector2.ONE], ["cross", 0.0]]:
		_miner.set(item[0], item[1])
	_croc.gaze = Vector2.INF
	_croc.lid = -1.0
	_croc.bored = 0.0
	_croc.eye = 1.0
	_croc.jaw = _croc_jaw()
	_sweep.modulate = Color.BLACK


## A ring is touched or a pin is out: no more nonsense.
func _attention() -> void:
	_bored_in = 7.0
	if _act != null:
		_act.kill()
		_act = null
		_rest()


func _croc_jaw() -> float:
	return 0.0


func preview(held: Pin, amount: float) -> void:
	_attention()
	super(held, amount)


## Nobody has touched anything for a while. They have their own lives.
func _get_bored(delta: float) -> void:
	if busy or not Show.enhanced or state.status != "playing" or judge.is_null():
		return
	_bored_in -= delta
	if _bored_in > 0.0:
		return
	_bored_in = 8.0
	if _act != null:
		_act.kill()
	_act = create_tween().set_parallel()
	var alone: bool = "lava" in state.open
	var turn := _boredom % 4
	_boredom += 1
	match turn:
		0:
			if alone:
				_look_at_you()
			else:
				_croc_yawns()
		1:
			_look_at_you()
		2:
			_hum()
		3:
			_knock_on_the_glass()


## The great lord of the cistern is tired of waiting for his dinner.
func _croc_yawns() -> void:
	_act.tween_method(func(t: float) -> void:
		var open := sin(t * PI)
		_croc.jaw = -0.7 * open
		_croc.lid = 0.95 * minf(open * 1.6, 1.0)
		_croc.bored = 1.0, 0.0, 1.0, 1.5)
	_act.tween_callback(Sound.play.bind("mmm", -8.0, 0.8)).set_delay(0.2)
	_act.tween_callback(Sound.play.bind("lips", -8.0)).set_delay(1.4)
	_act.tween_method(func(_t: float) -> void: _miner.stare = Vector2(8, 5); _miner.lids = 0.0, 0.0, 1.0, 1.9)
	_act.tween_callback(_rest).set_delay(1.95)


## Well?
func _look_at_you() -> void:
	_act.tween_method(func(t: float) -> void:
		_miner.stare = Vector2.ZERO
		_miner.lids = 0.12 if t < 0.6 else 0.45
		_miner.nod = 0.10 * sin(clampf(t * 2.0 - 0.6, 0.0, 1.0) * TAU), 0.0, 1.0, 1.9)
	_act.tween_callback(Sound.play.bind("hm", -8.0)).set_delay(0.7)
	_act.tween_callback(_rest).set_delay(1.95)


func _hum() -> void:
	_act.tween_method(func(t: float) -> void:
		_miner.says = "oh"
		_miner.gape = 0.6
		_miner.stare = Vector2(3, -8)
		_miner.lids = 0.2
		_miner.bow = 0.05 * sin(t * TAU * 2.0)
		_croc.lid = 0.5
		_croc.bored = 1.0
		_croc.gaze = Vector2(-7, 0), 0.0, 1.0, 2.2)
	_act.tween_callback(Sound.play.bind("whistle", -12.0)).set_delay(0.1)
	_act.tween_callback(_rest).set_delay(2.25)


## Anybody out there? He leans in and knocks on the phone.
func _knock_on_the_glass() -> void:
	_act.tween_method(func(t: float) -> void:
		_miner.stare = Vector2.ZERO
		_miner.lids = 0.0
		_miner.eyes = 1.0 + 0.35 * sin(t * PI)
		_miner.tall = sin(t * PI)
		_miner.press = Vector2.ONE * (1.0 + 0.16 * sin(t * PI))
		_miner.strap = 0.75 if t > 0.25 and t < 0.75 else 0.0, 0.0, 1.0, 1.8)
	for i in 3:
		_act.tween_callback(Sound.play.bind("tap", 6.0, 0.8)).set_delay(0.6 + i * 0.17)
	_act.tween_callback(_rest).set_delay(1.85)


func _process(delta: float) -> void:
	super(delta)
	_get_bored(delta)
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
	_attention()
	match pin_id:
		"lava":
			await _release_lava()
		"water" when next.status == "lost":
			await _lose("Water")
		"water":
			await _cool_the_trench()
		"gate" when next.status == "won":
			await _cross()
		"gate" when next.reason == "crocodile":
			await _lose("Gate")
		"gate":
			await _lose("Heat")


## Each way to lose is a small scene of its own, short at first. Whoever does the same
## three times in a row gets the long one. The old presentation stays for comparison.
func _lose(long: String) -> void:
	var scene: Disaster
	match variant:
		"original":
			scene = OriginalLoss.new()
		"encore":
			scene = {"Water": Whirlpool, "Gate": ToothyBridge, "Heat": HotPack}[long].new()
		_:
			scene = {"Water": LastDrop, "Gate": Collapse, "Heat": BlownOut}[long].new()
	await stage(scene)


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
		[0.30, func() -> void: _croc.jaw = 0.35; Sound.play("croc_yelp", -3.0)],
		[0.36, _bolt],
		[0.44, Sound.play.bind("paws")],
		[0.84, func() -> void:
			knock(5.0)
			Sound.play("ignite", -3.0)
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
			Sound.play("hiss", 2.0)
			Sound.thump(50, 0.6)
			Fx.steam(_steam, Vector2(456, 1165), Vector2(150, 14), 34, 1.6, Color.WHITE, 1.3, 1.4)
			Fx.steam(_steam, Vector2(456, 1175), Vector2(175, 8), 12, 2.8, Color(0.80, 0.88, 0.95), 0.8, 0.8)],
		[1.7, func() -> void: _miner.feel(Miner.Mood.SCARED)],
		[2.0, Sound.play.bind("stone_set")],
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
	if Show.enhanced:
		await _cross_with_care()
		return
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


## The same way over, but he does not trust it. One careful foot, a long breath,
## and only then the walk.
func _cross_with_care() -> void:
	_lift_gate()
	Sound.play("gate")
	await wait(0.16)
	_miner.feel(Miner.Mood.CALM)
	_miner.pace = 230.0
	_miner.walk_to(214.0)
	await _miner.arrived
	glide(self, "zoom", 1.0 if Fx.calm else 1.45, 0.25)
	focus = Vector2(300, 1090)
	_miner.lids = 0.0
	_miner.stare = Vector2(5, 9)
	glide(_miner, "nod", 0.14, 0.1)
	for i in 2:
		glide(_miner, "lift", 0.75, 0.09)
		glide(_miner, "lift", 0.0, 0.07, 0.11)
		cue([[0.17, func() -> void:
			Sound.play("step", 6.0, 0.9 + 0.12 * i)
			Fx.dust(_steam, Vector2(250, LEDGE_Y + 2.0), 2, 0.2)]])
		await wait(0.21)
	# Phew.
	glide(_miner, "nod", 0.0, 0.1)
	_miner.says = "oh"
	_miner.gape = 0.8
	_miner.lids = 1.0
	Sound.play("exhale")
	glide(_miner, "press", Vector2(1.08, 1.05), 0.12)
	glide(_miner, "press", Vector2(1.0, 0.96), 0.36, 0.14)
	var breath := Fx.steam(_front, _miner.position + Vector2(48, -92), Vector2(2, 2), 6, 0.3, Color(0.85, 0.92, 1.0), 0.28, 0.2)
	breath.direction = Vector2(1.0, 0.1)
	await wait(0.46)
	_miner.press = Vector2.ONE
	_rest()
	glide(self, "zoom", 1.0, 0.35)
	_miner.walk_to(TREASURE_X)
	while _miner.is_walking():
		Sound.some("step", 0.0, 1.0, 200)
		await wait(0.05)
	Fx.dust(_steam, Vector2(TREASURE_X + 16.0, LEDGE_Y + 2.0), 4, 0.3)
	await wait(0.12)
	_miner.feel(Miner.Mood.HAPPY)
	_miner.hop(3, 62.0)
	Sound.play("coins")
	Sound.thump(40, 0.5)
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
