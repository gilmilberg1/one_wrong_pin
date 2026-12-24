class_name Level17
extends CaveBoard
## Two Lamps. Water puts out the tank whose heat runs down to both landings.
## Then either explorer can slide first, and the chest waits for both.

## Boots of the left slider from the pin to the lip of the slide, with the turn
## of the body. The right one takes the same way mirrored at AXIS.
const AXIS := 455.5
const FALL := [Vector2(190, 630), Vector2(172, 690), Vector2(151, 850)]
const SLOPE := [Vector2(151, 850), Vector2(160, 915), Vector2(192, 985), Vector2(243, 1042), Vector2(292, 1096), Vector2(322, 1150), Vector2(334, 1200)]
const LANDING := Vector2(338, 1324)
## Middle of the cooled lava and of the chest.
const TANK := Vector2(456, 830)
const CHEST := Vector2(455, 1250)
## Chunks of the cooled lava: outline in its picture.
const CHUNKS := [
	[Vector2(0, 8), Vector2(52, 6), Vector2(84, 14), Vector2(74, 54), Vector2(30, 62), Vector2(4, 50)],
	[Vector2(84, 12), Vector2(134, 6), Vector2(166, 12), Vector2(158, 46), Vector2(120, 60), Vector2(76, 52)],
	[Vector2(166, 10), Vector2(214, 6), Vector2(242, 12), Vector2(240, 56), Vector2(196, 62), Vector2(160, 46)],
	[Vector2(4, 52), Vector2(32, 62), Vector2(74, 56), Vector2(86, 84), Vector2(50, 102), Vector2(8, 96)],
	[Vector2(78, 54), Vector2(120, 60), Vector2(158, 48), Vector2(168, 86), Vector2(124, 102), Vector2(88, 88)],
	[Vector2(160, 48), Vector2(196, 62), Vector2(240, 58), Vector2(238, 94), Vector2(196, 102), Vector2(170, 86)],
]
## Where the chunks come to rest over the chest: piece, place, turn, delay.
const PILE := [
	[4, Vector2(456, 1168), 0.2, 0.0], [1, Vector2(404, 1262), -0.5, 0.06], [3, Vector2(505, 1258), 0.7, 0.10],
	[0, Vector2(424, 1300), 0.1, 0.18], [5, Vector2(482, 1302), -0.2, 0.22], [2, Vector2(452, 1236), 0.35, 0.30],
	[1, Vector2(420, 1204), 0.9, 0.38], [4, Vector2(492, 1206), -0.8, 0.44], [3, Vector2(456, 1184), 0.15, 0.54],
	[0, Vector2(458, 1142), -0.35, 0.64],
]

var _landed: Array[Miner] = []
var _chunks: Array[Polygon2D] = []

@onready var _explorer: Explorer = %Explorer
@onready var _explorer_glow: Sprite2D = %ExplorerGlow
@onready var _explorer_shadow: Sprite2D = %ExplorerShadow
@onready var _hall: Sprite2D = %Hall
@onready var _walls: Sprite2D = %Walls
@onready var _water: Sprite2D = %Water
@onready var _lava: Sprite2D = %Lava
@onready var _crust: Sprite2D = %Crust
@onready var _water_drop: BakedFluid = %WaterDrop
@onready var _lava_drop: BakedFluid = %LavaDrop
@onready var _tank_glow: Sprite2D = %TankGlow
@onready var _embers: CPUParticles2D = %Embers
@onready var _strips: Array[Sprite2D] = [%StripLeft, %StripRight]
@onready var _strip_glows: Array[Sprite2D] = [%GlowLeft, %GlowRight]
@onready var _rubble: Node2D = %Rubble
@onready var _chest: Sprite2D = %Chest

## Glow of the iron on the wall and floor around it, 0 to 1.
var _iron_glow := 1.0


func _ready() -> void:
	super()
	# Shared scene materials must not leak from one try into the next.
	for item: CanvasItem in [_hall, _walls, _water, _lava, _crust, _strips[0]]:
		item.material = item.material.duplicate()
	_strips[1].material = _strips[0].material
	_strips[0].material.set_shader_parameter("cool", 0.0)
	for stone in [_hall, _walls]:
		stone.material.set_shader_parameter("funnel_light", 1.0)
	_hall.material.set_shader_parameter("trench_light", 1.25)


func warm_up() -> void:
	super()
	_break_the_crust()
	for fluid: BakedFluid in [_water_drop, _lava_drop]:
		fluid.play()


func _process(delta: float) -> void:
	super(delta)
	var flicker := 0.94 + 0.06 * sin(_clock * 5.1 + 2.0) * sin(_clock * 3.7)
	_accompany(_explorer, _explorer_glow, _explorer_shadow, _explorer.lamp * flicker if _explorer.visible else 0.0)
	for pair: Array in [[_miner, _miner_shadow], [_explorer, _explorer_shadow]]:
		var who: Miner = pair[0]
		var stands := who.position.y < 640.0 or who.position.y > ledge_y - 12.0
		(pair[1] as Sprite2D).position.y = who.position.y - 10.0 * who.size / Miner.SIZE
		(pair[1] as Sprite2D).visible = stands and who.position.y > 640.0
	var beat := 0.82 + 0.18 * sin(_clock * 2.3)
	for glow in _strip_glows:
		glow.modulate = Color(0.62, 0.62, 0.62) * (_iron_glow * beat)


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"water":
			await _cool_the_tank()
		"lava" when "water" in previous.open:
			await _bury_the_chest()
		"lava":
			await _flood_the_landing()
		_ when next.reason == "overheated_landing":
			await _land_on_the_iron(pin_id)
		_:
			await _slide_down(pin_id, next.status == "won")


func _who(pin_id: String) -> Miner:
	return _miner if pin_id == "left" else _explorer


## Mirror a point of the left way for the explorer on the right.
func _side(p: Vector2, who: Miner) -> Vector2:
	return p if who == _miner else Vector2(2.0 * AXIS - p.x, p.y)


## The upper tank empties on the lava. The iron goes dark from the tank down.
func _cool_the_tank() -> void:
	pin("water").pull(480.0, 0.26)
	_water_drop.play()
	glide(_water, "modulate:a", 0.0, 0.14)
	var rock: ShaderMaterial = _crust.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	cue([
		[0.02, func() -> void:
			for who: Miner in [_miner, _explorer]:
				who.feel(Miner.Mood.ALARM)
				who.jolt(0.5)],
		[0.46, func() -> void:
			_crust.show()
			_embers.emitting = false
			knock(5.0)
			Fx.steam(_steam, TANK + Vector2(0, -6), Vector2(92, 8), 26, 1.4, Color.WHITE, 1.05, 0.9)
			Fx.steam(_steam, TANK, Vector2(100, 6), 9, 2.2, Color(0.80, 0.88, 0.95), 0.7, 0.55)],
		[1.75, func() -> void: _water_drop.fade_out(0.35)],
		[1.55, func() -> void:
			for x: float in [354.0, 2.0 * AXIS - 354.0]:
				Fx.steam(_steam, Vector2(x, 1312), Vector2(30, 4), 9, 0.9, Color(0.86, 0.90, 0.95), 0.62, 0.6)],
		[2.3, func() -> void:
			_lava.hide()
			for who: Miner in [_miner, _explorer]:
				who.feel(Miner.Mood.RELIEF)
				who.jolt(0.6)],
	])
	glide(rock, "shader_parameter/cool", 1.0, 1.3, 0.56)
	glide(rock, "shader_parameter/glow", 0.26, 1.4, 1.3)
	create_tween().tween_property(rock, "shader_parameter/glow", 0.03, 5.0).set_delay(2.8)
	for stone in [_hall, _walls]:
		glide(stone.material, "shader_parameter/funnel_light", 0.0, 1.5, 0.7)
	glide(_hall.material, "shader_parameter/trench_light", 1.0, 1.2, 1.4)
	glide(_tank_glow, "modulate", Color(0.03, 0.01, 0.004), 1.4, 0.7)
	glide(_strips[0].material, "shader_parameter/cool", 1.0, 1.7, 0.75)
	glide(self, "_iron_glow", 0.0, 1.3, 1.1)
	await wait(2.75)
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.CALM)


## Rod out, a short drop, the whole length of the slide and a jump to the floor.
func _ride(pin_id: String) -> void:
	var who := _who(pin_id)
	var turn := 1.0 if who == _miner else -1.0
	pin(pin_id).pull(360.0, 0.22)
	who.feel(Miner.Mood.SHOUT)
	await wait(0.10)
	var from := who.position
	create_tween().tween_method(func(t: float) -> void:
		var down := t * t
		who.position = from.lerp(_side(FALL[2], who), down)
		who.position.x = lerpf(from.x, _side(FALL[2], who).x, smoothstep(0.0, 0.7, down))
		who.rotation = turn * 0.16 * t, 0.0, 1.0, 0.36)
	await wait(0.36)
	Fx.dust(_steam, who.position + Vector2(0, 4), 5, 0.34)
	who.jolt(1.0)
	var way := Curve2D.new()
	for i in SLOPE.size():
		var before: Vector2 = SLOPE[maxi(i - 1, 0)]
		var after: Vector2 = SLOPE[mini(i + 1, SLOPE.size() - 1)]
		var pull_ := (after - before) / 6.0
		way.add_point(SLOPE[i], -pull_, pull_)
	var length := way.get_baked_length()
	var dust := Fx.steam(_steam, who.position, Vector2(10, 4), 12, 0.42, Color(0.66, 0.58, 0.48), 0.30, 0.25)
	create_tween().tween_method(func(t: float) -> void:
		var at := t * length
		var p := way.sample_baked(at, true)
		var ahead := way.sample_baked(minf(at + 12.0, length), true) - way.sample_baked(maxf(at - 12.0, 0.0), true)
		who.position = _side(p, who)
		# He leans back against the slope, more so where it is steep.
		var slope := clampf(ahead.angle(), 0.5, 1.45)
		who.rotation = turn * lerpf(0.16, 0.95 - 0.42 * slope, smoothstep(0.0, 0.2, t))
		dust.position = who.position, 0.0, 1.0, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.52)
	_throw(who, _side(LANDING, who), 0.20, 2.0)
	create_tween().tween_property(who, "rotation", 0.0, 0.18)
	await wait(0.20)
	who.position = _side(LANDING, who)


func _slide_down(pin_id: String, last: bool) -> void:
	var who := _who(pin_id)
	var other := _explorer if who == _miner else _miner
	await _ride(pin_id)
	_landed.append(who)
	who.jolt(1.6)
	knock(3.0)
	Fx.dust(_front, Vector2(who.position.x, ledge_y), 8, 0.45)
	who.feel(Miner.Mood.RELIEF)
	await wait(0.40)
	if not last:
		# A wave up to the one who still waits.
		who.feel(Miner.Mood.HAPPY)
		who.hop(2, 26.0)
		other.feel(Miner.Mood.CALM)
		await wait(0.95)
		who.feel(Miner.Mood.CALM)
		return
	who.feel(Miner.Mood.CALM)
	await wait(0.22)
	for someone: Miner in [who, other]:
		someone.feel(Miner.Mood.HAPPY)
		someone.hop(3, 58.0 if someone == who else 48.0)
	Fx.coins(_front, coins_at, 26)
	glide(self, "_rays_gain", 1.9, 0.25)
	create_tween().tween_property(self, "_rays_gain", 1.25, 1.2).set_delay(0.5)
	await wait(0.6)


## The plate glows, and the soles find out first.
func _land_on_the_iron(pin_id: String) -> void:
	var who := _who(pin_id)
	var other := _explorer if who == _miner else _miner
	var away := -1.0 if who == _miner else 1.0
	await _ride(pin_id)
	other.feel(Miner.Mood.ALARM)
	knock(4.0)
	Fx.sparks(_front, who.position, Vector2(26, 4), 20, 0.12, 0.8)
	Fx.steam(_front, who.position, Vector2(30, 5), 9, 0.12, Color(0.24, 0.20, 0.19), 0.6, 0.7)
	who.boot_soot = 1.0
	who.heat = 0.9
	who.hop(1, 132.0)
	var smoke := Fx.steam(_front, Vector2.ZERO, Vector2(22, 4), 12, 30.0, Color(0.46, 0.43, 0.42), 0.36, 0.45)
	smoke.lifetime = 1.3
	smoke.reparent(who, false)
	smoke.scale = Vector2.ONE / who.size
	smoke.position = Vector2(0, -14)
	who.wear_helmet(false)
	_toss_helmet(who.position + Vector2(0, -150), who.position.x - away * 72.0, 90.0, who)
	glide(who, "heat", 0.3, 0.5)
	await wait(0.62)
	who.hop(4, 34.0)
	Fx.sparks(_front, who.position, Vector2(20, 3), 9, 0.1, 0.5)
	await wait(1.1)
	who.feel(Miner.Mood.SAD)
	other.feel(Miner.Mood.SAD)
	who.jolt(0.8)
	await wait(0.5)


## Lava takes the shortest way out, which is the landing.
func _flood_the_landing() -> void:
	pin("lava").pull(560.0, 0.26)
	_lava_drop.play()
	glide(_lava, "modulate:a", 0.0, 0.14)
	_embers.emitting = false
	glide(_tank_glow, "modulate", Color(0.02, 0.006, 0.002), 0.5, 0.05)
	for stone in [_hall, _walls]:
		glide(stone.material, "shader_parameter/funnel_light", 0.0, 0.9, 0.3)
	glide(_hall.material, "shader_parameter/trench_light", 2.1, 0.8, 0.6)
	cue([
		[0.05, func() -> void:
			for who: Miner in [_miner, _explorer]:
				who.feel(Miner.Mood.ALARM)
				who.jolt(0.8)],
		[0.62, func() -> void:
			knock(5.0)
			Fx.sparks(_front, CHEST + Vector2(0, -20), Vector2(70, 10), 24, 0.7)
			Fx.steam(_front, CHEST, Vector2(110, 10), 8, 0.9, Color(0.45, 0.30, 0.26), 0.8, 0.7)],
	])
	# The treasure sinks a little and stops shining.
	glide(self, "_rays_gain", 0.0, 0.9, 0.8)
	glide(_chest, "position:y", _chest.position.y + 14.0, 1.2, 1.0)
	glide(_chest, "modulate", Color(1.0, 0.62, 0.42), 1.2, 0.9)
	for who: Miner in [_miner, _explorer]:
		glide(who, "heat", 0.28, 1.0, 0.8)
	await wait(2.35)
	Fx.sparks(_front, CHEST + Vector2(0, 10), Vector2(110, 4), 10, 600.0, 0.5)
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.SAD)
		who.jolt(0.7)
	await wait(0.6)


## Cut the cooled lava into chunks that lie exactly where they were.
func _break_the_crust() -> void:
	for spec: Array in PILE:
		var chunk := Polygon2D.new()
		var middle := Vector2.ZERO
		for p: Vector2 in CHUNKS[spec[0]]:
			middle += p / CHUNKS[spec[0]].size()
		var local := PackedVector2Array()
		for p: Vector2 in CHUNKS[spec[0]]:
			local.append(p - middle)
		chunk.polygon = local
		chunk.uv = PackedVector2Array(CHUNKS[spec[0]])
		chunk.texture = _crust.texture
		chunk.antialiased = true
		chunk.position = _crust.position + middle
		_rubble.add_child(chunk)
		_chunks.append(chunk)


## Without its rod the cold crust breaks and comes down on the treasure.
func _bury_the_chest() -> void:
	pin("lava").pull(560.0, 0.26)
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.ALARM)
		who.jolt(0.6)
	await wait(0.22)
	knock(4.0)
	Fx.dust(_front, TANK + Vector2(0, 90), 10, 0.6)
	_crust.hide()
	_lava.hide()
	_break_the_crust()
	for i in _chunks.size():
		var chunk := _chunks[i]
		var spec: Array = PILE[i]
		var late: float = spec[3]
		var neck := Vector2(456.0 + (i % 3 - 1) * 14.0, 1040.0)
		_throw(chunk, neck, 0.30, 0.0, 0.6 * (1.0 if i % 2 else -1.0), late)
		_throw(chunk, spec[1], 0.24, 0.0, spec[2] * 1.6, late + 0.30)
		glide(chunk, "rotation", spec[2], 0.12, late + 0.54)
		cue([[late + 0.54, func() -> void:
			knock(4.5)
			Fx.dust(_front, chunk.position + Vector2(0, 26), 6, 0.55)
			for who in _landed:
				who.jolt(0.5)]])
	glide(self, "_rays_gain", 0.0, 0.7, 0.5)
	await wait(0.62)
	for who in _landed:
		who.feel(Miner.Mood.SHOUT)
		who.hop(1, 44.0)
	await wait(0.75)
	Fx.steam(_front, CHEST + Vector2(0, 40), Vector2(120, 10), 14, 0.7, Color(0.56, 0.52, 0.48), 0.9, 0.35)
	await wait(0.5)
	for who: Miner in [_miner, _explorer]:
		who.feel(Miner.Mood.SAD)
		who.jolt(0.7)
	await wait(0.55)
